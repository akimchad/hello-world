extends StageBase
## DESTROYED METRO CITY ROOFTOP - a cracked helipad high above a burning city
## at dusk. Smoking skyscrapers at several depths, broken neon billboards,
## two news/police helicopters sweeping searchlights, ash and embers drifting.

var _rng := RandomNumberGenerator.new()
var _helis: Array = []      # [{node, rotor, tail_rotor, beam, speed, range, phase, y, z, seed}]
var _neons: Array = []      # [{label, mat, color, frame_color, speed, seed}]
var _fans: Array = []       # Node3D spinning AC fans
var _fires: Array = []      # [{node, seed}]
var _blinkers: Array = []   # [{mat, color, speed, seed}]

const INK := Color(0.03, 0.02, 0.05)
# x, z, width, depth, roof top y, broken
const NEAR_DEFS: Array = [
	[-33.0, -16.0, 10.0, 7.0, 6.0, true], [-21.0, -19.0, 8.0, 7.0, 3.0, false],
	[-10.5, -18.0, 7.0, 6.0, -0.6, false], [0.5, -22.0, 10.0, 8.0, -1.4, true],
	[11.5, -19.0, 7.0, 6.0, 0.2, false], [22.0, -21.0, 9.0, 8.0, 4.0, false],
	[34.0, -16.0, 9.0, 7.0, 9.0, true], [-46.0, -21.0, 8.0, 7.0, 15.0, false],
	[47.0, -22.0, 9.0, 8.0, 7.0, false],
]


func _init() -> void:
	stage_title = "DESTROYED METRO CITY ROOFTOP"
	bounds_x = 10.5


func build() -> void:
	stage_title = "DESTROYED METRO CITY ROOFTOP"
	bounds_x = 10.5
	_rng.seed = 7741
	setup_environment({
		"bg_color": Color(0.16, 0.07, 0.16),
		"ambient_color": Color(0.5, 0.34, 0.52),
		"ambient_energy": 0.5,
		"glow_intensity": 0.9,
		"glow_bloom": 0.07,
		"ssao": not preview_mode,
		"saturation": 1.2,
		"contrast": 1.12,
		"exposure": 0.82,
	})
	setup_three_point(Color(1.0, 0.68, 0.42), 1.25, Color(0.52, 0.45, 1.0), 0.42,
		Color(1.0, 0.5, 0.45), 1.15, Vector3(-34, 38, 0))
	_build_sky()
	_build_rooftop()
	_build_guardrails()
	_build_rooftop_props()
	_build_city()
	_build_billboards()
	_build_helicopters()
	_build_particles()


# ---------------------------------------------------------------- sky
func _build_sky() -> void:
	add_backdrop(Vector2(420, 190), Vector3(0, -5, -135), {
		"top_color": Color(0.17, 0.06, 0.3),
		"horizon_color": Color(1.0, 0.5, 0.18),
		"bottom_color": Color(0.55, 0.16, 0.12),
		"horizon": 0.5,
		"gradient_steps": 7.0,
		"halftone_strength": 0.45,
		"cloud_color": Color(0.34, 0.12, 0.3),
		"cloud_light": Color(1.0, 0.55, 0.35),
		"cloud_amount": 0.75,
		"cloud_scale": 4.0,
		"cloud_speed": 0.012,
		"cloud_height": 0.63,
		"moon_radius": 0.05,
		"moon_pos": Vector2(0.58, 0.43),
		"moon_color": Color(1.0, 0.78, 0.4),
		"stars": 0.35,
	})


# ---------------------------------------------------------------- floor / helipad
func _build_rooftop() -> void:
	var concrete := ComicMat.stage(Color(0.5, 0.44, 0.5), {"crack_amount": 0.85, "crack_scale": 0.42, "outline": 0.0, "rim_strength": 0.0, "specular_strength": 0.0})
	add_box(self, Vector3(60, 1, 12), Vector3(0, -0.5, 0), concrete)
	# lower trim slab under the edge so the broken lip reads thick
	var dark_concrete := ComicMat.stage(Color(0.36, 0.3, 0.38), {"crack_amount": 0.6, "crack_scale": 0.8})
	add_box(self, Vector3(60, 2.2, 1.0), Vector3(0, -1.6, -5.6), dark_concrete)

	# helipad: asphalt disc, yellow ring, white H
	var asphalt := ComicMat.stage(Color(0.22, 0.2, 0.27), {"crack_amount": 0.7, "crack_scale": 0.55, "outline": 0.0, "rim_strength": 0.0, "specular_strength": 0.0})
	add_cylinder(self, 4.9, 0.02, Vector3(0, 0.0, -0.4), asphalt, Vector3.ZERO, -1.0, 48)
	var yellow := ComicMat.stage(Color(0.78, 0.52, 0.06), {"crack_amount": 0.5, "crack_scale": 0.55, "outline": 0.0, "rim_strength": 0.0, "specular_strength": 0.0})
	add_cylinder(self, 4.4, 0.02, Vector3(0, 0.01, -0.4), yellow, Vector3.ZERO, -1.0, 48)
	add_cylinder(self, 3.95, 0.02, Vector3(0, 0.02, -0.4), asphalt, Vector3.ZERO, -1.0, 48)
	var white := ComicMat.stage(Color(0.72, 0.7, 0.7), {"crack_amount": 0.55, "crack_scale": 0.55, "outline": 0.0, "rim_strength": 0.0, "specular_strength": 0.0})
	add_box(self, Vector3(0.45, 0.02, 2.8), Vector3(-0.95, 0.03, -0.4), white)
	add_box(self, Vector3(0.45, 0.02, 2.8), Vector3(0.95, 0.03, -0.4), white)
	add_box(self, Vector3(1.5, 0.02, 0.42), Vector3(0, 0.03, -0.4), white)
	# yellow/black hazard stripes along the walkway edge
	var hazard_b := ComicMat.stage(Color(0.08, 0.06, 0.1), {"outline": 0.0, "rim_strength": 0.0, "specular_strength": 0.0})
	for i in 8:
		var x := -9.6 + i * 2.75
		add_box(self, Vector3(1.2, 0.012, 0.35), Vector3(x, 0.006, 3.6), yellow if i % 2 == 0 else hazard_b, Vector3(0, 30, 0))
	# scorch marks
	var scorch := ComicMat.flat(Color(0.12, 0.05, 0.08, 0.45), 0.0, true)
	for p in [Vector3(6.8, 0.035, 1.2), Vector3(-7.4, 0.035, -2.4), Vector3(14.0, 0.035, 0.5)]:
		var c: Vector3 = p
		for j in 2:
			var off := Vector3(_rng.randf_range(-0.6, 0.6), 0.001 * j, _rng.randf_range(-0.3, 0.3))
			var s := add_cylinder(self, _rng.randf_range(0.35, 0.7), 0.01, c + off, scorch, Vector3(0, _rng.randf_range(0, 180), 0), -1.0, 7)
			s.scale = Vector3(1.5, 1, 0.7)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# back parapet with a blasted-out gap + broken lip + rebar
	var parapet := ComicMat.stage(Color(0.5, 0.44, 0.5), {"crack_amount": 0.5, "crack_scale": 0.9, "rim_strength": 0.1})
	add_box(self, Vector3(27.0, 0.8, 0.45), Vector3(-15.5, 0.4, -5.75), parapet)
	add_box(self, Vector3(24.0, 0.8, 0.45), Vector3(18.0, 0.4, -5.75), parapet)
	add_box(self, Vector3(1.2, 0.55, 0.45), Vector3(-1.4, 0.27, -5.75), parapet, Vector3(0, 0, 12))
	add_box(self, Vector3(0.9, 0.35, 0.5), Vector3(5.2, 0.17, -5.7), parapet, Vector3(0, 8, -18))
	# chunks hanging off the broken edge
	for i in 4:
		var cx := _rng.randf_range(-1.0, 5.6)
		add_box(self, Vector3(_rng.randf_range(0.6, 1.4), _rng.randf_range(0.3, 0.7), _rng.randf_range(0.5, 1.0)),
			Vector3(cx, _rng.randf_range(-0.6, -0.1), -6.0 - _rng.randf_range(0.0, 0.5)), dark_concrete,
			Vector3(_rng.randf_range(-35, 35), _rng.randf_range(-30, 30), _rng.randf_range(-25, 25)))
	var rebar := ComicMat.stage(Color(0.62, 0.3, 0.16), {"outline": 0.008, "specular_strength": 0.5})
	for i in 8:
		var rx := _rng.randf_range(-2.0, 6.2)
		var bend := Vector3(_rng.randf_range(-70, 15), _rng.randf_range(-20, 20), _rng.randf_range(-35, 35))
		add_cylinder(self, 0.035, _rng.randf_range(0.8, 1.7), Vector3(rx, 0.15, -5.75), rebar, bend, -1.0, 5)
	# extra rebar from cracks near both guardrails
	for sx in [-1.0, 1.0]:
		for i in 2:
			add_cylinder(self, 0.03, _rng.randf_range(0.5, 1.0), Vector3(sx * (12.5 + i * 0.35), 0.2, -4.6 + i * 0.4),
				rebar, Vector3(_rng.randf_range(-30, 30), 0, _rng.randf_range(-40, 40)), -1.0, 5)
		add_box(self, Vector3(1.4, 0.25, 1.0), Vector3(sx * 12.8, 0.05, -4.4), dark_concrete, Vector3(8, 20, -10))

	# foreground rubble (kept low: < 0.6m)
	var rubble := ComicMat.stage(Color(0.5, 0.44, 0.5), {"crack_amount": 0.4, "crack_scale": 1.5})
	for i in 6:
		var fx := _rng.randf_range(-18.0, 18.0)
		if absf(fx) < 3.0:
			fx += 6.0 * signf(fx + 0.01)
		add_box(self, Vector3(_rng.randf_range(0.25, 0.7), _rng.randf_range(0.12, 0.35), _rng.randf_range(0.25, 0.6)),
			Vector3(fx, 0.08, _rng.randf_range(2.4, 4.2)), rubble,
			Vector3(_rng.randf_range(-20, 20), _rng.randf_range(0, 90), _rng.randf_range(-20, 20)))
	# a bent pipe lying in the foreground
	var pipe := ComicMat.stage(Color(0.3, 0.55, 0.6), {"outline": 0.012, "specular_strength": 0.6})
	add_cylinder(self, 0.14, 3.2, Vector3(-13.5, 0.14, 3.0), pipe, Vector3(0, 25, 90), -1.0, 10)
	add_cylinder(self, 0.14, 1.6, Vector3(14.5, 0.14, 2.6), pipe, Vector3(0, -40, 90), -1.0, 10)


# ---------------------------------------------------------------- guardrails (destructible)
func _build_guardrails() -> void:
	var rail_mat := ComicMat.stage(Color(0.92, 0.6, 0.1), {"outline": 0.012, "specular_strength": 0.5, "specular_size": 0.3, "rim_strength": 0.2})
	var stripe_mat := ComicMat.stage(Color(0.07, 0.05, 0.08), {"outline": 0.0})
	var sections: Array = [Vector2(-5.2, -2.9), Vector2(-2.9, -0.6), Vector2(-0.6, 1.4)]
	for side in [-1.0, 1.0]:
		var x: float = side * 10.95
		for s in sections:
			var sec: Vector2 = s
			var zc := (sec.x + sec.y) * 0.5
			var zl := sec.y - sec.x
			var node := Node3D.new()
			node.position = Vector3(x, 0, zc)
			add_child(node)
			for pz in [-zl * 0.5 + 0.08, zl * 0.5 - 0.08]:
				var pzf: float = pz
				add_cylinder(node, 0.06, 1.15, Vector3(0, 0.575, pzf), rail_mat, Vector3.ZERO, -1.0, 8)
			add_cylinder(node, 0.05, zl, Vector3(0, 1.12, 0), rail_mat, Vector3(90, 0, 0), -1.0, 8)
			add_cylinder(node, 0.04, zl, Vector3(0, 0.6, 0), rail_mat, Vector3(90, 0, 0), -1.0, 8)
			# hazard kick-plate
			add_box(node, Vector3(0.05, 0.18, zl - 0.2), Vector3(0, 0.12, 0), stripe_mat)
			add_destructible(node, 1.6, Color(1.0, 0.72, 0.12))


# ---------------------------------------------------------------- rooftop props
func _build_rooftop_props() -> void:
	var ac_body := ComicMat.stage(Color(0.42, 0.52, 0.6), {"specular_strength": 0.3, "rim_strength": 0.1})
	var ac_dark := ComicMat.stage(Color(0.14, 0.13, 0.18))
	var fan_mat := ComicMat.stage(Color(0.35, 0.36, 0.42), {"outline": 0.006})
	for p in [Vector3(-7.6, 0, -4.5), Vector3(-5.6, 0, -4.7), Vector3(8.2, 0, -4.4), Vector3(15.5, 0, -2.8)]:
		var pos: Vector3 = p
		var root := Node3D.new()
		root.position = pos
		root.rotation_degrees = Vector3(0, _rng.randf_range(-12, 12), 0)
		add_child(root)
		add_box(root, Vector3(1.7, 1.05, 1.25), Vector3(0, 0.525, 0), ac_body)
		add_box(root, Vector3(1.5, 0.5, 0.05), Vector3(0, 0.45, 0.63), ac_dark)
		add_cylinder(root, 0.5, 0.06, Vector3(0, 1.08, 0), ac_dark, Vector3.ZERO, -1.0, 16)
		var fan := Node3D.new()
		fan.position = Vector3(0, 1.12, 0)
		root.add_child(fan)
		add_box(fan, Vector3(0.9, 0.02, 0.14), Vector3.ZERO, fan_mat, Vector3(0, 0, 8))
		add_box(fan, Vector3(0.14, 0.02, 0.9), Vector3.ZERO, fan_mat, Vector3(8, 0, 0))
		_fans.append(fan)

	# mushroom vents + duct
	var vent := ComicMat.stage(Color(0.55, 0.55, 0.58), {"specular_strength": 0.4, "rim_strength": 0.1})
	for p in [Vector3(-3.2, 0, -4.9), Vector3(3.0, 0, -5.0), Vector3(11.8, 0, -4.0), Vector3(-12.2, 0, -3.4)]:
		var pos: Vector3 = p
		add_cylinder(self, 0.18, 0.9, pos + Vector3(0, 0.45, 0), vent, Vector3.ZERO, -1.0, 10)
		add_cylinder(self, 0.42, 0.18, pos + Vector3(0, 0.98, 0), vent, Vector3.ZERO, 0.12, 12)
	var duct := ComicMat.stage(Color(0.45, 0.5, 0.56), {"specular_strength": 0.4, "rim_strength": 0.1})
	add_box(self, Vector3(4.5, 0.6, 0.6), Vector3(-9.5, 0.3, -5.1), duct)
	add_box(self, Vector3(0.6, 1.6, 0.6), Vector3(-11.6, 0.8, -5.1), duct)
	add_box(self, Vector3(0.8, 0.25, 0.8), Vector3(-11.6, 1.7, -5.1), ac_dark)

	# stair-access hut with a flickering work light
	var hut := ComicMat.stage(Color(0.72, 0.5, 0.45), {"crack_amount": 0.4, "crack_scale": 1.1})
	add_box(self, Vector3(4.2, 3.0, 3.0), Vector3(19.0, 1.5, -3.6), hut)
	add_box(self, Vector3(4.6, 0.25, 3.4), Vector3(19.0, 3.12, -3.6), ac_dark)
	add_box(self, Vector3(1.1, 2.0, 0.08), Vector3(17.8, 1.0, -2.08), ComicMat.stage(Color(0.2, 0.35, 0.42)))
	var lamp := add_sphere(self, 0.14, Vector3(17.8, 2.3, -2.0), ComicMat.flat(Color(1.0, 0.85, 0.5), 3.0))
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hl := add_omni(Vector3(17.8, 2.2, -1.6), Color(1.0, 0.75, 0.45), 1.0, 2.6)
	add_flicker(hl, 1.0, 11.0, 0.6, true)

	# water tower
	_water_tower(Vector3(-15.5, 0, -4.2), 1.0)

	# antenna mast with blinking beacon
	var mast := ComicMat.stage(Color(0.82, 0.18, 0.15), {"outline": 0.008})
	add_cylinder(self, 0.08, 7.0, Vector3(22.5, 3.5, -4.8), mast, Vector3.ZERO, 0.03, 6)
	for i in 3:
		add_box(self, Vector3(1.2 - i * 0.3, 0.05, 0.05), Vector3(22.5, 2.5 + i * 1.6, -4.8), mast)
	var bmat := ComicMat.flat(Color(1, 0.15, 0.1), 4.0)
	var beacon := add_sphere(self, 0.16, Vector3(22.5, 7.1, -4.8), bmat)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blinkers.append({"mat": bmat, "color": Color(1, 0.15, 0.1), "speed": 2.2, "seed": 0.0})


func _water_tower(base: Vector3, s: float) -> void:
	var wood := ComicMat.stage(Color(0.66, 0.36, 0.2), {"crack_amount": 0.3, "crack_scale": 2.0})
	var iron := ComicMat.stage(Color(0.2, 0.18, 0.22), {"outline": 0.01})
	var root := Node3D.new()
	root.position = base
	root.scale = Vector3.ONE * s
	add_child(root)
	for lx in [-1.1, 1.1]:
		for lz in [-1.1, 1.1]:
			var lxf: float = lx
			var lzf: float = lz
			add_cylinder(root, 0.1, 4.2, Vector3(lxf, 2.1, lzf), iron, Vector3(lzf * -4.0, 0, lxf * 4.0), -1.0, 6)
	add_box(root, Vector3(2.4, 0.08, 0.08), Vector3(0, 1.6, -1.1), iron, Vector3(0, 0, 32))
	add_box(root, Vector3(2.4, 0.08, 0.08), Vector3(0, 1.6, 1.1), iron, Vector3(0, 0, -32))
	add_box(root, Vector3(2.6, 0.18, 2.6), Vector3(0, 4.2, 0), iron)
	add_cylinder(root, 1.6, 3.0, Vector3(0, 5.8, 0), wood, Vector3.ZERO, -1.0, 18)
	for by in [4.7, 5.8, 6.9]:
		var byf: float = by
		add_cylinder(root, 1.63, 0.1, Vector3(0, byf, 0), iron, Vector3.ZERO, -1.0, 18)
	add_cylinder(root, 1.75, 1.1, Vector3(0, 7.85, 0), ComicMat.stage(Color(0.5, 0.24, 0.16)), Vector3.ZERO, 0.08, 18)
	add_box(root, Vector3(0.06, 4.4, 0.4), Vector3(1.62, 5.0, 0.3), iron)


# ---------------------------------------------------------------- city
func _building(parent: Node3D, x: float, z: float, w: float, d: float, top: float, color: Color,
		lit: float, win_col: Color, broken: bool, grid: Vector2, detail: bool = true) -> void:
	var bottom := -70.0
	var h := top - bottom
	var mat := ComicMat.stage(color, {
		"window_amount": 1.0, "window_grid": grid, "window_lit_ratio": lit,
		"window_seed": float(_rng.randi_range(0, 999)), "window_color": win_col,
		"outline": 0.03, "rim_strength": 0.6,
	})
	add_box(parent, Vector3(w, h, d), Vector3(x, bottom + h * 0.5, z), mat)
	var roof := ComicMat.stage(color.darkened(0.35), {"outline": 0.03})
	if not detail:
		# distant silhouettes: a single sheared slab or a roof cap is enough
		if broken:
			add_box(parent, Vector3(w * 0.6, 5.0, d * 0.8), Vector3(x + w * 0.15, top + 1.0, z), mat,
				Vector3(0, 0, _rng.randf_range(-30, 30)))
		else:
			add_box(parent, Vector3(w + 0.6, 0.8, d + 0.6), Vector3(x, top + 0.4, z), roof)
		return
	if broken:
		# jagged, sheared top: tilted slabs, stubs and exposed girders
		var n := _rng.randi_range(2, 3)
		for i in n:
			var bw := w * _rng.randf_range(0.25, 0.5)
			var bh := _rng.randf_range(2.0, 6.0)
			var bx := x + _rng.randf_range(-w * 0.35, w * 0.35)
			add_box(parent, Vector3(bw, bh, d * _rng.randf_range(0.5, 0.95)), Vector3(bx, top + bh * 0.3, z),
				mat, Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-28, 28)))
		var girder := ComicMat.stage(Color(0.25, 0.12, 0.1), {"outline": 0.02})
		for i in 2:
			add_box(parent, Vector3(0.35, _rng.randf_range(4.0, 8.0), 0.35),
				Vector3(x + _rng.randf_range(-w * 0.4, w * 0.4), top + 2.5, z + d * 0.3),
				girder, Vector3(0, 0, _rng.randf_range(-35, 35)))
	else:
		add_box(parent, Vector3(w + 0.6, 0.8, d + 0.6), Vector3(x, top + 0.4, z), roof)
		if _rng.randf() < 0.6:
			add_box(parent, Vector3(w * 0.4, 2.5, d * 0.4), Vector3(x + w * 0.15, top + 2.0, z - d * 0.25), roof)
		if _rng.randf() < 0.5:
			add_cylinder(parent, 0.15, 6.0, Vector3(x - w * 0.25, top + 3.5, z - d * 0.3), roof, Vector3.ZERO, 0.05, 5)


func _smoke(pos: Vector3, scale_f: float, amount: int) -> void:
	if preview_mode:
		amount = int(amount * 0.4)
	var p := add_particles(pos, "mist", {
		"amount": amount, "extents": Vector3(0.9, 0.4, 0.9) * scale_f,
		"color": Color(0.2, 0.1, 0.17, 0.9), "lifetime": 10.0, "size": 0.6 * scale_f,
	})
	p.gravity = Vector3(0.3, 0.2, 0) * scale_f
	p.initial_velocity_min = 1.0 * scale_f
	p.initial_velocity_max = 1.8 * scale_f
	p.spread = 8.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.3))
	c.add_point(Vector2(1, 1.7))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fire(pos: Vector3, scale_f: float) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var outer := ComicMat.energy(Color(1.0, 0.35, 0.05), 1.5, Color(1.0, 0.8, 0.3))
	var inner := ComicMat.energy(Color(1.0, 0.6, 0.12), 1.7, Color(1.0, 0.95, 0.6))
	for i in 3:
		var fl := add_cylinder(root, 0.9 * scale_f, 3.2 * scale_f, Vector3((i - 1) * 0.9 * scale_f, 1.4 * scale_f, 0),
			outer if i != 1 else inner, Vector3(0, 0, (i - 1) * -12.0), 0.0, 8)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fires.append({"node": root, "seed": _rng.randf() * 10.0})
	# keep the glow local: cel lighting thresholds attenuation, so a long
	# range would flood the fight floor with full-strength orange.
	var l := add_omni(pos + Vector3(0, 2.0 * scale_f, 2.0), Color(1.0, 0.45, 0.15), 2.2, 7.0 * scale_f)
	add_flicker(l, 2.2, 9.0, 0.35)


func _build_city() -> void:
	var near_pal: Array = [Color(0.22, 0.18, 0.34), Color(0.14, 0.24, 0.34), Color(0.38, 0.18, 0.22), Color(0.16, 0.28, 0.3), Color(0.3, 0.22, 0.36)]
	var mid_pal: Array = [Color(0.24, 0.17, 0.36), Color(0.32, 0.18, 0.3), Color(0.17, 0.2, 0.36)]
	var far_pal: Array = [Color(0.4, 0.2, 0.34), Color(0.46, 0.24, 0.34), Color(0.34, 0.2, 0.4)]
	var warm := Color(1.0, 0.8, 0.42)
	var cool := Color(0.5, 0.9, 1.0)

	# near layer - neighbouring rooftops; low in the middle (open view to the
	# skyline), taller at the sides to frame the shot.
	var near := Node3D.new()
	add_child(near)
	for dd in NEAR_DEFS:
		var dv: Array = dd
		var c: Color = near_pal[_rng.randi_range(0, near_pal.size() - 1)]
		_building(near, dv[0], dv[1], dv[2], dv[3], dv[4], c, 0.32, warm if _rng.randf() < 0.7 else cool, dv[5], Vector2(1.3, 1.6))
	_smoke(Vector3(-33, 8, -16), 1.2, 40)
	_fire(Vector3(-33, 6.0, -12.6), 1.0)
	_smoke(Vector3(-2.5, -0.5, -22), 1.0, 34)
	_fire(Vector3(-2.5, -1.4, -18.5), 0.8)
	_smoke(Vector3(34, 10, -16), 1.1, 36)
	_fire(Vector3(34, 9.0, -12.6), 0.8)

	# mid layer - towers, gentle parallax
	var mid := Node3D.new()
	add_child(mid)
	for i in 14:
		var x := -72.0 + i * 11.0 + _rng.randf_range(-3.0, 3.0)
		var z := _rng.randf_range(-36.0, -48.0)
		var side := clampf(absf(x) / 40.0, 0.0, 1.0)
		var top := _rng.randf_range(-1.0, 6.0) + side * _rng.randf_range(6.0, 16.0)
		var c: Color = mid_pal[_rng.randi_range(0, mid_pal.size() - 1)]
		var broken := _rng.randf() < 0.4
		_building(mid, x, z, _rng.randf_range(7.0, 11.0), _rng.randf_range(7.0, 10.0), top, c, 0.3,
			warm if _rng.randf() < 0.6 else cool, broken, Vector2(1.7, 2.1))
		if broken and _rng.randf() < 0.7:
			_smoke(Vector3(x, top + 2.0, z), 2.0, 30)
	add_parallax(mid, 0.3)

	# far layer - dense skyline silhouettes, stronger parallax
	var far := Node3D.new()
	add_child(far)
	for i in 20:
		var x := -110.0 + i * 11.5 + _rng.randf_range(-3.0, 3.0)
		var z := _rng.randf_range(-74.0, -94.0)
		var top := _rng.randf_range(-2.0, 12.0) + (24.0 if _rng.randf() < 0.3 else 0.0)
		var c: Color = far_pal[_rng.randi_range(0, far_pal.size() - 1)]
		_building(far, x, z, _rng.randf_range(8.0, 14.0), 8.0, top, c, 0.22, warm, _rng.randf() < 0.3, Vector2(2.4, 3.0), false)
	add_parallax(far, 0.55)
	# giant smoke plumes on the horizon
	for p in [Vector3(-52, 6, -82), Vector3(24, 10, -86), Vector3(72, 4, -84)]:
		_smoke(p, 2.4, 30)


# ---------------------------------------------------------------- neon billboards
## Billboard sits on a roof: base_y = roof top, it is raised on struts.
func _billboard(x: float, base_y: float, z: float, rot_y: float, text: String, color: Color, w: float, h: float, px: int) -> void:
	var pos := Vector3(x, base_y + 1.8 + h * 0.5, z)
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(root)
	var backing := ComicMat.stage(Color(0.09, 0.06, 0.12), {"outline": 0.03})
	add_box(root, Vector3(w, h, 0.4), Vector3.ZERO, backing)
	var strut := ComicMat.stage(Color(0.2, 0.17, 0.22), {"outline": 0.02})
	for sx in [-w * 0.35, w * 0.35]:
		var sxf: float = sx
		add_box(root, Vector3(0.3, 2.4, 0.3), Vector3(sxf, -h * 0.5 - 1.1, -0.1), strut)
	var frame := ComicMat.flat(color, 2.6)
	var t := 0.22
	var f1 := add_box(root, Vector3(w, t, 0.1), Vector3(0, h * 0.5 - t, 0.24), frame)
	var f2 := add_box(root, Vector3(w, t, 0.1), Vector3(0, -h * 0.5 + t, 0.24), frame)
	var f3 := add_box(root, Vector3(t, h, 0.1), Vector3(-w * 0.5 + t, 0, 0.24), frame)
	var f4 := add_box(root, Vector3(t, h, 0.1), Vector3(w * 0.5 - t, 0, 0.24), frame)
	for f in [f1, f2, f3, f4]:
		(f as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lbl := add_label(root, text, Vector3(0, 0, 0.3), Color(color.r * 1.5, color.g * 1.5, color.b * 1.5), px, Color(0.05, 0.02, 0.08))
	var lgt := add_omni(pos + root.basis * Vector3(0, 0, 1.6), color, 1.8, minf(6.0, absf(z) - 8.0))
	add_flicker(lgt, 1.8, _rng.randf_range(3.0, 9.0), 0.95, true)
	var fl: Dictionary = _flickers[_flickers.size() - 1]
	_neons.append({"label": lbl, "mat": frame, "color": color, "speed": fl["speed"], "seed": fl["seed"]})


func _build_billboards() -> void:
	_billboard(-21.0, 3.0, -16.4, 8.0, "KAIJU COLA", Color(1.0, 0.2, 0.45), 11.0, 3.4, 290)
	_billboard(-10.5, -0.6, -15.7, 4.0, "NEO RAMEN", Color(1.0, 0.72, 0.15), 7.0, 2.4, 210)
	_billboard(11.5, 0.2, -16.7, -6.0, "ZAPTRONIX", Color(0.2, 0.95, 1.0), 9.0, 2.8, 250)
	_billboard(22.0, 4.0, -17.8, -12.0, "HOTEL NOVA", Color(0.75, 0.35, 1.0), 9.0, 2.9, 250)
	_billboard(-46.0, 13.0, -44.0, 12.0, "MEGABYTE", Color(0.35, 1.0, 0.45), 15.0, 4.6, 480)


# ---------------------------------------------------------------- helicopters
func _helicopter(body_col: Color, stripe_col: Color, tag: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var body := ComicMat.stage(body_col, {"outline": 0.03, "specular_strength": 0.7, "specular_size": 0.35})
	var stripe := ComicMat.stage(stripe_col, {"outline": 0.0})
	var dark := ComicMat.stage(Color(0.08, 0.07, 0.1), {"outline": 0.02})
	var glass := ComicMat.stage(Color(0.35, 0.75, 0.95), {"outline": 0.0, "specular_strength": 1.2, "specular_size": 0.5})
	add_sphere(root, 1.0, Vector3.ZERO, body, Vector3(1.9, 0.95, 1.05))
	add_sphere(root, 0.75, Vector3(0.95, 0.12, 0), glass, Vector3(1.1, 0.75, 0.95))
	add_box(root, Vector3(2.6, 0.22, 2.08), Vector3(-0.2, -0.05, 0), stripe)
	add_cylinder(root, 0.32, 4.2, Vector3(-3.4, 0.25, 0), body, Vector3(0, 0, 90), 0.14, 10)
	add_box(root, Vector3(0.9, 1.4, 0.12), Vector3(-5.4, 0.85, 0), body, Vector3(0, 0, -18))
	add_box(root, Vector3(0.12, 0.08, 1.4), Vector3(-5.0, 0.3, 0), body)
	for sz in [-0.75, 0.75]:
		var szf: float = sz
		add_box(root, Vector3(3.0, 0.1, 0.12), Vector3(0, -1.15, szf), dark)
	add_cylinder(root, 0.12, 0.5, Vector3(0, 1.05, 0), dark, Vector3.ZERO, -1.0, 6)
	var rotor := Node3D.new()
	rotor.position = Vector3(0, 1.3, 0)
	root.add_child(rotor)
	add_box(rotor, Vector3(10.0, 0.05, 0.32), Vector3.ZERO, dark)
	add_box(rotor, Vector3(0.32, 0.05, 10.0), Vector3.ZERO, dark)
	var blur := add_cylinder(rotor, 5.0, 0.02, Vector3(0, -0.02, 0), ComicMat.flat(Color(0.12, 0.1, 0.16, 0.22), 0.0, true), Vector3.ZERO, -1.0, 32)
	blur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tail_rotor := Node3D.new()
	tail_rotor.position = Vector3(-5.45, 0.9, 0.16)
	root.add_child(tail_rotor)
	add_box(tail_rotor, Vector3(1.5, 0.12, 0.03), Vector3.ZERO, dark)
	add_box(tail_rotor, Vector3(0.12, 1.5, 0.03), Vector3.ZERO, dark)
	var lbl := add_label(root, tag, Vector3(-1.6, 0.25, 0.42), Color(1, 1, 1), 64, Color(0.02, 0.02, 0.04), Vector3(0, 0, 0))
	lbl.pixel_size = 0.012
	# nav lights
	var red := ComicMat.flat(Color(1, 0.1, 0.1), 4.0)
	var grn := ComicMat.flat(Color(0.2, 1, 0.3), 4.0)
	var rl := add_sphere(root, 0.12, Vector3(-5.6, 1.55, 0), red)
	var gl := add_sphere(root, 0.1, Vector3(0.3, -0.5, 1.05), grn)
	rl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blinkers.append({"mat": red, "color": Color(1, 0.1, 0.1), "speed": 3.0, "seed": _rng.randf() * 6.0})
	# searchlight: pivot whose -Y is the beam axis
	var beam := Node3D.new()
	beam.position = Vector3(1.3, -0.75, 0)
	root.add_child(beam)
	add_sphere(beam, 0.22, Vector3.ZERO, dark)
	var cone_mat := ComicMat.energy(Color(1.0, 0.92, 0.6), 0.28)
	cone_mat.set_shader_parameter("core_size", 0.0)
	cone_mat.set_shader_parameter("scroll_speed", 0.6)
	var cone := add_cylinder(beam, 3.4, 30.0, Vector3(0, -15.0, 0), cone_mat, Vector3.ZERO, 0.18, 20)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sp := SpotLight3D.new()
	sp.light_color = Color(1.0, 0.92, 0.7)
	sp.light_energy = 3.5
	sp.spot_range = 50.0
	sp.spot_angle = 9.0
	sp.rotation_degrees = Vector3(-90, 0, 0)
	beam.add_child(sp)
	return {"node": root, "rotor": rotor, "tail_rotor": tail_rotor, "beam": beam}


func _build_helicopters() -> void:
	var h1 := _helicopter(Color(0.15, 0.2, 0.42), Color(1.0, 0.85, 0.15), "SKY-9")
	h1["speed"] = 3.4
	h1["range"] = 52.0
	h1["phase"] = 34.0
	h1["y"] = 10.5
	h1["z"] = -27.0
	h1["seed"] = 0.0
	_helis.append(h1)
	var h2 := _helicopter(Color(0.85, 0.85, 0.82), Color(0.9, 0.15, 0.15), "MCPD")
	h2["speed"] = -2.6
	h2["range"] = 70.0
	h2["phase"] = 52.0
	h2["y"] = 17.0
	h2["z"] = -48.0
	h2["seed"] = 2.7
	_helis.append(h2)
	_update_helis(0.0)


func _update_helis(delta: float) -> void:
	for hh in _helis:
		var h: Dictionary = hh
		var node: Node3D = h["node"]
		var spd: float = h["speed"]
		var rg: float = h["range"]
		var ph: float = h["phase"]
		var sd: float = h["seed"]
		var y: float = h["y"]
		var z: float = h["z"]
		var travel := fposmod(ph + time * absf(spd), rg * 2.0)
		var x := -rg + travel if spd > 0.0 else rg - travel
		node.position = Vector3(x, y + sin(time * 0.9 + sd) * 0.6, z + sin(time * 0.35 + sd) * 2.0)
		var dir_yaw := 0.0 if spd > 0.0 else 180.0
		node.rotation_degrees = Vector3(sin(time * 0.6 + sd) * 3.0, dir_yaw + sin(time * 0.3 + sd) * 8.0, -7.0)
		var rotor: Node3D = h["rotor"]
		rotor.rotate_y(delta * 26.0)
		var tr: Node3D = h["tail_rotor"]
		tr.rotate_z(delta * 34.0)
		var beam: Node3D = h["beam"]
		beam.rotation_degrees = Vector3(sin(time * 0.7 + sd) * 14.0 + 16.0, 0, sin(time * 0.45 + sd * 2.0) * 34.0)


# ---------------------------------------------------------------- particles
func _build_particles() -> void:
	var amt_scale := 0.4 if preview_mode else 1.0
	add_particles(Vector3(0, 4.5, -1.0), "ash", {
		"amount": int(150 * amt_scale), "extents": Vector3(20, 5, 6),
		"color": Color(0.55, 0.5, 0.55, 0.9), "lifetime": 7.0, "size": 0.07,
	})
	var emb := add_particles(Vector3(0, -1.5, -6.0), "embers", {
		"amount": int(110 * amt_scale), "extents": Vector3(22, 1.5, 3),
		"color": Color(1.0, 0.55, 0.15), "lifetime": 6.0, "size": 0.07,
	})
	emb.gravity = Vector3(0.6, 1.1, 0.4)
	add_particles(Vector3(0, 6.0, -14.0), "embers", {
		"amount": int(70 * amt_scale), "extents": Vector3(30, 6, 4),
		"color": Color(1.0, 0.45, 0.1), "lifetime": 5.0, "size": 0.12,
	})


# ---------------------------------------------------------------- animation
func update_stage(delta: float) -> void:
	_update_helis(delta)
	for f in _fans:
		(f as Node3D).rotate_y(delta * 9.0)
	for ff in _fires:
		var fd: Dictionary = ff
		var n: Node3D = fd["node"]
		var sd: float = fd["seed"]
		var k := 1.0 + sin(time * 13.0 + sd) * 0.12 + sin(time * 29.0 + sd * 2.0) * 0.08
		n.scale = Vector3(1.0 + (k - 1.0) * 0.5, k, 1.0)
	for nn in _neons:
		var nd: Dictionary = nn
		var s: float = nd["speed"]
		var sd: float = nd["seed"]
		var on := sin(time * s + sd) > -0.7
		var c: Color = nd["color"]
		var lbl: Label3D = nd["label"]
		var m: StandardMaterial3D = nd["mat"]
		if on:
			lbl.modulate = Color(c.r * 1.5, c.g * 1.5, c.b * 1.5)
			m.albedo_color = Color(c.r * 2.6, c.g * 2.6, c.b * 2.6)
		else:
			lbl.modulate = Color(c.r * 0.22, c.g * 0.22, c.b * 0.22)
			m.albedo_color = Color(c.r * 0.25, c.g * 0.25, c.b * 0.25)
	for bb in _blinkers:
		var bd: Dictionary = bb
		var bs: float = bd["speed"]
		var bsd: float = bd["seed"]
		var bc: Color = bd["color"]
		var bm: StandardMaterial3D = bd["mat"]
		var lit := fposmod(time * bs + bsd, 2.0) < 0.35
		var e := 4.0 if lit else 0.3
		bm.albedo_color = Color(bc.r * e, bc.g * e, bc.b * e)
