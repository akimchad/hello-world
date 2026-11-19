extends SceneTree
## Headless soak test: CPU vs CPU matches across the roster, forcing
## ultimates, to surface runtime errors.
## Run: godot --headless --path . --script res://tools/smoke_test.gd -- [frames_per_match]
var pairs: Array = []
var idx := -1
var frames := 0
var per_match := 900
var battle: Node = null
var ults := 0
var hits_seen := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		per_match = int(args[0])
	var g = root.get_node("Game")
	var ids: Array = g.ROSTER_IDS
	for i in ids.size():
		pairs.append([ids[i], ids[(i + 1) % ids.size()], g.STAGES[i % g.STAGES.size()]["id"]])
	_next()

func _next() -> void:
	if battle != null:
		battle.queue_free()
		battle = null
	idx += 1
	if idx >= pairs.size():
		print("SMOKE DONE: %d matches, ultimates triggered: %d" % [pairs.size(), ults])
		quit()
		return
	var g = root.get_node("Game")
	g.mode = 3
	g.cpu_difficulty = 5
	g.p1_character = pairs[idx][0]
	g.p2_character = pairs[idx][1]
	g.stage_id = pairs[idx][2]
	print("MATCH %s vs %s @ %s" % pairs[idx])
	battle = load("res://scenes/battle.tscn").instantiate()
	root.add_child(battle)
	frames = 0

func _physics_process(_delta: float) -> bool:
	if battle == null:
		return false
	frames += 1
	if frames % 200 == 0 and battle.phase == 1:
		for f in battle.fighters:
			f.meter = 300.0
	if battle.director.active and frames % 30 == 0:
		ults += 1
	if frames >= per_match:
		print("  p1 hp %.0f  p2 hp %.0f  phase %d  round %d" % [battle.p1.health, battle.p2.health, battle.phase, battle.round_num])
		_next()
	return false
