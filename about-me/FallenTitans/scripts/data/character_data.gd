class_name CharacterData
extends Resource
## Modular fighter definition. Each roster member lives in
## res://characters/<id>/<id>.gd (extends CharacterData, fills itself in _init)
## and res://characters/<id>/<id>.tres (the resource the game loads).
## Values saved in the .tres override the script defaults, so you can tune any
## character straight from the Godot inspector.

const SPECIAL_INPUTS := ["S", "→ + S", "↓ + S", "← + S"]

@export var id: String = ""
@export var display_name: String = ""
@export var real_name: String = ""
@export var archetype: String = ""
@export_multiline var bio: String = ""
@export var win_quote: String = ""

@export_group("Stats")
@export var max_health: float = 1000.0
@export var power: float = 1.0
@export var defense: float = 1.0
@export var walk_speed: float = 3.3
@export var back_speed: float = 2.6
@export var jump_velocity: float = 11.5
@export var gravity: float = 34.0
@export var air_speed: float = 3.6
@export var weight: float = 1.0
@export var reach: float = 1.0
@export var hover: bool = false
@export_range(1, 10) var stat_power: int = 5
@export_range(1, 10) var stat_speed: int = 5
@export_range(1, 10) var stat_defense: int = 5
@export_range(1, 10) var stat_range: int = 5
@export_range(1, 10) var stat_technique: int = 5
## "brawler", "ninja", "sword", "claw", "armored", "gadget", "demon", "caster"
@export var style: String = "brawler"
## AI personality: "rushdown", "zoner", "grappler", "counter", "puppet", "allround"
@export var ai_profile: String = "allround"

@export_group("Look")
@export var height_scale: float = 1.0
@export var bulk: float = 1.0
@export var head_size: float = 1.0
@export var color_primary: Color = Color(0.2, 0.3, 0.8)
@export var color_secondary: Color = Color(0.9, 0.8, 0.2)
@export var color_accent: Color = Color(0.1, 0.1, 0.1)
@export var color_skin: Color = Color(0.95, 0.75, 0.6)
@export var color_hair: Color = Color(0.15, 0.1, 0.08)
@export var color_eyes: Color = Color(1, 1, 1)
@export var aura_color: Color = Color(1.0, 0.8, 0.2)
## Procedural rig parts, see CharacterRig.ACCESSORIES for the full list.
@export var accessories: PackedStringArray = PackedStringArray()
## Optional custom model. Leave empty to auto-detect res://characters/<id>/model.glb
@export_file("*.glb", "*.gltf", "*.tscn") var model_path: String = ""
@export var model_scale: float = 1.0
@export var model_offset: Vector3 = Vector3.ZERO
## state/anim name -> AnimationPlayer clip name inside your .glb
@export var anim_map: Dictionary = {
	"idle": "Idle", "walk": "Walk", "walk_back": "WalkBack", "jump": "Jump", "crouch": "Crouch",
	"block": "Block", "hitstun": "Hit", "knockdown": "Knockdown", "light": "Light", "heavy": "Heavy",
	"special": "Special", "ultimate": "Ultimate", "throw": "Throw", "victory": "Victory", "ko": "KO",
}

@export_group("Normals")
@export var light: MoveData
@export var light2: MoveData
@export var heavy: MoveData
@export var finisher: MoveData
@export var crouch_light: MoveData
@export var crouch_heavy: MoveData
@export var air_light: MoveData
@export var air_heavy: MoveData
@export var throw_move: MoveData

@export_group("Specials")
## index 0 = S, 1 = forward+S, 2 = down+S, 3 = back+S
@export var specials: Array[MoveData] = []

@export_group("Ultimate")
@export var ultimate: MoveData
@export var ultimate_name: String = "ULTIMATE"
@export var ultimate_quote: String = ""
## Total damage of the cinematic (spread across beats by their "dmg" weights).
@export var ultimate_damage: float = 330.0
## Cinematic beat list consumed by UltimateDirector (see ultimate_director.gd).
@export var ultimate_beats: Array = []


## Convenience constructor used by roster scripts. Unknown keys are reported.
func mv(move_id: String, move_name: String, behavior: MoveData.Behavior, props: Dictionary = {}) -> MoveData:
	var m := MoveData.new()
	m.id = move_id
	m.display_name = move_name
	m.behavior = behavior
	for k in props.keys():
		if k in m:
			m.set(k, props[k])
		else:
			push_warning("[%s] MoveData has no property '%s' (move %s)" % [id, k, move_id])
	return m


func set_props(m: MoveData, props: Dictionary) -> void:
	for k in props.keys():
		if k in m:
			m.set(k, props[k])
		else:
			push_warning("[%s] MoveData has no property '%s' (move %s)" % [id, k, m.id])


## Builds the shared normal set from the fighter's stats and style.
## Roster scripts call this, then tweak individual moves with set_props().
func build_default_normals() -> void:
	var r := reach
	var heavy_anim := "hook"
	var heavy_text := "WHAM!"
	var col := Color(1.0, 0.9, 0.5)
	match style:
		"ninja":
			heavy_anim = "kick"
			heavy_text = "THWAK!"
		"sword":
			heavy_anim = "slash"
			heavy_text = "SLASH!"
			col = Color(0.6, 0.8, 1.0)
		"claw", "demon":
			heavy_anim = "claw"
			heavy_text = "RRIP!"
		"armored":
			heavy_anim = "hook"
			heavy_text = "KLANG!"
		"gadget", "caster":
			heavy_anim = "kick"
			heavy_text = "BONK!"

	light = mv("light", "Jab", MoveData.Behavior.STRIKE, {
		"input_hint": "L", "anim": "jab", "startup": 5, "active": 3, "recovery": 9,
		"damage": 32.0, "hitstun": 15, "blockstun": 9, "knockback": Vector2(1.6, 0),
		"hitbox_offset": Vector2(0.75 * r, 1.45), "hitbox_size": Vector2(0.8 * r, 0.42),
		"hitstop": 3, "meter_gain": 5.0, "fx_color": col})
	light2 = mv("light2", "Follow-Up", MoveData.Behavior.STRIKE, {
		"input_hint": "L, L", "anim": "cross", "startup": 6, "active": 3, "recovery": 11,
		"damage": 36.0, "hitstun": 16, "blockstun": 10, "knockback": Vector2(1.9, 0), "lunge": 1.5,
		"hitbox_offset": Vector2(0.8 * r, 1.4), "hitbox_size": Vector2(0.85 * r, 0.45),
		"hitstop": 3, "meter_gain": 6.0, "fx_color": col})
	heavy = mv("heavy", "Heavy Strike", MoveData.Behavior.STRIKE, {
		"input_hint": "H", "anim": heavy_anim, "startup": 11, "active": 4, "recovery": 18,
		"damage": 72.0, "hitstun": 22, "blockstun": 14, "knockback": Vector2(3.6, 0), "lunge": 2.0,
		"hitbox_offset": Vector2(0.95 * r, 1.3), "hitbox_size": Vector2(1.0 * r, 0.6),
		"hitstop": 5, "meter_gain": 10.0, "sfx_text": heavy_text, "fx_color": col, "shake": 0.08})
	finisher = mv("finisher", "Combo Ender", MoveData.Behavior.STRIKE, {
		"input_hint": "L, L, H", "anim": "uppercut", "startup": 10, "active": 4, "recovery": 22,
		"damage": 70.0, "hitstun": 30, "blockstun": 15, "knockback": Vector2(2.0, 11.0), "launch": true,
		"hitbox_offset": Vector2(0.8 * r, 1.5), "hitbox_size": Vector2(0.9 * r, 0.9),
		"hitstop": 6, "meter_gain": 12.0, "sfx_text": "KRAK!", "fx_color": col, "shake": 0.12})
	crouch_light = mv("crouch_light", "Low Jab", MoveData.Behavior.STRIKE, {
		"input_hint": "↓ + L", "anim": "low_jab", "startup": 5, "active": 3, "recovery": 10,
		"damage": 25.0, "hitstun": 14, "blockstun": 8, "knockback": Vector2(1.4, 0),
		"height": MoveData.Height.LOW, "hitbox_offset": Vector2(0.75 * r, 0.45), "hitbox_size": Vector2(0.9 * r, 0.4),
		"hitstop": 3, "meter_gain": 4.0, "fx_color": col})
	crouch_heavy = mv("crouch_heavy", "Sweep", MoveData.Behavior.STRIKE, {
		"input_hint": "↓ + H", "anim": "sweep", "startup": 10, "active": 4, "recovery": 22,
		"damage": 60.0, "hitstun": 26, "blockstun": 13, "knockback": Vector2(2.2, 4.0), "knockdown": true,
		"height": MoveData.Height.LOW, "hitbox_offset": Vector2(0.95 * r, 0.25), "hitbox_size": Vector2(1.2 * r, 0.4),
		"hitstop": 5, "meter_gain": 10.0, "sfx_text": "THWACK!", "fx_color": col})
	air_light = mv("air_light", "Jump Knee", MoveData.Behavior.STRIKE, {
		"input_hint": "Air L", "anim": "air_knee", "startup": 4, "active": 7, "recovery": 8,
		"damage": 35.0, "hitstun": 16, "blockstun": 10, "knockback": Vector2(1.6, 0), "height": MoveData.Height.HIGH,
		"hitbox_offset": Vector2(0.55 * r, 0.9), "hitbox_size": Vector2(0.8 * r, 0.7), "hitstop": 3, "fx_color": col})
	air_heavy = mv("air_heavy", "Jump Hammer", MoveData.Behavior.STRIKE, {
		"input_hint": "Air H", "anim": "air_hammer", "startup": 7, "active": 6, "recovery": 12,
		"damage": 62.0, "hitstun": 22, "blockstun": 14, "knockback": Vector2(2.4, -2.0), "height": MoveData.Height.HIGH,
		"hitbox_offset": Vector2(0.7 * r, 0.8), "hitbox_size": Vector2(1.0 * r, 0.9), "hitstop": 5,
		"meter_gain": 9.0, "sfx_text": "SMASH!", "fx_color": col})
	throw_move = mv("throw", "Throw", MoveData.Behavior.COMMAND_GRAB, {
		"input_hint": "L + H", "anim": "grab", "startup": 6, "active": 3, "recovery": 24,
		"damage": 110.0, "knockback": Vector2(4.0, 6.0), "knockdown": true, "height": MoveData.Height.UNBLOCKABLE,
		"hitbox_offset": Vector2(0.7, 1.2), "hitbox_size": Vector2(0.7, 1.0), "hitstop": 6,
		"meter_gain": 12.0, "sfx_text": "THOOM!", "shake": 0.15})


func get_special_slot(slot: int) -> MoveData:
	if slot >= 0 and slot < specials.size():
		return specials[slot]
	return null


func all_moves_for_list() -> Array:
	var out: Array = []
	for m in [light, light2, heavy, finisher, crouch_light, crouch_heavy, air_light, air_heavy, throw_move]:
		if m != null:
			out.append(m)
	return out


func resolve_model_path() -> String:
	if model_path != "" and ResourceLoader.exists(model_path):
		return model_path
	for ext in ["glb", "gltf", "tscn"]:
		var p := "res://characters/%s/model.%s" % [id, ext]
		if ResourceLoader.exists(p):
			return p
	return ""
