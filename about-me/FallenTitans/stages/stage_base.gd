class_name StageBase
extends Node3D
## Base class for all stages. A stage builds itself procedurally in build():
## floor, mid-ground props, deep background layers, backdrop sky, lighting,
## environment and particles - everything shaded with the comic-ink shaders.
##
## Coordinate rules: fighters live on the X/Y plane at Z = 0, floor at Y = 0,
## camera sits at +Z looking toward -Z. Put background at negative Z (deeper =
## more parallax), foreground dressing at small positive Z (keep it low so it
## never hides the fighters).

## Emitted on every lightning strike so the Battle can flash the screen.
signal lightning_struck(strength: float)

var stage_title: String = "STAGE"
var bounds_x: float = 11.0
var floor_y: float = 0.0
var env: Environment
var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var rim_light: DirectionalLight3D
var camera: Camera3D = null
var time: float = 0.0
var preview_mode: bool = false

var _parallax: Array = []          # [{node, factor, base_x}]
var _flickers: Array = []          # [{light, base, speed, amount, seed}]
var _destructibles: Array = []     # [{node, radius, color, broken}]
var _flash_mats: Array = []        # ShaderMaterials with a "flash" uniform
var _flash: float = 0.0
var _lightning_timer: float = 4.0
var lightning_enabled: bool = false
var lightning_interval: Vector2 = Vector2(4.0, 9.0)


func _ready() -> void:
	build()


## Override in subclasses.
func build() -> void:
	setup_environment({})
	setup_three_point()
	add_box(self, Vector3(30, 1, 8), Vector3(0, -0.5, 0), ComicMat.stage(Color(0.4, 0.4, 0.45)))


## Override for per-frame stage animation.
func update_stage(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	time += delta
	if camera != null:
		for p in _parallax:
			var n: Node3D = p["node"]
			if is_instance_valid(n):
				n.position.x = p["base_x"] + camera.global_position.x * p["factor"]
	for f in _flickers:
		var l: Light3D = f["light"]
		if is_instance_valid(l):
			var s: float = f["speed"]
			var amt: float = f["amount"]
			var sd: float = f["seed"]
			var n := sin(time * s + sd) * 0.5 + sin(time * s * 2.7 + sd * 3.0) * 0.3
			if f.get("hard", false):
				n = 1.0 if sin(time * s + sd) > -0.7 else -1.0
			l.light_energy = maxf(0.0, f["base"] * (1.0 + n * amt))
	if lightning_enabled:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(lightning_interval.x, lightning_interval.y)
			trigger_lightning()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 3.5)
		var v := _flash * (0.6 + 0.4 * sin(time * 60.0))
		for m in _flash_mats:
			(m as ShaderMaterial).set_shader_parameter("flash", v)
		if rim_light != null:
			rim_light.light_energy = rim_light.get_meta("base_energy", 1.0) + v * 4.0
	update_stage(delta)


# ---------------------------------------------------------------- environment & light
## opts: bg_color, ambient_color, ambient_energy, glow, glow_intensity, glow_bloom,
## fog (bool), fog_color, fog_density, ssao, ssr, volumetric, vol_density, vol_color,
## exposure, saturation, contrast
func setup_environment(opts: Dictionary) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = opts.get("bg_color", Color(0.06, 0.05, 0.1))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = opts.get("ambient_color", Color(0.35, 0.32, 0.5))
	env.ambient_light_energy = opts.get("ambient_energy", 0.55)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = opts.get("exposure", 1.0)
	env.tonemap_white = 6.0
	env.glow_enabled = opts.get("glow", true)
	env.glow_intensity = opts.get("glow_intensity", 0.8)
	env.glow_strength = 1.0
	env.glow_bloom = opts.get("glow_bloom", 0.05)
	env.glow_hdr_threshold = opts.get("glow_threshold", 1.0)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(1, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(5, 0.5)
	env.ssao_enabled = opts.get("ssao", true)
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssr_enabled = opts.get("ssr", false)
	env.ssr_max_steps = 48
	if opts.get("fog", false):
		env.fog_enabled = true
		env.fog_light_color = opts.get("fog_color", Color(0.4, 0.35, 0.5))
		env.fog_density = opts.get("fog_density", 0.012)
		env.fog_sky_affect = 0.0
	if opts.get("volumetric", false):
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = opts.get("vol_density", 0.02)
		env.volumetric_fog_albedo = opts.get("vol_color", Color(0.8, 0.8, 0.9))
		env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	env.adjustment_saturation = opts.get("saturation", 1.15)
	env.adjustment_contrast = opts.get("contrast", 1.08)
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


## Dedicated 3-point fighting-stage rig: warm key, cool fill, sharp rim.
func setup_three_point(key_color: Color = Color(1.0, 0.86, 0.68), key_energy: float = 1.6,
		fill_color: Color = Color(0.45, 0.55, 1.0), fill_energy: float = 0.5,
		rim_color: Color = Color(1.0, 0.95, 1.0), rim_energy: float = 1.4,
		key_rot: Vector3 = Vector3(-38, 32, 0)) -> void:
	key_light = DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.light_color = key_color
	key_light.light_energy = key_energy
	key_light.rotation_degrees = key_rot
	key_light.shadow_enabled = not preview_mode
	key_light.shadow_bias = 0.04
	key_light.directional_shadow_max_distance = 40.0
	add_child(key_light)
	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.light_color = fill_color
	fill_light.light_energy = fill_energy
	fill_light.rotation_degrees = Vector3(-15, -60, 0)
	fill_light.light_specular = 0.2
	add_child(fill_light)
	rim_light = DirectionalLight3D.new()
	rim_light.name = "RimLight"
	rim_light.light_color = rim_color
	rim_light.light_energy = rim_energy
	rim_light.rotation_degrees = Vector3(-25, 180 + 25, 0)
	rim_light.set_meta("base_energy", rim_energy)
	add_child(rim_light)


func add_flicker(light: Light3D, base_energy: float, speed: float = 8.0, amount: float = 0.35, hard: bool = false) -> void:
	_flickers.append({"light": light, "base": base_energy, "speed": speed, "amount": amount, "seed": randf() * 100.0, "hard": hard})


func add_omni(pos: Vector3, color: Color, energy: float = 2.0, rng: float = 6.0, shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadows and not preview_mode
	add_child(l)
	return l


func add_spot(pos: Vector3, rot_deg: Vector3, color: Color, energy: float = 4.0, rng: float = 15.0, angle: float = 20.0) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = pos
	l.rotation_degrees = rot_deg
	l.light_color = color
	l.light_energy = energy
	l.spot_range = rng
	l.spot_angle = angle
	l.light_volumetric_fog_energy = 2.0
	add_child(l)
	return l


# ---------------------------------------------------------------- geometry helpers
func add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	if parent == null:
		parent = self
	parent.add_child(mi)
	return mi


func add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return add_mesh(parent, bm, pos, mat, rot_deg)


func add_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, top_radius: float = -1.0, segments: int = 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top_radius < 0.0 else top_radius
	c.height = height
	c.radial_segments = segments
	return add_mesh(parent, c, pos, mat, rot_deg)


func add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return add_mesh(parent, s, pos, mat, Vector3.ZERO, scl)


func add_quad(parent: Node3D, size: Vector2, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := add_mesh(parent, q, pos, mat, rot_deg)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func add_label(parent: Node3D, text: String, pos: Vector3, color: Color, px: int = 128, outline_color: Color = Color(0.02, 0.02, 0.04), rot_deg: Vector3 = Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Game.font_display
	l.font_size = px
	l.outline_size = int(px / 6.0)
	l.modulate = color
	l.outline_modulate = outline_color
	l.position = pos
	l.rotation_degrees = rot_deg
	l.shaded = false
	l.double_sided = true
	l.pixel_size = 0.01
	if parent == null:
		parent = self
	parent.add_child(l)
	return l


## Big backdrop panel using comic_backdrop.gdshader. Returns its material.
## If lightning_enabled, its "flash" uniform is driven automatically.
func add_backdrop(size: Vector2, pos: Vector3, params: Dictionary, parallax_factor: float = 0.0) -> ShaderMaterial:
	var mat := ComicMat.backdrop(params)
	var mi := add_quad(self, size, pos, mat)
	_flash_mats.append(mat)
	if parallax_factor != 0.0:
		add_parallax(mi, parallax_factor)
	return mat


## node.x follows camera.x * factor (0 = static, 1 = locked to camera).
func add_parallax(node: Node3D, factor: float) -> void:
	_parallax.append({"node": node, "factor": factor, "base_x": node.position.x})


func register_flash_material(mat: ShaderMaterial) -> void:
	_flash_mats.append(mat)


func trigger_lightning() -> void:
	_flash = 1.0
	lightning_struck.emit(1.0)


# ---------------------------------------------------------------- particles
## kind: embers, ash, rain, leaves, mist, steam, paper, dust, sparks, snow, foam
## opts: amount, extents (Vector3), color, lifetime, size
func add_particles(pos: Vector3, kind: String, opts: Dictionary = {}) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = opts.get("amount", 60)
	p.lifetime = opts.get("lifetime", 4.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = opts.get("extents", Vector3(14, 6, 4))
	p.preprocess = p.lifetime
	var q := QuadMesh.new()
	var sz: float = opts.get("size", 0.08)
	q.size = Vector2(sz, sz)
	var col: Color = opts.get("color", Color(1, 0.6, 0.2))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.color = col
	match kind:
		"embers", "sparks":
			mat.albedo_color = Color(2.5, 2.0, 1.6)
			p.direction = Vector3(0.2, 1, 0)
			p.spread = 30.0
			p.gravity = Vector3(0.5, 0.6, 0)
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 1.2
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.4
		"ash", "snow":
			p.direction = Vector3(-0.3, -1, 0)
			p.gravity = Vector3(0.3, -0.3, 0)
			p.initial_velocity_min = 0.2
			p.initial_velocity_max = 0.6
			p.angular_velocity_min = -90
			p.angular_velocity_max = 90
		"rain":
			q.size = Vector2(0.025, 0.7)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			p.direction = Vector3(-0.12, -1, 0)
			p.spread = 2.0
			p.gravity = Vector3(0, -30, 0)
			p.initial_velocity_min = 14.0
			p.initial_velocity_max = 18.0
		"leaves":
			q.size = Vector2(sz * 1.6, sz)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			p.particle_flag_rotate_y = true
			p.direction = Vector3(1, -0.3, 0)
			p.spread = 25.0
			p.gravity = Vector3(0.4, -0.5, 0)
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 2.0
			p.angular_velocity_min = -180
			p.angular_velocity_max = 180
		"mist", "steam", "dust", "foam":
			q.size = Vector2(sz * 10.0, sz * 10.0)
			p.direction = Vector3(0, 1, 0)
			p.spread = 35.0
			p.gravity = Vector3(0, 0.4 if kind == "steam" else 0.05, 0)
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 1.5 if kind != "steam" else 2.5
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.6
			var ramp := Gradient.new()
			ramp.set_color(0, Color(col.r, col.g, col.b, 0.0))
			ramp.add_point(0.25, Color(col.r, col.g, col.b, col.a))
			ramp.set_color(ramp.get_point_count() - 1, Color(col.r, col.g, col.b, 0.0))
			p.color_ramp = ramp
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
			mat.albedo_texture = _soft_dot_texture()
		"paper":
			q.size = Vector2(sz * 3.0, sz * 4.0)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			p.direction = Vector3(1, 0.1, 0)
			p.spread = 20.0
			p.gravity = Vector3(0.6, -0.15, 0)
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.5
			p.angular_velocity_min = -120
			p.angular_velocity_max = 120
	p.mesh = q
	p.material_override = mat
	add_child(p)
	return p


static var _dot_tex: ImageTexture = null


static func _soft_dot_texture() -> ImageTexture:
	if _dot_tex != null:
		return _dot_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			# posterized two-step puff with an ink rim, comic style
			var a := 0.0
			if d < 0.7:
				a = 1.0
			elif d < 0.85:
				a = 0.55
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex


# ---------------------------------------------------------------- destruction
## Register a prop that shatters when a heavy knockdown lands within radius.
func add_destructible(node: Node3D, radius: float, debris_color: Color) -> void:
	_destructibles.append({"node": node, "radius": radius, "color": debris_color, "broken": false})


## Called by the Battle on heavy knockdowns / wall-splats / ultimates.
func on_heavy_impact(pos: Vector3, power: float = 1.0) -> void:
	for d in _destructibles:
		if d["broken"]:
			continue
		var n: Node3D = d["node"]
		if not is_instance_valid(n):
			continue
		var r: float = d["radius"] * power
		if absf(n.global_position.x - pos.x) < r:
			d["broken"] = true
			FX.debris(n.global_position + Vector3(0, 0.5, 0), d["color"], 10, 0.22)
			pass
			n.visible = false
	on_impact_extra(pos, power)


## Optional hook for stage-specific reactions (camera shake etc. handled by Battle).
func on_impact_extra(_pos: Vector3, _power: float) -> void:
	pass
