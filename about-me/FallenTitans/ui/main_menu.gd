extends Control
## FALLEN TITANS title screen: inked comic logo over an animated halftone
## burst, two live fighters squaring off, and the main comic button list
## (VS CPU / VS PLAYER / TRAINING / CPU VS CPU / OPTIONS / CONTROLS / QUIT).

const INK := UIKit.INK
const SWAP_TIME := 8.0

var t: float = 0.0
var bg: ColorRect
var fx: DrawCanvas
var logo: DrawCanvas
var previews: Array[RigPreview] = []
var preview_ids: Array[String] = ["", ""]
var menu_root: Control
var buttons: Array[Button] = []
var button_base_x: Array[float] = []
var hint: Label
var overlay: Control = null
var overlay_buttons: Array[Button] = []
var option_rows: Dictionary = {}     # Button -> option key
var option_vals: Dictionary = {}     # Button -> value Label
var _swap_timer: float = SWAP_TIME
var _swap_side: int = 0
var _leaving: bool = false
var _intro: float = 0.0
var _last_focus: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	get_tree().paused = false

	bg = UIKit.halftone_rect(Color(0.86, 0.1, 0.12), Color(0.3, 0.02, 0.08), 11.0, 0.8, 0.5)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	(bg.material as ShaderMaterial).set_shader_parameter("burst_center", Vector2(0.5, 0.2))
	add_child(bg)

	fx = DrawCanvas.new(_draw_fx)
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fx)

	for side in 2:
		var p := RigPreview.new()
		p.facing_right = side == 0
		p.framing = "full"
		add_child(p)
		previews.append(p)
	_pick_initial_fighters()

	logo = DrawCanvas.new(_draw_logo)
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(logo)

	menu_root = Control.new()
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu_root)
	_add_menu_button("VS CPU", func() -> void: _start(Game.Mode.VS_CPU))
	_add_menu_button("VS PLAYER", func() -> void: _start(Game.Mode.VS_PLAYER))
	_add_menu_button("TRAINING", func() -> void: _start(Game.Mode.TRAINING))
	_add_menu_button("CPU VS CPU", func() -> void: _start(Game.Mode.CPU_VS_CPU))
	_add_menu_button("OPTIONS", _open_options)
	_add_menu_button("CONTROLS", _open_controls)
	_add_menu_button("QUIT", func() -> void: get_tree().quit())
	_link_focus(buttons)

	hint = UIKit.label("↑ ↓ / W S  SELECT   ·   ENTER / J  CONFIRM   ·   ESC / K  BACK", 24, Color(1, 0.95, 0.85), 6, Game.font_body)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	resized.connect(_layout)
	_layout()
	buttons[0].call_deferred("grab_focus")


# ---------------------------------------------------------------- layout
func _vs() -> Vector2:
	var s := size
	if s.x < 16.0 or s.y < 16.0:
		s = get_viewport_rect().size
	return s


func _layout() -> void:
	var vs := _vs()
	var pw := minf(640.0, vs.x * 0.32)
	var ph := vs.y * 0.82
	previews[0].position = Vector2(maxf(0.0, vs.x * 0.5 - 920.0), vs.y - ph)
	previews[1].position = Vector2(minf(vs.x - pw, vs.x * 0.5 + 920.0 - pw), vs.y - ph)
	for p in previews:
		p.size = Vector2(pw, ph)
	button_base_x.clear()
	var bw := 500.0
	var y0 := vs.y * 0.44
	var step := minf(80.0, (vs.y * 0.94 - y0) / float(buttons.size()))
	for i in buttons.size():
		var b := buttons[i]
		b.size = Vector2(bw, step - 14.0)
		var bx := vs.x * 0.5 - bw * 0.5 + 14.0 - float(i) * 4.0
		button_base_x.append(bx)
		b.position = Vector2(bx, y0 + float(i) * step)
	hint.position = Vector2(0, vs.y - 44.0)
	hint.size = Vector2(vs.x, 40.0)
	if overlay != null:
		overlay.size = vs


func _add_menu_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	UIKit.style_button(b, 40)
	b.custom_minimum_size = Vector2(500, 60)
	b.pressed.connect(func() -> void: _press(b, cb))
	b.mouse_entered.connect(func() -> void:
		if overlay == null:
			b.grab_focus())
	b.focus_entered.connect(func() -> void: _last_focus = b)
	menu_root.add_child(b)
	buttons.append(b)
	return b


func _link_focus(list: Array[Button]) -> void:
	var n := list.size()
	for i in n:
		var b := list[i]
		b.focus_neighbor_top = b.get_path_to(list[(i - 1 + n) % n])
		b.focus_neighbor_bottom = b.get_path_to(list[(i + 1) % n])
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")
		b.focus_previous = b.focus_neighbor_top
		b.focus_next = b.focus_neighbor_bottom


func _press(b: Button, cb: Callable) -> void:
	if _leaving:
		return
	var tw := create_tween()
	b.pivot_offset = b.size * 0.5
	tw.tween_property(b, "scale", Vector2(1.12, 1.12), 0.06)
	tw.tween_property(b, "scale", Vector2.ONE, 0.1)
	cb.call()


func _start(m: int) -> void:
	if _leaving:
		return
	_leaving = true
	Game.mode = m
	Game.refresh_joypads()
	for p in previews:
		p.lock_pop()
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void: Game.goto(Game.SCENE_CHAR_SELECT))


# ---------------------------------------------------------------- fighters
func _roster_ids() -> Array[String]:
	var out: Array[String] = []
	for cid in Game.ROSTER_IDS:
		if Game.roster.has(cid):
			out.append(cid)
	return out


func _pick_initial_fighters() -> void:
	var ids := _roster_ids()
	if ids.is_empty():
		return
	ids.shuffle()
	_show_fighter(0, ids[0])
	_show_fighter(1, ids[1] if ids.size() > 1 else ids[0])


func _show_fighter(side: int, cid: String) -> void:
	if not Game.roster.has(cid):
		return
	preview_ids[side] = cid
	var d: CharacterData = Game.roster[cid]
	previews[side].set_character(d)


func _swap_fighter() -> void:
	var ids := _roster_ids()
	if ids.size() < 3:
		return
	var other: String = preview_ids[1 - _swap_side]
	var mine: String = preview_ids[_swap_side]
	var pool: Array[String] = []
	for cid in ids:
		if cid != other and cid != mine:
			pool.append(cid)
	if pool.is_empty():
		return
	var pick: String = pool[randi() % pool.size()]
	_show_fighter(_swap_side, pick)
	previews[_swap_side].lock_pop()
	_swap_side = 1 - _swap_side


# ---------------------------------------------------------------- per frame
func _process(delta: float) -> void:
	t += delta
	_intro = minf(1.0, _intro + delta * 1.6)
	_swap_timer -= delta
	if _swap_timer <= 0.0:
		_swap_timer = SWAP_TIME
		_swap_fighter()
	# buttons slide in staggered, focused one pokes out to the right
	var focus := get_viewport().gui_get_focus_owner()
	for i in buttons.size():
		if i >= button_base_x.size():
			break
		var b := buttons[i]
		var k := clampf(_intro * 2.2 - float(i) * 0.14, 0.0, 1.0)
		var ease_k := 1.0 - pow(1.0 - k, 3.0)
		var slide := (1.0 - ease_k) * -1200.0
		var cur_off: float = b.get_meta("off", 0.0)
		cur_off = lerpf(cur_off, (26.0 if b == focus else 0.0), minf(1.0, delta * 16.0))
		b.set_meta("off", cur_off)
		b.position.x = button_base_x[i] + cur_off + slide
		b.modulate.a = ease_k
	for side in 2:
		var p := previews[side]
		var k2 := 1.0 - pow(1.0 - clampf(_intro * 1.4, 0.0, 1.0), 3.0)
		p.modulate.a = k2
	fx.queue_redraw()
	logo.queue_redraw()


func _draw_fx(c: Control) -> void:
	var vs := c.size
	var center := Vector2(vs.x * 0.5, vs.y * 0.2)
	# rotating light rays
	var rays := 22
	var rot := t * 0.06
	for i in rays:
		if i % 2 == 1:
			continue
		var a0 := rot + float(i) * TAU / float(rays)
		var a1 := a0 + TAU / float(rays)
		var far := vs.length()
		c.draw_colored_polygon(PackedVector2Array([center, center + Vector2(cos(a0), sin(a0)) * far,
			center + Vector2(cos(a1), sin(a1)) * far]), Color(1.0, 0.85, 0.2, 0.09))
	# speed lines converging on the logo
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 70:
		var a := rng.randf() * TAU
		var spd := rng.randf_range(0.25, 0.7)
		var ph := fposmod(rng.randf() + t * spd, 1.0)
		var r0 := lerpf(vs.x * 0.75, vs.x * 0.28, ph)
		var ln := rng.randf_range(80.0, 260.0) * (1.0 - ph * 0.5)
		var dir := Vector2(cos(a), sin(a) * 0.62)
		var w := rng.randf_range(2.0, 6.0)
		var p0 := center + dir * r0
		var p1 := center + dir * (r0 + ln)
		var nrm := Vector2(-dir.y, dir.x) * w
		c.draw_colored_polygon(PackedVector2Array([p0, p1 + nrm, p1 - nrm]), Color(0.03, 0.02, 0.05, 0.35 * (1.0 - ph * 0.3)))
	# spotlights under each fighter
	for side in 2:
		var p := previews[side]
		var fc := p.position + Vector2(p.size.x * 0.5, p.size.y * 0.62)
		var col := UIKit.YELLOW if side == 0 else Color(0.35, 0.75, 1.0)
		var pulse := 1.0 + sin(t * 2.2 + float(side) * 1.7) * 0.03
		UIKit.draw_star(c, fc, p.size.x * 0.42 * pulse, p.size.x * 0.3 * pulse, Color(col.r, col.g, col.b, 0.85), 16, t * (0.1 if side == 0 else -0.1), 0.18, 11 + side, 8.0)
		UIKit.draw_star(c, fc, p.size.x * 0.28 * pulse, p.size.x * 0.2 * pulse, col.lightened(0.55), 16, -t * 0.15, 0.1, 21 + side, 0.0)
	# ink floor at the bottom
	var fl := vs.y - 70.0
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, fl + 20.0), Vector2(vs.x, fl - 10.0), Vector2(vs.x, vs.y), Vector2(0, vs.y)]), Color(0.03, 0.02, 0.05, 0.85))
	# fighter name plates
	for side in 2:
		var cid: String = preview_ids[side]
		if cid == "" or not Game.roster.has(cid):
			continue
		var d: CharacterData = Game.roster[cid]
		var p := previews[side]
		var nm := d.display_name.to_upper()
		var fs := 46
		var f: Font = Game.font_display
		var tw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var px := p.position.x + p.size.x * 0.5 - tw * 0.5
		var py := vs.y - 40.0
		var bp := UIKit.para(px - 22.0, px + tw + 22.0, py - 44.0, 56.0, 10.0)
		var sh := PackedVector2Array()
		for q in bp:
			sh.append(q + Vector2(6, 6))
		c.draw_colored_polygon(sh, INK)
		c.draw_colored_polygon(bp, UIKit.RED if side == 0 else UIKit.BLUE)
		UIKit.draw_text_outlined(c, Vector2(px + 4.0, py), nm, fs, Color.WHITE, 9)


func _draw_logo(c: Control) -> void:
	var vs := c.size
	var f: Font = Game.font_display
	var k := 1.0 - pow(1.0 - clampf(_intro * 1.3, 0.0, 1.0), 4.0)
	var punch := 1.0 + (1.0 - k) * 1.5 + sin(t * 2.0) * 0.012
	var cx := vs.x * 0.5
	var scale_k := clampf(vs.y / 1080.0, 0.6, 1.4)
	# burst behind the logo
	var bc := Vector2(cx, vs.y * 0.2)
	UIKit.draw_star(c, bc + Vector2(10, 12), 330.0 * scale_k * punch, 190.0 * scale_k * punch, INK, 18, t * 0.05, 0.22, 5, 0.0)
	UIKit.draw_star(c, bc, 320.0 * scale_k * punch, 180.0 * scale_k * punch, UIKit.YELLOW, 18, t * 0.05, 0.22, 5, 8.0)
	UIKit.draw_star(c, bc, 250.0 * scale_k * punch, 160.0 * scale_k * punch, Color(1.0, 0.55, 0.1), 18, -t * 0.04, 0.15, 9, 0.0)
	_logo_word(c, f, "FALLEN", int(128.0 * scale_k), Vector2(cx - 18.0, vs.y * 0.12), -0.06, punch)
	_logo_word(c, f, "TITANS", int(186.0 * scale_k), Vector2(cx + 10.0, vs.y * 0.265), -0.035, punch)
	# tagline strip
	c.draw_set_transform(Vector2(cx + 20.0, vs.y * 0.385), -0.03, Vector2.ONE * k)
	var tag := "A COMIC-BOOK BRAWL OF LEGENDS"
	var ts := int(30.0 * scale_k)
	var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
	var bp := UIKit.para(-tw * 0.5 - 24.0, tw * 0.5 + 24.0, -float(ts) * 0.95, float(ts) * 1.35, 10.0)
	c.draw_colored_polygon(bp, INK)
	c.draw_string(f, Vector2(-tw * 0.5, float(ts) * 0.2), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, UIKit.YELLOW)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _logo_word(c: Control, f: Font, word: String, fs: int, center: Vector2, rot: float, punch: float) -> void:
	var tw := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var asc := f.get_ascent(fs)
	c.draw_set_transform(center, rot, Vector2.ONE * punch)
	var o := Vector2(-tw * 0.5, asc * 0.35)
	# drop shadow
	c.draw_string_outline(f, o + Vector2(16, 16), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 34, Color(0, 0, 0, 0.6))
	# ink back outline
	c.draw_string_outline(f, o, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 34, INK)
	# red extrusion
	for i in range(10, 0, -1):
		var off := Vector2(float(i) * 1.1, float(i) * 1.1)
		c.draw_string_outline(f, o + off, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, INK)
		c.draw_string(f, o + off, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.62, 0.04, 0.06))
	# front face with white highlight
	c.draw_string_outline(f, o, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, INK)
	c.draw_string(f, o + Vector2(-3, -3), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 0.92))
	c.draw_string(f, o, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIKit.YELLOW)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- overlays
func _open_overlay(title_text: String, accent: Color) -> VBoxContainer:
	_close_overlay()
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.size = _vs()
	add_child(overlay)
	var dim := UIKit.halftone_rect(Color(0.03, 0.02, 0.08, 0.86), Color(0.12, 0.03, 0.1, 0.86), 8.0, 0.4)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(1, 1, 1, 0.88)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	var ps := UIKit.panel_style(UIKit.PAPER, INK, 8, -0.06)
	ps.shadow_size = 1
	ps.shadow_offset = Vector2(16, 16)
	ps.content_margin_left = 60
	ps.content_margin_right = 60
	ps.content_margin_top = 30
	ps.content_margin_bottom = 36
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	var title_l := UIKit.label(title_text, 84, accent, 16)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title_l)
	overlay_buttons.clear()
	option_rows.clear()
	option_vals.clear()
	# pop-in
	panel.pivot_offset = Vector2(400, 300)
	panel.scale = Vector2(0.7, 0.7)
	panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.12)
	return vb


func _overlay_button(vb: VBoxContainer, text: String, cb: Callable, base: Color = UIKit.YELLOW) -> Button:
	var b := Button.new()
	b.text = text
	UIKit.style_button(b, 38, base)
	b.custom_minimum_size = Vector2(760, 66)
	b.pressed.connect(cb)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	vb.add_child(b)
	overlay_buttons.append(b)
	return b


func _close_overlay() -> void:
	if overlay != null:
		overlay.queue_free()
		overlay = null
	overlay_buttons.clear()
	option_rows.clear()
	option_vals.clear()


func _back_to_menu(focus_text: String) -> void:
	_close_overlay()
	for b in buttons:
		if b.text == focus_text:
			b.grab_focus()
			return
	buttons[0].grab_focus()


func _open_options() -> void:
	var vb := _open_overlay("OPTIONS", UIKit.RED)
	for key in ["difficulty", "rounds", "time", "fullscreen"]:
		var k: String = key
		var b := _overlay_button(vb, _option_title(k), func() -> void: _adjust_option(k, 1))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option_rows[b] = k
		var val := UIKit.label("", 36, Color.WHITE, 9)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		val.offset_left = -380.0
		val.offset_right = -20.0
		b.add_child(val)
		option_vals[b] = val
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	vb.add_child(sp)
	var nav := UIKit.body_label("◀ ▶ / A D  CHANGE    ·    ENTER / CLICK  CYCLE    ·    ESC  BACK", 20, INK)
	_plain(nav)
	nav.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nav)
	_overlay_button(vb, "BACK", func() -> void: _back_to_menu("OPTIONS"), Color(0.6, 0.8, 1.0))
	_link_focus(overlay_buttons)
	_refresh_options()
	overlay_buttons[0].call_deferred("grab_focus")


static func _plain(l: Label) -> void:
	l.label_settings.outline_size = 0
	l.label_settings.shadow_color = Color(0, 0, 0, 0)


func _option_title(k: String) -> String:
	match k:
		"difficulty":
			return "CPU DIFFICULTY"
		"rounds":
			return "ROUNDS TO WIN"
		"time":
			return "ROUND TIME"
		"fullscreen":
			return "FULLSCREEN"
	return k.to_upper()


func _option_text(k: String) -> String:
	match k:
		"difficulty":
			var dn: String = Game.DIFFICULTY_NAMES[clampi(Game.cpu_difficulty, 1, 5)]
			return "◀  %d · %s  ▶" % [Game.cpu_difficulty, dn]
		"rounds":
			return "◀  %d  ▶" % Game.rounds_to_win
		"time":
			return "◀  %d SEC  ▶" % Game.round_time
		"fullscreen":
			var m := DisplayServer.window_get_mode()
			var fs := m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
			return "◀  %s  ▶" % ("ON" if fs else "OFF")
	return k


func _refresh_options() -> void:
	for b in option_vals.keys():
		var val: Label = option_vals[b]
		var k: String = option_rows.get(b, "")
		val.text = _option_text(k)
		val.pivot_offset = val.size * 0.5


func _adjust_option(k: String, dir: int) -> void:
	match k:
		"difficulty":
			Game.cpu_difficulty = wrapi(Game.cpu_difficulty + dir, 1, 6)
		"rounds":
			Game.rounds_to_win = wrapi(Game.rounds_to_win + dir, 1, 4)
		"time":
			var opts: Array[int] = [60, 99, 120]
			var idx := opts.find(Game.round_time)
			if idx < 0:
				idx = 1
			Game.round_time = opts[wrapi(idx + dir, 0, opts.size())]
		"fullscreen":
			var m := DisplayServer.window_get_mode()
			if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_refresh_options()


func _open_controls() -> void:
	var vb := _open_overlay("CONTROLS", UIKit.BLUE)
	var lines := Game.controls_text().split("\n")
	for line in lines:
		var l := UIKit.body_label(line, 25, INK)
		_plain(l)
		l.custom_minimum_size = Vector2(1300, 0)
		vb.add_child(l)
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 10)
	vb.add_child(sep)
	var menu_l := UIKit.body_label("MENUS  Arrows / WASD / D-Pad move · Enter / J / Pad A confirm · Esc / K / Pad B back · L random fighter", 22, UIKit.RED)
	_plain(menu_l)
	menu_l.custom_minimum_size = Vector2(1300, 0)
	vb.add_child(menu_l)
	var b := _overlay_button(vb, "BACK", func() -> void: _back_to_menu("CONTROLS"), Color(0.6, 0.8, 1.0))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_link_focus(overlay_buttons)
	b.call_deferred("grab_focus")


# ---------------------------------------------------------------- input
func _focused_list() -> Array[Button]:
	return overlay_buttons if overlay != null else buttons


func _input(event: InputEvent) -> void:
	if overlay == null or _leaving:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null or not option_rows.has(f):
		return
	var k: String = option_rows[f]
	if event.is_action_pressed("ui_left", true) or event.is_action_pressed("p1_left", true):
		_adjust_option(k, -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("p1_right", true):
		_adjust_option(k, 1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("p1_heavy"):
		if overlay != null:
			var back_to := "OPTIONS" if not option_rows.is_empty() else "CONTROLS"
			_back_to_menu(back_to)
		else:
			buttons[buttons.size() - 1].grab_focus()
		get_viewport().set_input_as_handled()
		return
	var list := _focused_list()
	if list.is_empty():
		return
	var f := get_viewport().gui_get_focus_owner()
	var idx := -1
	for i in list.size():
		if list[i] == f:
			idx = i
	if event.is_action_pressed("p1_down", true) or event.is_action_pressed("ui_down", true):
		list[(idx + 1) % list.size()].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("p1_up", true) or event.is_action_pressed("ui_up", true):
		list[(maxi(idx, 0) - 1 + list.size()) % list.size()].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("p1_light") or event.is_action_pressed("ui_accept"):
		if idx >= 0:
			list[idx].pressed.emit()
		else:
			list[0].grab_focus()
		get_viewport().set_input_as_handled()
