class_name PauseMenu
extends Control
## Pause menu (Resume / Move List / Restart / Character Select / Main Menu),
## comic move-list pages for both fighters, and the end-of-match results screen.

var battle: Battle
var root_panel: Control
var buttons: VBoxContainer
var movelist: Control = null
var mode: String = ""
var title: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _clear() -> void:
	for c in get_children():
		c.queue_free()
	movelist = null


func _build_frame(heading: String, color: Color) -> void:
	_clear()
	var bg := UIKit.halftone_rect(Color(0.05, 0.03, 0.1, 0.92), Color(0.2, 0.05, 0.12, 0.92), 9.0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	title = UIKit.label(heading, 120, color, 22)
	title.position = Vector2(120, 70)
	title.rotation = -0.04
	add_child(title)
	buttons = VBoxContainer.new()
	buttons.position = Vector2(140, 300)
	buttons.add_theme_constant_override("separation", 18)
	add_child(buttons)


func _add_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 78)
	UIKit.style_button(b, 44)
	b.pressed.connect(cb)
	buttons.add_child(b)
	return b


func open_pause() -> void:
	mode = "pause"
	get_tree().paused = true
	visible = true
	_build_frame("PAUSED", UIKit.YELLOW)
	var first := _add_button("RESUME", close)
	_add_button("MOVE LIST", show_movelist)
	_add_button("RESTART MATCH", func() -> void:
		close()
		battle.rematch())
	_add_button("CHARACTER SELECT", func() -> void: Game.goto(Game.SCENE_CHAR_SELECT))
	_add_button("MAIN MENU", func() -> void: Game.goto(Game.SCENE_MAIN_MENU))
	var ctl := UIKit.body_label(Game.controls_text(), 22, Color(0.85, 0.9, 1.0))
	ctl.position = Vector2(140, 820)
	ctl.size = Vector2(1650, 200)
	add_child(ctl)
	first.call_deferred("grab_focus")


func close() -> void:
	visible = false
	mode = ""
	get_tree().paused = false
	_clear()


func open_results(winner: Fighter) -> void:
	mode = "results"
	visible = true
	_build_frame(winner.data.display_name.to_upper() + " WINS!", UIKit.YELLOW)
	var q := UIKit.label("\"" + winner.data.win_quote + "\"", 42, Color.WHITE, 9, Game.font_body)
	q.position = Vector2(150, 220)
	add_child(q)
	var first := _add_button("REMATCH", func() -> void:
		close()
		battle.rematch())
	_add_button("CHARACTER SELECT", func() -> void: Game.goto(Game.SCENE_CHAR_SELECT))
	_add_button("STAGE SELECT", func() -> void: Game.goto(Game.SCENE_STAGE_SELECT))
	_add_button("MAIN MENU", func() -> void: Game.goto(Game.SCENE_MAIN_MENU))
	# results is shown over the live victory pose, so keep the background lighter
	var bg := get_child(0) as ColorRect
	bg.modulate.a = 0.55
	first.call_deferred("grab_focus")


func show_movelist() -> void:
	if movelist != null:
		movelist.queue_free()
	movelist = Control.new()
	movelist.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(movelist)
	var bg := UIKit.halftone_rect(Color(0.97, 0.94, 0.84), Color(0.85, 0.8, 0.68), 8.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	movelist.add_child(bg)
	var hb := HBoxContainer.new()
	hb.position = Vector2(60, 40)
	hb.size = Vector2(1800, 960)
	hb.add_theme_constant_override("separation", 40)
	movelist.add_child(hb)
	for f in battle.fighters:
		hb.add_child(_movelist_column((f as Fighter).data))
	var back := Button.new()
	back.text = "BACK"
	UIKit.style_button(back, 38)
	back.position = Vector2(60, 980)
	back.custom_minimum_size = Vector2(260, 64)
	back.pressed.connect(func() -> void:
		movelist.queue_free()
		movelist = null
		if buttons != null and buttons.get_child_count() > 0:
			(buttons.get_child(1) as Button).grab_focus())
	movelist.add_child(back)
	back.call_deferred("grab_focus")


static func _movelist_column(d: CharacterData) -> Control:
	var col := PanelContainer.new()
	col.add_theme_stylebox_override("panel", UIKit.panel_style(Color(1, 1, 1, 0.92), UIKit.INK, 6))
	col.custom_minimum_size = Vector2(870, 900)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	col.add_child(vb)
	var head := UIKit.label(d.display_name.to_upper(), 56, d.color_primary.lightened(0.2), 12)
	vb.add_child(head)
	vb.add_child(UIKit.label(d.archetype.to_upper(), 26, UIKit.RED, 6))
	vb.add_child(_section("SPECIALS"))
	for i in d.specials.size():
		var m: MoveData = d.specials[i]
		vb.add_child(_row(CharacterData.SPECIAL_INPUTS[i] + ("  (air ok)" if m.air_ok else ""), m.display_name, m.description))
	vb.add_child(_section("ULTIMATE  (3 bars · or FATAL below 30% HP)"))
	vb.add_child(_row("U  or  S + H", d.ultimate_name, d.ultimate.description if d.ultimate != null else ""))
	vb.add_child(_section("COMBOS & NORMALS"))
	vb.add_child(_row("L, L, H", "Dial-A-Combo", "Light, Light, Heavy launcher. Cancel any normal into a special on hit or block."))
	vb.add_child(_row("L, H  /  H, H", "Short strings", "Two-hit strings ending in the launcher."))
	vb.add_child(_row("↓ + L / ↓ + H", "Low Jab / Sweep", "Lows must be blocked crouching (↓ + Block)."))
	vb.add_child(_row("Air L / Air H", "Jump attacks", "Overheads: block standing."))
	vb.add_child(_row("L + H", "Throw", "Close range. Tech by pressing L + H as you're grabbed."))
	return col


static func _section(t: String) -> Control:
	var l := UIKit.label(t, 30, UIKit.YELLOW, 8)
	l.custom_minimum_size = Vector2(0, 46)
	return l


static func _row(inp: String, mname: String, desc: String) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	var i := UIKit.label(inp, 24, UIKit.INK, 0, Game.font_body)
	i.custom_minimum_size = Vector2(190, 0)
	hb.add_child(i)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := UIKit.label(mname.to_upper(), 28, UIKit.RED, 5)
	vb.add_child(n)
	if desc != "":
		var dl := UIKit.label(desc, 19, Color(0.15, 0.12, 0.2), 0, Game.font_body)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(640, 0)
		vb.add_child(dl)
	hb.add_child(vb)
	return hb


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if movelist != null:
			movelist.queue_free()
			movelist = null
		elif mode == "pause":
			close()
		get_viewport().set_input_as_handled()
