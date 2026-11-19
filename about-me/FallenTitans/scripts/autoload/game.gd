extends Node
## Global game state (autoload "Game"): input map, roster, stages, match
## settings, shared fonts and scene routing.

enum Mode { VS_CPU, VS_PLAYER, TRAINING, CPU_VS_CPU }

const ROSTER_IDS := [
	"invincible", "thragg", "the_maxx", "homelander", "butcher",
	"kira", "doctor_doom", "metro_man", "megamind", "spawn",
	"naruto", "sasuke", "itachi", "madara", "kakashi",
]

## Active arenas (the two flagship stages).
const STAGES := [
	{"id": "valley_end", "name": "THE VALLEY OF THE END", "short": "VALLEY OF THE END",
		"subtitle": "Where rivals settle everything.", "script": "res://stages/valley_end.gd",
		"colors": [Color(0.35, 0.6, 0.75), Color(0.12, 0.15, 0.25)]},
	{"id": "latveria_castle", "name": "LATVERIA CASTLE THRONE ROOM", "short": "LATVERIA CASTLE",
		"subtitle": "Kneel before the throne.", "script": "res://stages/latveria_castle.gd",
		"colors": [Color(0.2, 0.55, 0.3), Color(0.08, 0.1, 0.14)]},
]

## Retired from rotation - still in res://stages/, move back into STAGES to re-enable.
const RETIRED_STAGES := [
	{"id": "metro_rooftop", "name": "DESTROYED METRO CITY ROOFTOP", "short": "METRO ROOFTOP",
		"subtitle": "Smoke, neon and a long way down.", "script": "res://stages/metro_rooftop.gd",
		"colors": [Color(0.95, 0.45, 0.2), Color(0.25, 0.1, 0.3)]},
	{"id": "noir_alley", "name": "RAIN-SLICKED NOIR ALLEY", "short": "NOIR ALLEY",
		"subtitle": "A shinigami watches from the overlook.", "script": "res://stages/noir_alley.gd",
		"colors": [Color(0.9, 0.15, 0.25), Color(0.05, 0.2, 0.3)]},
]

const SCENE_MAIN_MENU := "res://scenes/main_menu.tscn"
const SCENE_CHAR_SELECT := "res://scenes/character_select.tscn"
const SCENE_STAGE_SELECT := "res://scenes/stage_select.tscn"
const SCENE_BATTLE := "res://scenes/battle.tscn"

const DIFFICULTY_NAMES := ["", "ROOKIE", "HERO", "VETERAN", "TITAN", "GOD MODE"]

var mode: int = Mode.VS_CPU
var p1_character: String = "invincible"
var p2_character: String = "thragg"
var stage_id: String = "valley_end"
var cpu_difficulty: int = 3
var rounds_to_win: int = 2
var round_time: int = 99
var show_hitboxes: bool = false
var roster: Dictionary = {}

var font_display: Font
var font_body: Font
## Sleek italic face for the anime-style HUD.
var font_hud: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_fonts()
	_setup_input()
	_load_roster()
	Input.joy_connection_changed.connect(func(_d: int, _c: bool) -> void: refresh_joypads())


# ---------------------------------------------------------------- roster
func _load_roster() -> void:
	for cid in ROSTER_IDS:
		var path := "res://characters/%s/%s.tres" % [cid, cid]
		var res: Resource = null
		if ResourceLoader.exists(path):
			res = load(path)
		if res == null:
			var spath := "res://characters/%s/%s.gd" % [cid, cid]
			if ResourceLoader.exists(spath):
				var scr: GDScript = load(spath)
				res = scr.new()
		if res is CharacterData:
			roster[cid] = res
		else:
			push_error("Roster: failed to load " + cid)


func get_character(cid: String) -> CharacterData:
	if roster.has(cid):
		return roster[cid]
	return roster.values()[0]


func get_stage(sid: String) -> Dictionary:
	for s in STAGES:
		if s["id"] == sid:
			return s
	return STAGES[0]


func create_stage(sid: String) -> Node3D:
	var info := get_stage(sid)
	var scr: GDScript = load(info["script"])
	var st: Node3D = scr.new()
	st.name = "Stage"
	return st


# ---------------------------------------------------------------- scenes
func goto(path: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().call_deferred("change_scene_to_file", path)


# ---------------------------------------------------------------- fonts
func _setup_fonts() -> void:
	var d := SystemFont.new()
	d.font_names = PackedStringArray(["Bangers", "Impact", "Haettenschweiler", "Arial Black", "Helvetica Neue", "Sans-Serif"])
	d.font_weight = 800
	font_display = d
	var bf := SystemFont.new()
	bf.font_names = PackedStringArray(["Avenir Next Condensed", "Arial Narrow", "Helvetica Neue", "Arial", "Sans-Serif"])
	bf.font_weight = 700
	font_body = bf
	var hf := SystemFont.new()
	hf.font_names = PackedStringArray(["Futura", "Avenir Next Condensed", "Arial Black", "Impact", "Sans-Serif"])
	hf.font_weight = 800
	hf.font_italic = true
	font_hud = hf


# ---------------------------------------------------------------- input
const ACTIONS := ["left", "right", "up", "down", "light", "heavy", "special", "block", "ult", "start"]

const KEYS := {
	0: {
		"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S],
		"light": [KEY_J], "heavy": [KEY_K], "special": [KEY_L], "block": [KEY_I, KEY_SHIFT],
		"ult": [KEY_U], "start": [KEY_ESCAPE],
	},
	1: {
		"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN],
		"light": [KEY_KP_1, KEY_B], "heavy": [KEY_KP_2, KEY_N], "special": [KEY_KP_3, KEY_M],
		"block": [KEY_KP_0, KEY_V], "ult": [KEY_KP_5, KEY_C], "start": [KEY_BACKSPACE],
	},
}

const PADS := {
	"left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT], "up": [JOY_BUTTON_DPAD_UP, JOY_BUTTON_A],
	"down": [JOY_BUTTON_DPAD_DOWN], "light": [JOY_BUTTON_X], "heavy": [JOY_BUTTON_Y], "special": [JOY_BUTTON_B],
	"block": [JOY_BUTTON_RIGHT_SHOULDER], "ult": [JOY_BUTTON_LEFT_SHOULDER], "start": [JOY_BUTTON_START],
}

const AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
	"block": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}


func action_name(player: int, act: String) -> String:
	return "p%d_%s" % [player + 1, act]


func _setup_input() -> void:
	for p in 2:
		for act in ACTIONS:
			var an := action_name(p, act)
			if not InputMap.has_action(an):
				InputMap.add_action(an, 0.45)
			for k in KEYS[p].get(act, []):
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(an, ev)
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
		var e1 := InputEventKey.new()
		e1.physical_keycode = KEY_ESCAPE
		InputMap.action_add_event("pause", e1)
		var e2 := InputEventKey.new()
		e2.physical_keycode = KEY_P
		InputMap.action_add_event("pause", e2)
		var e3 := InputEventJoypadButton.new()
		e3.button_index = JOY_BUTTON_START
		e3.device = -1
		InputMap.action_add_event("pause", e3)
	refresh_joypads()


## Assigns controllers: device 0 -> P1, device 1 -> P2. In VS PLAYER with a
## single controller, the controller goes to P2 so P1 can use the keyboard.
func refresh_joypads() -> void:
	var pads := Input.get_connected_joypads()
	var dev_for := [0, 1]
	if mode == Mode.VS_PLAYER and pads.size() == 1:
		dev_for = [-2, pads[0]]
	elif pads.size() >= 1:
		dev_for = [pads[0], pads[1] if pads.size() > 1 else -2]
	for p in 2:
		for act in ACTIONS:
			var an := action_name(p, act)
			for ev in InputMap.action_get_events(an):
				if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					InputMap.action_erase_event(an, ev)
			if dev_for[p] < 0:
				continue
			for btn in PADS.get(act, []):
				var jb := InputEventJoypadButton.new()
				jb.button_index = btn
				jb.device = dev_for[p]
				InputMap.action_add_event(an, jb)
			if AXES.has(act):
				var jm := InputEventJoypadMotion.new()
				jm.axis = AXES[act][0]
				jm.axis_value = AXES[act][1]
				jm.device = dev_for[p]
				InputMap.action_add_event(an, jm)


func is_cpu(player: int) -> bool:
	if mode == Mode.CPU_VS_CPU:
		return true
	if player == 1 and (mode == Mode.VS_CPU or mode == Mode.TRAINING):
		return true
	return false


func controls_text() -> String:
	return "P1  Move WASD · Light J · Heavy K · Special L · Block I / Shift · Ultimate U\n" + \
		"P2  Move Arrows · Light Num1/B · Heavy Num2/N · Special Num3/M · Block Num0/V · Ultimate Num5/C\n" + \
		"Pad Move D-Pad/Stick · Light X/□ · Heavy Y/△ · Special B/○ · Jump A/✕ · Block RB/RT · Ultimate LB\n" + \
		"Throw: Light + Heavy · Specials: S, →+S, ↓+S, ←+S · Ultimate needs 3 bars (or FATAL under 30% HP) · Pause: Esc / Start"
