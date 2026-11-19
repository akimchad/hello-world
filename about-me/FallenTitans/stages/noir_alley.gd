extends StageBase
## RAIN-SLICKED NOIR ALLEY - wet asphalt between brick tenements laced with
## zig-zag fire escapes, buzzing red/cyan neon spilling across puddles, steam
## vents, drifting newspapers and heavy rain. Through the gap at the back a
## stone overlook opens onto towering gothic spires, gargoyles and a hunched
## winged shinigami silhouetted against a giant comic-book moon.

const BRICK := Color(0.36, 0.15, 0.12)
const BRICK_DARK := Color(0.2, 0.1, 0.11)
const CONCRETE := Color(0.2, 0.19, 0.25)
const IRON := Color(0.09, 0.09, 0.12)
const NEON_RED := Color(1.0, 0.12, 0.22)
const NEON_CYAN := Color(0.1, 0.9, 1.0)
const WALL_Z := -8.0
const GAP_L := -4.5
const GAP_R := 5.0
const RAIL_Z := -12.6

var _brick: ShaderMaterial
var _brick_dark: ShaderMaterial
var _concrete: ShaderMaterial
var _iron: ShaderMaterial
var _sil: StandardMaterial3D
var _iron_xf: Array[Transform3D] = []
var _signs: Array = []      # [{light, base, nodes:Array, label}]
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	stage_title = "RAIN-SLICKED NOIR ALLEY"
	bounds_x = 10.5


func build() -> void:
	_rng.seed = 1947
	setup_environment({
		"bg_color": Color(0.02, 0.02, 0.05),
		"ambient_color": Color(0.24, 0.2, 0.48),
		"ambient_energy": 0.38,
		"glow_intensity": 1.0,
		"glow_bloom": 0.04,
		"ssr": not preview_mode,
		"ssao": true,
		"saturation": 1.2,
		"contrast": 1.15,
	})
	# cool moonlight key, deep-blue fill, sharp cyan-white rim from the moon side
	setup_three_point(Color(0.66, 0.64, 0.95), 0.34, Color(0.25, 0.3, 0.85), 0.16,
			Color(0.65, 0.9, 1.0), 0.85, Vector3(-48, -24, 0))

	_brick = ComicMat.stage(BRICK, {"window_amount": 1.0, "window_grid": Vector2(1.8, 1.6),
			"window_color": Color(1.0, 0.72, 0.38), "window_lit_ratio": 0.32, "window_seed": 3.0,
			"crack_amount": 0.12, "crack_scale": 0.8, "rim_strength": 0.0})
	_brick_dark = ComicMat.stage(BRICK_DARK, {"rim_strength": 0.1})
	_concrete = ComicMat.stage(CONCRETE, {"crack_amount": 0.2, "crack_scale": 0.9, "rim_strength": 0.0})
	_iron = ComicMat.stage(IRON, {"specular_strength": 0.6, "rim_strength": 0.6, "outline": 0.006})
	_sil = ComicMat.flat(Color(0.03, 0.02, 0.065))

	_build_ground()
	_build_buildings()
	_build_fire_escapes()
	_build_signs()
	_build_street_props()
	_build_overlook()
	_build_skyline()
	_build_weather()
	_flush_iron()


# ---------------------------------------------------------------- helpers
func _basis_y_to(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var ref := Vector3(0, 0, 1)
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3(1, 0, 0)
	var x := ref.cross(y).normalized()
	var zz := x.cross(y)
	return Basis(x, y, zz)


## Thin iron bar between two points (batched into one multimesh).
func _bar(a: Vector3, b: Vector3, t: float) -> void:
	var d := b - a
	var bs := _basis_y_to(d) * Basis.from_scale(Vector3(t, d.length(), t))
	_iron_xf.append(Transform3D(bs, (a + b) * 0.5))


func _slab(center: Vector3, size: Vector3) -> void:
	_iron_xf.append(Transform3D(Basis.from_scale(size), center))


func _flush_iron() -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = _iron_xf.size()
	for i in _iron_xf.size():
		mm.set_instance_transform(i, _iron_xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Ironwork"
	mmi.multimesh = mm
	mmi.material_override = _iron
	add_child(mmi)


func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var pm := PrismMesh.new()
	pm.size = size
	return add_mesh(parent, pm, pos, mat, rot)


func _cone(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, segs: int = 4) -> MeshInstance3D:
	return add_cylinder(parent, r, h, pos, mat, rot, 0.0, segs)


# ---------------------------------------------------------------- ground
func _build_ground() -> void:
	var asphalt := ComicMat.stage(Color(0.12, 0.12, 0.16), {"wetness": 0.85, "rim_strength": 0.0,
			"specular_strength": 0.0, "outline": 0.0})
	add_box(self, Vector3(76, 1, 15.2), Vector3(0, -0.5, -1.6), asphalt)
	add_box(self, Vector3(GAP_R - GAP_L + 0.4, 1, 5.0), Vector3((GAP_L + GAP_R) * 0.5, -0.5, -10.6), asphalt)
	# raised sidewalk curb along the building fronts
	var curb := ComicMat.stage(Color(0.22, 0.21, 0.27), {"wetness": 0.6, "rim_strength": 0.0, "outline": 0.012})
	add_box(self, Vector3(31.5, 0.16, 1.4), Vector3(-20.25, 0.08, WALL_Z + 0.7), curb)
	add_box(self, Vector3(31.0, 0.16, 1.4), Vector3(20.5, 0.08, WALL_Z + 0.7), curb)
	# reflective puddles (dark mirrors for the neon via SSR)
	var pud := ComicMat.water({"deep_color": Color(0.03, 0.03, 0.08), "shallow_color": Color(0.1, 0.08, 0.22),
			"foam_color": Color(0.45, 0.7, 0.95), "reflect_color": Color(0.35, 0.12, 0.4),
			"flow_dir": Vector2(1.0, 0.3), "flow_speed": 0.12, "band_scale": 3.0, "foam_amount": 0.08,
			"wave_height": 0.0, "reflect_amount": 0.35, "emission_boost": 0.25})
	var puddles := [
		[Vector3(-6.2, 0, -3.2), Vector2(2.4, 1.0)], [Vector3(-1.0, 0, -5.4), Vector2(1.6, 0.7)],
		[Vector3(3.6, 0, -2.6), Vector2(2.8, 1.1)], [Vector3(8.2, 0, -4.8), Vector2(1.8, 0.8)],
		[Vector3(1.4, 0, 2.6), Vector2(2.2, 0.9)], [Vector3(-9.6, 0, 1.6), Vector2(1.7, 0.7)],
		[Vector3(12.8, 0, 0.4), Vector2(2.0, 0.8)], [Vector3(0.6, 0, -10.4), Vector2(2.2, 0.9)],
	]
	for p in puddles:
		var c: Vector3 = p[0]
		var s: Vector2 = p[1]
		var mi := add_cylinder(self, 1.0, 0.012, c + Vector3(0, 0.006, 0), pud, Vector3(0, _rng.randf_range(-20, 20), 0), -1.0, 20)
		mi.scale = Vector3(s.x, 1.0, s.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- buildings
func _build_buildings() -> void:
	var lw := GAP_L + 36.0
	var rw := 36.0 - GAP_R
	# upper floors (windowed brick) and ground-floor storefront base
	add_box(self, Vector3(lw, 15.0, 8.0), Vector3(GAP_L - lw * 0.5, 3.2 + 7.5, WALL_Z - 4.0), _brick)
	add_box(self, Vector3(rw, 17.0, 8.0), Vector3(GAP_R + rw * 0.5, 3.2 + 8.5, WALL_Z - 4.0), _brick)
	add_box(self, Vector3(lw, 3.2, 8.2), Vector3(GAP_L - lw * 0.5, 1.6, WALL_Z - 3.9), _concrete)
	add_box(self, Vector3(rw, 3.2, 8.2), Vector3(GAP_R + rw * 0.5, 1.6, WALL_Z - 3.9), _concrete)
	# cornices / string courses
	for y in [3.25, 9.6]:
		add_box(self, Vector3(lw, 0.3, 0.45), Vector3(GAP_L - lw * 0.5, y, WALL_Z + 0.12), _brick_dark)
		add_box(self, Vector3(rw, 0.3, 0.45), Vector3(GAP_R + rw * 0.5, y, WALL_Z + 0.12), _brick_dark)
	# pilasters for rhythm and inked depth
	for x in [-24.0, -17.5, -10.0, GAP_L + 0.3]:
		add_box(self, Vector3(0.6, 15.0, 0.4), Vector3(x, 10.7, WALL_Z + 0.1), _brick_dark)
	for x in [GAP_R - 0.3, 17.5, 24.0]:
		add_box(self, Vector3(0.6, 17.0, 0.4), Vector3(x, 11.7, WALL_Z + 0.1), _brick_dark)
	# drain pipes
	for x in [-16.2, 13.2]:
		add_cylinder(self, 0.07, 14.0, Vector3(x, 7.0, WALL_Z + 0.15), _iron, Vector3.ZERO, -1.0, 6)
	# storefronts
	var glass_warm := ComicMat.flat(Color(1.0, 0.62, 0.3), 1.3)
	var glass_cyan := ComicMat.flat(Color(0.25, 0.75, 0.85), 1.1)
	var door := ComicMat.flat(Color(0.02, 0.02, 0.035))
	# noodle bar (left)
	add_quad(self, Vector2(2.4, 1.5), Vector3(-13.6, 1.35, WALL_Z + 0.11), glass_cyan)
	add_box(self, Vector3(2.6, 0.12, 0.2), Vector3(-13.6, 2.15, WALL_Z + 0.15), _iron)
	add_box(self, Vector3(1.1, 2.3, 0.1), Vector3(-11.2, 1.15, WALL_Z + 0.06), door)
	add_box(self, Vector3(1.1, 2.3, 0.1), Vector3(-7.4, 1.15, WALL_Z + 0.06), door)
	var awning := ComicMat.stage(Color(0.7, 0.08, 0.12), {"outline": 0.014})
	add_box(self, Vector3(4.6, 0.12, 1.3), Vector3(-12.4, 2.75, WALL_Z + 0.55), awning, Vector3(-18, 0, 0))
	# all-night shop (right)
	add_quad(self, Vector2(3.0, 1.6), Vector3(10.6, 1.35, WALL_Z + 0.11), glass_warm)
	add_box(self, Vector3(3.2, 0.12, 0.2), Vector3(10.6, 2.2, WALL_Z + 0.15), _iron)
	add_box(self, Vector3(1.1, 2.3, 0.1), Vector3(7.6, 1.15, WALL_Z + 0.06), door)
	# AC units
	for p in [Vector3(-14.0, 5.4, WALL_Z + 0.35), Vector3(14.2, 4.6, WALL_Z + 0.35), Vector3(-20.0, 5.6, WALL_Z + 0.35)]:
		var v: Vector3 = p
		add_box(self, Vector3(0.9, 0.6, 0.6), v, ComicMat.stage(Color(0.45, 0.47, 0.52)))
		add_cylinder(self, 0.22, 0.04, v + Vector3(0, 0, 0.31), _iron, Vector3(90, 0, 0), -1.0, 12)


# ---------------------------------------------------------------- fire escapes
func _fire_escape(x0: float, x1: float, levels: Array, flip: bool) -> void:
	var zw := WALL_Z
	var zf := WALL_Z + 1.1
	for i in levels.size():
		var y: float = levels[i]
		_slab(Vector3((x0 + x1) * 0.5, y, (zw + zf) * 0.5), Vector3(x1 - x0, 0.07, zf - zw))
		for h in [0.5, 1.0]:
			_bar(Vector3(x0, y + h, zf), Vector3(x1, y + h, zf), 0.05)
			_bar(Vector3(x0, y + h, zw), Vector3(x0, y + h, zf), 0.05)
			_bar(Vector3(x1, y + h, zw), Vector3(x1, y + h, zf), 0.05)
		var n := int((x1 - x0) / 0.32)
		for k in n + 1:
			var bx := x0 + (x1 - x0) * float(k) / float(n)
			_bar(Vector3(bx, y, zf), Vector3(bx, y + 1.0, zf), 0.025)
		for bx in [x0 + 0.25, x1 - 0.25]:
			_bar(Vector3(bx, y - 0.9, zw), Vector3(bx, y, zf - 0.05), 0.06)
		# zig-zag stair to the next landing
		if i + 1 < levels.size():
			var y2: float = levels[i + 1]
			var going_right := (i % 2 == 0) != flip
			var sx0 := x0 + 0.5 if going_right else x1 - 0.5
			var sx1 := x1 - 1.2 if going_right else x0 + 1.2
			for zz in [zw + 0.25, zw + 0.85]:
				_bar(Vector3(sx0, y, zz), Vector3(sx1, y2, zz), 0.06)
			_bar(Vector3(sx0, y + 0.9, zw + 0.85), Vector3(sx1, y2 + 0.9, zw + 0.85), 0.04)
			var steps := 9
			for k in steps:
				var t := (float(k) + 0.5) / float(steps)
				var p := Vector3(lerpf(sx0, sx1, t), lerpf(y, y2, t), 0.0)
				_bar(Vector3(p.x, p.y, zw + 0.25), Vector3(p.x, p.y, zw + 0.85), 0.05)
	# drop ladder from the first landing
	var y0: float = levels[0]
	var lx := x0 + 0.5
	for dx in [-0.22, 0.22]:
		_bar(Vector3(lx + dx, 0.9, zf - 0.1), Vector3(lx + dx, y0 + 1.0, zf - 0.1), 0.045)
	var r := 0.95
	while r < y0:
		_bar(Vector3(lx - 0.22, r, zf - 0.1), Vector3(lx + 0.22, r, zf - 0.1), 0.035)
		r += 0.32


func _build_fire_escapes() -> void:
	_fire_escape(-10.4, -6.7, [3.7, 6.5, 9.3, 12.1], false)
	_fire_escape(7.2, 12.2, [3.8, 6.6, 9.4, 12.2, 15.0], true)
	_fire_escape(-24.0, -19.5, [3.7, 6.5, 9.3], true)


# ---------------------------------------------------------------- neon
func _neon_sign(text: String, pos: Vector3, size: Vector2, color: Color, px: int, rot_y: float, mode: int) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(root)
	add_box(root, Vector3(size.x, size.y, 0.16), Vector3(0, 0, -0.09), ComicMat.stage(Color(0.05, 0.04, 0.08), {"outline": 0.016}))
	var nodes: Array = []
	var lbl := add_label(root, text, Vector3(0, 0, 0.02), Color(color.r * 1.8 + 0.2, color.g * 1.8 + 0.2, color.b * 1.8 + 0.2), px, Color(color.r * 0.5, color.g * 0.5, color.b * 0.5))
	lbl.line_spacing = -px * 0.18
	nodes.append(lbl)
	var tm := ComicMat.energy(color, 2.4, color.lightened(0.6))
	tm.set_shader_parameter("scroll_speed", 0.0)
	var t := 0.05
	var hx := size.x * 0.5 - 0.08
	var hy := size.y * 0.5 - 0.08
	nodes.append(add_box(root, Vector3(size.x - 0.1, t, t), Vector3(0, hy, 0.02), tm))
	nodes.append(add_box(root, Vector3(size.x - 0.1, t, t), Vector3(0, -hy, 0.02), tm))
	nodes.append(add_box(root, Vector3(t, size.y - 0.1, t), Vector3(hx, 0, 0.02), tm))
	nodes.append(add_box(root, Vector3(t, size.y - 0.1, t), Vector3(-hx, 0, 0.02), tm))
	for n in nodes:
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lpos := pos + root.basis * Vector3(0, 0, 2.2)
	lpos.y = 2.7
	var energy := 2.2
	var l := add_omni(lpos, color, energy, 11.0)
	if mode == 1:
		add_flicker(l, energy, 6.0, 0.12)
	elif mode == 2:
		add_flicker(l, energy, 2.7, 1.0, true)
	_signs.append({"light": l, "base": energy, "nodes": nodes, "label": lbl, "color": lbl.modulate, "mode": mode})


func _build_signs() -> void:
	_neon_sign("NOODLES", Vector3(-12.6, 3.95, WALL_Z + 0.2), Vector2(4.0, 1.0), NEON_CYAN, 72, 0.0, 1)
	_neon_sign("H\nO\nT\nE\nL", Vector3(-5.5, 4.6, WALL_Z + 0.95), Vector2(1.0, 3.6), NEON_RED, 62, 28.0, 0)
	_neon_sign("24H", Vector3(10.6, 2.75, WALL_Z + 0.2), Vector2(1.7, 0.75), NEON_RED, 58, 0.0, 2)
	_neon_sign("BAR", Vector3(4.4, 3.7, -9.6), Vector2(1.7, 0.75), NEON_CYAN, 58, -18.0, 2)
	_neon_sign("ROOMS", Vector3(17.5, 4.4, WALL_Z + 0.2), Vector2(2.8, 0.8), NEON_CYAN, 58, 0.0, 1)
	# sign brackets
	_bar(Vector3(GAP_L - 0.2, 6.2, WALL_Z + 0.05), Vector3(-5.5, 6.2, WALL_Z + 0.95), 0.06)
	_bar(Vector3(GAP_L - 0.2, 3.0, WALL_Z + 0.05), Vector3(-5.5, 3.0, WALL_Z + 0.95), 0.06)
	_bar(Vector3(GAP_R - 0.1, 4.0, -9.6), Vector3(4.4, 4.0, -9.6), 0.05)


# ---------------------------------------------------------------- street props
func _dumpster(pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.name = "Dumpster"
	root.position = pos
	add_child(root)
	var green := ComicMat.stage(Color(0.12, 0.32, 0.24), {"specular_strength": 0.5, "outline": 0.018})
	var lid := ComicMat.stage(Color(0.08, 0.2, 0.16), {"outline": 0.016})
	add_box(root, Vector3(2.3, 1.2, 1.15), Vector3(0, 0.78, 0), green)
	add_box(root, Vector3(2.4, 0.12, 1.25), Vector3(0, 1.45, -0.12), lid, Vector3(-14, 0, 0))
	add_box(root, Vector3(2.45, 0.14, 0.12), Vector3(0, 1.15, 0.6), _iron)
	for sx in [-1.0, 1.0]:
		add_box(root, Vector3(0.12, 0.9, 1.2), Vector3(sx * 1.2, 0.8, 0), _iron)
		add_cylinder(root, 0.1, 0.08, Vector3(sx * 0.9, 0.1, 0.45), _iron, Vector3(90, 0, 0), -1.0, 8)
	add_label(root, "WASTE", Vector3(0, 0.85, 0.585), Color(0.75, 0.78, 0.7), 34)
	# trash can + bags beside it
	var can := ComicMat.stage(Color(0.42, 0.44, 0.5), {"specular_strength": 0.6})
	add_cylinder(root, 0.33, 0.95, Vector3(side * 1.7, 0.475, 0.15), can, Vector3.ZERO, 0.36, 12)
	add_cylinder(root, 0.4, 0.08, Vector3(side * 1.7, 1.0, 0.15), can, Vector3(0, 0, side * 12.0), -1.0, 12)
	var bag := ComicMat.stage(Color(0.13, 0.14, 0.2), {"specular_strength": 0.35, "specular_size": 0.2, "outline": 0.016})
	add_sphere(root, 0.42, Vector3(side * 1.55, 0.3, 0.8), bag, Vector3(1.15, 0.72, 0.95))
	add_sphere(root, 0.3, Vector3(side * 1.95, 0.55, 0.65), bag, Vector3(1.0, 0.8, 0.9))
	add_destructible(root, 1.8, Color(0.14, 0.34, 0.25))


func _grate(pos: Vector3, w: float, d: float) -> void:
	add_box(self, Vector3(w, 0.03, d), pos + Vector3(0, 0.012, 0), ComicMat.flat(Color(0.02, 0.02, 0.03)))
	var n := int(w / 0.14)
	for k in n + 1:
		var x := pos.x - w * 0.5 + w * float(k) / float(n)
		_bar(Vector3(x, 0.03, pos.z - d * 0.5), Vector3(x, 0.03, pos.z + d * 0.5), 0.035)
	_bar(Vector3(pos.x - w * 0.5, 0.035, pos.z - d * 0.5), Vector3(pos.x + w * 0.5, 0.035, pos.z - d * 0.5), 0.05)
	_bar(Vector3(pos.x - w * 0.5, 0.035, pos.z + d * 0.5), Vector3(pos.x + w * 0.5, 0.035, pos.z + d * 0.5), 0.05)


func _build_street_props() -> void:
	_dumpster(Vector3(-11.4, 0, -5.3), 1.0)
	_dumpster(Vector3(11.8, 0, -5.4), -1.0)
	_grate(Vector3(-2.6, 0, -5.6), 1.3, 0.8)
	_grate(Vector3(7.6, 0, -6.2), 1.1, 0.7)
	_grate(Vector3(-3.6, 0, 3.2), 1.4, 0.6)
	# wall steam pipe
	add_cylinder(self, 0.12, 1.0, Vector3(-5.9, 1.1, WALL_Z + 0.5), _iron, Vector3(90, 0, 0), -1.0, 8)
	# alley street lamp in the gap
	var lamp_x := -3.7
	var lamp_z := -10.4
	add_cylinder(self, 0.09, 4.4, Vector3(lamp_x, 2.2, lamp_z), _iron, Vector3.ZERO, 0.07, 8)
	add_cylinder(self, 0.22, 0.3, Vector3(lamp_x, 0.15, lamp_z), _iron, Vector3.ZERO, 0.12, 8)
	add_box(self, Vector3(0.9, 0.06, 0.06), Vector3(lamp_x + 0.4, 4.35, lamp_z), _iron)
	_cone(self, 0.35, 0.3, Vector3(lamp_x + 0.8, 4.3, lamp_z), _iron, Vector3.ZERO, 8)
	add_sphere(self, 0.13, Vector3(lamp_x + 0.8, 4.1, lamp_z), ComicMat.flat(Color(1.0, 0.8, 0.45), 3.0))
	var sp := add_spot(Vector3(lamp_x + 0.8, 4.05, lamp_z), Vector3(-90, 0, 0), Color(1.0, 0.75, 0.4), 2.2, 9.0, 34.0)
	sp.spot_attenuation = 0.8
	# low foreground clutter (kept under y = 0.6)
	var can := ComicMat.stage(Color(0.75, 0.15, 0.15), {"specular_strength": 0.8, "outline": 0.01})
	add_cylinder(self, 0.06, 0.18, Vector3(-6.5, 0.06, 3.4), can, Vector3(90, 30, 0), -1.0, 10)
	add_cylinder(self, 0.06, 0.16, Vector3(9.4, 0.06, 2.9), ComicMat.stage(Color(0.2, 0.5, 0.75)), Vector3(90, -50, 0), -1.0, 10)
	var bag := ComicMat.stage(Color(0.13, 0.14, 0.2), {"specular_strength": 0.35, "specular_size": 0.2, "outline": 0.016})
	add_sphere(self, 0.5, Vector3(14.0, 0.28, 2.9), bag, Vector3(1.2, 0.56, 1.0))
	add_sphere(self, 0.4, Vector3(-14.2, 0.22, 3.2), bag, Vector3(1.2, 0.55, 1.0))
	add_box(self, Vector3(0.9, 0.5, 0.7), Vector3(-15.2, 0.25, 2.6), ComicMat.stage(Color(0.42, 0.3, 0.18)), Vector3(0, 25, 0))


# ---------------------------------------------------------------- overlook
func _gargoyle(parent: Node3D, pos: Vector3, s: float, mat: Material, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, yaw, 0)
	g.scale = Vector3(s, s, s)
	parent.add_child(g)
	add_sphere(g, 0.35, Vector3(0, 0.35, 0), mat, Vector3(1.0, 0.85, 1.25))
	add_sphere(g, 0.2, Vector3(0, 0.62, 0.36), mat, Vector3(1.0, 0.9, 1.1))
	for sx in [-1.0, 1.0]:
		_cone(g, 0.05, 0.3, Vector3(sx * 0.11, 0.86, 0.3), mat, Vector3(-15, 0, -sx * 28.0), 6)
		_prism(g, Vector3(0.8, 0.7, 0.04), Vector3(sx * 0.42, 0.78, -0.12), mat, Vector3(0, sx * 25.0, -sx * 38.0))
		add_box(g, Vector3(0.1, 0.3, 0.12), Vector3(sx * 0.15, 0.12, 0.3), mat)


func _build_overlook() -> void:
	# stone balustrade closing the back of the gap
	var stone := ComicMat.stage(Color(0.3, 0.28, 0.36), {"crack_amount": 0.2})
	var gw := GAP_R - GAP_L
	add_box(self, Vector3(gw, 0.22, 0.55), Vector3((GAP_L + GAP_R) * 0.5, 1.12, RAIL_Z), stone)
	add_box(self, Vector3(gw, 0.2, 0.5), Vector3((GAP_L + GAP_R) * 0.5, 0.1, RAIL_Z), stone)
	for x in [GAP_L + 0.4, (GAP_L + GAP_R) * 0.5, GAP_R - 0.4]:
		add_box(self, Vector3(0.6, 1.35, 0.65), Vector3(x, 0.675, RAIL_Z), stone)
	var bx := GAP_L + 0.9
	while bx < GAP_R - 0.7:
		if absf(bx - (GAP_L + GAP_R) * 0.5) > 0.4:
			_bar(Vector3(bx, 0.2, RAIL_Z), Vector3(bx, 1.0, RAIL_Z), 0.07)
		bx += 0.3
	var gmat := ComicMat.stage(Color(0.2, 0.19, 0.27), {"rim_strength": 1.0, "outline": 0.014})
	_gargoyle(self, Vector3(GAP_L + 0.4, 1.35, RAIL_Z), 1.0, gmat, 20.0)
	_gargoyle(self, Vector3(GAP_R - 0.4, 1.35, RAIL_Z), 1.0, gmat, -20.0)


## Hunched winged death-god perched on a spire (pure ink silhouette).
func _shinigami(parent: Node3D, pos: Vector3, s: float) -> void:
	var r := Node3D.new()
	r.position = pos
	r.scale = Vector3(s, s, s)
	parent.add_child(r)
	var m := _sil
	add_sphere(r, 0.75, Vector3(0, 1.25, 0), m, Vector3(0.95, 1.35, 0.8))
	add_sphere(r, 0.38, Vector3(0.25, 2.3, 0.0), m, Vector3(1.0, 1.05, 1.0))
	for i in 4:
		var a := deg_to_rad(-55.0 + 36.0 * float(i))
		_cone(r, 0.1, 0.5, Vector3(0.25 + sin(a) * 0.36, 2.32 + cos(a) * 0.36, 0), m, Vector3(0, 0, -rad_to_deg(a)), 4)
	for sx in [-1.0, 1.0]:
		# folded bat wings: a tall arm bone with three ragged membranes hanging off it
		var tip := Vector3(sx * 2.6, 3.9, -0.3)
		var sh := Vector3(sx * 0.5, 1.9, -0.25)
		var arm := tip - sh
		add_box(r, Vector3(0.14, arm.length(), 0.14), (tip + sh) * 0.5, m, Vector3(0, 0, -sx * rad_to_deg(atan2(absf(arm.x), arm.y))))
		for k in 3:
			var t := 0.45 + 0.27 * float(k)
			var top := sh.lerp(tip, t)
			var hang := 1.6 + 0.9 * float(k)
			_prism(r, Vector3(0.9, hang, 0.05), top + Vector3(sx * 0.15, -hang * 0.5, -0.05), m, Vector3(0, 0, 180.0 + sx * 6.0))
		add_cylinder(r, 0.08, 1.7, Vector3(sx * 0.62, 1.0, 0.15), m, Vector3(0, 0, sx * 8.0), 0.05, 6)
		add_box(r, Vector3(0.28, 1.0, 0.3), Vector3(sx * 0.35, 0.35, 0.2), m, Vector3(35, 0, sx * 10.0))
	var eye := ComicMat.flat(Color(1.0, 0.1, 0.12), 4.0)
	add_sphere(r, 0.06, Vector3(0.38, 2.36, 0.34), eye)
	add_sphere(r, 0.06, Vector3(0.18, 2.36, 0.36), eye)


func _tower(parent: Node3D, x: float, w: float, top: float, spire: float, mat: Material, z: float = 0.0) -> void:
	add_box(parent, Vector3(w, top + 20.0, w), Vector3(x, (top - 20.0) * 0.5, z), mat)
	if spire > 0.0:
		_cone(parent, w * 0.72, spire, Vector3(x, top + spire * 0.5, z), mat, Vector3(0, 45, 0), 4)
		for sx in [-1.0, 1.0]:
			_cone(parent, 0.22, 1.6, Vector3(x + sx * w * 0.5, top + 0.8, z + w * 0.5), mat, Vector3.ZERO, 4)


func _build_skyline() -> void:
	# giant comic moon on a halftone night sky
	add_backdrop(Vector2(160, 80), Vector3(0, 10, -110), {
		"top_color": Color(0.04, 0.03, 0.12), "horizon_color": Color(0.36, 0.12, 0.32),
		"bottom_color": Color(0.12, 0.05, 0.16), "horizon": 0.42, "gradient_steps": 6.0,
		"halftone_strength": 0.6, "halftone_scale": 8.0, "stars": 0.6,
		"moon_radius": 0.2, "moon_pos": Vector2(0.506, 0.46), "moon_color": Color(1.0, 0.94, 0.66),
		"cloud_amount": 0.38, "cloud_scale": 2.6, "cloud_speed": 0.012, "cloud_height": 0.5,
		"cloud_color": Color(0.1, 0.06, 0.18), "cloud_light": Color(0.5, 0.36, 0.62)}, 0.7)
	# far rooftops (lighter violet silhouettes)
	var far := Node3D.new()
	far.position = Vector3(0, 0, -72)
	add_child(far)
	add_parallax(far, 0.55)
	var fm := ComicMat.flat(Color(0.11, 0.07, 0.19))
	_tower(far, -30.0, 4.0, 9.0, 7.0, fm)
	_tower(far, -19.0, 3.0, 6.0, 5.0, fm)
	_tower(far, 16.0, 3.5, 8.0, 6.5, fm)
	_tower(far, 28.0, 5.0, 11.0, 0.0, fm)
	add_cylinder(far, 1.8, 0.1, Vector3(28.0, 8.5, 2.6), ComicMat.flat(Color(0.95, 0.85, 0.55), 1.2), Vector3(90, 0, 0), -1.0, 20)
	_prism(far, Vector3(26, 5, 6), Vector3(-4, 1.5, 0), fm)
	_prism(far, Vector3(18, 4, 6), Vector3(6, 0.5, 0), fm)
	# near gothic overlook (ink silhouettes with gargoyles + the shinigami)
	var near := Node3D.new()
	near.position = Vector3(0, 0, -40)
	add_child(near)
	add_parallax(near, 0.35)
	var nm := _sil
	_tower(near, -9.0, 3.0, 6.0, 6.0, nm)
	_tower(near, 10.0, 3.4, 4.5, 5.5, nm)
	_tower(near, -21.0, 4.0, 8.0, 7.5, nm)
	_tower(near, 21.0, 3.6, 7.0, 6.0, nm)
	_tower(near, 3.2, 1.8, 6.2, 0.0, nm)
	add_box(near, Vector3(2.6, 0.35, 2.6), Vector3(3.2, 6.35, 0), nm)
	_prism(near, Vector3(16, 3.4, 6), Vector3(0.5, 1.2, -1.0), nm)
	_prism(near, Vector3(10, 2.6, 6), Vector3(-15.0, 2.2, -1.0), nm)
	_prism(near, Vector3(12, 2.8, 6), Vector3(15.5, 1.8, -1.0), nm)
	add_box(near, Vector3(60, 2.0, 6), Vector3(0, -0.6, -1.0), nm)
	# flying buttresses
	add_box(near, Vector3(4.0, 0.35, 0.6), Vector3(-7.2, 3.6, 0), nm, Vector3(0, 0, -32))
	add_box(near, Vector3(4.0, 0.35, 0.6), Vector3(8.2, 2.8, 0), nm, Vector3(0, 0, 32))
	_gargoyle(near, Vector3(-10.4, 6.0, 1.4), 1.3, nm, 30.0)
	_gargoyle(near, Vector3(11.6, 4.5, 1.6), 1.3, nm, -30.0)
	_gargoyle(near, Vector3(-19.2, 8.0, 1.8), 1.4, nm, 15.0)
	_shinigami(near, Vector3(3.3, 6.5, 0.2), 1.25)
	# a few lit gothic windows + a blood-red rose window
	var lit := ComicMat.flat(Color(1.0, 0.68, 0.3), 1.4)
	for p in [Vector3(-9.0, 3.6, 1.55), Vector3(-9.0, 1.6, 1.55), Vector3(10.0, 2.6, 1.75), Vector3(-21.0, 5.0, 2.05), Vector3(21.0, 4.4, 1.85)]:
		var v: Vector3 = p
		add_quad(near, Vector2(0.45, 1.0), v, lit)


# ---------------------------------------------------------------- weather
func _build_weather() -> void:
	if preview_mode:
		return
	var rain := add_particles(Vector3(0, 9.5, -1.5), "rain", {"amount": 200, "lifetime": 0.6,
			"extents": Vector3(16, 0.5, 7.0), "color": Color(0.62, 0.72, 0.95, 0.55)})
	add_parallax(rain, 1.0)
	add_particles(Vector3(0.5, 10.0, -11.0), "rain", {"amount": 90, "lifetime": 0.6,
			"extents": Vector3(6.0, 0.5, 2.5), "color": Color(0.7, 0.65, 0.95, 0.4)})
	add_particles(Vector3(-2.6, 0.2, -5.6), "steam", {"amount": 26, "lifetime": 3.2,
			"extents": Vector3(0.5, 0.05, 0.3), "color": Color(0.7, 0.72, 0.85, 0.3), "size": 0.08})
	add_particles(Vector3(7.6, 0.2, -6.2), "steam", {"amount": 22, "lifetime": 3.0,
			"extents": Vector3(0.4, 0.05, 0.25), "color": Color(0.85, 0.6, 0.7, 0.28), "size": 0.075})
	var wall_steam := add_particles(Vector3(-5.9, 1.1, WALL_Z + 1.0), "steam", {"amount": 18, "lifetime": 2.6,
			"extents": Vector3(0.1, 0.1, 0.1), "color": Color(0.7, 0.75, 0.9, 0.3), "size": 0.07})
	wall_steam.direction = Vector3(0, 0.6, 1)
	add_particles(Vector3(0, 1.4, -2.5), "paper", {"amount": 9, "lifetime": 10.0,
			"extents": Vector3(15, 1.2, 3.5), "color": Color(0.72, 0.7, 0.62), "size": 0.06})


# ---------------------------------------------------------------- animation
func update_stage(_delta: float) -> void:
	for s in _signs:
		var mode: int = s["mode"]
		if mode == 0:
			continue
		var l: OmniLight3D = s["light"]
		var base: float = s["base"]
		var k := clampf(l.light_energy / base, 0.0, 1.4)
		var on := k > 0.35
		var nodes: Array = s["nodes"]
		for n in nodes:
			var nd: Node3D = n
			nd.visible = on
		var lbl: Label3D = s["label"]
		var c: Color = s["color"]
		lbl.modulate = Color(c.r * k, c.g * k, c.b * k, 1.0)
