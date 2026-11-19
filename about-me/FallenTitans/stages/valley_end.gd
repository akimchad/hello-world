extends StageBase
## THE VALLEY OF THE END - storm dusk over the great falls.
## A dark wet rock ledge sits on the river just downstream of a roaring
## waterfall. Two towering stone titans flank the falls: Madara (left; huge
## spiky mane, lamellar armor, two fingers raised) and Hashirama (right;
## helmeted head, armored robe, hands joined in a seal). A low dusk glow breaks
## through the storm behind the falls and back-lights everything; dense mist
## boils up from the plunge pool and drifts down the river, lightning cracks
## across the cel-shaded sky. The fight ledge stays dark and moody so the
## self-lit fighters pop against it.

const CEL := preload("res://shaders/stage_cel.gdshader")
const INK := preload("res://shaders/stage_ink.gdshader")
const SKY := preload("res://shaders/stage_sky.gdshader")
const MIST := preload("res://shaders/stage_mist.gdshader")
const GLOW := preload("res://shaders/stage_particle.gdshader")

const WATER_Y := -0.7
const FALLS_Z := -78.0
const FALLS_TOP := 6.2
const STATUE_Z := -60.0
const STATUE_X := 19.5
const HAZE := Color(0.25, 0.33, 0.4)
const SHADE := Color(0.5, 0.58, 0.78)
const RIM_WARM := Color(1.0, 0.68, 0.45)

var _rng := RandomNumberGenerator.new()
var _bolt_segs: Array = []        # MeshInstance3D (unit-height cylinders)
var _bolt_root: Node3D = null
var _storm_light: DirectionalLight3D = null
var _water_mats: Array = []       # [{mat, base}] water surfaces (flash-lit)
var _canopies: Array = []         # [{node, seed}] swaying tree tops
var _ink_cache: Dictionary = {}
var _sky_mat: ShaderMaterial = null
var _base_ambient: float = 0.4
var _was_flashing: bool = false
var _foam_spots: Array[Vector4] = []


func _init() -> void:
	stage_title = "THE VALLEY OF THE END"
	bounds_x = 10.5


func build() -> void:
	stage_title = "THE VALLEY OF THE END"
	bounds_x = 10.5
	lightning_enabled = true
	lightning_interval = Vector2(4.5, 10.0)
	_rng.seed = 90210
	_base_ambient = 0.42
	setup_environment({
		"bg_color": Color(0.03, 0.05, 0.07),
		"ambient_color": Color(0.36, 0.44, 0.56),
		"ambient_energy": _base_ambient,
		"glow_intensity": 0.7,
		"glow_bloom": 0.03,
		"glow_threshold": 0.95,
		"ssao": not preview_mode,
		"ssr": not preview_mode,
		"saturation": 1.02,
		"contrast": 1.12,
		"exposure": 1.0,
	})
	# cool storm key from the front, faint teal fill, warm dusk back-rim that
	# carves the statues out of the haze and lays a glitter path on the river
	setup_three_point(Color(0.66, 0.76, 1.0), 0.5, Color(0.26, 0.46, 0.56), 0.16,
		RIM_WARM, 0.85, Vector3(-44, 26, 0))
	rim_light.rotation_degrees = Vector3(-13, 168, 0)
	rim_light.light_specular = 1.0
	_storm_light = DirectionalLight3D.new()
	_storm_light.name = "StormFlash"
	_storm_light.light_color = Color(0.78, 0.88, 1.0)
	_storm_light.light_energy = 0.0
	_storm_light.rotation_degrees = Vector3(-50, 172, 0)
	add_child(_storm_light)

	_build_sky()
	_build_falls()
	_build_statue(Vector3(-STATUE_X, WATER_Y - 1.8, STATUE_Z), 30.0, true)
	_build_statue(Vector3(STATUE_X, WATER_Y - 1.8, STATUE_Z), -30.0, false)
	_build_cliffs()
	_build_river()
	_build_ledge()
	_build_bolt()
	_build_particles()


# ---------------------------------------------------------------- materials
func _ink_pass(px: float) -> ShaderMaterial:
	var key := "%.2f" % px
	if _ink_cache.has(key):
		return _ink_cache[key]
	var m := ShaderMaterial.new()
	m.shader = INK
	m.set_shader_parameter("width_px", px)
	m.set_shader_parameter("ink_color", Color(0.012, 0.014, 0.022))
	m.set_shader_parameter("ink_far_color", Color(0.07, 0.1, 0.13))
	m.render_priority = -1
	_ink_cache[key] = m
	return m


## Stage cel material (stage_cel.gdshader) with a crisp screen-space ink hull.
func _cel(color: Color, opts: Dictionary = {}, ink_px: float = 1.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CEL
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("shade_color", SHADE)
	m.set_shader_parameter("haze_color", HAZE)
	m.set_shader_parameter("haze_density", 0.0075)
	m.set_shader_parameter("rim_color", RIM_WARM)
	for k in opts.keys():
		m.set_shader_parameter(k, opts[k])
	if ink_px > 0.0:
		m.next_pass = _ink_pass(ink_px)
	register_flash_material(m)
	return m


func _stone(color: Color, extra: Dictionary = {}, ink_px: float = 1.4) -> ShaderMaterial:
	var o := {
		"noise_amount": 0.3, "noise_scale": 0.5, "bump_amount": 0.7, "bump_scale": 1.3,
		"crack_amount": 0.55, "crack_scale": 0.38, "crack_width": 0.022,
		"moss_amount": 0.3, "moss_color": Color(0.16, 0.26, 0.17),
		"grime_amount": 0.55, "grime_y0": -1.0, "grime_y1": 3.5, "grime_color": Color(0.07, 0.09, 0.1),
		"rim_strength": 0.95, "rim_width": 0.32, "flash_gain": 0.18,
	}
	for k in extra.keys():
		o[k] = extra[k]
	return _cel(color, o, ink_px)


func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var o := a.duplicate()
	for k in b.keys():
		o[k] = b[k]
	return o


func _water(opts: Dictionary) -> ShaderMaterial:
	var p := {
		"deep_color": Color(0.02, 0.07, 0.1),
		"shallow_color": Color(0.1, 0.27, 0.32),
		"foam_color": Color(0.82, 0.9, 0.95),
		"reflect_color": Color(0.42, 0.42, 0.48),
		"ink_color": Color(0.01, 0.03, 0.05),
		"haze_color": HAZE,
		"haze_density": 0.0075,
		"band_ink": 0.25,
		"glint_strength": 2.2,
		"glint_size": 0.35,
		"fresnel_strength": 0.6,
		"diffuse_amount": 0.3,
		"roughness": 0.05,
	}
	for k in opts.keys():
		p[k] = opts[k]
	var m := ComicMat.water(p)
	var eb: float = p.get("emission_boost", 0.35)
	_water_mats.append({"mat": m, "base": eb})
	register_flash_material(m)
	return m


func _ink_flat() -> StandardMaterial3D:
	return ComicMat.flat(Color(0.015, 0.015, 0.025))


# ---------------------------------------------------------------- geometry helpers
## Cylinder stretched between two points (limbs, spikes, bolt segments).
func _segment(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, r_end: float = -1.0, segs: int = 10) -> MeshInstance3D:
	var mi := add_cylinder(parent, r, 1.0, Vector3.ZERO, mat, Vector3.ZERO, r if r_end < 0.0 else r_end, segs)
	_place_segment(mi, a, b)
	return mi


func _place_segment(mi: Node3D, a: Vector3, b: Vector3) -> void:
	mi.transform = _seg_xf(a, b, 1.0)


func _seg_xf(a: Vector3, b: Vector3, w: float) -> Transform3D:
	var d := b - a
	var length := maxf(d.length(), 0.001)
	var dir := d / length
	var q: Quaternion = Quaternion(Vector3.RIGHT, PI)
	if dir.dot(Vector3.UP) > -0.999:
		q = Quaternion(Vector3.UP, dir)
	return Transform3D(Basis(q) * Basis.from_scale(Vector3(w, length, w)), (a + b) * 0.5)


func _box_xf(parent: Node3D, size: Vector3, xf: Transform3D, mat: Material) -> MeshInstance3D:
	var mi := add_box(parent, size, Vector3.ZERO, mat)
	mi.transform = xf
	return mi


func _ell(parent: Node3D, r: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 7
	return add_mesh(parent, sm, pos, mat, rot, scl)


## Low-poly faceted boulder (chiselled, never a shiny egg).
func _rock(parent: Node3D, r: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 7
	sm.rings = 4
	return add_mesh(parent, sm, pos, mat, Vector3(_rng.randf_range(-15, 15), _rng.randf_range(0, 360), _rng.randf_range(-15, 15)), scl)


func _multi(parent: Node3D, mesh: Mesh, xfs: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)
	return mmi


# ---------------------------------------------------------------- sky
func _build_sky() -> void:
	var size := Vector2(560, 130)
	var center := Vector3(0, 32, -165)
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY
	var p := {
		"top_color": Color(0.025, 0.035, 0.07),
		"horizon_color": Color(0.36, 0.3, 0.34),
		"bottom_color": Color(0.12, 0.13, 0.16),
		"horizon": 0.26, "horizon_sharpness": 2.6,
		"glow_pos": Vector2(0.5, 0.68), "glow_color": Color(1.0, 0.5, 0.26),
		"glow_core": 0.012, "glow_radius": 0.26, "glow_strength": 0.95,
		"ray_strength": 0.45, "ray_count": 30.0, "aspect": size.x / size.y,
		"cloud_dark": Color(0.035, 0.045, 0.07), "cloud_mid": Color(0.1, 0.12, 0.17),
		"cloud_lit": Color(0.78, 0.46, 0.34), "cloud_edge": Color(0.015, 0.02, 0.03),
		"cloud_cover": 0.72, "cloud_scale": 2.6, "cloud_speed": 0.012,
		"cloud_low": 0.3, "cloud_high": 1.05, "cloud_softness": 0.018, "edge_ink": 0.55,
		"flash_color": Color(0.82, 0.9, 1.0),
	}
	for k in p.keys():
		_sky_mat.set_shader_parameter(k, p[k])
	var mi := add_quad(self, size, center, _sky_mat)
	mi.name = "Sky"
	register_flash_material(_sky_mat)
	add_parallax(mi, 0.85)
	# distant jagged ranges in two haze layers (silhouettes against the glow)
	var far := Node3D.new()
	add_child(far)
	add_parallax(far, 0.55)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 1
	var m_far := _cel(Color(0.12, 0.15, 0.2), {"noise_amount": 0.2, "haze_density": 0.011, "haze_max": 0.72, "rim_strength": 1.1, "rim_width": 0.2}, 1.0)
	var m_near := _cel(Color(0.08, 0.1, 0.13), {"noise_amount": 0.25, "strata_amount": 0.4, "strata_scale": 0.25, "haze_density": 0.009, "haze_max": 0.6, "rim_strength": 1.0, "rim_width": 0.22}, 1.2)
	var xf_far: Array[Transform3D] = []
	var xf_near: Array[Transform3D] = []
	for i in 14:
		var x := -150.0 + i * 23.0 + _rng.randf_range(-6.0, 6.0)
		if absf(x) < 14.0:
			x += 18.0 * signf(x + 0.01)
		var h := _rng.randf_range(10.0, 18.0) + absf(x) * 0.08
		var w := _rng.randf_range(26.0, 40.0)
		var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(w, h, w * 0.7))
		xf_far.append(Transform3D(b, Vector3(x, h * 0.5 - 4.0, -140.0 + _rng.randf_range(-6.0, 6.0))))
	for i in 10:
		var x := -110.0 + i * 24.0 + _rng.randf_range(-5.0, 5.0)
		if absf(x) < 20.0:
			continue
		var h := _rng.randf_range(8.0, 15.0)
		var w := _rng.randf_range(20.0, 30.0)
		var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(w, h, w * 0.8))
		xf_near.append(Transform3D(b, Vector3(x, h * 0.5 - 3.0, -112.0 + _rng.randf_range(-5.0, 5.0))))
	_multi(far, cone, xf_far, m_far)
	_multi(far, cone, xf_near, m_near)


# ---------------------------------------------------------------- waterfall
func _build_falls() -> void:
	var cliff := _stone(Color(0.17, 0.19, 0.23), {"strata_amount": 0.75, "strata_scale": 0.55, "crack_scale": 0.22,
		"moss_amount": 0.4, "grime_amount": 0.0, "rim_strength": 0.6, "rim_width": 0.18, "bump_amount": 0.4, "haze_density": 0.0085}, 1.3)
	var cliff_d := _stone(Color(0.12, 0.14, 0.17), {"strata_amount": 0.6, "strata_scale": 0.7, "crack_scale": 0.3,
		"grime_amount": 0.0, "rim_strength": 0.5, "rim_width": 0.18, "bump_amount": 0.4, "haze_density": 0.0085}, 1.3)
	var wet := _stone(Color(0.09, 0.11, 0.13), {"wetness": 0.9, "moss_amount": 0.55, "grime_amount": 0.0, "rim_strength": 0.4}, 1.2)
	# cliff behind the falls, with the notch the river pours through
	add_box(self, Vector3(24, 14, 8), Vector3(0, FALLS_TOP - 7.0, FALLS_Z - 4.2), wet)
	add_box(self, Vector3(52, 22, 12), Vector3(-37.5, 7.0 - 11.0, FALLS_Z - 5.5), cliff)
	add_box(self, Vector3(52, 22, 12), Vector3(37.5, 7.4 - 11.0, FALLS_Z - 5.5), cliff)
	# stepped buttresses either side of the falls
	for sd in [-1.0, 1.0]:
		var s: float = sd
		add_box(self, Vector3(5, 9.0, 6), Vector3(s * 13.6, 7.6 - 4.5, FALLS_Z - 1.5), cliff_d, Vector3(0, s * -8.0, s * 3.0))
		add_box(self, Vector3(4, 5.0, 5), Vector3(s * 15.5, 2.6 - 0.5, FALLS_Z + 1.5), cliff, Vector3(0, s * 12.0, 0))
	# jagged crowns along the cliff top
	for i in 12:
		var x := -64.0 + i * 11.6 + _rng.randf_range(-2.5, 2.5)
		if absf(x) < 13.0:
			continue
		var sz := _rng.randf_range(4.0, 7.0)
		var top := 6.6 if x < 0.0 else 7.0
		add_box(self, Vector3(sz, sz, sz), Vector3(x, top + _rng.randf_range(-1.5, 1.0), FALLS_Z - 5.0),
			cliff_d if i % 2 == 0 else cliff,
			Vector3(_rng.randf_range(-20, 20), _rng.randf_range(-30, 30), 45 + _rng.randf_range(-15, 15)))
	# upstream river on top, the lip and the main sheet
	var up := _water({"flow_dir": Vector2(0.0, -1.0), "flow_speed": 2.2, "band_scale": 7.0, "foam_amount": 0.5,
		"wave_height": 0.0, "streak_amount": 0.6, "emission_boost": 0.3, "uv_edge_foam": Vector4(0.06, 0.06, 0.0, 0.25)})
	var pm := PlaneMesh.new()
	pm.size = Vector2(23, 10)
	add_mesh(self, pm, Vector3(0, FALLS_TOP + 0.02, FALLS_Z - 5.0), up)
	var fall := _water({
		"flow_dir": Vector2(0.0, -1.0), "flow_speed": 3.6, "band_scale": 4.0, "foam_amount": 0.95,
		"wave_height": 0.0, "emission_boost": 0.6, "streak_amount": 1.0, "streak_stretch": 30.0, "streak_speed": 2.6,
		"shallow_color": Color(0.38, 0.56, 0.62), "deep_color": Color(0.1, 0.22, 0.27), "foam_color": Color(0.9, 0.96, 1.0),
		"fresnel_strength": 0.2, "normal_strength": 0.4, "glint_strength": 1.0, "cel_bands": 5.0,
		"uv_edge_foam": Vector4(0.05, 0.05, 0.05, 0.3),
	})
	var sheet := add_quad(self, Vector2(22.4, FALLS_TOP - WATER_Y + 0.4), Vector3(0, (FALLS_TOP + WATER_Y) * 0.5, FALLS_Z + 0.2), fall)
	sheet.name = "Waterfall"
	# rock jaws overlapping the sheet's edges so it reads as a carved notch
	for sd in [-1.0, 1.0]:
		var s: float = sd
		add_box(self, Vector3(2.4, FALLS_TOP + 1.6, 3.0), Vector3(s * 11.6, (FALLS_TOP + WATER_Y) * 0.5 + 0.4, FALLS_Z + 0.6), wet, Vector3(0, s * 10.0, s * -3.0))
		_rock(self, 1.6, Vector3(s * 10.8, FALLS_TOP + 0.2, FALLS_Z - 0.2), cliff_d, Vector3(1.0, 0.8, 1.2))
	# rounded lip where the river curls over the edge
	var lip := _water({"flow_dir": Vector2(-1.0, 0.0), "flow_speed": 2.4, "band_scale": 3.0, "foam_amount": 0.8,
		"wave_height": 0.0, "emission_boost": 0.7, "streak_amount": 0.8, "fresnel_strength": 0.3})
	var lc := add_cylinder(self, 0.55, 22.6, Vector3(0, FALLS_TOP - 0.1, FALLS_Z + 0.05), lip, Vector3(0, 0, 90), -1.0, 12)
	lc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# twin side cascades spilling down the buttresses
	var side := _water({"flow_dir": Vector2(0.0, -1.0), "flow_speed": 2.8, "band_scale": 2.4, "foam_amount": 0.8,
		"wave_height": 0.0, "emission_boost": 0.5, "streak_amount": 0.9, "streak_stretch": 9.0,
		"uv_edge_foam": Vector4(0.15, 0.15, 0.05, 0.25)})
	add_quad(self, Vector2(2.6, 6.8), Vector3(-17.2, 6.8 * 0.5 + WATER_Y + 0.3, FALLS_Z + 2.4), side, Vector3(0, 14, 0))
	add_quad(self, Vector2(2.0, 5.8), Vector3(17.8, 5.8 * 0.5 + WATER_Y + 0.4, FALLS_Z + 2.6), side, Vector3(0, -14, 0))
	# boulders breaking the plunge pool
	var rock_d := _stone(Color(0.13, 0.15, 0.18), {"wetness": 0.7, "grime_amount": 0.0, "moss_amount": 0.5}, 1.3)
	for i in 6:
		var x := -12.0 + i * 4.8 + _rng.randf_range(-1.0, 1.0)
		_rock(self, _rng.randf_range(1.2, 2.2), Vector3(x, WATER_Y - 0.2, FALLS_Z + 4.0 + _rng.randf_range(0.0, 2.5)), rock_d, Vector3(1.5, 0.6, 1.1))
	for x in [-7.0, 0.0, 7.0]:
		var fx: float = x
		_foam_spots.append(Vector4(fx, FALLS_Z + 4.5, 5.5, 1.0))
	# soft glow where the falls meet the pool (light source for the mist)
	var g := add_omni(Vector3(0, 2.0, FALLS_Z + 6.0), Color(0.75, 0.88, 1.0), 1.4, 24.0)
	g.light_specular = 0.2


# ---------------------------------------------------------------- statues
func _build_statue(origin: Vector3, yaw: float, madara: bool) -> void:
	var root := Node3D.new()
	root.name = "StatueMadara" if madara else "StatueHashirama"
	root.position = origin
	root.rotation_degrees = Vector3(0, yaw, 0)
	root.scale = Vector3.ONE * 0.9
	add_child(root)
	var col := Color(0.33, 0.29, 0.27) if madara else Color(0.27, 0.3, 0.29)
	var sh := {"haze_density": 0.0035, "rim_strength": 1.6, "rim_width": 0.3, "light_gain": 0.75, "mid_tone": 0.38}
	var stone := _stone(col, sh)
	var plate := _stone(col.lightened(0.12), _merge(sh, {"crack_amount": 0.35, "moss_amount": 0.15, "noise_amount": 0.22}))
	var dark := _stone(col.darkened(0.35), _merge(sh, {"crack_amount": 0.3, "moss_amount": 0.2, "bump_amount": 0.9}))
	var hair := _stone(col.darkened(0.45), _merge(sh, {"crack_amount": 0.25, "moss_amount": 0.1, "bump_amount": 1.0, "noise_amount": 0.35}))
	var ink := _ink_flat()

	# carved plinth rising from the river, half-drowned in mist
	var ped := _stone(Color(0.17, 0.19, 0.22), _merge(sh, {"wetness": 0.6, "strata_amount": 0.5, "grime_y1": 2.4}))
	add_box(root, Vector3(6.4, 1.6, 5.4), Vector3(0, 0.3, 0), ped)
	add_box(root, Vector3(5.2, 0.55, 4.4), Vector3(0, 1.38, 0), ped)
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.4
		_rock(root, _rng.randf_range(1.0, 1.7), Vector3(cos(a) * 3.4, -0.2, sin(a) * 2.9), ped, Vector3(1.4, 0.7, 1.2))
	_foam_spots.append(Vector4(origin.x, origin.z, 3.6, 0.9))

	var body := Node3D.new()
	body.position = Vector3(0, 1.65, 0)
	root.add_child(body)

	# ---- feet + legs
	for sd in [-1.0, 1.0]:
		var s: float = sd
		add_box(body, Vector3(0.9, 0.5, 1.7), Vector3(s * 0.78, 0.25, 0.3), dark, Vector3(0, s * -6.0, 0))
	if madara:
		for sd in [-1.0, 1.0]:
			var s: float = sd
			_segment(body, Vector3(s * 0.72, 5.3, 0), Vector3(s * 0.8, 2.85, 0.05), 0.62, stone, 0.5)
			_segment(body, Vector3(s * 0.8, 2.85, 0.05), Vector3(s * 0.8, 0.45, 0.0), 0.48, stone, 0.4)
			add_box(body, Vector3(0.78, 2.1, 0.3), Vector3(s * 0.8, 1.65, 0.42), plate, Vector3(-4, 0, 0))
			_ell(body, 0.33, Vector3(s * 0.8, 2.9, 0.42), plate, Vector3(1.0, 0.9, 0.7))
	else:
		# long armored robe falling to the feet
		var robe := CylinderMesh.new()
		robe.top_radius = 1.35
		robe.bottom_radius = 2.05
		robe.height = 5.1
		robe.radial_segments = 16
		add_mesh(body, robe, Vector3(0, 0.35 + 2.55, 0), stone, Vector3.ZERO, Vector3(1.0, 1.0, 0.82))
		add_box(body, Vector3(1.1, 4.6, 0.3), Vector3(0, 2.75, 1.42), dark, Vector3(-8, 0, 0))
		# robe folds
		for i in 4:
			var a := deg_to_rad(-60.0 + i * 40.0)
			var x := sin(a) * 1.6
			var z := cos(a) * 1.35
			_segment(body, Vector3(x * 0.85, 5.2, z * 0.85), Vector3(x * 1.25, 0.4, z * 1.22), 0.13, dark, 0.2, 6)

	# ---- hips, armored tassets
	var belt := add_cylinder(body, 1.32, 0.6, Vector3(0, 5.55, 0), dark, Vector3.ZERO, -1.0, 14)
	belt.scale = Vector3(1.0, 1.0, 0.78)
	var n_tas := 9 if madara else 7
	var tas_len := 2.5 if madara else 2.0
	for i in n_tas:
		var a := deg_to_rad(lerpf(-125.0, 125.0, float(i) / float(n_tas - 1)))
		var r := 1.42
		var pos := Vector3(sin(a) * r, 5.3 - tas_len * 0.5, cos(a) * r * 0.82)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, deg_to_rad(13.0))
		_box_xf(body, Vector3(0.98, tas_len, 0.16), Transform3D(b, pos), plate)
		if i % 2 == 0:
			var pos2 := Vector3(sin(a) * (r + 0.12), 5.1 - tas_len * 0.75, cos(a) * (r + 0.12) * 0.82)
			_box_xf(body, Vector3(0.8, tas_len * 0.5, 0.14), Transform3D(b, pos2), dark)

	# ---- torso
	var torso := CylinderMesh.new()
	torso.bottom_radius = 1.12
	torso.top_radius = 1.6 if madara else 1.5
	torso.height = 3.9
	torso.radial_segments = 12
	add_mesh(body, torso, Vector3(0, 5.8 + 1.95, 0), stone, Vector3.ZERO, Vector3(1.0, 1.0, 0.72))
	if madara:
		# lamellar chest armor: overlapping rows of plates
		for i in 5:
			var y := 6.2 + i * 0.68
			var rr := lerpf(1.12, 1.6, (y - 5.8) / 3.9)
			var zf := rr * 0.72
			add_box(body, Vector3(2.0 + i * 0.22, 0.56, 0.26), Vector3(0, y, zf - 0.02), plate, Vector3(-7, 0, 0))
			for sd in [-1.0, 1.0]:
				var s: float = sd
				add_box(body, Vector3(0.7, 0.54, 0.22), Vector3(s * (1.0 + i * 0.11 + 0.35), y, zf - 0.32), plate, Vector3(-7, s * 38.0, 0))
	else:
		# sculpted breastplate + layered abdominal guard
		for sd in [-1.0, 1.0]:
			var s: float = sd
			add_box(body, Vector3(1.32, 1.45, 0.3), Vector3(s * 0.66, 8.55, 1.0), plate, Vector3(-9, s * 12.0, 0))
		for i in 3:
			add_box(body, Vector3(1.9 - i * 0.12, 0.48, 0.26), Vector3(0, 7.45 - i * 0.55, 0.88 - i * 0.03), plate, Vector3(-4, 0, 0))
		add_box(body, Vector3(0.12, 1.5, 0.08), Vector3(0, 8.55, 1.16), dark, Vector3(-9, 0, 0))

	# ---- shoulders + layered pauldrons
	for sd in [-1.0, 1.0]:
		var s: float = sd
		_ell(body, 0.82, Vector3(s * 1.82, 9.22, 0), stone)
		var layers := 4 if madara else 3
		for i in layers:
			add_box(body, Vector3(2.0 - i * 0.1, 0.22, 2.05 - i * 0.1),
				Vector3(s * (1.95 + i * 0.2), 9.88 - i * 0.44, 0), plate if i % 2 == 0 else dark,
				Vector3(0, 0, -s * (26.0 + i * 9.0)))

	# ---- neck, collar, head
	_segment(body, Vector3(0, 9.6, 0), Vector3(0, 10.55, 0.05), 0.42, stone, 0.4, 10)
	if madara:
		add_cylinder(body, 0.72, 0.8, Vector3(0, 10.0, -0.05), dark, Vector3.ZERO, 0.86, 12)
	else:
		add_cylinder(body, 0.6, 0.5, Vector3(0, 9.85, 0), dark, Vector3.ZERO, 0.66, 12)
	var hc := Vector3(0, 11.1, 0.05)
	_ell(body, 0.72, hc, stone, Vector3(0.9, 1.12, 1.0))
	# face: brow, nose, cheekbones, inked eyes and mouth
	add_box(body, Vector3(0.95, 0.12, 0.2), hc + Vector3(0, 0.22, 0.62), stone, Vector3(-10, 0, 0))
	add_box(body, Vector3(0.15, 0.34, 0.2), hc + Vector3(0, -0.06, 0.68), stone, Vector3(-12, 0, 0))
	for sd in [-1.0, 1.0]:
		var s: float = sd
		add_box(body, Vector3(0.26, 0.055, 0.05), hc + Vector3(s * 0.24, 0.08, 0.7), ink, Vector3(0, 0, s * -8.0))
	add_box(body, Vector3(0.3, 0.03, 0.04), hc + Vector3(0, -0.4, 0.64), ink)
	add_box(body, Vector3(0.8, 0.3, 0.4), hc + Vector3(0, -0.6, 0.42), stone, Vector3(18, 0, 0))

	if madara:
		_madara_mane(body, hc, hair)
		# right arm raised: two fingers up before the face
		_segment(body, Vector3(-1.85, 9.15, 0), Vector3(-2.08, 7.35, 0.75), 0.44, stone, 0.38)
		_segment(body, Vector3(-2.08, 7.35, 0.75), Vector3(-0.85, 9.0, 1.5), 0.4, dark, 0.32)
		_segment(body, Vector3(-1.85, 7.85, 1.05), Vector3(-1.05, 8.85, 1.45), 0.42, plate, 0.36, 8)
		add_box(body, Vector3(0.42, 0.6, 0.3), Vector3(-0.74, 9.36, 1.52), stone, Vector3(0, 0, -10))
		_segment(body, Vector3(-0.82, 9.62, 1.55), Vector3(-0.9, 10.32, 1.55), 0.085, stone, 0.075, 6)
		_segment(body, Vector3(-0.66, 9.62, 1.55), Vector3(-0.7, 10.28, 1.55), 0.085, stone, 0.075, 6)
		add_box(body, Vector3(0.36, 0.22, 0.24), Vector3(-0.66, 9.5, 1.66), stone)
		# left arm hanging, fist clenched
		_segment(body, Vector3(1.85, 9.15, 0), Vector3(2.22, 7.25, 0.15), 0.44, stone, 0.38)
		_segment(body, Vector3(2.22, 7.25, 0.15), Vector3(2.36, 5.5, 0.55), 0.4, dark, 0.32)
		_segment(body, Vector3(2.25, 6.9, 0.25), Vector3(2.34, 5.85, 0.48), 0.42, plate, 0.36, 8)
		_ell(body, 0.36, Vector3(2.38, 5.15, 0.6), stone, Vector3(0.9, 1.1, 1.0))
	else:
		_hashirama_head(body, hc, hair, plate, dark)
		# both arms join in the seal of confrontation before the chest
		for sd in [-1.0, 1.0]:
			var s: float = sd
			_segment(body, Vector3(s * 1.85, 9.15, 0), Vector3(s * 2.1, 7.4, 0.8), 0.44, stone, 0.38)
			_segment(body, Vector3(s * 2.1, 7.4, 0.8), Vector3(s * 0.4, 8.55, 1.5), 0.38, stone, 0.31)
			# wide robe sleeves hanging from the forearms
			_segment(body, Vector3(s * 1.55, 7.85, 1.15), Vector3(s * 1.7, 6.25, 1.3), 0.42, dark, 0.78, 10)
			add_box(body, Vector3(0.42, 0.56, 0.32), Vector3(s * 0.22, 8.75, 1.6), stone, Vector3(0, 0, s * 12.0))
		_segment(body, Vector3(-0.27, 9.0, 1.62), Vector3(-0.29, 9.62, 1.62), 0.08, stone, 0.07, 6)
		_segment(body, Vector3(-0.12, 9.0, 1.62), Vector3(-0.13, 9.58, 1.62), 0.08, stone, 0.07, 6)
		add_box(body, Vector3(0.5, 0.26, 0.2), Vector3(0.0, 8.62, 1.78), stone)
		# robe cape behind
		add_box(body, Vector3(2.8, 5.8, 0.35), Vector3(0, 6.4, -1.15), dark, Vector3(6, 0, 0))

	# moss caps + water stains
	var moss := _cel(Color(0.15, 0.24, 0.14), {"noise_amount": 0.4, "bump_amount": 0.8, "rim_strength": 0.8, "haze_density": 0.0042}, 1.1)
	_ell(body, 0.75, Vector3(-1.95, 9.95, -0.2), moss, Vector3(1.4, 0.35, 1.2))
	add_box(root, Vector3(5.3, 0.12, 4.5), Vector3(0, 1.67, 0), moss)


func _madara_mane(body: Node3D, hc: Vector3, hair: Material) -> void:
	_ell(body, 1.0, hc + Vector3(0, 0.1, -0.5), hair, Vector3(1.3, 1.2, 1.1))
	_ell(body, 1.2, hc + Vector3(0, -1.6, -0.9), hair, Vector3(1.4, 1.6, 0.7))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	var xfs: Array[Transform3D] = []
	# the great mane: spikes fanning back and cascading down to mid-back
	for i in 34:
		var t := float(i) / 33.0
		var yaw_a := deg_to_rad(lerpf(-150.0, 150.0, t) + _rng.randf_range(-8.0, 8.0))
		var pitch := deg_to_rad(_rng.randf_range(-70.0, 38.0))
		var dir := Vector3(sin(yaw_a) * cos(pitch), sin(pitch), -cos(yaw_a) * cos(pitch))
		dir = (dir + Vector3(0, -0.55, -0.5)).normalized()
		var base := hc + Vector3(sin(yaw_a) * 0.55, 0.25 + sin(pitch) * 0.3, -absf(cos(yaw_a)) * 0.5)
		var ln := _rng.randf_range(2.0, 3.6) * (1.45 if pitch < 0.0 else 1.0)
		var w := _rng.randf_range(0.7, 1.15)
		xfs.append(_seg_xf(base, base + dir * ln, w))
	# lower cascade down the back
	for i in 12:
		var x := _rng.randf_range(-1.3, 1.3)
		var base := hc + Vector3(x, _rng.randf_range(-1.2, -0.2), -0.9)
		var dir := Vector3(x * 0.25, -1.0, -0.35 + _rng.randf_range(-0.15, 0.1)).normalized()
		xfs.append(_seg_xf(base, base + dir * _rng.randf_range(2.2, 3.4), _rng.randf_range(0.7, 1.0)))
	# bangs: one heavy lock sweeping over the right eye + side locks
	xfs.append(_seg_xf(hc + Vector3(-0.15, 0.7, 0.35), hc + Vector3(-0.42, -0.55, 0.85), 0.55))
	for sd in [-1.0, 1.0]:
		var s: float = sd
		xfs.append(_seg_xf(hc + Vector3(s * 0.55, 0.45, 0.2), hc + Vector3(s * 0.95, -0.9, 0.45), 0.42))
		xfs.append(_seg_xf(hc + Vector3(s * 0.75, 0.2, -0.05), hc + Vector3(s * 1.35, -1.6, 0.15), 0.5))
	xfs.append(_seg_xf(hc + Vector3(0.25, 0.75, 0.3), hc + Vector3(0.55, 1.35, 0.75), 0.4))
	_multi(body, cone, xfs, hair)


func _hashirama_head(body: Node3D, hc: Vector3, hair: Material, plate: Material, dark: Material) -> void:
	# long straight hair falling down the back + side locks over the chest
	add_box(body, Vector3(1.75, 4.6, 0.5), hc + Vector3(0, -2.0, -0.78), hair, Vector3(9, 0, 0))
	for sd in [-1.0, 1.0]:
		var s: float = sd
		add_box(body, Vector3(0.36, 2.4, 0.3), hc + Vector3(s * 0.78, -1.45, 0.35), hair, Vector3(-6, 0, s * 4.0))
	# helmet: dome, armored brow band, cheek guards, layered neck guard, crest
	_ell(body, 0.8, hc + Vector3(0, 0.32, -0.06), plate, Vector3(1.02, 0.72, 1.06))
	add_box(body, Vector3(1.55, 0.38, 0.24), hc + Vector3(0, 0.42, 0.66), plate, Vector3(-10, 0, 0))
	add_box(body, Vector3(1.2, 0.08, 0.06), hc + Vector3(0, 0.42, 0.79), dark, Vector3(-10, 0, 0))
	for sd in [-1.0, 1.0]:
		var s: float = sd
		add_box(body, Vector3(0.2, 1.0, 0.95), hc + Vector3(s * 0.78, -0.08, 0.02), plate, Vector3(0, 0, s * 7.0))
	for i in 2:
		add_box(body, Vector3(1.95 + i * 0.25, 0.22, 1.1), hc + Vector3(0, 0.08 - i * 0.32, -0.62 - i * 0.12), plate if i == 0 else dark, Vector3(-22 - i * 8, 0, 0))
	var crest := PrismMesh.new()
	crest.size = Vector3(0.5, 0.55, 0.16)
	add_mesh(body, crest, hc + Vector3(0, 0.92, 0.42), plate, Vector3(-18, 0, 0))


# ---------------------------------------------------------------- canyon walls
func _build_cliffs() -> void:
	var rk := {"strata_amount": 0.75, "strata_scale": 0.55, "crack_scale": 0.22, "grime_amount": 0.4, "grime_y1": 2.0,
		"rim_width": 0.16, "rim_strength": 0.35, "bump_amount": 0.45}
	var rock := _stone(Color(0.15, 0.17, 0.2), rk, 1.3)
	var rock_d := _stone(Color(0.1, 0.12, 0.15), _merge(rk, {"strata_scale": 0.7}), 1.3)
	var wet := _stone(Color(0.1, 0.12, 0.14), {"wetness": 0.8, "moss_amount": 0.5, "grime_amount": 0.0, "rim_strength": 0.4}, 1.2)
	var zs: Array[float] = [-24.0, -31.0, -38.0, -45.0, -52.0, -59.0, -66.0, -73.0]
	for sd in [-1.0, 1.0]:
		var side: float = sd
		for i in zs.size():
			var z: float = zs[i] + _rng.randf_range(-1.5, 1.5)
			var x := side * (21.0 + absf(z) * 0.14 + _rng.randf_range(-1.5, 1.5))
			var w := _rng.randf_range(8.0, 12.0)
			var h := 3.5 + absf(z) * 0.13 + _rng.randf_range(0.0, 3.5)
			var d := _rng.randf_range(8.0, 11.0)
			var m1 := rock if i % 2 == 0 else rock_d
			var m2 := rock_d if i % 2 == 0 else rock
			# main mass, tilted like a fractured slab
			add_box(self, Vector3(w, h + 4.0, d), Vector3(x + side * w * 0.3, h * 0.5 - 2.0, z), m1,
				Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-20, 20), side * _rng.randf_range(4, 12)))
			# jagged crowns breaking the silhouette
			for j in 2:
				var cs := _rng.randf_range(3.0, 5.5)
				add_box(self, Vector3(cs, cs * 1.3, cs), Vector3(x + side * (w * 0.1 + j * 3.0) + _rng.randf_range(-1.5, 1.5), h + 0.6 + j * 0.8, z + _rng.randf_range(-2.0, 2.0)), m2,
					Vector3(_rng.randf_range(-25, 25), _rng.randf_range(0, 90), 45 + _rng.randf_range(-20, 20)))
			# a ledge shelf with moss partway up
			if i % 3 == 1:
				add_box(self, Vector3(w * 0.8, 0.9, d * 0.7), Vector3(x - side * 1.0, h * 0.45, z + 1.5), wet, Vector3(0, _rng.randf_range(-15, 15), side * 6.0))
			# wet skirt boulders where the cliff meets the water
			_rock(self, _rng.randf_range(1.4, 2.4), Vector3(x - side * w * 0.2, WATER_Y, z + d * 0.4), wet, Vector3(1.3, 0.6, 1.0))
	# low rock formations framing the fight ledge (seen when the camera pans)
	for sd in [-1.0, 1.0]:
		var side: float = sd
		_rock(self, 2.6, Vector3(side * 22.0, -0.4, -11.0), rock_d, Vector3(1.6, 0.9, 1.2))
		_rock(self, 1.8, Vector3(side * 18.0, -0.3, -9.0), wet, Vector3(1.4, 0.7, 1.0))


func _tree(pos: Vector3, s: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	add_child(root)
	var bark := _cel(Color(0.16, 0.1, 0.09), {"noise_amount": 0.3, "rim_strength": 0.6}, 1.0)
	_segment(root, Vector3.ZERO, Vector3(0.2, 2.6, 0), 0.22, bark, 0.12, 7)
	_segment(root, Vector3(0.1, 1.6, 0), Vector3(0.9, 2.6, 0.1), 0.1, bark, 0.05, 5)
	_segment(root, Vector3(0.12, 1.9, 0), Vector3(-0.7, 2.7, 0.0), 0.09, bark, 0.04, 5)
	var crown := Node3D.new()
	crown.position = Vector3(0.2, 3.0, 0)
	root.add_child(crown)
	var leaf_cols: Array[Color] = [Color(0.66, 0.2, 0.07), Color(0.52, 0.1, 0.07), Color(0.72, 0.36, 0.1)]
	for i in 3:
		var lc: Color = leaf_cols[i]
		_rock(crown, _rng.randf_range(0.9, 1.2), Vector3((i - 1) * 0.75, _rng.randf_range(-0.2, 0.4), _rng.randf_range(-0.3, 0.3)),
			_cel(lc, {"noise_amount": 0.25, "noise_scale": 1.2, "bump_amount": 0.7, "bump_scale": 2.0, "rim_strength": 1.2, "rim_width": 0.3, "shade_color": Color(0.55, 0.42, 0.6)}, 1.0),
			Vector3(1.1, 0.85, 1.0))
	_canopies.append({"node": crown, "seed": _rng.randf() * 10.0})


# ---------------------------------------------------------------- river + ledge
func _build_river() -> void:
	var rock_d := _stone(Color(0.13, 0.15, 0.18), {"wetness": 0.75, "moss_amount": 0.45, "grime_amount": 0.0}, 1.3)
	var rocks: Array[Vector3] = [
		Vector3(-9.0, -20.0, 1.5), Vector3(7.0, -27.0, 1.3), Vector3(14.0, -15.0, 1.0),
		Vector3(-14.0, -38.0, 1.8), Vector3(2.5, -45.0, 1.4), Vector3(-6.0, -57.0, 1.2), Vector3(9.5, -52.0, 1.6),
	]
	for rv in rocks:
		var r: float = rv.z
		_rock(self, r, Vector3(rv.x, WATER_Y - r * 0.15, rv.y), rock_d, Vector3(1.35, 0.7, 1.0))
		if _foam_spots.size() < 12:
			_foam_spots.append(Vector4(rv.x, rv.y, r * 1.25, 0.9))
	var spots := PackedVector4Array()
	for v in _foam_spots:
		spots.append(v)
	while spots.size() < 12:
		spots.append(Vector4(0, 0, 0, 0))
	var river := _water({
		"flow_dir": Vector2(0.0, -1.0), "flow_speed": 2.0, "band_scale": 30.0, "foam_amount": 0.2,
		"wave_height": 0.04, "reflect_amount": 0.2, "emission_boost": 0.12,
		"reflect_color": Color(0.34, 0.25, 0.24), "fresnel_strength": 0.45,
		"streak_amount": 0.7, "streak_stretch": 30.0, "streak_speed": 2.4, "normal_strength": 1.1,
		"foam_spots": spots, "foam_spot_count": mini(_foam_spots.size(), 12), "wake_dir": Vector2(0.0, 1.0),
		"shore_z": -6.9, "shore_width": 1.4,
	})
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 92)
	pm.subdivide_width = 48
	pm.subdivide_depth = 32
	add_mesh(self, pm, Vector3(0, WATER_Y, -40), river)


func _build_ledge() -> void:
	var ledge := _cel(Color(0.2, 0.2, 0.215), {
		"shade_color": Color(0.58, 0.62, 0.72),
		"noise_amount": 0.4, "noise_scale": 0.55, "bump_amount": 0.45, "bump_scale": 2.2,
		"crack_amount": 0.75, "crack_scale": 0.42, "crack_width": 0.018,
		"wetness": 0.45, "rim_strength": 0.0, "specular_strength": 0.0,
		"focus_dark": 0.55, "focus_width": 2.2, "haze_density": 0.0,
	}, 0.0)
	add_box(self, Vector3(70, 1, 13.4), Vector3(0, -0.5, -0.3), ledge)
	var skirt := _stone(Color(0.13, 0.14, 0.17), {"wetness": 0.8, "strata_amount": 0.6, "grime_amount": 0.7, "grime_y1": 0.2}, 1.1)
	add_box(self, Vector3(70, 2.6, 1.4), Vector3(0, -1.2, -7.0), skirt, Vector3(-10, 0, 0))
	# glossy puddles: dark mirrors for the falls + lightning (SSR)
	var pud := _water({"deep_color": Color(0.02, 0.04, 0.06), "shallow_color": Color(0.06, 0.1, 0.13),
		"reflect_color": Color(0.35, 0.38, 0.45), "flow_dir": Vector2(1.0, 0.3), "flow_speed": 0.1, "band_scale": 3.0,
		"foam_amount": 0.0, "wave_height": 0.0, "reflect_amount": 0.3, "emission_boost": 0.05, "streak_amount": 0.0,
		"band_ink": 0.0, "haze_density": 0.0, "glint_strength": 0.5, "glint_size": 0.15})
	var pud_spots: Array[Vector3] = [Vector3(-6.5, 0.008, -2.6), Vector3(4.2, 0.008, -3.6), Vector3(9.0, 0.008, 1.6), Vector3(-12.5, 0.008, 1.0), Vector3(0.8, 0.008, 2.4)]
	for c in pud_spots:
		for j in 2:
			var pmi := add_cylinder(self, _rng.randf_range(0.5, 1.0), 0.01, c + Vector3(j * 0.8, j * 0.001, j * 0.2), pud, Vector3(0, _rng.randf_range(0, 90), 0), -1.0, 10)
			pmi.scale = Vector3(1.7, 1.0, 0.75)
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# low wet boulders along the back lip (behind the fighters)
	var rock := _stone(Color(0.2, 0.21, 0.24), {"wetness": 0.5, "grime_amount": 0.35, "grime_y1": 0.4, "moss_amount": 0.35}, 1.3)
	var rock_d := _stone(Color(0.14, 0.15, 0.18), {"wetness": 0.6, "grime_amount": 0.3, "grime_y1": 0.4, "moss_amount": 0.4}, 1.3)
	for i in 13:
		var x := -28.0 + i * 4.6 + _rng.randf_range(-1.0, 1.0)
		var r: float = _rng.randf_range(0.45, 0.95) if absf(x) < 11.0 else _rng.randf_range(0.9, 1.9)
		_rock(self, r, Vector3(x, r * 0.15, -6.0 + _rng.randf_range(-0.3, 0.4)), rock if i % 2 == 0 else rock_d, Vector3(1.4, 0.7, 1.0))
	# ruined shrine pillars + toppled drum off to the sides
	add_cylinder(self, 0.62, 3.0, Vector3(-14.5, 1.5, -4.4), rock, Vector3(0, 0, 4), -1.0, 10)
	add_box(self, Vector3(1.7, 0.4, 1.7), Vector3(-14.5, 3.1, -4.4), rock_d, Vector3(0, 20, 8))
	add_cylinder(self, 0.62, 1.5, Vector3(15.2, 0.75, -4.8), rock, Vector3(0, 0, -6), -1.0, 10)
	add_cylinder(self, 0.6, 3.2, Vector3(17.6, 0.58, -3.0), rock_d, Vector3(0, 30, 90), -1.0, 10)
	# stone lanterns (toro) - destructible
	_lantern(Vector3(-11.6, 0, -4.6))
	_lantern(Vector3(12.4, 0, -5.0))
	# autumn trees on the banks
	var bank := _stone(Color(0.15, 0.16, 0.19), {"wetness": 0.5, "moss_amount": 0.5}, 1.2)
	var banks: Array[Vector3] = [Vector3(-22.0, 0.0, -30.0), Vector3(23.5, 0.0, -42.0), Vector3(-26.0, 0.0, -56.0)]
	for tp in banks:
		_rock(self, 2.2, tp + Vector3(0, -0.9, 0), bank, Vector3(1.5, 0.5, 1.2))
		_tree(tp, _rng.randf_range(1.5, 1.9))
	_tree(Vector3(-19.5, 0.0, -4.2), 1.6)
	_tree(Vector3(21.5, 0.0, -4.6), 1.8)
	# low foreground dressing (< 0.6 m) - wet pebbles + dark grass tufts
	var grass := _cel(Color(0.32, 0.2, 0.08), {"rim_strength": 0.8, "noise_amount": 0.2, "haze_density": 0.0}, 1.0)
	var pebble := _stone(Color(0.15, 0.16, 0.19), {"wetness": 0.6, "haze_density": 0.0, "grime_amount": 0.0}, 1.2)
	var pxf: Array[Transform3D] = []
	for i in 22:
		var x := _rng.randf_range(-24.0, 24.0)
		var z := _rng.randf_range(2.2, 5.6)
		var r := _rng.randf_range(0.08, 0.3)
		var b := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, 0.0)) * Basis.from_scale(Vector3(r * 1.5, r * 0.6, r * 1.1))
		pxf.append(Transform3D(b, Vector3(x, r * 0.15, z)))
	var peb := SphereMesh.new()
	peb.radius = 1.0
	peb.height = 2.0
	peb.radial_segments = 7
	peb.rings = 4
	_multi(self, peb, pxf, pebble)
	for i in 5:
		var x := _rng.randf_range(-20.0, 20.0)
		var z := _rng.randf_range(2.6, 4.8)
		for j in 3:
			add_cylinder(self, 0.06, _rng.randf_range(0.3, 0.5), Vector3(x + j * 0.12, 0.18, z + j * 0.05),
				grass, Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-25, 25)), 0.0, 4)


func _lantern(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Lantern"
	root.position = pos
	add_child(root)
	var st := _stone(Color(0.3, 0.3, 0.32), {"moss_amount": 0.45, "grime_amount": 0.4, "grime_y0": 0.0, "grime_y1": 0.8, "haze_density": 0.0}, 1.4)
	add_box(root, Vector3(0.9, 0.25, 0.9), Vector3(0, 0.125, 0), st)
	add_cylinder(root, 0.16, 0.9, Vector3(0, 0.7, 0), st, Vector3.ZERO, 0.13, 8)
	add_box(root, Vector3(0.75, 0.16, 0.75), Vector3(0, 1.22, 0), st)
	add_box(root, Vector3(0.5, 0.42, 0.5), Vector3(0, 1.51, 0), st)
	var glow := ComicMat.flat(Color(1.0, 0.62, 0.28), 2.2)
	add_box(root, Vector3(0.28, 0.24, 0.52), Vector3(0, 1.51, 0), glow)
	add_box(root, Vector3(0.52, 0.24, 0.28), Vector3(0, 1.51, 0), glow)
	var roof := CylinderMesh.new()
	roof.top_radius = 0.05
	roof.bottom_radius = 0.62
	roof.height = 0.4
	roof.radial_segments = 4
	add_mesh(root, roof, Vector3(0, 1.92, 0), st, Vector3(0, 45, 0))
	add_sphere(root, 0.1, Vector3(0, 2.18, 0), st)
	var l := add_omni(pos + Vector3(0, 1.5, 0.4), Color(1.0, 0.6, 0.3), 1.1, 3.6)
	l.light_specular = 0.1
	add_flicker(l, 1.1, 7.0, 0.18)
	add_destructible(root, 1.4, Color(0.42, 0.42, 0.45))


# ---------------------------------------------------------------- lightning
func _build_bolt() -> void:
	_bolt_root = Node3D.new()
	_bolt_root.visible = false
	add_child(_bolt_root)
	var core := ComicMat.flat(Color(0.9, 0.95, 1.0), 4.0)
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.albedo_color = Color(0.35, 0.55, 1.0, 0.55)
	halo.cull_mode = BaseMaterial3D.CULL_DISABLED
	# core segments first (0..8), then a soft additive halo (9..17)
	for i in 18:
		var is_core := i < 9
		var r: float = 0.22 if (i % 9) < 7 else 0.12
		var seg := add_cylinder(_bolt_root, r if is_core else r * 4.0, 1.0, Vector3.ZERO, core if is_core else halo, Vector3.ZERO, -1.0, 6)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bolt_segs.append(seg)


func trigger_lightning() -> void:
	super()
	if _bolt_root == null:
		return
	# strikes down onto the cliff crowns behind the statues
	var x := _rng.randf_range(-48.0, 48.0)
	if absf(x) < 10.0:
		x += 16.0 * signf(x + 0.001)
	var p := Vector3(x, 30.0, FALLS_Z - 12.0)
	var pts: Array[Vector3] = [p]
	for i in 7:
		p = p + Vector3(_rng.randf_range(-2.6, 2.6), -_rng.randf_range(2.2, 3.0), 0)
		pts.append(p)
	var f0: Vector3 = pts[2]
	var f1: Vector3 = pts[4]
	var ends: Array[Vector3] = [
		f0 + Vector3(_rng.randf_range(2.0, 5.0) * signf(_rng.randf() - 0.5), -3.5, 0),
		f1 + Vector3(_rng.randf_range(2.0, 5.0) * signf(_rng.randf() - 0.5), -3.0, 0),
	]
	for layer in 2:
		var back := Vector3(0, 0, -0.6 * layer)
		var o: int = layer * 9
		for i in 7:
			_place_segment(_bolt_segs[o + i], pts[i] + back, pts[i + 1] + back)
		_place_segment(_bolt_segs[o + 7], f0 + back, ends[0] + back)
		_place_segment(_bolt_segs[o + 8], f1 + back, ends[1] + back)
	if _sky_mat != null:
		# map the strike into the sky quad's UV (quad 560 x 130 centred at y 32)
		var u := clampf(0.5 + x / 560.0 * 1.15, 0.0, 1.0)
		_sky_mat.set_shader_parameter("flash_pos", Vector2(u, 0.5))


# ---------------------------------------------------------------- particles
func _mist_mat(tint: Color, opacity: float, softness: float = 0.6, glow: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MIST
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("opacity", opacity)
	m.set_shader_parameter("softness", softness)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("flash_color", Color(0.85, 0.92, 1.0))
	register_flash_material(m)
	return m


## Soft billboard emitter (mist / spray / drifting veils) using stage_mist.
func _mist(pos: Vector3, amount: int, extents: Vector3, size: float, lifetime: float, mat: ShaderMaterial,
		vel: Vector2, gravity: Vector3, dir: Vector3 = Vector3.UP, spread: float = 35.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = maxi(1, mini(amount, 300))
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = dir
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.55))
	curve.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.7, Color(1, 1, 1, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	p.mesh = q
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _build_particles() -> void:
	var k := 0.3 if preview_mode else 1.0
	var mist_c := Color(0.46, 0.53, 0.58)
	# boiling plunge-pool mist (big, dense, lit by the falls glow)
	_mist(Vector3(0, 0.6, FALLS_Z + 4.0), int(240 * k), Vector3(13, 1.2, 3.5), 6.5, 6.0,
		_mist_mat(mist_c, 0.2, 0.65, 0.2), Vector2(0.6, 2.2), Vector3(0.0, 0.35, 0.9))
	# veil climbing the face of the falls
	_mist(Vector3(0, 2.6, FALLS_Z + 2.5), int(90 * k), Vector3(12, 2.5, 1.5), 7.0, 7.0,
		_mist_mat(mist_c, 0.07, 0.7, 0.2), Vector2(0.2, 0.8), Vector3(0.0, 0.25, 0.4))
	# spray bursting out of the impact zone
	var spray := _mist(Vector3(0, 0.0, FALLS_Z + 2.5), int(170 * k), Vector3(11, 0.4, 1.5), 1.6, 2.2,
		_mist_mat(Color(0.7, 0.78, 0.84), 0.5, 0.5, 0.3), Vector2(3.0, 6.5), Vector3(0.0, -3.2, 0.0), Vector3(0, 0.7, 1.0), 45.0)
	spray.scale_amount_min = 0.4
	spray.scale_amount_max = 1.2
	# drifting spray veils rolling down the river toward the ledge
	_mist(Vector3(0, 0.9, -40.0), int(70 * k), Vector3(38, 0.8, 28), 6.0, 11.0,
		_mist_mat(mist_c, 0.045, 0.75), Vector2(0.2, 0.6), Vector3(0.25, 0.04, 0.7), Vector3(0.2, 0.3, 1.0), 25.0)
	# mist pooling round the statue plinths
	for sd in [-1.0, 1.0]:
		var s: float = sd
		_mist(Vector3(s * STATUE_X, -0.2, STATUE_Z), int(60 * k), Vector3(4.5, 0.6, 3.5), 5.0, 6.0,
			_mist_mat(mist_c, 0.16, 0.7), Vector2(0.2, 0.7), Vector3(0.1, 0.12, 0.3))
	# white water slapping against the ledge lip
	_mist(Vector3(0, -0.35, -7.4), int(90 * k), Vector3(26, 0.15, 0.4), 0.9, 1.4,
		_mist_mat(Color(0.6, 0.66, 0.7), 0.4, 0.5), Vector2(0.6, 1.6), Vector3(0, -1.2, 0.3), Vector3(0, 1, 0.4), 30.0)
	if preview_mode:
		return
	# glinting droplets in the spray (additive)
	var dm := ShaderMaterial.new()
	dm.shader = GLOW
	dm.set_shader_parameter("intensity", 1.6)
	var drops := CPUParticles3D.new()
	drops.position = Vector3(0, 0.5, FALLS_Z + 3.0)
	drops.amount = 160
	drops.lifetime = 1.6
	drops.preprocess = 1.6
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(11, 0.5, 1.5)
	drops.direction = Vector3(0, 0.8, 1.0)
	drops.spread = 40.0
	drops.gravity = Vector3(0, -6.0, 0)
	drops.initial_velocity_min = 3.0
	drops.initial_velocity_max = 7.0
	drops.color = Color(0.75, 0.88, 1.0, 0.8)
	var dq := QuadMesh.new()
	dq.size = Vector2(0.14, 0.14)
	drops.mesh = dq
	drops.material_override = dm
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)
	# autumn leaves on the storm wind (sparse, muted)
	var l1 := add_particles(Vector3(-8, 5.0, -3.0), "leaves", {
		"amount": 40, "extents": Vector3(22, 5, 6),
		"color": Color(0.62, 0.26, 0.1), "lifetime": 8.0, "size": 0.1,
	})
	l1.gravity = Vector3(0.9, -0.45, 0)
	var l2 := add_particles(Vector3(-8, 6.0, -12.0), "leaves", {
		"amount": 30, "extents": Vector3(26, 6, 6),
		"color": Color(0.5, 0.14, 0.08), "lifetime": 9.0, "size": 0.11,
	})
	l2.gravity = Vector3(1.0, -0.4, 0)


# ---------------------------------------------------------------- animation
func update_stage(_delta: float) -> void:
	if _storm_light != null:
		_storm_light.light_energy = _flash * 1.8
	if _bolt_root != null:
		_bolt_root.visible = _flash > 0.15
	if env != null:
		env.ambient_light_energy = _base_ambient + _flash * 0.55
	for c in _canopies:
		var cd: Dictionary = c
		var n: Node3D = cd["node"]
		var sd: float = cd["seed"]
		n.rotation = Vector3(0, 0, sin(time * 1.3 + sd) * 0.05 + sin(time * 3.1 + sd) * 0.015)
	if _flash > 0.0 or _was_flashing:
		_was_flashing = _flash > 0.0
		for wm in _water_mats:
			var wd: Dictionary = wm
			var mat: ShaderMaterial = wd["mat"]
			var base: float = wd["base"]
			mat.set_shader_parameter("emission_boost", base + _flash * 0.6)
