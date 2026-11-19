class_name Battle
extends Node3D
## Match controller. Builds the stage, fighters, camera and UI layers, then runs
## the deterministic 60 Hz simulation: input polling -> fighter FSMs -> push
## boxes -> projectiles -> hit detection -> hit-stop / FX / camera -> rounds.

enum Phase { INTRO, FIGHT, ROUND_END, MATCH_END }

const MAX_SEPARATION := 8.6
const PUSH_WIDTH := 0.78

var phase: int = Phase.INTRO
var phase_frame: int = 0
var stage: StageBase
var stage_bounds: float = 10.5
var fighters: Array = []
var p1: Fighter
var p2: Fighter
var cam: FightCamera
var entities: Node3D
var fx_root: Node3D
var post: PostFX
var hud: HUD
var pause_menu: PauseMenu
var director: UltimateDirector
var hitstop: int = 0
var superflash: int = 0
var superflash_fighter: Fighter = null
var round_num: int = 1
var timer_frames: int = 0
var ko_frames: int = 0
var round_winner: Fighter = null
var round_reason: String = ""
var match_winner: Fighter = null
var training: bool = false


func _ready() -> void:
	training = Game.mode == Game.Mode.TRAINING
	Game.refresh_joypads()
	stage = Game.create_stage(Game.stage_id)
	add_child(stage)
	stage_bounds = stage.bounds_x

	entities = Node3D.new()
	entities.name = "Entities"
	add_child(entities)
	fx_root = Node3D.new()
	fx_root.name = "FX"
	add_child(fx_root)

	cam = FightCamera.new()
	cam.name = "FightCamera"
	cam.stage_bounds = stage_bounds
	add_child(cam)
	stage.camera = cam

	var post_layer := CanvasLayer.new()
	post_layer.layer = 1
	add_child(post_layer)
	post = PostFX.new()
	post_layer.add_child(post)

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)
	hud = HUD.new()
	hud_layer.add_child(hud)

	var pause_layer := CanvasLayer.new()
	pause_layer.layer = 20
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_layer)
	pause_menu = PauseMenu.new()
	pause_layer.add_child(pause_menu)
	pause_menu.battle = self

	_spawn_fighters()
	hud.setup(self)
	director = UltimateDirector.new(self)

	FX.root = fx_root
	FX.shake_handler = Callable(cam, "add_shake")
	start_round()
	cam.snap()


func _exit_tree() -> void:
	FX.root = null
	FX.shake_handler = Callable()
	Engine.time_scale = 1.0


func _spawn_fighters() -> void:
	var d1 := Game.get_character(Game.p1_character)
	var d2 := Game.get_character(Game.p2_character)
	if d1 == d2:
		d2 = _alt_palette(d1)
	p1 = Fighter.new()
	p2 = Fighter.new()
	add_child(p1)
	add_child(p2)
	p1.setup(d1, 0, self)
	p2.setup(d2, 1, self)
	p1.opponent = p2
	p2.opponent = p1
	fighters = [p1, p2]
	cam.fighters = fighters
	var key_e := 1.0
	if stage.key_light != null:
		key_e = stage.key_light.light_energy
	var gain := clampf(0.3 / maxf(key_e, 0.05), 0.12, 0.55)
	p1.rig.set_light_gain(gain)
	p2.rig.set_light_gain(gain)
	for f in fighters:
		var fi := f as Fighter
		fi.training = training
		if Game.is_cpu(fi.player):
			var diff := Game.cpu_difficulty
			if training and fi.player == 1:
				diff = 0
			fi.ai = AIController.new(fi, diff)


func _alt_palette(d: CharacterData) -> CharacterData:
	var c := d.duplicate() as CharacterData
	c.color_primary = _shift(d.color_primary)
	c.color_secondary = _shift(d.color_secondary)
	c.color_accent = _shift(d.color_accent)
	c.aura_color = _shift(d.aura_color)
	return c


func _shift(col: Color) -> Color:
	if col.s < 0.15:
		return col.darkened(0.35)
	return Color.from_hsv(fposmod(col.h + 0.45, 1.0), col.s, col.v)


# ================================================================ rounds
func start_round() -> void:
	phase = Phase.INTRO
	phase_frame = 0
	timer_frames = Game.round_time * 60
	ko_frames = 0
	round_winner = null
	hitstop = 0
	superflash = 0
	Engine.time_scale = 1.0
	for e in entities.get_children():
		e.queue_free()
	p1.reset_for_round(-2.6, 1)
	p2.reset_for_round(2.6, -1)
	if round_num == 1:
		p1.meter = 0.0
		p2.meter = 0.0
	if training:
		p1.meter = Fighter.METER_MAX
		p2.meter = Fighter.METER_MAX
	post.reset_cinematic()
	cam.clear_cinematic()
	cam.intro_orbit = 1.0
	hud.on_round_start(round_num)


func _physics_process(_delta: float) -> void:
	phase_frame += 1
	_poll_inputs()
	match phase:
		Phase.INTRO:
			_tick_intro()
		Phase.FIGHT:
			_sim()
			_check_round_end()
		Phase.ROUND_END:
			_sim()
			_tick_round_end()
		Phase.MATCH_END:
			for f in fighters:
				(f as Fighter).tick()
	cam.update_camera(1.0 / 60.0)
	hud.refresh()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause") and phase != Phase.MATCH_END and not get_tree().paused:
		pause_menu.open_pause()


func _poll_inputs() -> void:
	var allow := phase == Phase.FIGHT and superflash <= 0 and not director.active
	for f in fighters:
		var fi := f as Fighter
		var held: Dictionary = {}
		if allow:
			if fi.ai != null:
				held = fi.ai.tick()
			else:
				for act in InputBuffer.BUTTONS:
					held[act] = Input.is_action_pressed(Game.action_name(fi.player, act))
		fi.buffer.push(held)


func _tick_intro() -> void:
	cam.intro_orbit = maxf(0.0, 1.0 - float(phase_frame) / 80.0)
	for f in fighters:
		var fi := f as Fighter
		fi.tick()
		if phase_frame < 60:
			fi.rig.set_pose(Poses.named("victory") if phase_frame < 35 else Poses.idle(fi.anim_time), 0.12)
	if phase_frame == 20:
		hud.announce("ROUND %d" % round_num if round_num < 5 else "FINAL ROUND", Color(1, 0.85, 0.15), 60)
	if phase_frame == 85:
		hud.announce("FIGHT!", Color(1, 0.2, 0.15), 45, 1.4)
		cam.add_shake(0.3)
		post.aberration_pulse(1.2)
	if phase_frame >= 100:
		phase = Phase.FIGHT
		phase_frame = 0
		for f in fighters:
			(f as Fighter).set_state(Fighter.State.IDLE)


func _sim() -> void:
	if superflash > 0:
		superflash -= 1
		superflash_fighter.rig.tick(1.0 / 60.0, 0.0)
		if superflash == 0:
			cam.clear_cinematic()
		return
	if director.active:
		director.tick()
		for f in fighters:
			(f as Fighter).tick()
		return
	if hitstop > 0:
		hitstop -= 1
		for f in fighters:
			var fi := f as Fighter
			if fi.is_in_stun():
				fi.rig.position.x = sin(float(hitstop) * 2.5) * 0.04
		return
	for f in fighters:
		(f as Fighter).rig.position.x = 0.0
		(f as Fighter).tick()
	_resolve_push()
	for e in entities.get_children():
		if e is Projectile:
			(e as Projectile).tick()
	_check_melee_hits()
	if phase == Phase.FIGHT and not training:
		timer_frames = maxi(0, timer_frames - 1)


func _resolve_push() -> void:
	var a := p1
	var b := p2
	if a.state == Fighter.State.KO or b.state == Fighter.State.KO:
		return
	var dx := b.position.x - a.position.x
	var minsep := PUSH_WIDTH * (a.data.bulk + b.data.bulk) * 0.5
	var both_visible := a.rig.proc_root.visible and b.rig.proc_root.visible
	if absf(dx) < minsep and absf(a.position.y - b.position.y) < 1.5 and both_visible:
		var s := signf(dx)
		if s == 0.0:
			s = float(a.facing)
		var overlap := minsep - absf(dx)
		a.position.x -= s * overlap * 0.5
		b.position.x += s * overlap * 0.5
		var bx := stage_bounds
		if absf(a.position.x) > bx:
			var ex := absf(a.position.x) - bx
			a.position.x = clampf(a.position.x, -bx, bx)
			b.position.x += s * ex
		if absf(b.position.x) > bx:
			var ex2 := absf(b.position.x) - bx
			b.position.x = clampf(b.position.x, -bx, bx)
			a.position.x -= s * ex2
	# max separation (camera limit)
	dx = b.position.x - a.position.x
	if absf(dx) > MAX_SEPARATION:
		var extra := absf(dx) - MAX_SEPARATION
		var s2 := signf(dx)
		var a_out := signf(a.vel.x) == -s2
		var b_out := signf(b.vel.x) == s2
		if a_out and not b_out:
			a.position.x += s2 * extra
		elif b_out and not a_out:
			b.position.x -= s2 * extra
		else:
			a.position.x += s2 * extra * 0.5
			b.position.x -= s2 * extra * 0.5


func _check_melee_hits() -> void:
	for f in fighters:
		var att := f as Fighter
		if not att.can_hit_now():
			continue
		var def := att.opponent
		var hit := false
		for a in att.hitbox.get_overlapping_areas():
			if a == def.hurtbox:
				hit = true
				break
		if not hit:
			continue
		var m := att.move
		var h := m.make_hit(att, att.data.power)
		h.source_x = att.position.x
		h.is_ultimate = att.state == Fighter.State.ULTIMATE
		att.register_melee_contact()
		var contact := (att.hitbox.global_position + Vector3(att.hit_shape.position.x, att.hit_shape.position.y, 0)).lerp(def.global_position + Vector3(0, 1.1, 0), 0.4)
		contact.z = 0.4
		var res := apply_hit(att, def, h, contact)
		if res == HitInfo.Result.MISS:
			att.move_connected = false


## Central hit application: resolves the hit on the defender and handles all
## feedback (sparks, hit-stop, meter, onomatopoeia, shake, ultimates, KOs).
func apply_hit(att: Fighter, def: Fighter, h: HitInfo, pos: Vector3) -> int:
	h.hit_position = pos
	var res := def.take_hit(h)
	match res:
		HitInfo.Result.MISS:
			return res
		HitInfo.Result.COUNTERED:
			_do_counter(def, att, h)
		HitInfo.Result.BLOCKED:
			FX.block_spark(pos)
			hitstop = maxi(hitstop, 3)
			att.add_meter(h.meter_gain * 0.5)
		HitInfo.Result.ARMORED:
			FX.impact(pos, Color(1.0, 0.5, 0.2), 0.9, "strike", att.facing)
			hud.callout(def.player, "ARMOR", Color(1.0, 0.55, 0.2))
			hitstop = maxi(hitstop, 4)
		HitInfo.Result.HIT:
			var heavy := h.damage >= 60.0
			var strength := 0.6 + minf(h.damage, 180.0) / 90.0
			FX.impact(pos, h.fx_color, strength, _impact_kind(h), att.facing)
			hitstop = maxi(hitstop, clampi(h.hitstop, 2, 8))
			att.add_meter(h.meter_gain)
			if heavy or h.launch or h.knockdown:
				post.speed_lines_pulse(0.45)
				cam.focus(pos, 0.38 + minf(h.damage, 150.0) / 400.0, 0.32, randf_range(-4.0, 4.0))
			if h.damage >= 110.0:
				post.impact_frame(2)
			if h.shake > 0.0:
				cam.add_shake(h.shake)
			if heavy:
				post.aberration_pulse(0.9)
				cam.zoom_punch(0.25)
			if h.move != null and h.move.speed_lines:
				post.speed_lines_pulse(0.7)
			if h.is_ultimate and att.state == Fighter.State.ULTIMATE and def.health > 0.0:
				hitstop = 0
				post.impact_frame(3)
				director.start(att, def, att.ultimate_fatal)
			elif def.health <= 0.0:
				_on_ko(att, def)
	return res


func _do_counter(counterer: Fighter, victim: Fighter, h: HitInfo) -> void:
	var m := counterer.move
	if m == null:
		return
	counterer.counter_active = false
	counterer.move_frame = m.startup + m.active
	counterer.invuln = 14
	hud.callout(counterer.player, "COUNTER", Color(1, 0.85, 0.25))
	cam.focus(counterer.global_position + Vector3(0, 1.3, 0), 0.4, 0.4, 0.0)
	post.flash(0.35, m.fx_color)
	post.aberration_pulse(1.0)
	hitstop = 8
	if m.counter_teleport:
		FX.smoke_puff(counterer.global_position + Vector3(0, 1, 0), Color(0.05, 0.03, 0.06), m.fx_color, 1.5, 0.5)
		var side := 1.0 if counterer.position.x < victim.position.x else -1.0
		counterer.position.x = clampf(victim.position.x + side * 1.0, -stage_bounds, stage_bounds)
		counterer.face_opponent()
		counterer._update_facing_visual(true)
		FX.smoke_puff(counterer.global_position + Vector3(0, 1, 0), Color(0.05, 0.03, 0.06), m.fx_color, 1.5, 0.5)
	match m.visual:
		"ryuk":
			FX.projectile_visual("ryuk_claw", m.fx_color, Vector2(0.8, 1.4))
			FX.lightning(victim.global_position + Vector3(-1, 2.5, 0), victim.global_position + Vector3(0.5, 0.6, 0), m.fx_color, 0.1, 0.2)
		"ribcage":
			var g := FX.giant("susanoo", m.fx_color, 0.6)
			fx_root.add_child(g)
			g.global_position = counterer.global_position + Vector3(0, -1.0, -0.8)
			g.rotation.y = 0.0 if counterer.facing > 0 else PI
			FX.fade_out(g, 0.8)
			FX.ring(counterer.global_position + Vector3(0, 1.2, 0), m.fx_color, 3.5, 0.4)
		"crows":
			for i in 6:
				FX.smoke_puff(victim.global_position + Vector3(randf_range(-1, 1), randf_range(0.5, 2.2), 0), Color(0.04, 0.03, 0.05), Color(0.8, 0.1, 0.1), 0.6, 0.6)
		_:
			FX.ring(counterer.global_position + Vector3(0, 1.2, 0), m.fx_color, 2.5, 0.35)
	var ch := m.make_hit(counterer, counterer.data.power)
	ch.source_x = counterer.position.x
	ch.ignore_scaling = true
	ch.height = MoveData.Height.UNBLOCKABLE
	victim.invuln = 0
	apply_hit(counterer, victim, ch, victim.global_position + Vector3(0, 1.1, 0.4))


## Called by Projectile when it overlaps a fighter's hurtbox.
func projectile_contact(p: Projectile, f: Fighter) -> void:
	var owner_f := p.owner_fighter
	var m := p.move
	if f.counter_active and f.move != null and f.move.counter_reflect and p.mode == Projectile.Mode.PROJECTILE:
		p.reflect(f)
		f.counter_active = false
		f.move_frame = f.move.startup + f.move.active
		hud.callout(f.player, "REFLECT", f.move.fx_color)
		FX.ring(f.global_position + Vector3(0, 1.2, 0), f.move.fx_color, 2.0, 0.3)
		hitstop = 5
		return
	var h := m.make_hit(owner_f, owner_f.data.power * p.damage_mult)
	h.is_projectile = true
	h.is_ultimate = owner_f.state == Fighter.State.ULTIMATE and owner_f.move == m
	h.source_x = owner_f.position.x if p.mode == Projectile.Mode.BEAM else p.position.x - signf(p.vel.x) * 0.5
	if p.mode == Projectile.Mode.SUMMON:
		h.source_x = p.position.x
	if p.mode == Projectile.Mode.HAZARD:
		h.hitstun = 10
		h.knockback = Vector2(0.4, 0)
		h.hitstop = 2
	if m.hits > 1:
		h.damage = m.damage / float(m.hits) * owner_f.data.power
	var pos := f.global_position + Vector3(0, clampf(p.position.y, 0.4, 1.8), 0.4)
	pos.x = lerpf(p.global_position.x, f.global_position.x, 0.6)
	var res := apply_hit(owner_f, f, h, pos)
	if res == HitInfo.Result.COUNTERED:
		p.die(false)
		return
	if res == HitInfo.Result.HIT and p.is_pull:
		f.start_pull(owner_f)
	if res != HitInfo.Result.MISS:
		p.on_landed_hit(res)


func add_entity(n: Node3D) -> void:
	entities.add_child(n)


# ================================================================ events
func announce_move(f: Fighter, m: MoveData) -> void:
	hud.show_move_name(f.player, m.display_name)
	cam.focus(f.global_position + Vector3(f.facing * 0.6, 1.3, 0), 0.18, 0.45, 0.0)


func on_ultimate_start(f: Fighter, fatal: bool) -> void:
	superflash = 42
	superflash_fighter = f
	f.rig.set_pose(Poses.attack("summon", 1), 0.4)
	f.rig.set_aura(true, f.data.aura_color)
	var face_pos := f.global_position + Vector3(f.facing * 2.2, 1.7, 3.0)
	cam.set_cinematic(face_pos, f.global_position + Vector3(0, 1.5, 0))
	post.flash(0.5, f.data.aura_color)
	post.aberration_pulse(2.0)
	post.speed_lines_pulse(1.0)
	hud.show_superflash(f, f.data.ultimate_name, fatal)
	hitstop = 0


func on_ultimate_end(att: Fighter, def: Fighter) -> void:
	hitstop = 6
	if def.health <= 0.0:
		_on_ko(att, def)


func on_throw_tech(att: Fighter, def: Fighter) -> void:
	var s := signf(def.position.x - att.position.x)
	if s == 0.0:
		s = 1.0
	att.end_move()
	att.break_throw(-s * 5.0)
	def.break_throw(s * 5.0)
	hud.callout(def.player, "THROW TECH", Color(0.6, 0.9, 1.0))
	FX.ring((att.global_position + def.global_position) * 0.5 + Vector3(0, 1.2, 0), Color(0.6, 0.9, 1.0), 1.5, 0.3)
	hitstop = 6


func on_knockdown(f: Fighter) -> void:
	cam.add_shake(0.12)
	if absf(f.position.x) > stage_bounds - 2.2:
		on_heavy_impact(f.global_position, 1.0)


func on_heavy_impact(pos: Vector3, power: float) -> void:
	cam.add_shake(0.15 * power)
	if stage != null:
		stage.on_heavy_impact(pos, power)


func _impact_kind(h: HitInfo) -> String:
	if h.is_projectile:
		return "energy"
	if h.move != null and h.move.anim in ["slash", "claw", "swing", "sweep", "kick", "lariat", "thrust", "air_hammer"]:
		return "slash"
	return "strike"


func _on_ko(att: Fighter, def: Fighter) -> void:
	if phase != Phase.FIGHT:
		return
	phase = Phase.ROUND_END
	phase_frame = 0
	round_winner = att
	round_reason = "K.O."
	Engine.time_scale = 0.3
	post.flash(0.8, Color(1, 1, 1))
	post.aberration_pulse(2.5)
	cam.add_shake(0.6)
	var perfect := att.health >= att.data.max_health
	hud.announce("PERFECT" if perfect else "K.O.", Color(1, 0.15, 0.1), 120, 1.6)
	post.impact_frame(3)
	cam.focus(def.global_position + Vector3(0, 1.0, 0), 0.6, 0.9, 6.0)
	on_heavy_impact(def.global_position, 1.5)


func _check_round_end() -> void:
	if phase != Phase.FIGHT or director.active:
		return
	if p1.health <= 0.0 and p2.health <= 0.0:
		phase = Phase.ROUND_END
		phase_frame = 0
		round_winner = null
		hud.announce("DOUBLE K.O.!", Color(1, 0.2, 0.1), 120, 1.4)
		return
	if p1.health <= 0.0:
		_on_ko(p2, p1)
	elif p2.health <= 0.0:
		_on_ko(p1, p2)
	elif timer_frames <= 0 and not training:
		phase = Phase.ROUND_END
		phase_frame = 0
		round_reason = "TIME"
		if p1.health_ratio() > p2.health_ratio():
			round_winner = p1
		elif p2.health_ratio() > p1.health_ratio():
			round_winner = p2
		else:
			round_winner = null
		hud.announce("TIME!", Color(1, 0.85, 0.2), 120, 1.4)


func _tick_round_end() -> void:
	if phase_frame == 40:
		Engine.time_scale = 1.0
	if phase_frame == 100:
		if round_winner != null:
			round_winner.round_wins += 1
			if round_winner.state != Fighter.State.KO:
				round_winner.move = null
				round_winner.set_state(Fighter.State.VICTORY)
			var name_txt := round_winner.data.display_name.to_upper() + " WINS"
			hud.announce(name_txt, Color(1, 0.9, 0.3), 110, 1.0)
		else:
			hud.announce("DRAW", Color(0.8, 0.8, 0.8), 110, 1.2)
	if phase_frame == 230:
		if round_winner != null and round_winner.round_wins >= Game.rounds_to_win:
			_end_match(round_winner)
		else:
			round_num += 1
			start_round()


func _end_match(w: Fighter) -> void:
	phase = Phase.MATCH_END
	phase_frame = 0
	match_winner = w
	w.move = null
	if w.state != Fighter.State.KO:
		w.set_state(Fighter.State.VICTORY)
	var winpos := w.global_position
	cam.set_cinematic(winpos + Vector3(w.facing * 1.6, 1.7, 4.2), winpos + Vector3(0, 1.4, 0))
	pause_menu.open_results(w)


func rematch() -> void:
	round_num = 1
	p1.round_wins = 0
	p2.round_wins = 0
	p1.fatal_used = false
	p2.fatal_used = false
	match_winner = null
	cam.clear_cinematic()
	start_round()
