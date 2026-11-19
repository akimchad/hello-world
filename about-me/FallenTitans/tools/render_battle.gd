extends SceneTree
## Renders a CPU-vs-CPU battle for visual checks:
## godot --path . --script res://tools/render_battle.gd --write-movie /tmp/ft/b.png --fixed-fps 30 --quit-after 600 -- p1 p2 stage ult_frame
var battle: Node
var f := 0
var ult_at := 260
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var g = root.get_node("Game")
	g.mode = 3
	g.cpu_difficulty = 4
	g.p1_character = a[0] if a.size() > 0 else "invincible"
	g.p2_character = a[1] if a.size() > 1 else "thragg"
	g.stage_id = a[2] if a.size() > 2 else "metro_rooftop"
	ult_at = int(a[3]) if a.size() > 3 else 260
	battle = load("res://scenes/battle.tscn").instantiate()
	root.add_child(battle)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == ult_at and battle.phase == 1:
		var p1 = battle.p1
		p1.position.x = battle.p2.position.x - 1.2 * p1.facing
		p1.meter = 300.0
		p1.start_ultimate()
	return false
