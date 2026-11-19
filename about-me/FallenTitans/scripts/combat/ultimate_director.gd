class_name UltimateDirector
extends RefCounted
## Plays a character's cinematic Ultimate from the data-driven beat list in
## CharacterData.ultimate_beats. Each beat is a Dictionary:
##   {"type": "<beat>", "frames": int, ...params}
## Common params: "text" (caption), "cam" (close|wide|high|low|target|sky|front),
##   "anim" (attacker attack-pose name), "dpose" (defender pose), "dmg" (damage weight),
##   "sfx" (onomatopoeia text or Array of texts), "color" (Color).
## Beat types: panels, caption, lift, slam, rush, beam, meteor, summon, missiles,
##   time_freeze, nightmare, tint, pillar, explosion, giant, arrow, vortex, write,
##   sigil, chains, aura, clap, orb, shatter, smoke, fireworks, move_to, wait, finish.

var battle: Battle
var att: Fighter
var def: Fighter
var beats: Array = []
var beat_i: int = -1
var beat_frame: int = 0
var beat: Dictionary = {}
var total_damage: float = 0.0
var weight_total: float = 0.0
var dealt: float = 0.0
var fatal: bool = false
var active: bool = false
var props: Array = []
var beat_nodes: Array = []
var lift_from: float = 0.0
var hits_done: int = 0
var rng := RandomNumberGenerator.new()

const DEFAULT_BEATS := [
	{"type": "panels", "frames": 50},
	{"type": "rush", "frames": 50, "hits": 8, "dmg": 3.0, "cam": "close"},
	{"type": "slam", "frames": 24, "dmg": 2.0, "cam": "wide"},
]


func _init(b: Battle) -> void:
	battle = b
	rng.randomize()


func start(a: Fighter, d: Fighter, is_fatal: bool) -> void:
	att = a
	def = d
	fatal = is_fatal
	active = true
	beats = a.data.ultimate_beats if a.data.ultimate_beats.size() > 0 else DEFAULT_BEATS
	total_damage = a.data.ultimate_damage * a.data.power * (1.25 if fatal else 1.0) / d.data.defense
	weight_total = 0.0
	for bt in beats:
		weight_total += float(bt.get("dmg", 0.0))
	if weight_total <= 0.0:
		weight_total = 1.0
	dealt = 0.0
	hits_done = 0
	for f in [att, def]:
		f.move = null
		f.hit_shape.disabled = true
		f.counter_active = false
		f.vel = Vector2.ZERO
		f.status = ""
		f.status_frames = 0
		f.rig.set_cubed(false)
		f.rig.set_body_visible(true)
		f.set_state(Fighter.State.CINEMATIC)
	att.face_opponent()
	att._update_facing_visual(true)
	def.face_opponent()
	def._update_facing_visual(true)
	att.position.x = def.position.x - att.facing * 1.1
	att.position.y = def.position.y
	def.rig.set_pose(Poses.named("hitstun"), 0.6)
	battle.hud.show_ultimate_banner(att, att.data.ultimate_name, fatal)
	beat_i = -1
	_next()


func _next() -> void:
	_end_beat()
	beat_i += 1
	if beat_i >= beats.size():
		finish()
		return
	beat = beats[beat_i]
	beat_frame = 0
	_begin_beat()


# ---------------------------------------------------------------- per frame
func tick() -> void:
	if not active:
		return
	beat_frame += 1
	_run_beat()
	_camera()
	if not active:
		return
	var frames: int = beat.get("frames", 30)
	if beat_frame >= frames:
		_next()


func _col(default: Color) -> Color:
	var c = beat.get("color", default)
	if c is Color:
		return c
	return default


func _t() -> float:
	var frames: int = beat.get("frames", 30)
	return clampf(float(beat_frame) / float(maxi(1, frames)), 0.0, 1.0)


func _target_pos(y_off: float = 1.1) -> Vector3:
	return def.global_position + Vector3(0, y_off, 0)


func _sfx() -> String:
	var s = beat.get("sfx", "")
	if s is Array:
		var arr: Array = s
		if arr.size() == 0:
			return ""
		return str(arr[rng.randi_range(0, arr.size() - 1)])
	return str(s)


func _deal(weight: float, spark: bool = true, text: String = "") -> void:
	var dmg := total_damage * weight / weight_total
	dealt += dmg
	def.health = maxf(1.0, def.health - dmg)
	att.combo_count += 1
	att.combo_damage += dmg
	hits_done += 1
	def.rig.flash(Color(1, 1, 1), 1.0)
	if spark:
		FX.hit_spark(_target_pos(1.0) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4), 0.3), _col(att.data.aura_color), 1.3, true)
	if text != "":
		pass
	battle.cam.add_shake(0.08)


func _begin_beat() -> void:
	var typ: String = beat.get("type", "wait")
	var txt: String = beat.get("text", "")
	if txt != "" and typ != "panels":
		battle.hud.show_caption(txt, int(beat.get("frames", 40)) + 10)
	if beat.has("anim"):
		att.rig.set_pose(Poses.attack(str(beat["anim"]), 1), 0.35)
	if beat.has("dpose"):
		def.rig.set_pose(Poses.named(str(beat["dpose"])), 0.4)
	lift_from = def.position.y
	match typ:
		"panels":
			battle.hud.show_panels(txt if txt != "" else att.data.ultimate_name, _col(att.data.aura_color), int(beat.get("frames", 50)), att.data.ultimate_quote)
			battle.post.flash(0.6, Color(1, 1, 1))
			battle.post.aberration_pulse(1.5)
		"time_freeze":
			battle.post.monochrome_target = 0.0 if beat.get("off", false) else 1.0
			pass
		"nightmare":
			battle.post.nightmare_target = 0.0 if beat.get("off", false) else 1.0
		"tint":
			battle.post.tint_color = _col(Color(1, 0.2, 0.2))
			battle.post.tint_target = float(beat.get("amount", 0.6))
		"aura":
			att.rig.set_aura(not beat.get("off", false), _col(att.data.aura_color))
		"giant":
			var g := FX.giant(str(beat.get("kind", "susanoo")), _col(Color(0.6, 0.3, 1.0)), float(beat.get("scale", 1.0)))
			battle.fx_root.add_child(g)
			g.global_position = Vector3(att.position.x - att.facing * 1.5, -6.0, -2.5)
			g.rotation.y = 0.0 if att.facing > 0 else PI
			g.set_meta("rise_to", 0.0)
			props.append(g)
			pass
		"meteor":
			var count: int = beat.get("count", 1)
			for i in count:
				var m := FX.giant("meteor", Color(1, 0.5, 0.1), 1.0 + i * 0.45)
				battle.fx_root.add_child(m)
				m.global_position = _target_pos(0) + Vector3(-att.facing * (10.0 + i * 4.0), 34.0 + i * 16.0, -3.0)
				m.set_meta("delay", i * 0.42)
				m.set_meta("start", m.global_position)
				m.set_meta("hit", false)
				beat_nodes.append(m)
		"sigil":
			var s := FX.sigil(_target_pos(1.0), _col(Color(0.4, 1.0, 0.5)), 1.8, float(beat.get("frames", 40)) / 60.0 + 0.3)
			beat_nodes.append(s)
			def.rig.set_pose(Poses.named("air_hit"), 0.3)
		"chains":
			_spawn_chains()
		"write":
			att.rig.set_pose(Poses.attack("write", 1), 0.3)
			battle.post.tint_color = Color(1.0, 0.1, 0.1)
			battle.post.tint_target = 0.55
		"smoke":
			for i in 8:
				FX.smoke_puff(att.global_position + Vector3(rng.randf_range(-3, 3), rng.randf_range(0, 2.5), rng.randf_range(-2, 0)), Color(0.06, 0.06, 0.12), _col(Color(0.2, 0.5, 1.0)), rng.randf_range(1.5, 3.0), 1.4)
		"move_to":
			var side: float = beat.get("side", -1.0)
			att.position.x = def.position.x + side * att.facing * float(beat.get("dist", 1.1))
			att.position.y = def.position.y + float(beat.get("y", 0.0))
			att.face_opponent()
			att._update_facing_visual(true)
		"clap":
			FX.ring(att.global_position + Vector3(att.facing * 1.0, 1.4, 0), _col(Color(0.8, 0.9, 1.0)), 6.0, 0.5)
			FX.ring(att.global_position + Vector3(att.facing * 1.0, 1.4, 0), Color(1, 1, 1), 3.5, 0.35)
			battle.post.speed_lines_pulse(1.0)
			_deal(float(beat.get("dmg", 0.0)), true, _sfx() if _sfx() != "" else "CLAP!")
		"shatter":
			battle.post.flash(1.0, Color(1, 1, 1))
			for i in 30:
				FX.shards(_target_pos(1.0) + Vector3(rng.randf_range(-6, 6), rng.randf_range(-1, 5), 0), Color(1, 0.2, 0.2), 3, 1.5)
			battle.post.nightmare_target = 0.0
			battle.post.monochrome_target = 0.0
		"finish":
			pass


func _run_beat() -> void:
	var typ: String = beat.get("type", "wait")
	var t := _t()
	var frames: int = beat.get("frames", 30)
	match typ:
		"lift":
			var h: float = beat.get("height", 8.0)
			var y := lerpf(lift_from, h, ease(t, 0.5))
			def.position.y = y
			att.position.y = y + 0.3
			att.position.x = def.position.x - att.facing * 1.0
			def.rig.set_pose(Poses.named("air_hit"), 0.3)
			if beat_frame % 3 == 0:
				FX.speed_streaks(att.global_position + Vector3(0, 1, 0), att.facing, _col(att.data.aura_color))
			battle.post.speed_lines = 0.8
			if beat_frame == 1 and beat.get("dmg", 0.0) > 0.0:
				_deal(float(beat["dmg"]), true, _sfx())
		"slam":
			var y0 := lift_from
			var y2 := lerpf(y0, 0.0, t * t)
			def.position.y = y2
			att.position.y = y2 + 0.6
			def.rig.set_pose(Poses.named("air_hit"), 0.3)
			if beat_frame == frames:
				def.position.y = 0.0
				att.position.y = 0.0
				var p := def.global_position
				FX.crater(p, float(beat.get("radius", 2.6)))
				FX.explosion(p + Vector3(0, 0.4, 0), _col(Color(1.0, 0.7, 0.3)), float(beat.get("radius", 2.6)) * 0.9)
				battle.cam.add_shake(0.6)
				battle.post.aberration_pulse(2.0)
				battle.on_heavy_impact(p, 2.0)
				_deal(float(beat.get("dmg", 0.0)), false, _sfx() if _sfx() != "" else "THOOM!")
				def.rig.set_pose(Poses.named("knockdown"), 0.6)
		"rush":
			var hits: int = beat.get("hits", 8)
			var interval := maxi(1, int(frames / maxi(1, hits)))
			if beat_frame % interval == 0 and int(beat_frame / interval) <= hits:
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				att.position.x = def.position.x + side * rng.randf_range(0.8, 1.3)
				att.position.y = def.position.y + rng.randf_range(-0.2, 0.6)
				att.face_opponent()
				att._update_facing_visual(true)
				var anims := ["jab", "hook", "kick", "uppercut", "cross", "claw", "slash"]
				var custom = beat.get("anims", null)
				if custom is Array and (custom as Array).size() > 0:
					anims = custom
				att.rig.snap_pose(Poses.attack(str(anims[rng.randi_range(0, anims.size() - 1)]), 1))
				FX.afterimage(att.rig, _col(att.data.aura_color), 0.3)
				def.rig.snap_pose(Poses.named("hitstun") if rng.randf() < 0.5 else Poses.named("air_hit"))
				_deal(float(beat.get("dmg", 0.0)) / float(hits), true, _sfx() if rng.randf() < 0.45 else "")
		"beam":
			var col := _col(Color(1, 0.2, 0.15))
			if beat_frame == 1:
				var bv := FX.beam_visual(col, float(beat.get("width", 0.28)), beat.get("twin", false))
				battle.fx_root.add_child(bv)
				beat_nodes.append(bv)
			if beat_nodes.size() > 0:
				var bv2: Node3D = beat_nodes[0]
				var from := att.rig.get_eye_global() if beat.get("eyes", true) else att.rig.get_hand_global(true)
				if beat.get("from_sky", false):
					from = _target_pos(0) + Vector3(0, 30, 0)
				var to := _target_pos(1.0)
				from.z = 0.0
				var dvec := to - from
				bv2.global_position = from
				bv2.scale = Vector3(dvec.length(), 1, 1)
				bv2.rotation = Vector3(0, 0, atan2(dvec.y, dvec.x))
				if dvec.x < 0.0:
					bv2.rotation = Vector3(0, PI, atan2(dvec.y, -dvec.x))
			if beat_frame % 5 == 0:
				_deal(float(beat.get("dmg", 0.0)) / float(maxi(1, int(frames / 5))), true, _sfx() if beat_frame % 20 == 0 else "")
			battle.post.aberration = maxf(battle.post.aberration, 0.6)
		"meteor":
			for m in beat_nodes:
				if not is_instance_valid(m):
					continue
				var mn := m as Node3D
				if not is_instance_valid(mn):
					continue
				var dl: float = mn.get_meta("delay")
				var lt := clampf((t - dl) / maxf(0.01, 1.0 - dl - 0.05), 0.0, 1.0)
				var st: Vector3 = mn.get_meta("start")
				var dest := Vector3(def.global_position.x, 1.2, -1.0)
				mn.global_position = st.lerp(dest, lt * lt)
				mn.rotation.z += 0.03
				if lt >= 1.0 and not mn.get_meta("hit"):
					mn.set_meta("hit", true)
					FX.explosion(dest + Vector3(0, 0.5, 1.0), Color(1.0, 0.55, 0.15), 6.0)
					FX.crater(def.global_position, 4.0)
					battle.cam.add_shake(1.0)
					battle.post.flash(0.7, Color(1, 0.8, 0.5))
					battle.on_heavy_impact(def.global_position, 3.0)
					_deal(float(beat.get("dmg", 0.0)) / float(maxi(1, beat_nodes.size())), false, _sfx() if _sfx() != "" else "KRA-THOOOM!")
					mn.visible = false
		"summon":
			if beat_frame == 1:
				_spawn_swarm(str(beat.get("kind", "isz")), int(beat.get("count", 8)))
			var hits2: int = beat.get("hits", 6)
			var iv := maxi(1, int(frames / maxi(1, hits2)))
			for n in beat_nodes:
				if not is_instance_valid(n):
					continue
				var sn := n as Node3D
				if is_instance_valid(sn):
					var base: Vector3 = sn.get_meta("base")
					var ph: float = sn.get_meta("phase")
					var pull := clampf(t * 1.6, 0.0, 1.0)
					var tgt := _target_pos(1.0)
					sn.global_position = base.lerp(tgt, pull * 0.85) + Vector3(sin(beat_frame * 0.4 + ph) * 0.3, cos(beat_frame * 0.5 + ph) * 0.3, 0)
			if beat_frame % iv == 0:
				_deal(float(beat.get("dmg", 0.0)) / float(hits2), true, _sfx() if rng.randf() < 0.5 else "")
				def.rig.snap_pose(Poses.named("hitstun"))
		"missiles":
			var cnt: int = beat.get("count", 8)
			var iv2 := maxi(1, int(frames / maxi(1, cnt)))
			if beat_frame % iv2 == 0:
				var start := Vector3(def.position.x + rng.randf_range(-12, 12), rng.randf_range(8, 14), -1.0)
				FX.lightning(start, _target_pos(1.0), Color(1.0, 0.6, 0.2), 0.12, 0.12)
				FX.explosion(_target_pos(1.0) + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), 0.4), Color(1.0, 0.5, 0.15), 1.4)
				_deal(float(beat.get("dmg", 0.0)) / float(cnt), false, _sfx() if rng.randf() < 0.5 else "")
		"pillar":
			if beat_frame == 1:
				FX.pillar(def.global_position, _col(Color(0.3, 1.0, 0.3)), float(beat.get("height", 12.0)), float(frames) / 60.0, 1.3)
				pass
			def.position.y = lerpf(lift_from, lift_from + float(beat.get("lift", 3.0)), ease(t, 0.4))
			def.rig.set_pose(Poses.named("air_hit"), 0.3)
			if beat_frame % 6 == 0:
				_deal(float(beat.get("dmg", 0.0)) / float(maxi(1, int(frames / 6))), true, "")
		"explosion":
			if beat_frame == 1:
				FX.explosion(_target_pos(1.0), _col(Color(1, 0.6, 0.2)), float(beat.get("radius", 4.0)))
				battle.cam.add_shake(0.7)
				battle.post.flash(0.6, Color(1, 1, 0.9))
				battle.post.aberration_pulse(2.0)
				_deal(float(beat.get("dmg", 0.0)), false, _sfx() if _sfx() != "" else "KA-BOOM!")
				def.rig.set_pose(Poses.named("air_hit"), 0.5)
		"orb":
			var col2 := _col(Color(0.3, 0.6, 1.0))
			if beat_frame == 1:
				var s := SphereMesh.new()
				s.radius = 1.0
				s.height = 2.0
				var mat := ComicMat.energy(col2, 3.0)
				mat.set_shader_parameter("pulse", 1.0)
				var mi := MeshInstance3D.new()
				mi.mesh = s
				mi.material_override = mat
				battle.fx_root.add_child(mi)
				beat_nodes.append(mi)
			if beat_nodes.size() > 0:
				var orb := beat_nodes[0] as Node3D
				var hand := att.rig.get_hand_global(true) + Vector3(att.facing * 0.6, 0.8, 0)
				var r: float = beat.get("radius", 1.8)
				if t < 0.55:
					orb.global_position = hand + Vector3(0, r * t, 0)
					orb.scale = Vector3.ONE * maxf(0.05, r * t / 0.55)
				else:
					var k := (t - 0.55) / 0.45
					orb.global_position = (hand + Vector3(0, r * 0.55, 0)).lerp(_target_pos(1.0), k)
				if beat_frame == frames - 1:
					FX.explosion(_target_pos(1.0), col2, r * 2.6)
					battle.cam.add_shake(0.9)
					battle.post.flash(0.8, Color(1, 1, 1))
					battle.post.aberration_pulse(2.5)
					_deal(float(beat.get("dmg", 0.0)), false, _sfx() if _sfx() != "" else "KA-BLAMMM!")
					orb.visible = false
					def.rig.set_pose(Poses.named("air_hit"), 0.5)
		"arrow":
			var col3 := _col(Color(0.7, 0.4, 1.0))
			if beat_frame == 1:
				var bv3 := FX.beam_visual(col3, 0.5)
				battle.fx_root.add_child(bv3)
				bv3.global_position = Vector3(att.position.x - att.facing * 6.0, 4.5, -1.0)
				beat_nodes.append(bv3)
			if beat_nodes.size() > 0:
				var bv4 := beat_nodes[0] as Node3D
				var dest2 := _target_pos(1.0)
				var dv := dest2 - bv4.global_position
				var reach := clampf(t * 2.5, 0.0, 1.0)
				bv4.scale = Vector3(maxf(0.01, dv.length() * reach), 1.0 + sin(beat_frame * 0.8) * 0.2, 1)
				bv4.rotation = Vector3(0, 0 if dv.x >= 0.0 else PI, atan2(dv.y, absf(dv.x)))
				if beat_frame % 4 == 0:
					FX.lightning(bv4.global_position, dest2 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0), col3, 0.07, 0.12)
				if reach >= 1.0 and beat_frame % 6 == 0:
					_deal(float(beat.get("dmg", 0.0)) / float(maxi(1, int(frames * 0.6 / 6))), true, _sfx() if beat_frame % 18 == 0 else "")
			battle.post.speed_lines = 0.7
		"vortex":
			if beat_frame == 1:
				var cnt2: int = beat.get("count", 1)
				for i in cnt2:
					var v := FX.projectile_visual("kamui", Color(0.3, 0.2, 0.7), Vector2(2.2, 2.2))
					battle.fx_root.add_child(v)
					v.global_position = _target_pos(1.0) + Vector3((i - (cnt2 - 1) * 0.5) * 1.6, 0, 0.3)
					v.set_meta("spin", 6.0 + i)
					beat_nodes.append(v)
			for v2 in beat_nodes:
				if not is_instance_valid(v2):
					continue
				var vn := v2 as Node3D
				if is_instance_valid(vn):
					vn.rotation.z += 0.25
					vn.scale = Vector3.ONE * (0.4 + t * 1.2)
			def.rig.scale = Vector3.ONE * def.data.height_scale * (1.0 - 0.25 * sin(t * PI))
			def.rig.rotation.z = sin(beat_frame * 0.5) * 0.3 * t
			if beat_frame % 6 == 0:
				_deal(float(beat.get("dmg", 0.0)) / float(maxi(1, int(frames / 6))), true, _sfx() if beat_frame % 24 == 0 else "")
		"write":
			if beat_frame % 8 == 0:
				att.rig.snap_pose(Poses.attack("write", beat_frame % 16 / 8))
			if beat_frame % 14 == 0:
				var words = beat.get("words", ["DELETE!"])
				var w: String = str(words[rng.randi_range(0, (words as Array).size() - 1)]) if words is Array else str(words)
				pass
			if beat_frame == frames - 2:
				FX.ring(_target_pos(1.2), Color(1, 0.1, 0.1), 7.0, 0.6)
				FX.ring(_target_pos(1.2), Color(0.1, 0, 0), 4.0, 0.45)
				battle.post.flash(0.9, Color(0.9, 0, 0))
				battle.cam.add_shake(0.6)
				_deal(float(beat.get("dmg", 0.0)), false, _sfx() if _sfx() != "" else "BA-DUMP!")
				def.rig.set_pose(Poses.named("knockdown"), 0.2)
		"sigil", "chains":
			def.position.y = lerpf(lift_from, lift_from + float(beat.get("lift", 0.6)), ease(t, 0.5))
			for n2 in beat_nodes:
				if not is_instance_valid(n2):
					continue
				var cn := n2 as Node3D
				if is_instance_valid(cn) and typ == "chains":
					cn.global_position = _target_pos(1.0)
					cn.rotation.y += 0.08
			if beat.get("dmg", 0.0) > 0.0 and beat_frame % 10 == 0:
				_deal(float(beat["dmg"]) / float(maxi(1, int(frames / 10))), true, "")
		"fireworks":
			if beat_frame % 6 == 0:
				var p2 := Vector3(def.position.x + rng.randf_range(-6, 6), rng.randf_range(1, 7), rng.randf_range(-3, 0))
				var cols := [Color(1, 0.3, 0.2), Color(0.3, 0.6, 1), Color(1, 0.9, 0.2), Color(0.6, 0.3, 1)]
				FX.burst(p2, cols[rng.randi_range(0, 3)], rng.randf_range(1.0, 2.0), 0.5)
				if beat_frame % 18 == 0:
					pass
			if beat.get("dmg", 0.0) > 0.0 and beat_frame % 15 == 0:
				_deal(float(beat["dmg"]) / float(maxi(1, int(frames / 15))), true, "")
		"giant":
			for g in props:
				if not is_instance_valid(g):
					continue
				var gn := g as Node3D
				if is_instance_valid(gn):
					gn.global_position.y = lerpf(gn.global_position.y, 0.0, 0.12)
		"time_freeze", "nightmare", "tint", "wait", "caption", "panels", "aura", "smoke", "move_to", "clap", "shatter", "finish":
			if beat.has("dmg") and typ == "finish" and beat_frame == 1:
				pass
	# keep giants rising during later beats too
	if typ != "giant":
		for g2 in props:
			if not is_instance_valid(g2):
				continue
			var gn2 := g2 as Node3D
			if is_instance_valid(gn2):
				gn2.global_position.y = lerpf(gn2.global_position.y, 0.0, 0.1)


func _end_beat() -> void:
	for n in beat_nodes:
		if is_instance_valid(n):
			FX.fade_out(n as Node3D, 0.25)
	beat_nodes.clear()
	if beat.get("type", "") == "vortex":
		def.rig.scale = Vector3.ONE * def.data.height_scale
		def.rig.rotation.z = 0.0
	battle.post.speed_lines = 0.0


func _camera() -> void:
	var mode: String = beat.get("cam", "close")
	var tp := def.global_position
	var ap := att.global_position
	var mid := (tp + ap) * 0.5
	var pos := Vector3.ZERO
	var look := mid + Vector3(0, 1.1, 0)
	match mode:
		"close":
			pos = mid + Vector3(att.facing * 0.8, 1.5, 4.2)
		"wide":
			pos = mid + Vector3(0, 2.5, 12.0)
		"high":
			pos = tp + Vector3(0, 7.0, 8.0)
			look = tp + Vector3(0, 0.5, 0)
		"low":
			pos = mid + Vector3(-att.facing * 1.5, 0.35, 5.0)
			look = mid + Vector3(0, 2.4, 0)
		"sky":
			pos = tp + Vector3(att.facing * 2.5, 1.5, 7.5)
			look = tp + Vector3(0, 1.0, 0)
		"front":
			pos = ap + Vector3(att.facing * 2.6, 1.7, 2.6)
			look = ap + Vector3(0, 1.5, 0)
		"giant":
			pos = mid + Vector3(0, 4.0, 16.0)
			look = mid + Vector3(0, 4.0, -2.0)
		"meteor":
			pos = tp + Vector3(-att.facing * 6.0, 2.0, 15.0)
			look = tp + Vector3(0, 8.0, -2.0)
		_:
			pos = mid + Vector3(0, 2.0, 7.0)
	battle.cam.set_cinematic(pos, look)


func _spawn_chains() -> void:
	var holder := Node3D.new()
	battle.fx_root.add_child(holder)
	holder.global_position = _target_pos(1.0)
	var lm := ComicMat.cel(Color(0.7, 0.72, 0.78), {"outline": 0.01, "metallic_sheen": 1.0, "specular_strength": 1.0})
	for k in 3:
		for i in 14:
			var tl := TorusMesh.new()
			tl.inner_radius = 0.035
			tl.outer_radius = 0.07
			var mi := MeshInstance3D.new()
			mi.mesh = tl
			mi.material_override = lm
			var a := i * TAU / 14.0
			mi.position = Vector3(cos(a) * 0.55, -0.5 + k * 0.5 + sin(a * 2.0) * 0.05, sin(a) * 0.45)
			mi.rotation = Vector3(a, 0, PI * 0.5 * (i % 2))
			holder.add_child(mi)
	beat_nodes.append(holder)
	pass


func _spawn_swarm(kind: String, count: int) -> void:
	for i in count:
		var n := Node3D.new()
		battle.fx_root.add_child(n)
		var base := _target_pos(1.0) + Vector3(rng.randf_range(-5, 5), rng.randf_range(-0.8, 3.5), rng.randf_range(-2.0, 1.0))
		n.global_position = base
		n.set_meta("base", base)
		n.set_meta("phase", rng.randf() * TAU)
		match kind:
			"isz":
				var body := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = 0.28
				s.height = 0.5
				body.mesh = s
				body.material_override = ComicMat.cel(Color(0.95, 0.95, 0.92), {"outline": 0.015})
				n.add_child(body)
				for side in [1.0, -1.0]:
					var eye := MeshInstance3D.new()
					var es := SphereMesh.new()
					es.radius = 0.05
					es.height = 0.1
					eye.mesh = es
					eye.material_override = ComicMat.cel(Color(0.05, 0.05, 0.05), {"outline": 0.0})
					eye.position = Vector3(0.22, 0.08, side * 0.1)
					n.add_child(eye)
				var mouth := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.04, 0.1, 0.24)
				mouth.mesh = bm
				mouth.material_override = ComicMat.cel(Color(0.8, 0.1, 0.15), {"outline": 0.0})
				mouth.position = Vector3(0.25, -0.08, 0)
				n.add_child(mouth)
			"clones", "crows", "skulls":
				var col := _col(Color(1, 0.6, 0.1))
				if kind == "clones":
					var g := att.rig.make_afterimage(col)
					g.position = Vector3(0, -1.0, 0)
					g.rotation.y = -0.6 if base.x < def.position.x else PI + 0.6
					n.add_child(g)
				else:
					var m2 := MeshInstance3D.new()
					var s2 := SphereMesh.new()
					s2.radius = 0.25
					s2.height = 0.4
					m2.mesh = s2
					m2.material_override = ComicMat.cel(Color(0.08, 0.06, 0.1) if kind == "crows" else Color(0.92, 0.9, 0.82), {"outline": 0.015, "emission_color": col, "emission_strength": 0.4})
					n.add_child(m2)
					if kind == "crows":
						for side in [1.0, -1.0]:
							var wing := MeshInstance3D.new()
							var wb := BoxMesh.new()
							wb.size = Vector3(0.3, 0.03, 0.4)
							wing.mesh = wb
							wing.material_override = m2.material_override
							wing.position = Vector3(0, 0.05, side * 0.3)
							wing.rotation_degrees = Vector3(side * 25, 0, 0)
							n.add_child(wing)
			_:
				var v := FX.projectile_visual(kind if kind != "doombots" else "drone", _col(Color(0.4, 1.0, 0.4)), Vector2(0.5, 0.5))
				n.add_child(v)
		beat_nodes.append(n)


## Applies remaining damage and returns control to the match.
func finish() -> void:
	var rest := maxf(0.0, total_damage - dealt)
	def.health = maxf(0.0, def.health - rest)
	att.combo_count += 1
	att.combo_damage += rest
	for g in props:
		if is_instance_valid(g):
			FX.fade_out(g as Node3D, 0.5)
	props.clear()
	att.rig.set_aura(false)
	battle.post.reset_cinematic()
	att.position.y = 0.0
	def.position.y = 0.0
	def.rig.scale = Vector3.ONE * def.data.height_scale
	def.rig.rotation.z = 0.0
	def.grounded = true
	att.grounded = true
	FX.hit_spark(_target_pos(1.0), att.data.aura_color, 2.0, true)
	pass
	battle.cam.add_shake(0.5)
	att.set_state(Fighter.State.IDLE)
	def.vel = Vector2(att.facing * 4.0, 7.0)
	def.position.y = 0.1
	def.grounded = false
	def.set_state(Fighter.State.KO if def.health <= 0.0 else Fighter.State.AIR_HITSTUN)
	active = false
	battle.cam.clear_cinematic()
	battle.on_ultimate_end(att, def)
