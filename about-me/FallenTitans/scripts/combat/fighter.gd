class_name Fighter
extends Node3D
## A fighter on the 2.5D plane (X/Y, Z locked to 0).
## Finite state machine driven at a fixed 60 Hz by the Battle. Owns the
## hurtbox / hitbox Area3Ds, health, super meter, combo bookkeeping and the
## dial-a-combo chain logic. Visuals live in CharacterRig.

enum State {
	INTRO, IDLE, WALK_FORWARD, WALK_BACK, JUMP, CROUCH,
	LIGHT_ATTACK, HEAVY_ATTACK, SPECIAL_1, SPECIAL_2, SPECIAL_3, SPECIAL_4, ULTIMATE,
	BLOCK, HITSTUN, BLOCKSTUN, AIR_HITSTUN, KNOCKDOWN, GETUP,
	THROW, THROWN, KO, VICTORY, CINEMATIC,
}

const DT := 1.0 / 60.0
const METER_MAX := 300.0
const BAR := 100.0
const FATAL_THRESHOLD := 0.3
const PUSH_HALF := 0.38
const KNOCKDOWN_FRAMES := 38
const GETUP_FRAMES := 16
const ULTIMATE_INPUT_WINDOW := 8

signal state_changed(new_state: int)
signal move_started(m: MoveData)

var data: CharacterData
var player: int = 0
var opponent: Fighter = null
var battle: Battle = null
var rig: CharacterRig
var buffer := InputBuffer.new()
var ai: AIController = null

var health: float = 1000.0
var meter: float = 0.0
var fatal_used: bool = false
var round_wins: int = 0

var state: int = State.INTRO
var state_frame: int = 0
var vel: Vector2 = Vector2.ZERO
var facing: int = 1
var grounded: bool = true
var crouching: bool = false

var move: MoveData = null
var move_frame: int = 0
var move_hits_done: int = 0
var move_connected: bool = false
var move_spawned: int = 0
var chain: String = ""
var air_attack_used: bool = false
var ultimate_fatal: bool = false
var throw_connected: bool = false
var teched: bool = false

var stun: int = 0
var knock_timer: int = 0
var invuln: int = 0
var armor: int = 0
var counter_active: bool = false
var tech_window: int = 0
var pull_target: Fighter = null

var combo_count: int = 0
var combo_damage: float = 0.0
var juggle_count: int = 0
var last_combo_count: int = 0

var status: String = ""
var status_frames: int = 0
var burn_tick: int = 0

var hurtbox: Area3D
var hurt_box: BoxShape3D
var hurt_shape: CollisionShape3D
var hitbox: Area3D
var hit_box: BoxShape3D
var hit_shape: CollisionShape3D

var anim_time: float = 0.0
var walk_phase: float = 0.0
var training: bool = false
var frozen: bool = false
var debug_draw: MeshInstance3D = null


# ================================================================ setup
func setup(d: CharacterData, p: int, b: Battle) -> void:
	data = d
	player = p
	battle = b
	name = "P%d_%s" % [p + 1, d.id]
	health = d.max_health
	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.build(d)
	_build_boxes()
	_update_facing_visual(true)


func _build_boxes() -> void:
	hurtbox = Area3D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 2 if player == 0 else 4
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	hurtbox.set_meta("fighter", self)
	hurtbox.set_meta("kind", "hurtbox")
	hurt_box = BoxShape3D.new()
	hurt_box.size = Vector3(0.8, 2.0, 1.0)
	hurt_shape = CollisionShape3D.new()
	hurt_shape.shape = hurt_box
	hurt_shape.position = Vector3(0, 1.0, 0)
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)

	hitbox = Area3D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 0
	hitbox.collision_mask = 4 if player == 0 else 2
	hitbox.monitoring = true
	hitbox.monitorable = false
	hit_box = BoxShape3D.new()
	hit_box.size = Vector3(0.8, 0.5, 1.0)
	hit_shape = CollisionShape3D.new()
	hit_shape.shape = hit_box
	hit_shape.disabled = true
	hitbox.add_child(hit_shape)
	add_child(hitbox)


func reset_for_round(x: float, face: int) -> void:
	health = data.max_health
	position = Vector3(x, 0, 0)
	vel = Vector2.ZERO
	facing = face
	grounded = true
	move = null
	stun = 0
	invuln = 0
	armor = 0
	counter_active = false
	combo_count = 0
	juggle_count = 0
	status = ""
	status_frames = 0
	frozen = false
	pull_target = null
	rig.set_cubed(false)
	rig.set_body_visible(true)
	rig.set_aura(false)
	buffer.clear()
	set_state(State.INTRO)
	rig.snap_pose(Poses.named("stance"))
	_update_facing_visual(true)


# ================================================================ helpers
func set_state(s: int) -> void:
	var was := state
	if was in [State.HITSTUN, State.AIR_HITSTUN, State.BLOCKSTUN, State.THROWN] and s in [State.IDLE, State.WALK_FORWARD, State.WALK_BACK, State.CROUCH, State.BLOCK, State.JUMP]:
		if opponent != null:
			opponent.end_combo()
		juggle_count = 0
	if s == State.KNOCKDOWN and opponent != null:
		opponent.end_combo()
		juggle_count = 0
	state = s
	state_frame = 0
	if s != State.CINEMATIC:
		counter_active = false
	state_changed.emit(s)
	_play_custom_anim()


func end_combo() -> void:
	if combo_count > 0:
		last_combo_count = combo_count
	combo_count = 0
	combo_damage = 0.0


func combo_scaling() -> float:
	return maxf(0.35, 1.0 - 0.085 * float(combo_count))


func is_actionable() -> bool:
	return state in [State.IDLE, State.WALK_FORWARD, State.WALK_BACK, State.CROUCH, State.BLOCK]


func is_attacking() -> bool:
	return state in [State.LIGHT_ATTACK, State.HEAVY_ATTACK, State.SPECIAL_1, State.SPECIAL_2, State.SPECIAL_3, State.SPECIAL_4, State.ULTIMATE, State.THROW]


func is_in_stun() -> bool:
	return state in [State.HITSTUN, State.AIR_HITSTUN, State.BLOCKSTUN, State.THROWN, State.KNOCKDOWN]


func is_special_state(s: int) -> bool:
	return s in [State.SPECIAL_1, State.SPECIAL_2, State.SPECIAL_3, State.SPECIAL_4]


func is_normal_move(m: MoveData) -> bool:
	return m != null and m in [data.light, data.light2, data.heavy, data.finisher, data.crouch_light, data.crouch_heavy, data.air_light, data.air_heavy]


func health_ratio() -> float:
	return health / data.max_health


func fatal_available() -> bool:
	return not fatal_used and health_ratio() <= FATAL_THRESHOLD and health > 0.0


func can_ultimate() -> bool:
	return meter >= METER_MAX or fatal_available()


func meter_bars() -> int:
	return int(floor(meter / BAR))


func add_meter(v: float) -> void:
	if training:
		meter = METER_MAX
		return
	meter = clampf(meter + v, 0.0, METER_MAX)


func move_phase() -> int:
	if move == null:
		return 2
	if move_frame <= move.startup:
		return 0
	if move_frame <= move.startup + move.active:
		return 1
	return 2


func dist_to_opponent() -> float:
	if opponent == null:
		return 99.0
	return absf(opponent.position.x - position.x)


func _fwd_held() -> bool:
	return buffer.held("right") if facing > 0 else buffer.held("left")


func _back_held() -> bool:
	return buffer.held("left") if facing > 0 else buffer.held("right")


func face_opponent() -> void:
	if opponent == null:
		return
	var dx := opponent.position.x - position.x
	if absf(dx) > 0.05:
		var nf := 1 if dx > 0.0 else -1
		if nf != facing:
			facing = nf
			_update_facing_visual(false)


func _update_facing_visual(instant: bool) -> void:
	# 3/4 view: fighters turn ~35 degrees toward the camera
	var target := -0.6 if facing > 0 else PI + 0.6
	if instant or rig == null:
		if rig != null:
			rig.rotation.y = target
		return
	rig.rotation.y = target


# ================================================================ main tick
func tick() -> void:
	if frozen:
		_animate()
		return
	state_frame += 1
	if invuln > 0:
		invuln -= 1
	if tech_window > 0:
		tech_window -= 1
	_tick_status()
	if training and is_actionable() and opponent != null and not opponent.is_attacking() and state_frame > 60:
		health = minf(data.max_health, health + 8.0)

	match state:
		State.INTRO, State.VICTORY, State.CINEMATIC:
			vel.x = 0.0
		State.IDLE, State.WALK_FORWARD, State.WALK_BACK, State.CROUCH, State.BLOCK:
			_tick_neutral()
		State.JUMP:
			_tick_jump()
		State.LIGHT_ATTACK, State.HEAVY_ATTACK, State.SPECIAL_1, State.SPECIAL_2, State.SPECIAL_3, State.SPECIAL_4, State.ULTIMATE:
			_tick_move()
		State.HITSTUN, State.BLOCKSTUN:
			_tick_stun()
		State.AIR_HITSTUN:
			pass
		State.KNOCKDOWN:
			_tick_knockdown()
		State.GETUP:
			if state_frame >= GETUP_FRAMES:
				set_state(State.IDLE)
		State.THROW:
			_tick_throw()
		State.THROWN:
			_tick_thrown()
		State.KO:
			vel.x *= 0.92

	if state != State.CINEMATIC:
		_integrate()
	_update_boxes()
	_animate()


# ---------------------------------------------------------------- neutral
func _tick_neutral() -> void:
	if grounded:
		face_opponent()
	if status == "cube":
		_tick_cubed()
		return
	if status == "bind":
		vel.x = 0.0
		return
	if _try_actions():
		return
	var down := buffer.held("down")
	var up := buffer.held("up")
	var blk := buffer.held("block")
	crouching = down
	if up and not down:
		var d := 0
		if _fwd_held():
			d = 1
		elif _back_held():
			d = -1
		_start_jump(d)
		return
	if blk:
		vel.x *= 0.6
		if state != State.BLOCK:
			set_state(State.BLOCK)
		return
	if down:
		vel.x *= 0.6
		if state != State.CROUCH:
			set_state(State.CROUCH)
		return
	if _fwd_held():
		vel.x = facing * data.walk_speed
		if state != State.WALK_FORWARD:
			set_state(State.WALK_FORWARD)
	elif _back_held():
		vel.x = -facing * data.back_speed
		if state != State.WALK_BACK:
			set_state(State.WALK_BACK)
	else:
		vel.x *= 0.7
		if state != State.IDLE:
			set_state(State.IDLE)


func _tick_cubed() -> void:
	crouching = false
	var spd := data.walk_speed * 0.35
	if _fwd_held():
		vel.x = facing * spd
	elif _back_held():
		vel.x = -facing * spd
	else:
		vel.x *= 0.7
	# eat inputs so nothing comes out after the cube ends
	for b in ["light", "heavy", "special", "ult"]:
		buffer.consume(b)


## Shared action priority list for grounded actionable states. Returns true if something started.
func _try_actions() -> bool:
	if (buffer.peek("ult", ULTIMATE_INPUT_WINDOW) or buffer.pair("special", "heavy", 2)) and can_ultimate() and data.ultimate != null:
		buffer.consume("ult", ULTIMATE_INPUT_WINDOW)
		buffer.consume_pair("special", "heavy", 2)
		start_ultimate()
		return true
	buffer.consume("ult", ULTIMATE_INPUT_WINDOW)
	if grounded and buffer.consume_pair("light", "heavy", 2):
		start_throw()
		return true
	var sp := buffer.consume("special")
	if not sp.is_empty():
		var m := _special_for_frame(sp)
		if m != null and (grounded or m.air_ok):
			start_move(m, State.SPECIAL_1 + data.specials.find(m))
			return true
	var down := buffer.held("down")
	if not buffer.consume("heavy").is_empty():
		chain = "H"
		if not grounded:
			start_move(data.air_heavy, State.HEAVY_ATTACK)
		elif down:
			chain = ""
			start_move(data.crouch_heavy, State.HEAVY_ATTACK)
		else:
			start_move(data.heavy, State.HEAVY_ATTACK)
		return true
	if not buffer.consume("light").is_empty():
		chain = "L"
		if not grounded:
			start_move(data.air_light, State.LIGHT_ATTACK)
		elif down:
			chain = "dL"
			start_move(data.crouch_light, State.LIGHT_ATTACK)
		else:
			start_move(data.light, State.LIGHT_ATTACK)
		return true
	return false


func _special_for_frame(f: Dictionary) -> MoveData:
	var d := InputBuffer.dir_of(f, facing)
	var slot := 0
	if d.y < 0:
		slot = 2
	elif d.x > 0:
		slot = 1
	elif d.x < 0:
		slot = 3
	var m := data.get_special_slot(slot)
	if m == null:
		m = data.get_special_slot(0)
	if not grounded:
		# in the air prefer any air-capable special in the chosen slot, else first air special
		if m != null and not m.air_ok:
			m = null
			for s in data.specials:
				if s.air_ok:
					m = s
					break
	elif m != null and m.air_only:
		m = data.get_special_slot(0)
	return m


# ---------------------------------------------------------------- jump
func _start_jump(d: int) -> void:
	vel = Vector2(d * facing * data.air_speed, data.jump_velocity)
	grounded = false
	position.y = 0.02
	air_attack_used = false
	set_state(State.JUMP)
	FX.dust(position, 0.6)


func _tick_jump() -> void:
	if data.hover and buffer.held("up") and vel.y < 0.0:
		vel.y = maxf(vel.y, -1.6)
	if air_attack_used:
		return
	var sp := buffer.consume("special")
	if not sp.is_empty():
		var m := _special_for_frame(sp)
		if m != null:
			air_attack_used = true
			start_move(m, State.SPECIAL_1 + data.specials.find(m))
			return
	if (buffer.peek("ult") or buffer.pair("special", "heavy", 2)) and can_ultimate() and data.ultimate != null and data.ultimate.air_ok:
		buffer.consume("ult")
		start_ultimate()
		return
	if not buffer.consume("heavy").is_empty():
		air_attack_used = true
		start_move(data.air_heavy, State.HEAVY_ATTACK)
		return
	if not buffer.consume("light").is_empty():
		air_attack_used = true
		start_move(data.air_light, State.LIGHT_ATTACK)


# ---------------------------------------------------------------- moves
func start_move(m: MoveData, st: int) -> void:
	if m == null:
		return
	move = m
	move_frame = 0
	move_hits_done = 0
	move_connected = false
	move_spawned = 0
	armor = m.armor_hits
	if m.invuln_frames > 0:
		invuln = maxi(invuln, m.invuln_frames)
	set_state(st)
	hit_shape.disabled = true
	if grounded and m.behavior == MoveData.Behavior.DIVE:
		vel = Vector2(facing * 2.0, data.jump_velocity * 0.85)
		grounded = false
		position.y = 0.05
	if m.behavior == MoveData.Behavior.STRIKE and m.lunge == 0.0 and grounded:
		vel.x *= 0.3
	if is_special_state(st) or st == State.ULTIMATE:
		add_meter(3.0)
		if battle != null:
			battle.announce_move(self, m)
	move_started.emit(m)


func end_move() -> void:
	var was_tele := move != null and move.behavior == MoveData.Behavior.TELEPORT
	move = null
	chain = ""
	armor = 0
	counter_active = false
	hit_shape.disabled = true
	if was_tele:
		rig.set_body_visible(true)
	if grounded:
		set_state(State.IDLE)
	else:
		set_state(State.JUMP)
		air_attack_used = true


func _tick_move() -> void:
	move_frame += 1
	var m := move
	if m == null:
		end_move()
		return
	var ph := move_phase()
	var first_active := move_frame == m.startup + 1

	# piano-input conversions: L then H within 2 frames = throw, S/H + other = ultimate
	if move_frame <= 2 and grounded:
		if m == data.light and not buffer.consume("heavy", 3).is_empty():
			start_throw()
			return
		if m == data.heavy and not buffer.consume("light", 3).is_empty():
			start_throw()
			return
		if (m == data.heavy or is_special_state(state)) and buffer.pair("special", "heavy", 3) and can_ultimate():
			buffer.consume_pair("special", "heavy", 3)
			start_ultimate()
			return

	match m.behavior:
		MoveData.Behavior.STRIKE, MoveData.Behavior.COMMAND_GRAB:
			if ph <= 1 and m.lunge != 0.0:
				vel.x = facing * m.lunge
			elif grounded:
				vel.x *= 0.8
		MoveData.Behavior.DASH_STRIKE:
			if ph == 0:
				vel.x *= 0.6
			elif ph == 1:
				var spd := m.dash_speed
				if move_connected and m.hits <= 1:
					spd *= 0.25
				vel.x = facing * spd
				if not grounded:
					vel.y = maxf(vel.y, 0.0)
				if move_frame % 3 == 0:
					FX.afterimage(rig, m.fx_color, 0.25)
				if m.speed_lines and move_frame % 4 == 0:
					FX.speed_streaks(position + Vector3(0, 1.2, 0), facing, m.fx_color)
			else:
				vel.x *= 0.75
		MoveData.Behavior.LAUNCHER:
			if ph == 0:
				vel.x *= 0.6
			elif ph == 1:
				if m.rise_speed > 0.0:
					vel.y = m.rise_speed
					grounded = false
				vel.x = facing * m.lunge
				if move_frame % 3 == 0:
					FX.afterimage(rig, m.fx_color, 0.2)
		MoveData.Behavior.DIVE:
			if ph == 0:
				vel.x *= 0.95
			elif ph == 1:
				if first_active:
					vel = Vector2(facing * m.dash_speed, -m.dash_speed * 0.85)
					pass
				if move_frame % 2 == 0:
					FX.afterimage(rig, m.fx_color, 0.25)
				if not grounded and move_frame >= m.startup + m.active:
					move_frame = m.startup + m.active - 1  # stay active until landing
		MoveData.Behavior.PROJECTILE, MoveData.Behavior.SHOCKWAVE, MoveData.Behavior.PULL:
			if grounded:
				vel.x *= 0.7
			else:
				vel.y = maxf(vel.y, -1.0)
			var spawn_at := m.startup + 1 + move_spawned * m.proj_spread
			if move_spawned < m.proj_count and move_frame == spawn_at:
				_spawn_projectile(m)
				move_spawned += 1
		MoveData.Behavior.BEAM:
			vel.x *= 0.6
			if not grounded:
				vel.y = maxf(vel.y, -0.5)
			if first_active:
				_spawn_entity(m, Projectile.Mode.BEAM, global_position)
		MoveData.Behavior.WALL_PROJECTILE:
			vel.x *= 0.7
			if first_active:
				_spawn_entity(m, Projectile.Mode.WALL, global_position + Vector3(facing * 1.2, 0, 0))
			if move_frame == m.startup + 1 + m.proj_spread:
				_spawn_projectile(m)
		MoveData.Behavior.COUNTER:
			vel.x *= 0.7
			counter_active = ph == 1
			if first_active:
				rig.flash(m.fx_color, 0.6)
		MoveData.Behavior.TELEPORT:
			vel.x *= 0.6
			if move_frame == 2:
				FX.smoke_puff(global_position + Vector3(0, 1.0, 0), Color(0.05, 0.03, 0.06), m.fx_color, 1.6, 0.5)
				rig.set_body_visible(false)
				invuln = maxi(invuln, m.startup + 2)
			if move_frame == m.startup and opponent != null:
				var side := 1.0 if position.x < opponent.position.x else -1.0
				var bx: float = clampf(opponent.position.x + side * 1.1, -_bounds(), _bounds())
				position.x = bx
				position.y = maxf(0.0, opponent.position.y)
				grounded = position.y <= 0.0
				face_opponent()
				_update_facing_visual(true)
				rig.set_body_visible(true)
				FX.smoke_puff(global_position + Vector3(0, 1.0, 0), Color(0.05, 0.03, 0.06), m.fx_color, 1.6, 0.5)
		MoveData.Behavior.SWAP:
			vel.x = 0.0
			if first_active and opponent != null:
				var ox := opponent.position.x
				var oy := opponent.position.y
				FX.smoke_puff(global_position + Vector3(0, 1, 0), Color(0.15, 0.05, 0.25), m.fx_color, 1.2, 0.4)
				FX.smoke_puff(opponent.global_position + Vector3(0, 1, 0), Color(0.15, 0.05, 0.25), m.fx_color, 1.2, 0.4)
				opponent.position.x = position.x
				opponent.position.y = position.y
				position.x = ox
				position.y = oy
				grounded = position.y <= 0.0
				face_opponent()
				opponent.face_opponent()
				_update_facing_visual(true)
				opponent._update_facing_visual(true)
				if opponent.is_actionable():
					opponent.stun = 16
					opponent.set_state(State.HITSTUN)
				pass
		MoveData.Behavior.SUMMON, MoveData.Behavior.TRAP, MoveData.Behavior.HAZARD:
			vel.x *= 0.6
			if first_active and opponent != null:
				var mode := Projectile.Mode.SUMMON
				var pos := global_position
				if m.behavior == MoveData.Behavior.TRAP:
					mode = Projectile.Mode.TRAP
					pos = global_position + Vector3(facing * m.proj_offset.x, m.proj_offset.y, 0)
				elif m.behavior == MoveData.Behavior.HAZARD:
					mode = Projectile.Mode.HAZARD
					pos = Vector3(opponent.position.x, m.proj_size.y * 0.5, 0)
				else:
					# offset.x > 0 = behind the opponent (from my point of view)
					var side2 := 1.0 if position.x < opponent.position.x else -1.0
					pos = Vector3(opponent.position.x + side2 * m.summon_offset.x, opponent.position.y + m.summon_offset.y + 1.1, 0)
				var e := _spawn_entity(m, mode, pos)
				if e != null and m.behavior == MoveData.Behavior.SUMMON:
					var toward := -1 if pos.x > opponent.position.x else 1
					e.dir = toward
					_decorate_summon(e, m, toward)

	# melee hitbox
	if _is_melee(m):
		if ph >= 0 and ph <= 1 and move_frame >= m.startup - 1:
			hit_shape.disabled = false
			var off := m.hitbox_offset
			hit_shape.position = Vector3(off.x * facing, off.y, 0)
			hit_box.size = Vector3(m.hitbox_size.x, m.hitbox_size.y, 1.0)
		else:
			hit_shape.disabled = true

	# cancels (dial-a-combo + special/ultimate cancels)
	if move_connected and ph >= 1 and move_frame <= m.startup + m.active + int(m.recovery * 0.7):
		if _try_cancel():
			return

	if move_frame >= m.total_frames():
		end_move()


func _is_melee(m: MoveData) -> bool:
	return m.behavior in [MoveData.Behavior.STRIKE, MoveData.Behavior.DASH_STRIKE, MoveData.Behavior.LAUNCHER,
		MoveData.Behavior.DIVE, MoveData.Behavior.COMMAND_GRAB, MoveData.Behavior.TELEPORT]


## Melee hitbox is live this frame and may register another hit.
func can_hit_now() -> bool:
	if move == null or not _is_melee(move) or move_phase() != 1:
		return false
	if move.behavior == MoveData.Behavior.TELEPORT and move_frame <= move.startup:
		return false
	var idx := int((move_frame - move.startup - 1) / maxi(1, move.hit_interval))
	if move.hits <= 1:
		idx = 0
	return idx >= move_hits_done and move_hits_done < maxi(1, move.hits)


func register_melee_contact() -> void:
	move_hits_done += 1
	move_connected = true


func _try_cancel() -> bool:
	var m := move
	var normal := is_normal_move(m)
	# ultimate cancel from normals or specials
	if (buffer.peek("ult") or buffer.pair("special", "heavy", 3)) and can_ultimate() and data.ultimate != null and state != State.ULTIMATE:
		buffer.consume("ult")
		buffer.consume_pair("special", "heavy", 3)
		start_ultimate()
		return true
	if normal:
		var sp := buffer.consume("special", 10)
		if not sp.is_empty():
			var s := _special_for_frame(sp)
			if s != null and (grounded or s.air_ok):
				start_move(s, State.SPECIAL_1 + data.specials.find(s))
				return true
		if grounded:
			if chain == "L" and not buffer.consume("light", 10).is_empty():
				chain = "LL"
				start_move(data.light2, State.LIGHT_ATTACK)
				return true
			if chain in ["L", "LL", "H"] and not buffer.consume("heavy", 10).is_empty():
				chain += "H"
				start_move(data.finisher, State.HEAVY_ATTACK)
				return true
			if chain == "dL" and not buffer.consume("light", 10).is_empty():
				chain = "dLL"
				start_move(data.crouch_light, State.LIGHT_ATTACK)
				return true
		else:
			if m == data.air_light and not buffer.consume("heavy", 10).is_empty():
				start_move(data.air_heavy, State.HEAVY_ATTACK)
				return true
	return false


func _spawn_projectile(m: MoveData) -> Projectile:
	var pos := global_position + Vector3(facing * m.proj_offset.x, m.proj_offset.y, 0)
	return _spawn_entity(m, Projectile.Mode.PROJECTILE, pos)


func _spawn_entity(m: MoveData, mode: int, pos: Vector3) -> Projectile:
	if battle == null:
		return null
	var p := Projectile.new()
	battle.add_entity(p)
	p.setup(self, m, mode, pos, facing)
	if m.sfx_text != "" and mode == Projectile.Mode.PROJECTILE and m.proj_count <= 1:
		pass
	return p


func _decorate_summon(e: Projectile, m: MoveData, toward: int) -> void:
	match m.visual:
		"ryuk":
			var claw := FX.projectile_visual("ryuk_claw", m.fx_color, Vector2(0.8, 1.2))
			var holder := Node3D.new()
			holder.add_child(claw)
			if rig.companion != null:
				var ghost := Node3D.new()
				var copy := rig.companion.duplicate() as Node3D
				copy.position = Vector3(-0.4 * toward, -1.4, -0.2)
				copy.rotation_degrees.y = 0.0 if toward > 0 else 180.0
				ghost.add_child(copy)
				holder.add_child(ghost)
			e.set_custom_visual(holder)
		"clone", "limbo":
			var col := m.fx_color if m.visual == "clone" else Color(0.25, 0.1, 0.4)
			var g := rig.make_afterimage(col)
			g.rotation.y = -0.6 if toward > 0 else PI + 0.6
			g.position = Vector3(-0.3 * toward, -1.1, 0)
			var h2 := Node3D.new()
			h2.add_child(g)
			e.set_custom_visual(h2)


# ---------------------------------------------------------------- ultimate
func start_ultimate() -> void:
	ultimate_fatal = meter < METER_MAX
	if ultimate_fatal:
		fatal_used = true
	else:
		meter -= METER_MAX
	start_move(data.ultimate, State.ULTIMATE)
	invuln = maxi(invuln, data.ultimate.startup + data.ultimate.active)
	if battle != null:
		battle.on_ultimate_start(self, ultimate_fatal)


# ---------------------------------------------------------------- throws
func start_throw() -> void:
	move = data.throw_move
	move_frame = 0
	throw_connected = false
	teched = false
	set_state(State.THROW)
	vel.x = 0.0


func _tick_throw() -> void:
	move_frame += 1
	var m := move
	if m == null:
		end_move()
		return
	if move_frame == m.startup and opponent != null:
		var ok := dist_to_opponent() < 1.35 and opponent.grounded and grounded and opponent.invuln <= 0
		ok = ok and not (opponent.state in [State.HITSTUN, State.BLOCKSTUN, State.AIR_HITSTUN, State.KNOCKDOWN, State.GETUP, State.KO, State.THROWN, State.CINEMATIC, State.THROW, State.JUMP])
		if ok:
			throw_connected = true
			opponent.enter_thrown(self)
	if throw_connected:
		if opponent.state != State.THROWN:
			# teched
			if move_frame < m.startup + 30:
				move_frame = m.total_frames() - 8
		elif move_frame < m.startup + 22:
			opponent.position.x = position.x + facing * 0.75
			opponent.position.y = minf(0.9, float(move_frame - m.startup) * 0.06)
		elif move_frame == m.startup + 22:
			opponent.position.x = position.x - facing * 0.4
			var h := m.make_hit(self, data.power)
			h.source_x = position.x + facing * 2.0
			h.is_grab = false
			h.height = MoveData.Height.UNBLOCKABLE
			h.knockback = Vector2(-4.0, 7.0)
			opponent.state = State.IDLE
			opponent.invuln = 0
			if battle != null:
				battle.apply_hit(self, opponent, h, opponent.global_position + Vector3(0, 0.6, 0))
				battle.on_heavy_impact(opponent.global_position, 1.0)
			facing = -facing
			_update_facing_visual(true)
	if move_frame >= m.total_frames() + (16 if throw_connected else 0):
		end_move()


func enter_thrown(by: Fighter) -> void:
	move = null
	counter_active = false
	hit_shape.disabled = true
	set_state(State.THROWN)
	tech_window = 12
	buffer.consume("light", 3)
	buffer.consume("heavy", 3)


func _tick_thrown() -> void:
	vel = Vector2.ZERO
	if tech_window > 0 and buffer.pair("light", "heavy", 3, 6):
		buffer.consume_pair("light", "heavy", 3, 6)
		if battle != null:
			battle.on_throw_tech(opponent, self)
	if state_frame > 60:
		set_state(State.IDLE)


func break_throw(push: float) -> void:
	position.y = 0.0
	grounded = true
	vel = Vector2(push, 0)
	stun = 14
	set_state(State.BLOCKSTUN)


# ---------------------------------------------------------------- stun / knockdown
func _tick_stun() -> void:
	if pull_target != null and is_instance_valid(pull_target):
		var tx := pull_target.position.x + pull_target.facing * 1.0
		var dx := tx - position.x
		vel.x = clampf(dx * 12.0, -16.0, 16.0)
		if absf(dx) < 0.15:
			pull_target = null
			vel.x = 0.0
	else:
		vel.x *= 0.86
	stun -= 1
	if stun <= 0:
		pull_target = null
		if state == State.BLOCKSTUN and buffer.held("block"):
			set_state(State.BLOCK)
		else:
			set_state(State.IDLE)


func _tick_knockdown() -> void:
	vel.x *= 0.8
	knock_timer -= 1
	if knock_timer <= 0:
		if health <= 0.0:
			set_state(State.KO)
			return
		set_state(State.GETUP)
		invuln = GETUP_FRAMES + 4


func _on_land() -> void:
	match state:
		State.JUMP:
			FX.dust(position, 0.5)
			set_state(State.IDLE)
			vel.x = 0.0
		State.LIGHT_ATTACK, State.HEAVY_ATTACK:
			end_move()
			vel.x = 0.0
		State.SPECIAL_1, State.SPECIAL_2, State.SPECIAL_3, State.SPECIAL_4, State.ULTIMATE:
			if move != null and move.behavior == MoveData.Behavior.DIVE:
				FX.ring(Vector3(position.x, 0.05, 0), move.fx_color, 2.2, 0.35, true)
				FX.dust(position, 1.2)
				FX.shake(0.15)
				if battle != null:
					battle.on_heavy_impact(global_position, 0.6)
				move_frame = move.startup + move.active
				vel.x = 0.0
			elif move != null and move.behavior == MoveData.Behavior.LAUNCHER:
				move_frame = maxi(move_frame, move.startup + move.active)
			elif move == null:
				set_state(State.IDLE)
		State.AIR_HITSTUN:
			FX.dust(position, 1.0)
			knock_timer = KNOCKDOWN_FRAMES
			vel.x *= 0.4
			if health <= 0.0:
				set_state(State.KO)
			else:
				set_state(State.KNOCKDOWN)
			if battle != null:
				battle.on_knockdown(self)
		State.KO:
			FX.dust(position, 1.3)
			if battle != null:
				battle.on_knockdown(self)
		State.THROWN:
			pass


# ---------------------------------------------------------------- physics
func _bounds() -> float:
	if battle != null:
		return battle.stage_bounds
	return 10.5


func _integrate() -> void:
	if not grounded:
		var g := data.gravity
		if state == State.AIR_HITSTUN or state == State.KO:
			g *= 1.0 + float(juggle_count) * 0.07
		if move != null and move.behavior == MoveData.Behavior.DIVE and move_phase() == 1:
			g = 0.0
		if move != null and move.behavior == MoveData.Behavior.LAUNCHER and move_phase() == 1:
			g = 0.0
		if state == State.THROWN:
			g = 0.0
		vel.y -= g * DT
	position.x += vel.x * DT
	position.y += vel.y * DT
	if state == State.THROWN:
		pass
	elif position.y <= 0.0:
		position.y = 0.0
		var was_air := not grounded
		grounded = true
		if vel.y < 0.0:
			vel.y = 0.0
		if was_air:
			_on_land()
	else:
		grounded = false
	var bx := _bounds()
	position.x = clampf(position.x, -bx, bx)
	position.z = 0.0


func _update_boxes() -> void:
	var h := 2.0 * data.height_scale
	var w := 0.75 * data.bulk
	var y := h * 0.5
	if crouching and state in [State.CROUCH, State.BLOCK, State.LIGHT_ATTACK, State.HEAVY_ATTACK] and grounded:
		h *= 0.62
		y = h * 0.5
	if state == State.KNOCKDOWN or state == State.KO:
		h = 0.5
		y = 0.25
		w = 1.8
	if status == "cube":
		h = 0.6
		y = 0.3
		w = 0.6
	hurt_box.size = Vector3(w, h, 1.0)
	hurt_shape.position = Vector3(0, y, 0)


# ---------------------------------------------------------------- hits
func can_block_hit(h: HitInfo) -> bool:
	if h.height == MoveData.Height.UNBLOCKABLE or h.is_grab:
		return false
	if not grounded:
		return false
	if status == "cube" or status == "bind":
		return false
	if not buffer.held("block"):
		return false
	if not (state in [State.IDLE, State.WALK_FORWARD, State.WALK_BACK, State.CROUCH, State.BLOCK, State.BLOCKSTUN]):
		return false
	var low := buffer.held("down")
	if h.height == MoveData.Height.LOW and not low:
		return false
	if h.height == MoveData.Height.HIGH and low:
		return false
	return true


## Resolves an incoming hit. Called only through Battle.apply_hit.
func take_hit(h: HitInfo) -> int:
	if state == State.KO or state == State.CINEMATIC or state == State.KNOCKDOWN or state == State.GETUP:
		return HitInfo.Result.MISS
	if invuln > 0 and not h.is_ultimate:
		return HitInfo.Result.MISS
	if invuln > 0 and h.is_ultimate and state != State.ULTIMATE:
		return HitInfo.Result.MISS
	if h.is_grab and (not grounded or is_in_stun()):
		return HitInfo.Result.MISS
	var att := h.attacker as Fighter
	var push_dir := 1.0 if position.x >= h.source_x else -1.0

	if counter_active and move != null and not h.is_grab:
		return HitInfo.Result.COUNTERED

	if can_block_hit(h):
		var chip_frac := h.chip
		if chip_frac <= 0.0 and (h.is_projectile or h.is_ultimate or (att != null and h.move in att.data.specials)):
			chip_frac = 0.12
		var chip := h.damage * chip_frac
		if training:
			chip = 0.0
		health = maxf(0.0, health - chip)
		stun = h.blockstun + (14 if h.guard_break else 0)
		crouching = buffer.held("down")
		vel.x = push_dir * h.knockback.x * 0.55
		move = null
		set_state(State.BLOCKSTUN)
		add_meter(h.meter_gain * 0.45)
		if health <= 0.0:
			_enter_ko(push_dir, h)
			return HitInfo.Result.HIT
		return HitInfo.Result.BLOCKED

	if armor > 0 and not h.is_grab and not h.is_ultimate:
		armor -= 1
		health = maxf(1.0, health - h.damage * 0.5 / data.defense)
		rig.flash(Color(1.0, 0.4, 0.2), 0.8)
		return HitInfo.Result.ARMORED

	var dmg := h.damage / data.defense
	if att != null and not h.ignore_scaling:
		dmg *= att.combo_scaling()
	if status == "cube":
		dmg *= 1.15
	if training:
		dmg = minf(dmg, maxf(0.0, health - 1.0))
	health = maxf(0.0, health - dmg)
	if att != null:
		att.combo_count += 1
		att.combo_damage += dmg
	add_meter(h.meter_gain * 0.6)
	rig.flash(Color(1, 1, 1), 1.0)

	# interrupt whatever we were doing
	if move != null and move.behavior == MoveData.Behavior.TELEPORT:
		rig.set_body_visible(true)
	move = null
	armor = 0
	counter_active = false
	hit_shape.disabled = true
	crouching = false
	pull_target = null

	if h.status != "" and health > 0.0:
		apply_status(h.status, h.status_frames)

	if health <= 0.0:
		_enter_ko(push_dir, h)
		return HitInfo.Result.HIT

	var kb := h.knockback
	if h.launch or not grounded or h.knockdown:
		juggle_count += 1
		var up := kb.y
		if not grounded:
			up = maxf(up, 5.5 - float(juggle_count) * 0.35)
		if h.knockdown and not h.launch and grounded:
			up = maxf(up, 4.0)
		vel = Vector2(push_dir * kb.x, up)
		if up > 0.0 or position.y > 0.0:
			grounded = false
			position.y = maxf(position.y, 0.06)
			set_state(State.AIR_HITSTUN)
		else:
			knock_timer = KNOCKDOWN_FRAMES
			set_state(State.KNOCKDOWN)
	else:
		stun = h.hitstun
		if status == "bind":
			stun = maxi(stun, status_frames)
		vel.x = push_dir * kb.x
		set_state(State.HITSTUN)
	return HitInfo.Result.HIT


func _enter_ko(push_dir: float, h: HitInfo) -> void:
	move = null
	status = ""
	rig.set_cubed(false)
	vel = Vector2(push_dir * maxf(4.0, h.knockback.x * 1.6), 9.0)
	grounded = false
	position.y = maxf(position.y, 0.06)
	set_state(State.KO)


func apply_status(s: String, frames: int) -> void:
	status = s
	status_frames = frames
	match s:
		"cube":
			rig.set_cubed(true)
			pass
		"bind":
			pass
		"burn":
			pass


func _tick_status() -> void:
	if status_frames <= 0:
		return
	status_frames -= 1
	match status:
		"burn":
			burn_tick += 1
			if burn_tick % 15 == 0 and health > 1.0:
				health = maxf(1.0, health - 5.0)
				rig.flash(Color(0.5, 0.1, 0.9), 0.5)
		"bind":
			if state == State.HITSTUN:
				stun = maxi(stun, 2)
			if state_frame % 8 == 0:
				FX.ring(global_position + Vector3(0, 1.0, 0), Color(0.95, 0.2, 0.3), 0.8, 0.2, true)
	if status_frames <= 0:
		if status == "cube":
			rig.set_cubed(false)
			FX.smoke_puff(global_position + Vector3(0, 0.6, 0), Color(0.6, 0.85, 1.0), Color(0.2, 0.4, 1.0), 1.2, 0.4)
		status = ""


## Pulled toward `by` (chains, vines, Kamui) into a long stagger.
func start_pull(by: Fighter, frames: int = 34) -> void:
	if state == State.KO:
		return
	pull_target = by
	grounded = true
	position.y = 0.0
	stun = frames
	set_state(State.HITSTUN)


# ---------------------------------------------------------------- animation
func _animate() -> void:
	anim_time += DT
	var moving := absf(vel.x)
	if custom_anim_active():
		rig.tick(DT, vel.x * facing)
		return
	var p: Dictionary
	var spd := 0.3
	match state:
		State.IDLE, State.INTRO:
			p = Poses.idle(anim_time)
			if not grounded and data.hover:
				p = Poses.named("hover")
		State.WALK_FORWARD, State.WALK_BACK:
			walk_phase += DT * (moving / maxf(data.walk_speed, 0.1))
			p = Poses.walk(walk_phase, state == State.WALK_BACK)
			spd = 0.4
		State.CROUCH:
			p = Poses.named("crouch")
		State.BLOCK, State.BLOCKSTUN:
			p = Poses.named("crouch_block") if crouching else Poses.named("block")
			spd = 0.5
		State.JUMP:
			p = Poses.named("jump") if vel.y > 2.0 else Poses.named("fall")
			if data.hover:
				p = Poses.named("hover")
			spd = 0.2
		State.HITSTUN, State.THROWN:
			p = Poses.named("hitstun")
			spd = 0.6
		State.AIR_HITSTUN:
			p = Poses.named("air_hit")
			spd = 0.4
		State.KNOCKDOWN, State.KO:
			p = Poses.named("knockdown") if (grounded or state == State.KNOCKDOWN) else Poses.named("air_hit")
			spd = 0.25
		State.GETUP:
			p = Poses.named("crouch")
			spd = 0.25
		State.VICTORY:
			p = Poses.named("victory")
			spd = 0.15
		State.CINEMATIC:
			p = rig.tgt
		State.THROW:
			p = Poses.attack("grab", 1 if move_frame > 4 else 0)
			spd = 0.5
		_:
			if move != null:
				var ph := move_phase()
				var crouch_move := move == data.crouch_light or move == data.crouch_heavy
				if ph == 0:
					p = Poses.attack(move.anim, 0, crouch_move, not grounded)
					spd = 0.35
				elif ph == 1:
					p = Poses.attack(move.anim, 1, crouch_move, not grounded)
					spd = 0.65
				else:
					p = Poses.attack(move.anim, 1, crouch_move, not grounded)
					var rec_t := float(move_frame - move.startup - move.active) / maxf(1.0, float(move.recovery))
					if rec_t > 0.4:
						p = Poses.named("crouch") if crouch_move else Poses.idle(anim_time)
					spd = 0.18
			else:
				p = Poses.idle(anim_time)
	if status == "bind" and state == State.HITSTUN:
		p = Poses.named("hitstun")
	rig.set_pose(p, spd)
	rig.tick(DT, vel.x * facing)


## Custom .glb models use AnimationPlayer clips instead of procedural poses.
func custom_anim_active() -> bool:
	return rig != null and rig.custom_model != null


func _play_custom_anim() -> void:
	if not custom_anim_active():
		return
	var key := "idle"
	match state:
		State.WALK_FORWARD: key = "walk"
		State.WALK_BACK: key = "walk_back"
		State.JUMP: key = "jump"
		State.CROUCH: key = "crouch"
		State.BLOCK, State.BLOCKSTUN: key = "block"
		State.HITSTUN, State.AIR_HITSTUN, State.THROWN: key = "hitstun"
		State.KNOCKDOWN, State.GETUP: key = "knockdown"
		State.LIGHT_ATTACK: key = "light"
		State.HEAVY_ATTACK: key = "heavy"
		State.SPECIAL_1, State.SPECIAL_2, State.SPECIAL_3, State.SPECIAL_4: key = "special"
		State.ULTIMATE, State.CINEMATIC: key = "ultimate"
		State.THROW: key = "throw"
		State.VICTORY: key = "victory"
		State.KO: key = "ko"
	rig.play_state_anim(key)


func state_name() -> String:
	return State.keys()[state]
