class_name FX
extends RefCounted
## Static VFX library (anime-style impacts, beams, auras, giants).
## Battle sets FX.root (a Node3D container) and FX.shake_handler at match start.

static var root: Node3D = null
static var shake_handler: Callable = Callable()


static func _parent() -> Node3D:
	if root != null and is_instance_valid(root):
		return root
	return null


static func _add(n: Node3D, pos: Vector3) -> bool:
	var p := _parent()
	if p == null:
		n.queue_free()
		return false
	p.add_child(n)
	n.global_position = pos
	return true


static func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _fade_free(n: Node, mat: ShaderMaterial, dur: float, param: String = "alpha", from: float = 1.0) -> void:
	var tw := n.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter(param, v), from, 0.0, dur)
	tw.tween_callback(n.queue_free)


static func shake(amount: float) -> void:
	if shake_handler.is_valid():
		shake_handler.call(amount)


# ---------------------------------------------------------------- impacts
const IMPACT := preload("res://shaders/impact_fx.gdshader")


## Camera-facing procedural impact quad (starburst / ring / slash / glow).
static func impact_quad(pos: Vector3, mode: int, color: Color, size: float, dur: float, opts: Dictionary = {}) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var m := ShaderMaterial.new()
	m.shader = IMPACT
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("spin", float(opts.get("spin", randf() * TAU)))
	m.set_shader_parameter("intensity", float(opts.get("intensity", 3.0)))
	m.set_shader_parameter("points", float(opts.get("points", 4.0)))
	m.set_shader_parameter("thickness", float(opts.get("thickness", 0.06)))
	m.set_shader_parameter("billboard", bool(opts.get("billboard", true)))
	m.set_shader_parameter("seed", randf() * 100.0)
	var mi := _mi(q, m)
	if not _add(mi, pos):
		return mi
	mi.scale = Vector3.ONE * size * float(opts.get("start_scale", 0.35))
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * size, dur * 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.parallel().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, dur)
	tw.parallel().tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
	return mi


## Clean streak sparks (one-shot CPU particles aligned to velocity).
static func sparks(pos: Vector3, color: Color, count: int = 18, speed: float = 7.0, dir: Vector3 = Vector3.ZERO) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = count
	p.lifetime = 0.32
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = dir if dir != Vector3.ZERO else Vector3(0, 1, 0)
	p.spread = 180.0 if dir == Vector3.ZERO else 55.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -12, 0)
	p.damping_min = 6.0
	p.damping_max = 10.0
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.32)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_color = Color(color.r * 3.0, color.g * 3.0, color.b * 3.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.mesh = q
	p.material_override = m
	if not _add(p, pos):
		return
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)


## Anime hit effect. kind: "strike" | "slash" | "energy". strength ~0.5..2.
static func impact(pos: Vector3, color: Color, strength: float = 1.0, kind: String = "strike", facing: int = 1) -> void:
	var s := clampf(strength, 0.4, 2.2)
	# small white-hot core + sharp colored starburst (kept tight so fighters stay readable)
	impact_quad(pos, 3, Color(1, 0.97, 0.9), 0.32 * s, 0.09, {"intensity": 2.0, "start_scale": 0.7})
	impact_quad(pos, 0, color, 0.75 * s, 0.14 + 0.04 * s, {"points": 4.0 if kind != "energy" else 6.0, "intensity": 2.2})
	if s > 1.2:
		impact_quad(pos, 0, color.lightened(0.3), 1.05 * s, 0.16, {"points": 8.0, "intensity": 0.9, "spin": randf() * TAU})
	match kind:
		"slash":
			var ang := deg_to_rad(randf_range(-35.0, 35.0)) + (0.0 if facing > 0 else PI)
			impact_quad(pos, 2, color.lightened(0.25), 0.95 * s, 0.17, {"spin": ang, "thickness": 0.06, "intensity": 2.4, "start_scale": 0.9})
		"energy":
			impact_quad(pos, 1, color, 0.9 * s, 0.24, {"thickness": 0.045, "intensity": 1.8, "start_scale": 0.3})
	if s >= 1.2:
		impact_quad(pos, 1, Color(1, 1, 1).lerp(color, 0.5), 1.1 * s, 0.22, {"thickness": 0.03, "intensity": 1.4, "start_scale": 0.25})
	sparks(pos, color.lightened(0.35), int(8 + 8 * s), 4.5 + 2.5 * s, Vector3(float(facing), 0.35, 0))


## Back-compat wrapper used across the codebase.
static func hit_spark(pos: Vector3, color: Color, size: float = 1.0, heavy: bool = false) -> void:
	impact(pos, color, size * (1.3 if heavy else 0.9), "strike")


static func block_spark(pos: Vector3) -> void:
	var col := Color(0.35, 0.75, 1.0)
	impact_quad(pos, 1, col, 0.9, 0.2, {"thickness": 0.08, "intensity": 3.0, "start_scale": 0.5})
	impact_quad(pos, 3, col, 0.6, 0.14, {"intensity": 2.0})
	sparks(pos, col, 10, 5.0)


static func ring(pos: Vector3, color: Color, radius: float = 1.0, dur: float = 0.3, horizontal: bool = false) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.82
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 6
	var mat := ComicMat.energy(color, 2.4)
	var mi := _mi(t, mat)
	if not _add(mi, pos):
		return
	mi.rotation_degrees = Vector3(0, 0, 0) if horizontal else Vector3(90, 0, 0)
	mi.scale = Vector3.ONE * radius * 0.2
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * radius, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_method(func(v: float) -> void: mat.set_shader_parameter("alpha", v), 1.0, 0.0, dur)
	tw.tween_callback(mi.queue_free)


static func burst(pos: Vector3, color: Color, radius: float = 2.0, dur: float = 0.5) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	var mat := ComicMat.energy(color, 1.5)
	mat.set_shader_parameter("core_size", 0.25)
	mat.set_shader_parameter("fresnel_power", 2.2)
	var mi := _mi(s, mat)
	if not _add(mi, pos):
		return
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * radius, dur * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.parallel().tween_method(func(v: float) -> void: mat.set_shader_parameter("alpha", v), 0.9, 0.0, dur)
	tw.tween_callback(mi.queue_free)
	ring(pos, color, radius * 1.3, dur)


static func explosion(pos: Vector3, color: Color, radius: float = 2.5) -> void:
	burst(pos, color, radius, 0.6)
	burst(pos, Color(1, 1, 0.85), radius * 0.6, 0.35)
	smoke_puff(pos + Vector3(0, 0.3, 0), Color(0.12, 0.1, 0.12), color, radius * 1.2, 1.2)
	shards(pos, color, 14, radius * 0.6)
	ring(pos + Vector3(0, -pos.y + 0.05, 0), color, radius * 2.0, 0.6, true)


static func shards(pos: Vector3, color: Color, count: int = 8, size: float = 1.0) -> void:
	var mat := ComicMat.energy(color, 2.5)
	for i in count:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.05, 0.25) * size
		var mi := _mi(bm, mat)
		if not _add(mi, pos):
			return
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.4, 1.2), randf_range(-0.4, 0.4)).normalized()
		mi.look_at(pos + dir + Vector3(0.001, 0, 0), Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", pos + dir * randf_range(0.8, 1.8) * size, 0.3).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * 0.05, 0.3)
		tw.tween_callback(mi.queue_free)


static func smoke_puff(pos: Vector3, color: Color, edge: Color, size: float = 1.0, dur: float = 0.9) -> void:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	var mat := ComicMat.smoke(color, edge, 0.85)
	var mi := _mi(s, mat)
	if not _add(mi, pos):
		return
	mi.scale = Vector3.ONE * size * 0.4
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * size, dur).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, "global_position", pos + Vector3(0, size * 0.4, 0), dur)
	tw.parallel().tween_method(func(v: float) -> void: mat.set_shader_parameter("alpha", v), 0.85, 0.0, dur)
	tw.tween_callback(mi.queue_free)


static func dust(pos: Vector3, size: float = 1.0) -> void:
	for i in 3:
		smoke_puff(Vector3(pos.x + (i - 1) * 0.5 * size, 0.2, pos.z), Color(0.75, 0.68, 0.6), Color(0.2, 0.15, 0.12), size * 0.9, 0.6)


## Physical-ish debris chunks (stage destruction).
static func debris(pos: Vector3, color: Color, count: int = 10, size: float = 0.2) -> void:
	var mat := ComicMat.stage(color, {"outline": 0.01})
	for i in count:
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.5, 1.2), randf_range(0.3, 1.0), randf_range(0.4, 1.0)) * size
		var mi := _mi(bm, mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if not _add(mi, pos + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.2, 0.2))):
			return
		var vel := Vector3(randf_range(-4, 4), randf_range(3, 8), randf_range(-1.5, 1.5))
		var spin := Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
		var start := mi.global_position
		var tw := mi.create_tween()
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(mi):
				return
			var p := start + vel * t + Vector3(0, -14.0 * t * t, 0)
			p.y = maxf(p.y, 0.05)
			mi.global_position = p
			mi.rotation = spin * t
		, 0.0, 1.6, 1.6)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_callback(mi.queue_free)


static func crater(pos: Vector3, radius: float = 2.0) -> void:
	var n := Node3D.new()
	if not _add(n, Vector3(pos.x, 0.02, pos.z)):
		return
	var dark := ComicMat.flat(Color(0.05, 0.04, 0.06, 0.85), 0.0, true)
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.01
	c.radial_segments = 20
	var mi := _mi(c, dark)
	mi.scale = Vector3(1, 1, 0.5)
	n.add_child(mi)
	var rock := ComicMat.stage(Color(0.45, 0.4, 0.38))
	for i in 12:
		var a := i * TAU / 12.0
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.25, 0.35) * randf_range(0.6, 1.3)
		var r := _mi(bm, rock)
		r.position = Vector3(cos(a) * radius, 0.08, sin(a) * radius * 0.5)
		r.rotation_degrees = Vector3(randf_range(-30, 30), rad_to_deg(-a), randf_range(-35, 35))
		n.add_child(r)
	var tw := n.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(n, "scale", Vector3(1, 0.01, 1), 0.6)
	tw.tween_callback(n.queue_free)
	debris(pos + Vector3(0, 0.3, 0), Color(0.5, 0.45, 0.42), 14, 0.25)


static func pillar(pos: Vector3, color: Color, height: float = 9.0, dur: float = 1.0, radius: float = 0.9) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.6
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 16
	var mat := ComicMat.energy(color, 3.0)
	mat.set_shader_parameter("stripes", 3.0)
	mat.set_shader_parameter("scroll_speed", -6.0)
	var mi := _mi(c, mat)
	if not _add(mi, Vector3(pos.x, height * 0.5, pos.z)):
		return
	mi.scale = Vector3(0.1, 1, 0.1)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.2, 1, 1.2), dur * 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dur * 0.5)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alpha", v), 1.0, 0.0, dur * 0.3)
	tw.tween_callback(mi.queue_free)
	ring(Vector3(pos.x, 0.05, pos.z), color, radius * 3.0, dur * 0.6, true)


static func lightning(from: Vector3, to: Vector3, color: Color, width: float = 0.08, dur: float = 0.25) -> void:
	var n := Node3D.new()
	if not _add(n, from):
		return
	var mat := ComicMat.energy(color, 3.5)
	var segs := 7
	var prev := from
	for i in segs:
		var t := float(i + 1) / segs
		var nxt := from.lerp(to, t)
		if i < segs - 1:
			nxt += Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0)
		var seg_len := prev.distance_to(nxt)
		var bm := BoxMesh.new()
		bm.size = Vector3(width, width, seg_len)
		var mi := _mi(bm, mat)
		n.add_child(mi)
		mi.global_position = (prev + nxt) * 0.5
		if seg_len > 0.001:
			mi.look_at(nxt, Vector3.UP if absf((nxt - prev).normalized().y) < 0.99 else Vector3.RIGHT)
		prev = nxt
	var tw := n.create_tween()
	tw.tween_interval(dur)
	tw.tween_callback(n.queue_free)


static func sigil(pos: Vector3, color: Color, radius: float = 1.6, dur: float = 2.0) -> Node3D:
	var n := Node3D.new()
	if not _add(n, pos):
		return n
	var mat := ComicMat.energy(color, 2.8)
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = radius * (0.92 - k * 0.25)
		t.outer_radius = radius * (1.0 - k * 0.25)
		t.rings = 32
		t.ring_segments = 4
		var mi := _mi(t, mat)
		mi.rotation_degrees = Vector3(90, 0, 0)
		n.add_child(mi)
	for i in 6:
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 1.7, 0.05, 0.02)
		var mi := _mi(bm, mat)
		mi.rotation_degrees = Vector3(0, 0, i * 30.0)
		n.add_child(mi)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation_degrees:z", 180.0, dur)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 1.1, dur)
	tw.tween_callback(n.queue_free)
	return n


static func afterimage(rig: CharacterRig, color: Color, dur: float = 0.35) -> void:
	if rig == null or _parent() == null:
		return
	var ghost := rig.make_afterimage(color)
	_parent().add_child(ghost)
	ghost.global_transform = rig.proc_root.global_transform
	var mat: ShaderMaterial = ghost.get_meta("fx_mat")
	_fade_free(ghost, mat, dur, "alpha", 0.6)


static func speed_streaks(pos: Vector3, dir: float, color: Color) -> void:
	var mat := ComicMat.energy(color, 2.0)
	for i in 5:
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.8, 1.6), 0.025, 0.025)
		var mi := _mi(bm, mat)
		if not _add(mi, pos + Vector3(-dir * 0.6, randf_range(-0.8, 0.8), randf_range(-0.2, 0.2))):
			return
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position:x", mi.global_position.x - dir * 1.5, 0.2)
		tw.parallel().tween_property(mi, "scale", Vector3(0.1, 1, 1), 0.2)
		tw.tween_callback(mi.queue_free)


# ---------------------------------------------------------------- reusable visuals
## Builds the visual for a projectile / summon. Returned node is not parented.
static func projectile_visual(kind: String, color: Color, size: Vector2) -> Node3D:
	var n := Node3D.new()
	var r := maxf(size.x, size.y) * 0.5
	match kind:
		"fireball", "hellfire", "plasma", "orb", "necroplasm", "chakra", "golden":
			var core := SphereMesh.new()
			core.radius = r
			core.height = r * 2.0
			var m := ComicMat.energy(color, 2.8)
			m.set_shader_parameter("pulse", 1.0)
			n.add_child(_mi(core, m))
			var tail := CylinderMesh.new()
			tail.top_radius = r * 0.9
			tail.bottom_radius = 0.0
			tail.height = r * 3.0
			var tm := ComicMat.energy(color, 1.6)
			tm.set_shader_parameter("alpha", 0.7)
			var t := _mi(tail, tm)
			t.rotation_degrees = Vector3(0, 0, -90)
			t.position = Vector3(-r * 1.6, 0, 0)
			n.add_child(t)
		"rasenshuriken", "shuriken", "kamui_shuriken":
			var core2 := SphereMesh.new()
			core2.radius = r * 0.45
			core2.height = r * 0.9
			var m2 := ComicMat.energy(color, 3.0)
			n.add_child(_mi(core2, m2))
			var spin := Node3D.new()
			spin.name = "Spin"
			n.add_child(spin)
			for i in 4:
				var bl := BoxMesh.new()
				bl.size = Vector3(r * 2.2, r * 0.35, 0.04)
				var mi := _mi(bl, m2)
				mi.rotation_degrees = Vector3(0, 0, i * 45.0)
				spin.add_child(mi)
			var tr := TorusMesh.new()
			tr.inner_radius = r * 0.9
			tr.outer_radius = r * 1.05
			var rm := _mi(tr, m2)
			rm.rotation_degrees = Vector3(90, 0, 0)
			n.add_child(rm)
		"magatama":
			var m3 := ComicMat.energy(color, 3.0)
			for i in 3:
				var s := SphereMesh.new()
				s.radius = r * 0.35
				s.height = r * 0.7
				var mi := _mi(s, m3)
				mi.position = Vector3(cos(i * TAU / 3.0), sin(i * TAU / 3.0), 0) * r * 0.6
				n.add_child(mi)
			n.set_meta("spin", 8.0)
		"apple":
			var s4 := SphereMesh.new()
			s4.radius = 0.13
			s4.height = 0.24
			n.add_child(_mi(s4, ComicMat.cel(Color(0.85, 0.08, 0.1), {"outline": 0.012, "specular_strength": 1.0, "specular_size": 0.5})))
			var st := CylinderMesh.new()
			st.top_radius = 0.01
			st.bottom_radius = 0.012
			st.height = 0.08
			var stm := _mi(st, ComicMat.cel(Color(0.35, 0.2, 0.1), {"outline": 0.0}))
			stm.position = Vector3(0, 0.14, 0)
			n.add_child(stm)
		"shotgun":
			var c5 := CylinderMesh.new()
			c5.top_radius = r
			c5.bottom_radius = 0.05
			c5.height = size.x * 1.6
			var m5 := ComicMat.energy(color, 3.0)
			var mi5 := _mi(c5, m5)
			mi5.rotation_degrees = Vector3(0, 0, -90)
			n.add_child(mi5)
		"clap_wave", "shockwave", "wind":
			var tr6 := TorusMesh.new()
			tr6.inner_radius = 0.75
			tr6.outer_radius = 1.0
			var m6 := ComicMat.energy(color, 2.2)
			var mi6 := _mi(tr6, m6)
			mi6.rotation_degrees = Vector3(0, 90, 90)
			mi6.scale = Vector3(size.y * 0.5, 0.5, size.y * 0.5)
			n.add_child(mi6)
			var tr7 := TorusMesh.new()
			tr7.inner_radius = 0.75
			tr7.outer_radius = 1.0
			var mi7 := _mi(tr7, m6)
			mi7.rotation_degrees = Vector3(0, 90, 90)
			mi7.position = Vector3(-0.3, 0, 0)
			mi7.scale = Vector3(size.y * 0.35, 0.5, size.y * 0.35)
			n.add_child(mi7)
		"ground_wave":
			var m8 := ComicMat.energy(color, 2.6)
			for i in 5:
				var cn := CylinderMesh.new()
				cn.top_radius = 0.0
				cn.bottom_radius = 0.22
				cn.height = 0.5 + i * 0.12
				cn.radial_segments = 5
				var mi8 := _mi(cn, m8)
				mi8.position = Vector3(-i * 0.25, cn.height * 0.5 - 0.3, randf_range(-0.2, 0.2))
				n.add_child(mi8)
		"chain", "vine":
			var lm := ComicMat.cel(Color(0.72, 0.74, 0.78) if kind == "chain" else Color(0.25, 0.6, 0.2), {"outline": 0.01, "metallic_sheen": 1.0})
			for i in 3:
				var tl := TorusMesh.new()
				tl.inner_radius = 0.05
				tl.outer_radius = 0.09
				var mi9 := _mi(tl, lm)
				mi9.position = Vector3(-i * 0.14, 0, 0)
				mi9.rotation_degrees = Vector3(90 * (i % 2), 0, 90)
				n.add_child(mi9)
			var hook := CylinderMesh.new()
			hook.top_radius = 0.0
			hook.bottom_radius = 0.1
			hook.height = 0.3
			var hm := _mi(hook, lm)
			hm.rotation_degrees = Vector3(0, 0, -90)
			hm.position = Vector3(0.15, 0, 0)
			n.add_child(hm)
		"drone", "brainbot":
			var dm := ComicMat.cel(Color(0.55, 0.6, 0.7), {"outline": 0.012, "metallic_sheen": 1.0})
			var dome := SphereMesh.new()
			dome.radius = 0.22
			dome.height = 0.44
			n.add_child(_mi(dome, ComicMat.energy(Color(0.3, 0.6, 1.0), 1.6)))
			var ring2 := TorusMesh.new()
			ring2.inner_radius = 0.2
			ring2.outer_radius = 0.3
			var rmi := _mi(ring2, dm)
			n.add_child(rmi)
			var eye := SphereMesh.new()
			eye.radius = 0.06
			eye.height = 0.12
			var emi := _mi(eye, ComicMat.energy(Color(1, 0.2, 0.2), 3.0))
			emi.position = Vector3(0.2, -0.05, 0)
			n.add_child(emi)
		"bands":
			var bm10 := ComicMat.energy(color, 2.6)
			for i in 3:
				var tb := TorusMesh.new()
				tb.inner_radius = r * 0.8
				tb.outer_radius = r
				var mi10 := _mi(tb, bm10)
				mi10.rotation_degrees = Vector3(i * 60.0, 90, 0)
				n.add_child(mi10)
			n.set_meta("spin", 5.0)
		"dehydrate":
			var c11 := CylinderMesh.new()
			c11.top_radius = 0.12
			c11.bottom_radius = 0.12
			c11.height = 0.7
			var mi11 := _mi(c11, ComicMat.energy(Color(0.3, 0.7, 1.0), 3.0))
			mi11.rotation_degrees = Vector3(0, 0, 90)
			n.add_child(mi11)
			var tr11 := TorusMesh.new()
			tr11.inner_radius = 0.15
			tr11.outer_radius = 0.22
			var mt := _mi(tr11, ComicMat.energy(Color(0.8, 0.95, 1.0), 2.5))
			mt.rotation_degrees = Vector3(0, 0, 90)
			n.add_child(mt)
		"water_dragon":
			var wm := ComicMat.energy(Color(0.3, 0.6, 1.0), 2.2)
			for i in 6:
				var s12 := SphereMesh.new()
				s12.radius = r * (1.0 - i * 0.12)
				s12.height = s12.radius * 2.0
				var mi12 := _mi(s12, wm)
				mi12.position = Vector3(-i * r * 0.9, sin(i * 1.2) * r * 0.5, 0)
				n.add_child(mi12)
			for side in [1.0, -1.0]:
				var horn := CylinderMesh.new()
				horn.top_radius = 0.0
				horn.bottom_radius = r * 0.15
				horn.height = r * 1.2
				var hmi := _mi(horn, wm)
				hmi.position = Vector3(-r * 0.3, r * 0.7, side * r * 0.3)
				hmi.rotation_degrees = Vector3(0, 0, 50)
				n.add_child(hmi)
		"fire_wall":
			var fm := ComicMat.energy(color, 0.9)
			fm.set_shader_parameter("scroll_speed", -5.0)
			fm.set_shader_parameter("core_size", 0.2)
			fm.set_shader_parameter("alpha", 0.7)
			for i in 5:
				var cf := CylinderMesh.new()
				cf.top_radius = 0.0
				cf.bottom_radius = size.x * 0.3
				cf.height = size.y * randf_range(0.8, 1.1)
				var mi13 := _mi(cf, fm)
				mi13.position = Vector3((i - 2) * size.x * 0.22, 0, randf_range(-0.3, 0.3))
				n.add_child(mi13)
		"amaterasu":
			var am := ComicMat.smoke(Color(0.02, 0.01, 0.03), Color(0.5, 0.1, 0.8), 0.95)
			for i in 4:
				var ca := CylinderMesh.new()
				ca.top_radius = 0.0
				ca.bottom_radius = size.x * 0.3
				ca.height = size.y * randf_range(0.7, 1.0)
				var mi14 := _mi(ca, am)
				mi14.position = Vector3((i - 1.5) * size.x * 0.25, 0, randf_range(-0.2, 0.2))
				n.add_child(mi14)
		"kamui":
			var km := ComicMat.smoke(Color(0.03, 0.02, 0.05), Color(0.4, 0.3, 0.9), 0.95, 1.0)
			var s15 := SphereMesh.new()
			s15.radius = r
			s15.height = r * 2.0
			n.add_child(_mi(s15, km))
			n.set_meta("spin", 6.0)
		"ryuk_claw", "claw":
			var cm := ComicMat.energy(color, 2.8)
			for i in 3:
				var bx := BoxMesh.new()
				bx.size = Vector3(0.06, size.y, 0.04)
				var mi16 := _mi(bx, cm)
				mi16.position = Vector3((i - 1) * 0.22, 0, 0)
				mi16.rotation_degrees = Vector3(0, 0, -30)
				n.add_child(mi16)
		"wall":
			var wmat := ComicMat.stage(Color(0.45, 0.33, 0.22), {"crack_amount": 0.8, "crack_scale": 2.0})
			var bx2 := BoxMesh.new()
			bx2.size = Vector3(size.x, size.y, 1.2)
			var mi17 := _mi(bx2, wmat)
			mi17.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			n.add_child(mi17)
		_:
			var core3 := SphereMesh.new()
			core3.radius = r
			core3.height = r * 2.0
			n.add_child(_mi(core3, ComicMat.energy(color, 2.6)))
	return n


## Beam visual: a cylinder of length 1 along +X; scale.x sets length.
static func beam_visual(color: Color, radius: float = 0.18, twin: bool = false) -> Node3D:
	var n := Node3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 1.0
	c.radial_segments = 12
	var mat := ComicMat.energy(color, 1.7)
	mat.set_shader_parameter("core_size", 0.35)
	mat.set_shader_parameter("stripes", 12.0)
	mat.set_shader_parameter("scroll_speed", 8.0)
	mat.set_shader_parameter("pulse", 1.0)
	var offsets := [0.0]
	if twin:
		offsets = [0.06, -0.06]
	for o in offsets:
		var mi := _mi(c, mat)
		mi.rotation_degrees = Vector3(0, 0, -90)
		mi.position = Vector3(0.5, 0, o)
		n.add_child(mi)
	var cap := SphereMesh.new()
	cap.radius = radius * 2.2
	cap.height = radius * 4.4
	n.add_child(_mi(cap, mat))
	n.set_meta("fx_mat", mat)
	return n


## Giant summoned figures for ultimates (Susanoo, holograms, Kurama, demons...).
static func giant(kind: String, color: Color, scale_f: float = 1.0) -> Node3D:
	var n := Node3D.new()
	var mat := ComicMat.energy(color, 1.6)
	mat.set_shader_parameter("alpha", 0.75)
	mat.set_shader_parameter("core_size", 0.0)
	mat.set_shader_parameter("fresnel_power", 1.2)
	n.set_meta("fx_mat", mat)
	match kind:
		"susanoo":
			var torso := CapsuleMesh.new()
			torso.radius = 1.1
			torso.height = 3.6
			var t := _mi(torso, mat)
			t.position = Vector3(0, 3.2, 0)
			t.scale = Vector3(0.8, 1, 1.3)
			n.add_child(t)
			var head := SphereMesh.new()
			head.radius = 0.75
			head.height = 1.6
			var h := _mi(head, mat)
			h.position = Vector3(0.1, 5.6, 0)
			n.add_child(h)
			for side in [1.0, -1.0]:
				var horn := CylinderMesh.new()
				horn.top_radius = 0.0
				horn.bottom_radius = 0.18
				horn.height = 1.4
				var hm := _mi(horn, mat)
				hm.position = Vector3(0.0, 6.3, side * 0.4)
				hm.rotation_degrees = Vector3(side * 25, 0, -20)
				n.add_child(hm)
				var arm := CapsuleMesh.new()
				arm.radius = 0.38
				arm.height = 3.0
				var am := _mi(arm, mat)
				am.position = Vector3(0.7, 3.6, side * 1.6)
				am.rotation_degrees = Vector3(side * 25, 0, 60)
				n.add_child(am)
			# ribcage arcs
			for i in 4:
				var rib := TorusMesh.new()
				rib.inner_radius = 1.0 + i * 0.1
				rib.outer_radius = 1.15 + i * 0.1
				var rm := _mi(rib, mat)
				rm.position = Vector3(0, 1.8 + i * 0.6, 0)
				rm.scale = Vector3(0.8, 0.4, 1.2)
				n.add_child(rm)
		"hologram":
			var hd := SphereMesh.new()
			hd.radius = 2.4
			hd.height = 4.4
			var hh := _mi(hd, mat)
			hh.position = Vector3(0, 6.0, 0)
			hh.scale = Vector3(1, 0.95, 1.15)
			n.add_child(hh)
			var collar := TorusMesh.new()
			collar.inner_radius = 1.6
			collar.outer_radius = 2.2
			var cm := _mi(collar, mat)
			cm.position = Vector3(0, 3.6, 0)
			n.add_child(cm)
			for side in [1.0, -1.0]:
				var eye := SphereMesh.new()
				eye.radius = 0.35
				eye.height = 0.5
				var em := _mi(eye, ComicMat.energy(Color(0.9, 1.0, 1.0), 3.5))
				em.position = Vector3(2.0, 6.4, side * 0.8)
				n.add_child(em)
		"kurama":
			var bd := CapsuleMesh.new()
			bd.radius = 1.4
			bd.height = 4.0
			var bm := _mi(bd, mat)
			bm.position = Vector3(0, 2.8, 0)
			bm.rotation_degrees = Vector3(0, 0, 60)
			n.add_child(bm)
			var hd2 := SphereMesh.new()
			hd2.radius = 1.1
			hd2.height = 2.0
			var h2 := _mi(hd2, mat)
			h2.position = Vector3(1.6, 4.4, 0)
			n.add_child(h2)
			for side in [1.0, -1.0]:
				var ear := CylinderMesh.new()
				ear.top_radius = 0.0
				ear.bottom_radius = 0.4
				ear.height = 1.3
				var e2 := _mi(ear, mat)
				e2.position = Vector3(1.4, 5.5, side * 0.6)
				n.add_child(e2)
			for i in 9:
				var tail := CapsuleMesh.new()
				tail.radius = 0.35
				tail.height = 3.0
				var tm := _mi(tail, mat)
				tm.position = Vector3(-1.8, 2.5 + i * 0.25, (i - 4) * 0.45)
				tm.rotation_degrees = Vector3((i - 4) * 12.0, 0, 50 + (i - 4) * 5.0)
				n.add_child(tm)
		"demon":
			var dm := ComicMat.smoke(Color(0.05, 0.02, 0.03), color, 0.9)
			var dh := SphereMesh.new()
			dh.radius = 2.6
			dh.height = 5.0
			var dmi := _mi(dh, dm)
			dmi.position = Vector3(0, 5.5, -2)
			n.add_child(dmi)
			for side in [1.0, -1.0]:
				var horn2 := CylinderMesh.new()
				horn2.top_radius = 0.0
				horn2.bottom_radius = 0.5
				horn2.height = 3.0
				var h3 := _mi(horn2, ComicMat.energy(color, 2.0))
				h3.position = Vector3(0, 8.2, -2 + side * 1.6)
				h3.rotation_degrees = Vector3(side * 35, 0, 0)
				n.add_child(h3)
				var ey := SphereMesh.new()
				ey.radius = 0.4
				ey.height = 0.6
				var e3 := _mi(ey, ComicMat.energy(Color(0.3, 1.0, 0.3), 4.0))
				e3.position = Vector3(2.3, 6.0, -2 + side * 0.9)
				n.add_child(e3)
		"rift":
			var rm2 := ComicMat.energy(color, 2.0)
			for i in 4:
				var bx := BoxMesh.new()
				bx.size = Vector3(0.1, 5.0, 3.6)
				var r2 := _mi(bx, rm2)
				r2.position = Vector3(0, 3.0, 0)
				r2.rotation_degrees = Vector3(i * 45.0, 90, 0)
				n.add_child(r2)
		"meteor":
			var rock := SphereMesh.new()
			rock.radius = 3.0
			rock.height = 6.0
			var rmat := ComicMat.cel(Color(0.45, 0.32, 0.25), {"outline": 0.06, "crack_amount": 1.0, "crack_scale": 0.8, "emission_color": Color(1.0, 0.4, 0.1), "emission_strength": 0.4})
			var rmi := _mi(rock, rmat)
			rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			n.add_child(rmi)
			var fire := SphereMesh.new()
			fire.radius = 3.5
			fire.height = 7.0
			var fmat := ComicMat.energy(Color(1.0, 0.45, 0.1), 1.8)
			fmat.set_shader_parameter("core_size", 0.0)
			var fmi := _mi(fire, fmat)
			fmi.scale = Vector3(1, 1.6, 1)
			fmi.position = Vector3(0, 1.5, 0)
			n.add_child(fmi)
	n.scale = Vector3.ONE * scale_f
	return n


## Fades a giant out (or any node carrying an "fx_mat" meta) and frees it.
static func fade_out(n: Node3D, dur: float = 0.5) -> void:
	if n == null or not is_instance_valid(n):
		return
	if n.has_meta("fx_mat"):
		var m: ShaderMaterial = n.get_meta("fx_mat")
		_fade_free(n, m, dur, "alpha", 0.75)
	else:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, dur)
		tw.tween_callback(n.queue_free)
