class_name AIController
extends RefCounted
## CPU opponent. Produces the same held-button dictionary a human would, so
## the AI goes through the exact same input buffer / FSM as players.
## difficulty 0 = training dummy, 1 (Rookie) .. 5 (God Mode).

var me: Fighter
var difficulty: int = 3
var profile: String = "allround"
var plan: Array = []          # [{"held": Dictionary, "frames": int}]
var think_timer: int = 0
var reaction: int = 0
var block_hold: int = 0
var block_low: bool = false
var rng := RandomNumberGenerator.new()


func _init(fighter: Fighter, diff: int) -> void:
	me = fighter
	difficulty = diff
	profile = fighter.data.ai_profile
	rng.randomize()


func _p_block() -> float:
	return [0.0, 0.15, 0.35, 0.55, 0.75, 0.92][clampi(difficulty, 0, 5)]


func _think_interval() -> int:
	return [999, 26, 18, 12, 8, 5][clampi(difficulty, 0, 5)]


func _reaction_frames() -> int:
	return [99, 18, 13, 9, 6, 3][clampi(difficulty, 0, 5)]


func fwd_key() -> String:
	return "right" if me.facing > 0 else "left"


func back_key() -> String:
	return "left" if me.facing > 0 else "right"


func _press(btns: Array, frames: int = 2, extra_held: Dictionary = {}) -> void:
	var h := extra_held.duplicate()
	for b in btns:
		h[b] = true
	plan.append({"held": h, "frames": frames})
	plan.append({"held": extra_held.duplicate(), "frames": 1})


func _wait(frames: int, held: Dictionary = {}) -> void:
	plan.append({"held": held, "frames": frames})


func _special_slot_by(behaviors: Array) -> int:
	for i in me.data.specials.size():
		var s: MoveData = me.data.specials[i]
		if s.behavior in behaviors:
			return i
	return -1


func _queue_special(slot: int) -> void:
	var dirs := {}
	match slot:
		1: dirs[fwd_key()] = true
		2: dirs["down"] = true
		3: dirs[back_key()] = true
	var held_dirs := dirs.duplicate()
	plan.append({"held": held_dirs, "frames": 1})
	var press := dirs.duplicate()
	press["special"] = true
	plan.append({"held": press, "frames": 2})
	plan.append({"held": {}, "frames": 1})


func tick() -> Dictionary:
	if difficulty <= 0 or me.opponent == null:
		return {}
	var opp := me.opponent
	# defensive reaction overrides plans
	var threat := _threat_level()
	if threat > 0:
		if reaction <= 0:
			reaction = _reaction_frames()
		reaction -= 1
		if reaction <= 0 and block_hold <= 0 and rng.randf() < _p_block():
			block_hold = 14 + difficulty * 3
			block_low = threat == 2 and difficulty >= 2
			plan.clear()
	else:
		reaction = 0
	if block_hold > 0:
		block_hold -= 1
		if not me.is_actionable() and me.state != Fighter.State.BLOCKSTUN:
			block_hold = 0
		else:
			var hb := {"block": true}
			if block_low:
				hb["down"] = true
			return hb

	if plan.size() > 0:
		var step: Dictionary = plan[0]
		step["frames"] = int(step["frames"]) - 1
		if int(step["frames"]) <= 0:
			plan.pop_front()
		return step["held"]

	think_timer -= 1
	if think_timer > 0:
		return _idle_drift()
	think_timer = _think_interval() + rng.randi_range(0, 6)
	if not me.is_actionable() and me.state != Fighter.State.JUMP:
		return {}
	_decide(opp)
	return {}


## 0 none, 1 mid/high threat, 2 low threat
func _threat_level() -> int:
	var opp := me.opponent
	var d := me.dist_to_opponent()
	if opp.is_attacking() and opp.move != null and d < 3.2 and opp.move_phase() <= 1:
		if opp.move.behavior in [MoveData.Behavior.COMMAND_GRAB]:
			return 0
		return 2 if opp.move.height == MoveData.Height.LOW else 1
	if me.battle != null:
		for e in me.battle.entities.get_children():
			if e is Projectile:
				var p := e as Projectile
				if p.owner_fighter == opp and not p.dead and p.hits_left > 0:
					var dx := me.position.x - p.position.x
					if p.mode == Projectile.Mode.BEAM and absf(dx) < 14.0:
						return 1
					if absf(dx) < 4.5 and signf(dx) == signf(p.vel.x):
						return 2 if p.low_wave else 1
	return 0


func _idle_drift() -> Dictionary:
	var d := me.dist_to_opponent()
	var want := 2.2
	if profile == "zoner" or profile == "puppet":
		want = 5.5
	if profile == "grappler":
		want = 1.4
	if d > want + 0.8:
		return {fwd_key(): true}
	if d < want - 1.2 and (profile == "zoner" or profile == "puppet"):
		return {back_key(): true}
	return {}


func _decide(opp: Fighter) -> void:
	var d := me.dist_to_opponent()
	var r := rng.randf()
	var agg := 0.35 + difficulty * 0.1

	# ultimates
	if me.can_ultimate() and d < 3.5 and opp.is_actionable() == false and opp.state in [Fighter.State.HITSTUN, Fighter.State.IDLE, Fighter.State.WALK_FORWARD]:
		_press(["ult"], 2)
		return
	if me.can_ultimate() and d < 2.8 and r < 0.3:
		_press(["ult"], 2)
		return

	# anti-air
	if not opp.grounded and opp.vel.y < 1.0 and d < 3.0 and opp.state == Fighter.State.JUMP:
		var aa := _special_slot_by([MoveData.Behavior.LAUNCHER])
		if aa >= 0 and difficulty >= 3:
			_queue_special(aa)
		else:
			_press(["heavy"], 2)
		return

	# punish whiffs
	if opp.is_attacking() and opp.move_phase() == 2 and d < 2.2 and difficulty >= 3:
		_combo()
		return

	if d < 1.6:
		if r < 0.12 + 0.03 * difficulty:
			_press(["light", "heavy"], 2)
		elif r < 0.25:
			_press(["heavy"], 2, {"down": true})
		elif r < 0.25 + agg * 0.7:
			_combo()
		else:
			_wait(10, {back_key(): true})
		return

	if d < 4.5:
		if profile in ["zoner", "puppet"] and r < 0.55:
			_zoning_move()
		elif r < 0.25:
			var dash := _special_slot_by([MoveData.Behavior.DASH_STRIKE, MoveData.Behavior.TELEPORT, MoveData.Behavior.DIVE, MoveData.Behavior.PULL])
			if dash >= 0:
				_queue_special(dash)
			else:
				_wait(14, {fwd_key(): true})
		elif r < 0.38:
			# jump-in
			_press(["up"], 3, {fwd_key(): true})
			_wait(14, {fwd_key(): true})
			_press(["heavy"], 2)
		elif r < 0.5 and profile == "counter":
			var c := _special_slot_by([MoveData.Behavior.COUNTER])
			if c >= 0:
				_queue_special(c)
		else:
			_wait(16, {fwd_key(): true})
		return

	# far
	if profile in ["zoner", "puppet", "allround", "counter"] and r < 0.6:
		_zoning_move()
	elif r < 0.3:
		var dash2 := _special_slot_by([MoveData.Behavior.DASH_STRIKE, MoveData.Behavior.TELEPORT, MoveData.Behavior.SWAP])
		if dash2 >= 0:
			_queue_special(dash2)
		else:
			_wait(24, {fwd_key(): true})
	else:
		_wait(24, {fwd_key(): true})


func _zoning_move() -> void:
	var slot := _special_slot_by([MoveData.Behavior.PROJECTILE, MoveData.Behavior.BEAM, MoveData.Behavior.SHOCKWAVE, MoveData.Behavior.SUMMON, MoveData.Behavior.HAZARD, MoveData.Behavior.WALL_PROJECTILE, MoveData.Behavior.TRAP, MoveData.Behavior.PULL])
	if slot >= 0:
		_queue_special(slot)
	else:
		_wait(20, {fwd_key(): true})


func _combo() -> void:
	var r := rng.randf()
	var step_gap := maxi(4, 9 - difficulty)
	if r < 0.5:
		_press(["light"], 2)
		_wait(step_gap)
		_press(["light"], 2)
		_wait(step_gap + 1)
		_press(["heavy"], 2)
	elif r < 0.75:
		_press(["light"], 2)
		_wait(step_gap)
		_press(["heavy"], 2)
	else:
		_press(["heavy"], 2)
		_wait(step_gap + 3)
		_press(["heavy"], 2)
	# special cancel ender on higher difficulties
	if difficulty >= 3 and rng.randf() < 0.3 + difficulty * 0.1:
		_wait(step_gap + 2)
		var s := rng.randi_range(0, maxi(0, me.data.specials.size() - 1))
		var mv: MoveData = me.data.specials[s]
		if mv.behavior != MoveData.Behavior.COUNTER and mv.behavior != MoveData.Behavior.SWAP:
			_queue_special(s)
