extends StageBase
## LATVERIA CASTLE THRONE ROOM - a gothic hall of ribbed columns and pointed
## arches over a checkered marble floor. Tall stained-glass lancets throw
## colored volumetric beams across the floor, braziers roar on iron stands,
## green banners with a gold iron-mask emblem hang beside a raised throne, and
## the right side of the hall has been blown open onto a lightning-lit storm.

const STONE := Color(0.4, 0.38, 0.48)
const STONE_DARK := Color(0.26, 0.25, 0.33)
const STONE_LIGHT := Color(0.58, 0.56, 0.64)
const IRON := Color(0.16, 0.17, 0.22)
const GOLD := Color(0.95, 0.72, 0.22)
const DOOM_GREEN := Color(0.07, 0.34, 0.16)
const INK_GLASS := Color(0.015, 0.012, 0.03)
const GLASS_GAIN := 1.7
const WALL_Z := -16.0
const ARCADE_Z := -11.0

var _stone: ShaderMaterial
var _stone_dark: ShaderMaterial
var _stone_light: ShaderMaterial
var _iron: ShaderMaterial
var _gold: ShaderMaterial
var _green: ShaderMaterial
var _ink: StandardMaterial3D
var _glass_mat: StandardMaterial3D

var _glass_xf: Array[Transform3D] = []
var _glass_col: Array[Color] = []
var _beams: Array = []      # [{mat, base}]
var _spots: Array = []      # [{light, base}]
var _flames: Array = []     # [{node, phase}]
var _banners: Array = []    # [{node, phase}]
var _storm_light: OmniLight3D = null
var _bolt: Node3D = null
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	stage_title = "LATVERIA CASTLE THRONE ROOM"
	bounds_x = 10.5
	lightning_enabled = true
	lightning_interval = Vector2(3.5, 8.0)


func build() -> void:
	_rng.seed = 7741
	setup_environment({
		"bg_color": Color(0.04, 0.04, 0.08),
		"ambient_color": Color(0.32, 0.33, 0.5),
		"ambient_energy": 0.32,
		"glow_intensity": 0.9,
		"glow_bloom": 0.06,
		"ssr": false,
		"volumetric": not preview_mode,
		"vol_density": 0.014,
		"vol_color": Color(0.78, 0.78, 0.9),
		"saturation": 1.2,
		"contrast": 1.1,
	})
	setup_three_point(Color(1.0, 0.8, 0.58), 0.55, Color(0.4, 0.55, 0.95), 0.2,
			Color(0.72, 0.84, 1.0), 0.7, Vector3(-40, 28, 0))
	# keep the haze for the colored beams, not the sun/fill lights
	key_light.light_volumetric_fog_energy = 0.25
	fill_light.light_volumetric_fog_energy = 0.1
	rim_light.light_volumetric_fog_energy = 0.3

	_stone = ComicMat.stage(STONE, {"crack_amount": 0.18, "crack_scale": 0.45})
	_stone_dark = ComicMat.stage(STONE_DARK)
	_stone_light = ComicMat.stage(STONE_LIGHT, {"outline": 0.012})
	_iron = ComicMat.stage(IRON, {"specular_strength": 0.7, "metallic_sheen": 0.8})
	_gold = ComicMat.stage(GOLD, {"specular_strength": 0.45, "specular_size": 0.35, "metallic_sheen": 0.8, "rim_strength": 0.5, "outline": 0.012})
	_green = ComicMat.stage(DOOM_GREEN, {"outline": 0.014})
	_ink = ComicMat.flat(INK_GLASS)
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass_mat.vertex_color_use_as_albedo = true
	_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_build_floor()
	_build_back_wall()
	_build_windows()
	_build_arcade()
	_build_throne()
	_build_banners()
	_build_braziers()
	_build_storm_side()
	_build_props()
	_flush_glass()


# ---------------------------------------------------------------- floor
func _build_floor() -> void:
	var floor_mat := ComicMat.stage(Color(0.64, 0.6, 0.56), {
		"checker_amount": 1.0, "checker_scale": 0.5, "checker_color": Color(0.06, 0.17, 0.12),
		"roughness_value": 0.25, "wetness": 0.15, "specular_strength": 0.12, "specular_size": 0.15, "rim_strength": 0.0, "outline": 0.0})
	add_box(self, Vector3(72, 1, 32), Vector3(0, -0.5, -10), floor_mat)
	# royal runner from the dais toward the fighters
	var carpet := ComicMat.stage(Color(0.5, 0.06, 0.08), {"rim_strength": 0.0, "outline": 0.0})
	add_box(self, Vector3(2.6, 0.03, 8.6), Vector3(0, 0.015, -6.9), carpet)
	for sx in [-1.0, 1.0]:
		add_box(self, Vector3(0.12, 0.035, 8.6), Vector3(sx * 1.18, 0.018, -6.9), _gold)


# ---------------------------------------------------------------- back wall
func _build_back_wall() -> void:
	var zc := WALL_Z - 0.6
	add_box(self, Vector3(39.6, 20, 1.2), Vector3(-14.2, 10, zc), _stone)
	# jagged blown-out edge on the storm side
	add_box(self, Vector3(1.5, 11.0, 1.2), Vector3(6.35, 5.5, zc), _stone)
	add_box(self, Vector3(1.3, 7.2, 1.15), Vector3(7.7, 3.6, zc), _stone, Vector3(0, 0, -4))
	add_box(self, Vector3(1.1, 3.8, 1.1), Vector3(8.75, 1.9, zc + 0.05), _stone, Vector3(0, 0, -9))
	add_box(self, Vector3(1.0, 1.4, 1.0), Vector3(9.65, 0.6, zc + 0.1), _stone_dark, Vector3(0, 0, 14))
	add_box(self, Vector3(1.2, 1.0, 1.3), Vector3(7.2, 11.2, zc), _stone, Vector3(0, 0, 32))
	# base plinth, dado ledge and upper cornice
	add_box(self, Vector3(42.2, 0.4, 0.4), Vector3(-13.0, 0.2, WALL_Z + 0.15), _stone_dark)
	add_box(self, Vector3(42.2, 0.3, 0.32), Vector3(-13.0, 1.55, WALL_Z + 0.1), _stone_light)
	add_box(self, Vector3(42.2, 0.45, 0.5), Vector3(-13.0, 9.4, WALL_Z + 0.2), _stone_dark)


# ---------------------------------------------------------------- stained glass
func _pane(center: Vector3, size: Vector2, col: Color, rot_z: float = 0.0) -> void:
	var b := Basis(Vector3(0, 0, 1), rot_z) * Basis.from_scale(Vector3(size.x, size.y, 1.0))
	_glass_xf.append(Transform3D(b, center))
	_glass_col.append(col)


func _flush_glass() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = _glass_xf.size()
	for i in _glass_xf.size():
		mm.set_instance_transform(i, _glass_xf[i])
		mm.set_instance_color(i, _glass_col[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "StainedGlass"
	mmi.multimesh = mm
	mmi.material_override = _glass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _glow(c: Color, v: float) -> Color:
	return Color(c.r * v * GLASS_GAIN, c.g * v * GLASS_GAIN, c.b * v * GLASS_GAIN, 1.0)


func _glass_color(pal: Array, c: int, r: int, cols: int) -> Color:
	var primary: Color = pal[0]
	var secondary: Color = pal[1]
	var accent: Color = pal[2]
	var col := primary
	if c == 0 or c == cols - 1:
		col = secondary if r % 2 == 0 else secondary.darkened(0.35)
	elif r % 3 == 1:
		col = accent
	elif (c + r) % 2 == 0:
		col = primary.lightened(0.15)
	return _glow(col, _rng.randf_range(0.8, 1.12))


## Tall pointed lancet window on the back wall: leaded panes + stone tracery,
## plus the colored spot light and translucent beam it throws on the floor.
func _window(x: float, pal: Array, beam_target: Vector3) -> void:
	var w := 1.0
	var y0 := 1.95
	var ys := 5.6
	var ah := w * 1.73
	var cols := 4
	var cw := 2.0 * w / float(cols)
	var gap := 0.075
	var z := WALL_Z + 0.07
	var rows := 6
	var ch := (ys - y0) / float(rows)
	# dark lead backing (the gaps between panes read as ink leading)
	_pane(Vector3(x, (y0 + ys) * 0.5, z - 0.02), Vector2(2.0 * w + 0.1, ys - y0 + 0.1), INK_GLASS)
	for r in rows:
		for c in cols:
			var cx := x - w + cw * (float(c) + 0.5)
			var cy := y0 + ch * (float(r) + 0.5)
			_pane(Vector3(cx, cy, z), Vector2(cw - gap, ch - gap), _glass_color(pal, c, r, cols))
	# pointed arch head
	var arows := 3
	var arh := ah / float(arows)
	for r in arows:
		var hb := arh * float(r)
		var hm := hb + arh * 0.5
		var hw_bot := w * (1.0 - hb / ah)
		var hw_mid := w * (1.0 - hm / ah)
		_pane(Vector3(x, ys + hm, z - 0.02), Vector2(2.0 * hw_bot + 0.06, arh + 0.03), INK_GLASS)
		var n := maxi(1, int(roundf(2.0 * hw_mid / cw)))
		var acw := 2.0 * hw_mid / float(n)
		for c in n:
			var cx := x - hw_mid + acw * (float(c) + 0.5)
			var col: Color = pal[2] if r == arows - 1 else pal[0]
			if n > 2 and (c == 0 or c == n - 1):
				col = pal[1]
			_pane(Vector3(cx, ys + hm, z), Vector2(acw - gap, arh - gap), _glow(col, _rng.randf_range(0.85, 1.1)))
	# stone tracery: jambs, sill, transom and the pointed hood
	for sx in [-1.0, 1.0]:
		add_box(self, Vector3(0.26, ys - y0 + 0.3, 0.3), Vector3(x + sx * (w + 0.1), (y0 + ys) * 0.5, WALL_Z + 0.1), _stone_light)
	add_box(self, Vector3(2.0 * w + 0.6, 0.18, 0.4), Vector3(x, y0 - 0.1, WALL_Z + 0.15), _stone_light)
	add_box(self, Vector3(2.0 * w, 0.1, 0.16), Vector3(x, ys, WALL_Z + 0.1), _stone_light)
	var seg := sqrt(w * w + ah * ah)
	var ang := rad_to_deg(atan2(ah, w))
	for sx in [-1.0, 1.0]:
		add_box(self, Vector3(seg + 0.35, 0.34, 0.3), Vector3(x + sx * w * 0.5, ys + ah * 0.5, WALL_Z + 0.1),
				_stone_light, Vector3(0, 0, -sx * ang))
	_beam(Vector3(x, 4.1, WALL_Z + 0.2), beam_target, 0.85, 1.7, pal[0], 0.1)


func _basis_y_to(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var ref := Vector3(0, 0, 1)
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3(1, 0, 0)
	var x := ref.cross(y).normalized()
	var zz := x.cross(y)
	return Basis(x, y, zz)


## Translucent additive light shaft + matching volumetric spot light.
func _beam(top: Vector3, bottom: Vector3, r_top: float, r_bot: float, color: Color, alpha: float) -> void:
	var lc := color.lightened(0.25)
	if not preview_mode:
		var c := CylinderMesh.new()
		c.top_radius = r_top
		c.bottom_radius = r_bot
		c.height = top.distance_to(bottom)
		c.radial_segments = 14
		c.cap_top = false
		c.cap_bottom = false
		var m := ComicMat.energy(lc, 1.4, lc)
		m.set_shader_parameter("alpha", alpha)
		m.set_shader_parameter("stripes", 7.0)
		m.set_shader_parameter("scroll_speed", 0.12)
		m.set_shader_parameter("core_size", 0.2)
		m.set_shader_parameter("halftone_scale", 7.0)
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(_basis_y_to(top - bottom), (top + bottom) * 0.5)
		add_child(mi)
		_beams.append({"mat": m, "base": alpha})
	var sp := add_spot(top, Vector3.ZERO, lc, 2.2, 24.0, 15.0)
	sp.transform = Transform3D(Basis.looking_at(bottom - top, Vector3.UP), top)
	sp.light_volumetric_fog_energy = 3.0
	sp.spot_attenuation = 0.6
	_spots.append({"light": sp, "base": 2.2})


func _build_windows() -> void:
	var red := [Color(0.95, 0.1, 0.12), Color(0.15, 0.25, 0.85), Color(1.0, 0.75, 0.15)]
	var blue := [Color(0.15, 0.35, 1.0), Color(0.55, 0.1, 0.75), Color(0.2, 0.85, 0.9)]
	var green := [Color(0.1, 0.8, 0.3), Color(0.1, 0.3, 0.6), Color(1.0, 0.8, 0.2)]
	var violet := [Color(0.6, 0.15, 0.9), Color(0.9, 0.15, 0.3), Color(0.25, 0.6, 1.0)]
	var amber := [Color(1.0, 0.55, 0.1), Color(0.75, 0.1, 0.2), Color(0.3, 0.75, 1.0)]
	_window(-21.0, violet, Vector3(-19.0, 0.0, -5.5))
	_window(-15.0, red, Vector3(-13.0, 0.0, -4.5))
	_window(-9.2, blue, Vector3(-7.4, 0.0, -4.0))
	_window(-3.9, amber, Vector3(-2.6, 0.0, -4.6))
	_window(3.9, green, Vector3(5.2, 0.0, -4.0))
	_build_rose_window(Vector3(0, 7.15, WALL_Z + 0.07))


func _build_rose_window(c: Vector3) -> void:
	add_cylinder(self, 1.68, 0.06, c + Vector3(0, 0, -0.04), _ink, Vector3(90, 0, 0), -1.0, 28)
	var torus := TorusMesh.new()
	torus.inner_radius = 1.62
	torus.outer_radius = 1.9
	torus.rings = 28
	torus.ring_segments = 8
	add_mesh(self, torus, c + Vector3(0, 0, 0.05), _stone_light, Vector3(90, 0, 0))
	_pane(c, Vector2(0.5, 0.5), _glow(Color(1.0, 0.8, 0.2), 1.1), PI / 4.0)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var col := Color(0.95, 0.12, 0.15) if i % 2 == 0 else Color(0.15, 0.35, 1.0)
		_pane(c + Vector3(cos(a), sin(a), 0) * 0.62, Vector2(0.3, 0.46), _glow(col, 1.0), a - PI / 2.0)
	for i in 12:
		var a := TAU * (float(i) + 0.5) / 12.0
		var col := Color(0.1, 0.8, 0.3) if i % 2 == 0 else Color(0.6, 0.15, 0.9)
		_pane(c + Vector3(cos(a), sin(a), 0) * 1.17, Vector2(0.46, 0.56), _glow(col, _rng.randf_range(0.85, 1.1)), a - PI / 2.0)
		var b := TAU * float(i) / 12.0
		_pane(c + Vector3(cos(b), sin(b), 0) * 1.5, Vector2(0.18, 0.18), _glow(Color(1.0, 0.75, 0.2), 1.0), b + PI / 4.0)


# ---------------------------------------------------------------- arcade
func _column(x: float, z: float) -> void:
	var p := Vector3(x, 0, z)
	add_box(self, Vector3(1.4, 0.35, 1.4), p + Vector3(0, 0.175, 0), _stone_dark)
	add_cylinder(self, 0.66, 0.32, p + Vector3(0, 0.51, 0), _stone, Vector3.ZERO, 0.52, 12)
	add_cylinder(self, 0.45, 3.85, p + Vector3(0, 2.6, 0), _stone, Vector3.ZERO, -1.0, 12)
	for k in 6:
		var a := TAU * float(k) / 6.0 + PI / 6.0
		add_cylinder(self, 0.12, 3.85, p + Vector3(cos(a) * 0.48, 2.6, sin(a) * 0.48), _stone_light, Vector3.ZERO, -1.0, 6)
	add_cylinder(self, 0.5, 0.45, p + Vector3(0, 4.75, 0), _stone, Vector3.ZERO, 0.78, 12)
	add_box(self, Vector3(1.65, 0.24, 1.65), p + Vector3(0, 5.09, 0), _stone_dark)


## Pointed gothic arch from two rotated stone beams meeting at an apex.
func _arch(x0: float, x1: float, y: float, z: float, rise_k: float) -> void:
	var half := (x1 - x0) * 0.5
	var rise := half * rise_k
	var seg := sqrt(half * half + rise * rise)
	var ang := rad_to_deg(atan2(rise, half))
	add_box(self, Vector3(seg + 0.5, 0.62, 0.95), Vector3(x0 + half * 0.5, y + rise * 0.5, z), _stone, Vector3(0, 0, ang))
	add_box(self, Vector3(seg + 0.5, 0.62, 0.95), Vector3(x1 - half * 0.5, y + rise * 0.5, z), _stone, Vector3(0, 0, -ang))
	add_box(self, Vector3(0.5, 0.5, 1.05), Vector3((x0 + x1) * 0.5, y + rise + 0.05, z), _stone_light, Vector3(0, 0, 45))


func _build_arcade() -> void:
	var xs := [-24.0, -18.0, -12.0, -6.4, 6.4]
	for x in xs:
		_column(x, ARCADE_Z)
	var spring := 5.2
	_arch(-24.0, -18.0, spring, ARCADE_Z, 1.15)
	_arch(-18.0, -12.0, spring, ARCADE_Z, 1.15)
	_arch(-12.0, -6.4, spring, ARCADE_Z, 1.2)
	_arch(-6.4, 6.4, spring, ARCADE_Z, 1.05)
	_arch(-30.0, -24.0, spring, ARCADE_Z, 1.15)


# ---------------------------------------------------------------- throne
func _mask_emblem(parent: Node3D, pos: Vector3, s: float) -> void:
	add_cylinder(parent, 0.44 * s, 0.05, pos + Vector3(0, 0, -0.02), _gold, Vector3(90, 0, 0), -1.0, 20)
	var plate_mat := ComicMat.stage(Color(0.78, 0.8, 0.86), {"specular_strength": 0.35, "specular_size": 0.25, "metallic_sheen": 0.6, "rim_strength": 0.3, "outline": 0.01})
	add_sphere(parent, 0.3 * s, pos + Vector3(0, -0.02 * s, 0.03), plate_mat, Vector3(0.78, 1.02, 0.32))
	var ink := ComicMat.flat(Color(0.02, 0.02, 0.03))
	for sx in [-1.0, 1.0]:
		add_box(parent, Vector3(0.15, 0.045, 0.06) * s, pos + Vector3(sx * 0.1, 0.07, 0.11) * s, ink, Vector3(0, 0, sx * 8.0))
	add_box(parent, Vector3(0.04, 0.17, 0.05) * s, pos + Vector3(0, -0.04, 0.12) * s, plate_mat)
	for k in 3:
		add_box(parent, Vector3(0.03, 0.12, 0.05) * s, pos + Vector3((float(k) - 1.0) * 0.065, -0.19, 0.1) * s, ink)


func _build_throne() -> void:
	# three-step dais
	add_box(self, Vector3(9.0, 0.4, 5.0), Vector3(0, 0.2, -13.5), _stone_dark)
	add_box(self, Vector3(7.0, 0.4, 4.0), Vector3(0, 0.6, -14.0), _stone)
	add_box(self, Vector3(5.0, 0.4, 3.0), Vector3(0, 1.0, -14.5), _stone_light)
	var t := Node3D.new()
	t.name = "Throne"
	t.position = Vector3(0, 1.2, -14.6)
	add_child(t)
	add_box(t, Vector3(1.9, 0.85, 1.3), Vector3(0, 0.425, 0), _iron)
	add_box(t, Vector3(1.55, 0.18, 1.1), Vector3(0, 0.94, 0.08), _green)
	add_box(t, Vector3(2.0, 3.4, 0.38), Vector3(0, 2.4, -0.55), _iron)
	var pm := PrismMesh.new()
	pm.size = Vector3(2.0, 1.2, 0.38)
	add_mesh(t, pm, Vector3(0, 4.7, -0.55), _iron)
	add_box(t, Vector3(1.3, 2.6, 0.06), Vector3(0, 2.35, -0.34), _green)
	for sx in [-1.0, 1.0]:
		add_box(t, Vector3(0.32, 0.5, 1.4), Vector3(sx * 1.08, 1.12, 0.05), _iron)
		add_box(t, Vector3(0.36, 0.1, 1.45), Vector3(sx * 1.08, 1.42, 0.05), _gold)
		add_box(t, Vector3(0.12, 3.6, 0.42), Vector3(sx * 1.0, 2.5, -0.55), _gold)
		add_cylinder(t, 0.16, 0.7, Vector3(sx * 1.0, 4.62, -0.55), _gold, Vector3.ZERO, 0.0, 8)
	_mask_emblem(t, Vector3(0, 2.75, -0.3), 1.25)
	# dramatic down-light on the empty throne
	var sp := add_spot(Vector3(0, 9.5, -8.5), Vector3.ZERO, Color(0.75, 1.0, 0.7), 2.6, 18.0, 16.0)
	sp.transform = Transform3D(Basis.looking_at(Vector3(0, 1.8, -14.6) - sp.position, Vector3.UP), sp.position)
	sp.light_volumetric_fog_energy = 2.0
	_spots.append({"light": sp, "base": 2.6})


# ---------------------------------------------------------------- banners
func _banner(top: Vector3, height: float, width: float) -> void:
	var pivot := Node3D.new()
	pivot.position = top
	add_child(pivot)
	add_cylinder(pivot, 0.05, width + 0.5, Vector3(0, 0, 0.02), _gold, Vector3(0, 0, 90), -1.0, 8)
	add_box(pivot, Vector3(width, height, 0.05), Vector3(0, -height * 0.5, 0), _green)
	var tail := PrismMesh.new()
	tail.size = Vector3(width, 0.75, 0.05)
	add_mesh(pivot, tail, Vector3(0, -height - 0.375, 0), _green, Vector3(0, 0, 180))
	for sx in [-1.0, 1.0]:
		add_box(pivot, Vector3(0.07, height, 0.07), Vector3(sx * (width * 0.5 - 0.06), -height * 0.5, 0.02), _gold)
	_mask_emblem(pivot, Vector3(0, -height * 0.42, 0.05), width * 0.95)
	_banners.append({"node": pivot, "phase": _rng.randf() * TAU})


func _build_banners() -> void:
	_banner(Vector3(-2.25, 6.5, WALL_Z + 0.12), 3.9, 1.2)
	_banner(Vector3(2.25, 6.5, WALL_Z + 0.12), 3.9, 1.2)
	_banner(Vector3(-6.4, 4.85, ARCADE_Z + 0.72), 2.9, 1.0)
	_banner(Vector3(6.4, 4.85, ARCADE_Z + 0.72), 2.9, 1.0)


# ---------------------------------------------------------------- braziers
func _flame(parent: Node3D, pos: Vector3, r: float, h: float, col: Color, core: Color, tilt: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation_degrees = Vector3(0, 0, tilt)
	parent.add_child(pivot)
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	var m := ComicMat.energy(col, 2.6, core)
	m.set_shader_parameter("scroll_speed", 3.5)
	m.set_shader_parameter("stripes", 3.0)
	var mi := add_mesh(pivot, c, Vector3(0, h * 0.5, 0), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.append({"node": pivot, "phase": _rng.randf() * TAU})


func _brazier(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	add_cylinder(root, 0.4, 0.16, Vector3(0, 0.08, 0), _iron, Vector3.ZERO, 0.22, 8)
	add_cylinder(root, 0.065, 1.15, Vector3(0, 0.72, 0), _iron, Vector3.ZERO, -1.0, 8)
	add_cylinder(root, 0.16, 0.4, Vector3(0, 1.45, 0), _gold, Vector3.ZERO, 0.52, 12)
	var coal := ComicMat.stage(Color(0.9, 0.25, 0.05), {"emission_color": Color(1.0, 0.3, 0.05), "emission_strength": 1.6, "outline": 0.0})
	add_sphere(root, 0.46, Vector3(0, 1.64, 0), coal, Vector3(1, 0.22, 1))
	var orange := Color(1.0, 0.4, 0.06)
	_flame(root, Vector3(0, 1.62, 0), 0.34, 1.05, orange, Color(1.0, 0.85, 0.4), 0.0)
	_flame(root, Vector3(0.16, 1.62, 0.05), 0.2, 0.7, orange, Color(1.0, 0.7, 0.3), -14.0)
	_flame(root, Vector3(-0.15, 1.62, -0.04), 0.2, 0.62, Color(1.0, 0.25, 0.05), Color(1.0, 0.75, 0.3), 16.0)
	var l := add_omni(pos + Vector3(0, 2.0, 0.3), Color(1.0, 0.55, 0.2), 1.1, 6.5)
	l.light_volumetric_fog_energy = 0.4
	add_flicker(l, 1.1, 9.0, 0.3)
	if not preview_mode:
		add_particles(pos + Vector3(0, 2.0, 0), "embers", {"amount": 26, "lifetime": 1.8,
				"extents": Vector3(0.25, 0.15, 0.25), "color": Color(1.0, 0.55, 0.15), "size": 0.055})


func _build_braziers() -> void:
	_brazier(Vector3(-7.6, 0, -4.8))
	_brazier(Vector3(7.6, 0, -4.8))
	_brazier(Vector3(-3.6, 0.4, -11.7))
	_brazier(Vector3(3.6, 0.4, -11.7))
	_brazier(Vector3(-15.0, 0, -6.0))
	_brazier(Vector3(15.5, 0, -6.5))


# ---------------------------------------------------------------- storm side
func _stump(pos: Vector3, h: float, tilt: float) -> void:
	add_box(self, Vector3(1.4, 0.35, 1.4), pos + Vector3(0, 0.175, 0), _stone_dark)
	add_cylinder(self, 0.45, h, pos + Vector3(0, 0.35 + h * 0.5, 0), _stone, Vector3.ZERO, -1.0, 12)
	for k in 3:
		var a := TAU * float(k) / 6.0 + PI / 6.0
		add_cylinder(self, 0.12, h * 0.9, pos + Vector3(cos(a) * 0.48, 0.35 + h * 0.45, sin(a) * 0.48), _stone_light, Vector3.ZERO, -1.0, 6)
	add_box(self, Vector3(0.95, 0.55, 0.95), pos + Vector3(0.08, 0.35 + h, 0), _stone, Vector3(22, 35, tilt))


func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var pm := PrismMesh.new()
	pm.size = size
	return add_mesh(parent, pm, pos, mat, rot)


func _build_storm_side() -> void:
	# sky - heavy banded storm clouds, lightning driven by StageBase
	add_backdrop(Vector2(240, 120), Vector3(10, 20, -80), {
		"top_color": Color(0.07, 0.07, 0.15), "horizon_color": Color(0.36, 0.4, 0.6),
		"bottom_color": Color(0.1, 0.1, 0.18), "horizon": 0.36, "gradient_steps": 7.0,
		"cloud_amount": 1.0, "cloud_scale": 2.4, "cloud_speed": 0.03, "cloud_height": 0.47,
		"cloud_color": Color(0.15, 0.15, 0.26), "cloud_light": Color(0.55, 0.62, 0.88),
		"halftone_strength": 0.45, "flash_color": Color(0.8, 0.88, 1.0)}, 0.6)
	# rolling cloud masses
	var clouds := Node3D.new()
	clouds.position = Vector3(0, 0, -46)
	add_child(clouds)
	add_parallax(clouds, 0.45)
	var cm := ComicMat.smoke(Color(0.12, 0.12, 0.21), Color(0.42, 0.48, 0.75), 0.95, 0.0)
	cm.set_shader_parameter("speed", 0.05)
	cm.set_shader_parameter("noise_scale", 2.2)
	add_quad(clouds, Vector2(60, 12), Vector3(30, 15, 0), cm)
	# distant mountains and a lone castle keep
	var mtn := Node3D.new()
	mtn.position = Vector3(0, 0, -52)
	add_child(mtn)
	add_parallax(mtn, 0.45)
	var far := ComicMat.flat(Color(0.12, 0.12, 0.22))
	var near := ComicMat.flat(Color(0.06, 0.06, 0.12))
	_prism(mtn, Vector3(26, 16, 2), Vector3(16, 1, -6), far)
	_prism(mtn, Vector3(30, 20, 2), Vector3(40, 2, -8), far)
	_prism(mtn, Vector3(22, 12, 2), Vector3(26, -2, 0), near)
	_prism(mtn, Vector3(18, 10, 2), Vector3(52, -3, 0), near)
	_prism(mtn, Vector3(16, 9, 2), Vector3(8, -4, 1), near)
	add_box(mtn, Vector3(1.6, 6, 1.6), Vector3(26, 6, 0.5), near)
	add_box(mtn, Vector3(1.0, 4, 1.0), Vector3(27.6, 5, 0.5), near)
	add_cylinder(mtn, 1.2, 2.2, Vector3(26, 10.1, 0.5), near, Vector3.ZERO, 0.0, 4)
	add_cylinder(mtn, 0.8, 1.6, Vector3(27.6, 7.8, 0.5), near, Vector3.ZERO, 0.0, 4)
	add_quad(mtn, Vector2(0.35, 0.6), Vector3(26, 7.4, 1.35), ComicMat.flat(Color(0.3, 1.0, 0.45), 2.0))
	# lightning bolt, shown only during flashes
	_bolt = Node3D.new()
	mtn.add_child(_bolt)
	var bm := ComicMat.energy(Color(0.6, 0.75, 1.0), 4.0, Color(0.95, 0.97, 1.0))
	var pts := [Vector3(34, 30, -4), Vector3(31.5, 24, -4), Vector3(33.5, 20, -4), Vector3(30, 14, -4), Vector3(31.5, 10, -4), Vector3(29, 5, -4)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg := BoxMesh.new()
		seg.size = Vector3(0.35, a.distance_to(b) + 0.2, 0.2)
		var mi := MeshInstance3D.new()
		mi.mesh = seg
		mi.material_override = bm
		mi.transform = Transform3D(_basis_y_to(a - b), (a + b) * 0.5)
		_bolt.add_child(mi)
	_bolt.visible = false
	_storm_light = add_omni(Vector3(14, 7, -17), Color(0.6, 0.72, 1.0), 0.0, 26.0)
	_storm_light.light_volumetric_fog_energy = 0.6

	# broken colonnade, terrace balustrade, fallen drums
	_stump(Vector3(12.0, 0, ARCADE_Z), 2.6, 12.0)
	_stump(Vector3(17.6, 0, ARCADE_Z), 0.9, -20.0)
	_stump(Vector3(23.2, 0, ARCADE_Z), 3.9, -8.0)
	var frag_len := 2.4
	add_box(self, Vector3(frag_len, 0.62, 0.95), Vector3(6.4 + cos(deg_to_rad(52.0)) * frag_len * 0.5, 5.2 + sin(deg_to_rad(52.0)) * frag_len * 0.5, ARCADE_Z), _stone, Vector3(0, 0, 52))
	add_cylinder(self, 0.45, 1.6, Vector3(14.6, 0.45, -13.8), _stone, Vector3(0, 30, 90), -1.0, 12)
	add_cylinder(self, 0.45, 1.2, Vector3(20.4, 0.45, -8.4), _stone, Vector3(0, -55, 90), -1.0, 12)
	add_cylinder(self, 0.45, 1.0, Vector3(10.4, 0.45, -14.6), _stone, Vector3(0, 70, 90), -1.0, 12)
	add_box(self, Vector3(2.0, 0.55, 0.9), Vector3(9.8, 0.3, -9.2), _stone, Vector3(0, 20, 8))
	var bz := -21.0
	add_box(self, Vector3(8.0, 0.28, 0.6), Vector3(12.0, 1.15, bz), _stone_light)
	add_box(self, Vector3(9.0, 0.28, 0.6), Vector3(26.0, 1.15, bz), _stone_light)
	add_box(self, Vector3(2.6, 0.28, 0.6), Vector3(17.6, 0.55, bz + 0.6), _stone_light, Vector3(10, 25, -18))
	for x in [8.2, 16.0, 21.6, 30.5]:
		add_box(self, Vector3(0.6, 1.35, 0.6), Vector3(x, 0.675, bz), _stone_dark)
	for x in [9.6, 11.0, 12.4, 13.8, 22.8, 24.2, 25.6, 27.0]:
		add_cylinder(self, 0.14, 1.0, Vector3(x, 0.5, bz), _stone, Vector3.ZERO, 0.09, 8)

	# rubble (one multimesh, inked)
	var rub := MultiMesh.new()
	rub.transform_format = MultiMesh.TRANSFORM_3D
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3.ONE
	rub.mesh = bmesh
	var xfs: Array[Transform3D] = []
	var spots := [
		[Vector3(9.5, 0, -14.0), 2.4, 18, 0.55],
		[Vector3(13.0, 0, -11.5), 2.2, 10, 0.45],
		[Vector3(18.5, 0, -12.0), 2.5, 10, 0.45],
		[Vector3(13.5, 0, 3.2), 2.2, 9, 0.28],
		[Vector3(-13.8, 0, 3.0), 1.4, 5, 0.22],
		[Vector3(12.0, 0, -5.5), 1.4, 6, 0.32],
	]
	for s in spots:
		var c: Vector3 = s[0]
		var rad: float = s[1]
		var n: int = s[2]
		var mx: float = s[3]
		for i in n:
			var sz := _rng.randf_range(0.12, mx)
			var p := c + Vector3(_rng.randf_range(-rad, rad), sz * 0.3, _rng.randf_range(-rad * 0.5, rad * 0.5))
			var b := Basis.from_euler(Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf() * TAU, _rng.randf_range(-0.6, 0.6)))
			b = b * Basis.from_scale(Vector3(sz * _rng.randf_range(0.8, 1.6), sz, sz * _rng.randf_range(0.8, 1.4)))
			xfs.append(Transform3D(b, p))
	rub.instance_count = xfs.size()
	for i in xfs.size():
		rub.set_instance_transform(i, xfs[i])
	var rmi := MultiMeshInstance3D.new()
	rmi.name = "Rubble"
	rmi.multimesh = rub
	rmi.material_override = _stone
	add_child(rmi)
	if not preview_mode:
		add_particles(Vector3(18, 6, -16), "ash", {"amount": 40, "lifetime": 6.0,
				"extents": Vector3(10, 4, 4), "color": Color(0.7, 0.75, 0.9, 0.7), "size": 0.05})


# ---------------------------------------------------------------- destructibles
func _armor(pos: Vector3, side: float) -> void:
	var root := Node3D.new()
	root.name = "Armor"
	root.position = pos
	add_child(root)
	var steel := ComicMat.stage(Color(0.5, 0.53, 0.62), {"metallic_sheen": 1.0, "specular_strength": 0.6, "specular_size": 0.35, "rim_strength": 0.6})
	var ink := ComicMat.flat(Color(0.02, 0.02, 0.03))
	add_box(root, Vector3(0.95, 0.3, 0.75), Vector3(0, 0.15, 0), _stone_dark)
	for sx in [-1.0, 1.0]:
		add_box(root, Vector3(0.22, 1.0, 0.28), Vector3(sx * 0.15, 0.8, 0), steel)
		add_sphere(root, 0.2, Vector3(sx * 0.44, 2.28, 0), steel, Vector3(1.1, 0.85, 1.0))
		add_cylinder(root, 0.085, 0.8, Vector3(sx * 0.46, 1.78, 0.02), steel, Vector3(0, 0, sx * 6.0), 0.07, 8)
	add_cylinder(root, 0.33, 0.36, Vector3(0, 1.42, 0), steel, Vector3.ZERO, 0.28, 8)
	add_cylinder(root, 0.3, 0.75, Vector3(0, 1.96, 0), steel, Vector3.ZERO, 0.42, 8)
	add_cylinder(root, 0.19, 0.38, Vector3(0, 2.6, 0), steel, Vector3.ZERO, -1.0, 10)
	add_cylinder(root, 0.2, 0.3, Vector3(0, 2.94, 0), steel, Vector3.ZERO, 0.0, 10)
	add_box(root, Vector3(0.28, 0.04, 0.05), Vector3(0, 2.63, 0.19), ink)
	add_cylinder(root, 0.03, 3.1, Vector3(side * 0.62, 1.65, 0.12), _iron, Vector3.ZERO, -1.0, 6)
	var blade := PrismMesh.new()
	blade.size = Vector3(0.45, 0.6, 0.05)
	add_mesh(root, blade, Vector3(side * 0.78, 2.85, 0.12), _green, Vector3(0, 0, -side * 90.0))
	add_destructible(root, 1.6, Color(0.62, 0.66, 0.75))


func _urn(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Urn"
	root.position = pos
	add_child(root)
	add_cylinder(root, 0.3, 0.3, Vector3(0, 0.15, 0), _stone_dark, Vector3.ZERO, 0.22, 12)
	add_sphere(root, 0.46, Vector3(0, 0.82, 0), _stone_light, Vector3(1, 1.2, 1))
	add_cylinder(root, 0.47, 0.12, Vector3(0, 0.9, 0), _green, Vector3.ZERO, -1.0, 16)
	add_cylinder(root, 0.2, 0.32, Vector3(0, 1.46, 0), _stone_light, Vector3.ZERO, 0.24, 12)
	add_cylinder(root, 0.33, 0.09, Vector3(0, 1.64, 0), _gold, Vector3.ZERO, -1.0, 16)
	add_destructible(root, 1.3, Color(0.55, 0.53, 0.6))


func _build_props() -> void:
	_armor(Vector3(-10.2, 0, -2.6), 1.0)
	_armor(Vector3(10.2, 0, -2.6), -1.0)
	_urn(Vector3(-13.2, 0, -3.0))


# ---------------------------------------------------------------- animation
func update_stage(_delta: float) -> void:
	var fl := _flash
	for i in _beams.size():
		var b: Dictionary = _beams[i]
		var m: ShaderMaterial = b["mat"]
		var base: float = b["base"]
		m.set_shader_parameter("alpha", base * (0.8 + 0.2 * sin(time * 1.1 + float(i) * 1.7)) + fl * 0.05)
	for i in _spots.size():
		var s: Dictionary = _spots[i]
		var l: SpotLight3D = s["light"]
		var e: float = s["base"]
		l.light_energy = e * (0.9 + 0.1 * sin(time * 0.9 + float(i) * 2.3)) * (1.0 + fl * 0.6)
	for f in _flames:
		var n: Node3D = f["node"]
		var ph: float = f["phase"]
		var s1 := sin(time * 11.0 + ph)
		var s2 := sin(time * 17.0 + ph * 1.7)
		n.scale = Vector3(1.0 - 0.08 * s2, 1.0 + 0.2 * s1 + 0.08 * s2, 1.0 - 0.08 * s2)
	for bn in _banners:
		var p: Node3D = bn["node"]
		var ph2: float = bn["phase"]
		p.rotation.z = 0.025 * sin(time * 0.8 + ph2)
	if _storm_light != null:
		_storm_light.light_energy = fl * 3.0
	if _bolt != null:
		_bolt.visible = fl > 0.35
	var g := 1.0 + fl * 0.7
	_glass_mat.albedo_color = Color(g, g, g)
