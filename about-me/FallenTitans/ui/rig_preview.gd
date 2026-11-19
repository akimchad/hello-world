class_name RigPreview
extends SubViewportContainer
## Live 3D portrait of a fighter for menus. Owns a transparent SubViewport
## with its own world, a camera, a cel-friendly 3-point light rig and a
## WorldEnvironment so the comic cel shader reads the same as in battle.
##   var p := RigPreview.new(); add_child(p); p.set_character(data)
## framing: "full" (whole body) or "bust" (head & shoulders close-up).

var facing_right: bool = true:
	set(v):
		facing_right = v
		_apply_facing()
var pose_name: String = "idle":
	set(v):
		pose_name = v
var framing: String = "full":
	set(v):
		framing = v
		_frame_camera()
## Extra yaw sway amplitude (radians) for the gentle idle turn.
var sway: float = 0.12

var data: CharacterData = null
var viewport: SubViewport
var camera: Camera3D
var pivot: Node3D
var rig: CharacterRig = null
var shadow_blob: MeshInstance3D
var t: float = 0.0
var _pop: float = 0.0
var _victory_timer: float = 0.0
var _phase: float = 0.0


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase = randf() * TAU


func _ready() -> void:
	_ensure_world()


func _ensure_world() -> void:
	if viewport != null:
		return
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))
	add_child(viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.38, 0.58)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	viewport.add_child(we)

	# warm key from upper front, with shadows (matches StageBase.setup_three_point)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.68)
	key.light_energy = 1.5
	key.shadow_enabled = true
	key.shadow_bias = 0.04
	key.rotation_degrees = Vector3(-38, 32, 0)
	viewport.add_child(key)
	# cool fill from the other side
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.45, 0.55, 1.0)
	fill.light_energy = 0.5
	fill.light_specular = 0.2
	fill.rotation_degrees = Vector3(-15, -60, 0)
	viewport.add_child(fill)
	# sharp rim from behind (points toward the camera)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.95, 1.0)
	rim.light_energy = 1.4
	rim.light_specular = 0.4
	rim.rotation_degrees = Vector3(-25, 205, 0)
	viewport.add_child(rim)

	camera = Camera3D.new()
	camera.fov = 30.0
	camera.near = 0.05
	camera.far = 60.0
	viewport.add_child(camera)
	camera.current = true

	pivot = Node3D.new()
	viewport.add_child(pivot)

	shadow_blob = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.75
	cm.bottom_radius = 0.75
	cm.height = 0.01
	cm.radial_segments = 32
	shadow_blob.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.02, 0.01, 0.04, 0.45)
	shadow_blob.material_override = sm
	shadow_blob.scale = Vector3(1.0, 1.0, 0.45)
	shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewport.add_child(shadow_blob)
	_frame_camera()
	resized.connect(_on_resized)


func _on_resized() -> void:
	if viewport != null and not stretch:
		viewport.size = Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))


## Swap in a new fighter (null clears the preview).
func set_character(d: CharacterData) -> void:
	_ensure_world()
	if d == data and rig != null:
		return
	data = d
	if rig != null:
		rig.queue_free()
		rig = null
	if d == null:
		shadow_blob.visible = false
		return
	rig = CharacterRig.new()
	pivot.add_child(rig)
	rig.build(d)
	rig.set_light_gain(0.25)
	shadow_blob.visible = framing == "full"
	_apply_facing()
	_frame_camera()
	rig.snap_pose(_current_pose())
	rig.tick(0.0, 0.0)
	_pop = 0.5


func clear() -> void:
	set_character(null)


## Punchy "locked in" reaction: flash, scale pop and a victory pose.
func lock_pop() -> void:
	_pop = 1.0
	_victory_timer = 1.3
	if rig != null:
		rig.flash(Color(1.0, 0.95, 0.6), 1.0)
		rig.set_pose(Poses.named("victory"), 0.35)
		rig.play_state_anim("victory")


func _height() -> float:
	if data == null:
		return 1.0
	return clampf(data.height_scale, 0.5, 2.5)


func _frame_camera() -> void:
	if camera == null:
		return
	var h := _height()
	if framing == "bust":
		camera.position = Vector3(0.0, 1.62 * h, 2.3 * h + 0.6)
		camera.look_at(Vector3(0.0, 1.5 * h, 0.0))
	else:
		var lift := 0.25 if (data != null and data.hover) else 0.0
		var dist := 4.5 * h + 1.0
		camera.position = Vector3(0.0, 1.25 * h + 0.2 + lift, dist)
		camera.look_at(Vector3(0.0, 1.12 * h + lift * 0.6, 0.0))


func _apply_facing() -> void:
	if pivot == null:
		return
	pivot.rotation.y = _base_yaw()


func _base_yaw() -> float:
	return -0.6 if facing_right else PI + 0.6


func _current_pose() -> Dictionary:
	if _victory_timer > 0.0 or pose_name == "victory":
		return Poses.named("victory")
	if data != null and data.hover:
		var p := Poses.named("hover")
		p["lift"] = 0.25 + sin(t * 2.0) * 0.06
		return p
	return Poses.idle(t + _phase)


func _process(delta: float) -> void:
	t += delta
	if pivot == null:
		return
	if _victory_timer > 0.0:
		_victory_timer -= delta
	_pop = maxf(0.0, _pop - delta * 2.6)
	var pop_s := 1.0 + sin(_pop * PI) * 0.09 * _pop
	pivot.scale = Vector3.ONE * pop_s
	pivot.position.y = sin(t * 1.6 + _phase) * 0.025
	pivot.rotation.y = _base_yaw() + sin(t * 0.55 + _phase) * sway
	if rig != null:
		var anim: String = "victory" if (_victory_timer > 0.0 or pose_name == "victory") else "idle"
		rig.play_state_anim(anim)
		rig.set_pose(_current_pose(), 0.25)
		rig.tick(delta, 0.0)
