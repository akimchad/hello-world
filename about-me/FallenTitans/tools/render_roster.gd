extends SceneTree
## Lineup render of procedural heroes for visual checks:
## godot --path . --script res://tools/render_roster.gd --write-movie /tmp/r/r.png --fixed-fps 30 --quit-after 20 -- 0
var _done := false
func _process(_d: float) -> bool:
	if _done:
		return false
	_done = true
	_setup()
	return false

func _setup() -> void:
	var a := OS.get_cmdline_user_args()
	var start := int(a[0]) if a.size() > 0 else 0
	var g = root.get_node("Game")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.4, 0.55)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 30, 0)
	key.shadow_enabled = true
	key.light_energy = 0.8
	root.add_child(key)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 10)
	floor_m.mesh = pm
	root.add_child(floor_m)
	var ids: Array = g.ROSTER_IDS
	for i in 5:
		var idx := start + i
		if idx >= ids.size():
			break
		var r := CharacterRig.new()
		root.add_child(r)
		r.build(g.get_character(ids[idx]))
		r.set_light_gain(0.3)
		r.position = Vector3((i - 2) * 1.6, 0, 0)
		r.rotation.y = -0.6 if i % 2 == 0 else PI + 0.6
		r.set_pose(Poses.idle(0.0), 1.0)
		r.tick(0.016, 0.0)
	var cam := Camera3D.new()
	cam.fov = 36
	root.add_child(cam)
	cam.position = Vector3(0, 1.4, 9.5)
	cam.look_at(Vector3(0, 1.1, 0))
