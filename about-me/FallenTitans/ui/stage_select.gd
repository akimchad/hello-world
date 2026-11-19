extends Control
## Stage select: drawn comic thumbnail cards for every Game.STAGES entry plus
## RANDOM STAGE, a big live 3D preview of the highlighted stage (debounced
## rebuild, slow drifting camera), stage name / subtitle and the matchup banner.
## Confirm -> battle, back -> character select.

const INK := UIKit.INK
const DEBOUNCE := 0.25
const REPEAT_DELAY := 0.36
const REPEAT_RATE := 0.1

var t: float = 0.0
var cards: Array[StageCard] = []
var sel: int = 0
var random_index: int = 0
var bg: ColorRect
var back_fx: DrawCanvas
var front_fx: DrawCanvas
var preview_box: SubViewportContainer
var viewport: SubViewport
var camera: Camera3D
var stage: Node3D = null
var preview_id: String = ""
var preview_rect: Rect2 = Rect2()
var _pending: float = -1.0
var _wipe: float = 0.0
var _hold: Dictionary = {}
var _input_lock: float = 0.25
var _intro: float = 0.0
var _confirm_t: float = -1.0
var _msg: String = ""
var _msg_t: float = 0.0
var _leaving: bool = false
var _chosen: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	bg = UIKit.halftone_rect(Color(0.1, 0.12, 0.3), Color(0.02, 0.02, 0.07), 10.0, 0.5, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	back_fx = DrawCanvas.new(_draw_back)
	back_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back_fx)

	preview_box = SubViewportContainer.new()
	preview_box.stretch = true
	preview_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview_box)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(1280, 600)
	preview_box.add_child(viewport)
	camera = Camera3D.new()
	camera.fov = 38.0
	camera.far = 400.0
	viewport.add_child(camera)
	camera.position = Vector3(0, 2.6, 11)
	camera.look_at(Vector3(0, 1.5, 0))
	camera.current = true

	for i in Game.STAGES.size():
		var info: Dictionary = Game.STAGES[i]
		var c := StageCard.new()
		c.setup(i, info, false, _script_exists(info))
		_wire(c)
		add_child(c)
		cards.append(c)
	random_index = cards.size()
	var rc := StageCard.new()
	rc.setup(random_index, {"id": "random", "short": "RANDOM STAGE", "name": "RANDOM STAGE",
		"subtitle": "Let the multiverse decide.", "colors": [UIKit.YELLOW, UIKit.RED]}, true, true)
	_wire(rc)
	add_child(rc)
	cards.append(rc)

	front_fx = DrawCanvas.new(_draw_front)
	front_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(front_fx)

	sel = 0
	for i in Game.STAGES.size():
		var info2: Dictionary = Game.STAGES[i]
		var sid: String = info2["id"]
		if sid == Game.stage_id:
			sel = i
	resized.connect(_layout)
	_layout()
	_select(sel, true)
	_pending = 0.05


func _wire(c: StageCard) -> void:
	c.hovered.connect(func(i: int) -> void:
		if _input_lock <= 0.0 and _confirm_t < 0.0:
			_select(i))
	c.clicked.connect(func(i: int) -> void:
		if _input_lock <= 0.0 and _confirm_t < 0.0:
			_select(i)
			_confirm())


func _script_exists(info: Dictionary) -> bool:
	var p: String = info.get("script", "")
	return p != "" and ResourceLoader.exists(p)


# ---------------------------------------------------------------- layout
func _vs() -> Vector2:
	var s := size
	if s.x < 16.0 or s.y < 16.0:
		s = get_viewport_rect().size
	return s


func _layout() -> void:
	var vs := _vs()
	var margin := 70.0
	var card_h := 216.0
	var card_y := vs.y - card_h - 44.0
	var pw := vs.x - margin * 2.0
	var ph := card_y - 150.0 - 34.0
	# keep the preview from getting absurdly wide on ultrawide screens
	if pw > ph * 2.9:
		pw = ph * 2.9
	preview_rect = Rect2(vs.x * 0.5 - pw * 0.5, 150.0, pw, ph)
	preview_box.position = preview_rect.position
	preview_box.size = preview_rect.size
	var n := cards.size()
	var gap := 24.0
	var cw := minf(340.0, (vs.x - margin * 2.0 - gap * float(n - 1)) / float(n))
	var total := cw * float(n) + gap * float(n - 1)
	var x0 := vs.x * 0.5 - total * 0.5
	for i in n:
		var c := cards[i]
		c.size = Vector2(cw, card_h)
		c.base_pos = Vector2(x0 + float(i) * (cw + gap), card_y)
		c.position = c.base_pos


# ---------------------------------------------------------------- selection
func _select(i: int, force: bool = false) -> void:
	i = wrapi(i, 0, cards.size())
	if i == sel and not force:
		return
	sel = i
	for k in cards.size():
		cards[k].selected = k == sel
	if sel != random_index:
		var info: Dictionary = Game.STAGES[sel]
		var sid: String = info["id"]
		if sid != preview_id:
			_pending = DEBOUNCE
			_wipe = 1.0


func _current_info() -> Dictionary:
	if sel >= 0 and sel < Game.STAGES.size():
		var d: Dictionary = Game.STAGES[sel]
		return d
	return cards[random_index].info


func _build_preview(sid: String) -> void:
	if stage != null:
		stage.queue_free()
		stage = null
	preview_id = sid
	var info := Game.get_stage(sid)
	if not _script_exists(info):
		return
	var st: Node3D = Game.create_stage(sid)
	if st == null:
		return
	st.set("preview_mode", true)
	viewport.add_child(st)
	st.set("camera", camera)
	stage = st
	_wipe = maxf(_wipe, 0.6)


func _available_ids() -> Array[String]:
	var out: Array[String] = []
	for s in Game.STAGES:
		var info: Dictionary = s
		if _script_exists(info):
			var sid: String = info["id"]
			out.append(sid)
	return out


func _confirm() -> void:
	if _confirm_t >= 0.0 or _leaving:
		return
	var sid := ""
	if sel == random_index:
		var pool := _available_ids()
		if pool.is_empty():
			_flash_msg("NO STAGES READY YET!")
			return
		sid = pool[randi() % pool.size()]
		for i in Game.STAGES.size():
			var info: Dictionary = Game.STAGES[i]
			if info["id"] == sid:
				sel = i
				for k in cards.size():
					cards[k].selected = k == sel
		_pending = 0.0
	else:
		var info2: Dictionary = Game.STAGES[sel]
		if not _script_exists(info2):
			_flash_msg("STAGE UNDER CONSTRUCTION!")
			return
		sid = info2["id"]
	_chosen = sid
	Game.stage_id = sid
	_confirm_t = 0.0
	cards[sel].kick = 1.0


func _back() -> void:
	if _leaving or _confirm_t >= 0.0:
		return
	_leaving = true
	Game.goto(Game.SCENE_CHAR_SELECT)


func _flash_msg(m: String) -> void:
	_msg = m
	_msg_t = 1.4


# ---------------------------------------------------------------- input
func _players() -> Array[int]:
	var out: Array[int] = [0]
	if Game.mode == Game.Mode.VS_PLAYER:
		out.append(1)
	return out


func _any_just(act: String, ui_act: String) -> bool:
	for p in _players():
		if Input.is_action_just_pressed(Game.action_name(p, act)):
			return true
	return ui_act != "" and Input.is_action_just_pressed(ui_act)


func _any_held(act: String, ui_act: String) -> bool:
	for p in _players():
		if Input.is_action_pressed(Game.action_name(p, act)):
			return true
	return ui_act != "" and Input.is_action_pressed(ui_act)


func _dir_fire(act: String, delta: float) -> bool:
	var ui_act := "ui_" + act
	if _any_just(act, ui_act):
		_hold[act] = 0.0
		return true
	if _any_held(act, ui_act):
		var h: float = _hold.get(act, 0.0)
		h += delta
		if h >= REPEAT_DELAY:
			_hold[act] = REPEAT_DELAY - REPEAT_RATE
			return true
		_hold[act] = h
	else:
		_hold[act] = 0.0
	return false


func _poll(delta: float) -> void:
	if _any_just("heavy", "ui_cancel"):
		_back()
		return
	if _any_just("light", "ui_accept"):
		_confirm()
		return
	if _any_just("special", ""):
		_select(random_index)
		return
	if _dir_fire("left", delta):
		_select(sel - 1)
	elif _dir_fire("right", delta):
		_select(sel + 1)


func _process(delta: float) -> void:
	t += delta
	_intro = minf(1.0, _intro + delta * 2.0)
	_input_lock = maxf(0.0, _input_lock - delta)
	_msg_t = maxf(0.0, _msg_t - delta)
	_wipe = maxf(0.0, _wipe - delta * 2.5)
	if _pending >= 0.0:
		_pending -= delta
		_wipe = maxf(_wipe, 0.85)
		if _pending < 0.0 and sel != random_index:
			var info: Dictionary = Game.STAGES[sel]
			var sid: String = info["id"]
			if sid != preview_id:
				_build_preview(sid)
	if _confirm_t >= 0.0:
		_confirm_t += delta
		if _confirm_t >= 0.9 and not _leaving:
			_leaving = true
			Game.goto(Game.SCENE_BATTLE)
	elif _input_lock <= 0.0 and not _leaving:
		_poll(delta)
	# drifting preview camera
	camera.position = Vector3(sin(t * 0.22) * 3.0, 2.6 + sin(t * 0.31) * 0.15, 11.0)
	camera.look_at(Vector3(0, 1.5, 0))
	var k := 1.0 - pow(1.0 - _intro, 3.0)
	for i in cards.size():
		var c := cards[i]
		var ck := clampf(_intro * 1.8 - float(i) * 0.12, 0.0, 1.0)
		var ce := 1.0 - pow(1.0 - ck, 3.0)
		var lift := -16.0 if c.selected else 0.0
		c.lift = lerpf(c.lift, lift, minf(1.0, delta * 14.0))
		c.position = c.base_pos + Vector2(0, c.lift + (1.0 - ce) * 400.0)
	preview_box.modulate.a = k
	preview_box.visible = stage != null and sel != random_index
	back_fx.queue_redraw()
	front_fx.queue_redraw()


# ---------------------------------------------------------------- drawing
func _names() -> Array[String]:
	var out: Array[String] = ["PLAYER 1", "PLAYER 2"]
	if Game.roster.has(Game.p1_character):
		var d1: CharacterData = Game.roster[Game.p1_character]
		out[0] = d1.display_name.to_upper()
	if Game.roster.has(Game.p2_character):
		var d2: CharacterData = Game.roster[Game.p2_character]
		out[1] = d2.display_name.to_upper()
	return out


func _draw_back(c: Control) -> void:
	var vs := c.size
	var f: Font = Game.font_display
	# header
	var title := "CHOOSE YOUR BATTLEGROUND"
	var fs := 70
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var hx := preview_rect.position.x + 10.0
	c.draw_set_transform(Vector2(hx, 90.0), -0.015, Vector2.ONE)
	c.draw_string_outline(f, Vector2(6, 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 22, Color(0, 0, 0, 0.6))
	UIKit.draw_text_outlined(c, Vector2.ZERO, title, fs, UIKit.YELLOW, 18)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# matchup banner (top right)
	var nm := _names()
	var ms := 40
	var w1 := f.get_string_size(nm[0], HORIZONTAL_ALIGNMENT_LEFT, -1, ms).x
	var w2 := f.get_string_size(nm[1], HORIZONTAL_ALIGNMENT_LEFT, -1, ms).x
	var vsw := 70.0
	var total := w1 + w2 + vsw + 80.0
	var rx := preview_rect.end.x - total
	var ry := 40.0
	if rx < hx + tw + 30.0:
		ry = 104.0
		rx = preview_rect.end.x - total
	var lp := UIKit.para(rx, rx + w1 + 40.0 + vsw * 0.5, ry, 56.0, 12.0)
	var rp := UIKit.para(rx + w1 + 40.0 + vsw * 0.5, rx + total, ry, 56.0, 12.0)
	var sh := PackedVector2Array()
	for p in UIKit.para(rx, rx + total, ry, 56.0, 12.0):
		sh.append(p + Vector2(7, 7))
	c.draw_colored_polygon(sh, INK)
	c.draw_colored_polygon(lp, UIKit.RED)
	c.draw_colored_polygon(rp, UIKit.BLUE)
	c.draw_polyline(_closed(UIKit.para(rx, rx + total, ry, 56.0, 12.0)), INK, 5.0)
	UIKit.draw_text_outlined(c, Vector2(rx + 20.0, ry + 44.0), nm[0], ms, Color.WHITE, 8)
	var vc := Vector2(rx + w1 + 40.0 + vsw * 0.5 + 6.0, ry + 28.0)
	UIKit.draw_star(c, vc, 46.0, 30.0, UIKit.YELLOW, 10, t * 0.8, 0.15, 3, 5.0)
	UIKit.draw_text_outlined(c, vc + Vector2(-26, 14), "VS", 38, UIKit.RED, 7)
	UIKit.draw_text_outlined(c, Vector2(rx + w1 + 40.0 + vsw + 12.0, ry + 44.0), nm[1], ms, Color.WHITE, 8)
	# preview frame: shadow + ink border
	var r := preview_rect
	var fr := Rect2(r.position - Vector2(10, 10), r.size + Vector2(20, 20))
	c.draw_rect(Rect2(fr.position + Vector2(14, 14), fr.size), Color(0, 0, 0, 0.6))
	c.draw_rect(fr, INK)
	# fallback art when the stage can't be previewed live
	var info := _current_info()
	if stage == null or sel == random_index:
		var sid: String = info.get("id", "")
		var cols: Array = info.get("colors", [UIKit.YELLOW, UIKit.RED])
		StageCard.draw_art(c, r, sid, cols, t, sel == random_index)


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var o := p.duplicate()
	o.append(p[0])
	return o


func _draw_front(c: Control) -> void:
	var vs := c.size
	var f: Font = Game.font_display
	var bf: Font = Game.font_body
	var r := preview_rect
	# loading wipe over the preview (halftone flash)
	if _wipe > 0.01:
		var a := clampf(_wipe, 0.0, 1.0)
		c.draw_rect(r, Color(0.03, 0.02, 0.05, a * 0.85))
		var step := 22.0
		var y := r.position.y + 6.0
		while y < r.end.y:
			var x := r.position.x + 6.0
			while x < r.end.x:
				var g := (x - r.position.x) / r.size.x
				c.draw_circle(Vector2(x, y), (2.0 + g * 6.0) * a, Color(1.0, 0.85, 0.15, a * 0.5))
				x += step
			y += step
	# border lines (inner) to keep the panel crisp over the 3D image
	c.draw_rect(Rect2(r.position - Vector2(3, 3), r.size + Vector2(6, 6)), INK, false, 8.0)
	# caption box (stage name + subtitle)
	var info := _current_info()
	var nm: String = info.get("name", "")
	var sub: String = info.get("subtitle", "")
	var nfs := 58
	var nw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x
	var max_w := r.size.x * 0.7
	if nw > max_w:
		nfs = int(float(nfs) * max_w / nw)
		nw = f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x
	var sw := bf.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var bw := maxf(nw, sw) + 60.0
	var by := r.end.y - 130.0
	var bx := r.position.x - 22.0
	var slide := (1.0 - clampf(1.0 - _wipe * 1.4, 0.0, 1.0)) * -60.0
	var box := UIKit.para(bx + slide, bx + slide + bw, by, 112.0, 16.0)
	var bsh := PackedVector2Array()
	for p in box:
		bsh.append(p + Vector2(9, 9))
	c.draw_colored_polygon(bsh, INK)
	c.draw_colored_polygon(box, UIKit.YELLOW)
	c.draw_polyline(_closed(box), INK, 6.0)
	UIKit.draw_text_outlined(c, Vector2(bx + slide + 34.0, by + 62.0), nm, nfs, Color.WHITE, 12)
	c.draw_string(bf, Vector2(bx + slide + 34.0, by + 96.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	# status stamps
	if sel != random_index and not _script_exists(info):
		_stamp(c, r.get_center() + Vector2(0, -40), "UNDER CONSTRUCTION", 64, UIKit.RED, -0.08)
	elif sel == random_index:
		_stamp(c, r.get_center() + Vector2(0, -40), "RANDOM STAGE", 72, UIKit.YELLOW, -0.06)
	# card pointer above the selection
	if sel >= 0 and sel < cards.size():
		var cc := cards[sel]
		var px := cc.position.x + cc.size.x * 0.5
		var py := cc.position.y - 14.0 + sin(t * 7.0) * 4.0
		var tri := PackedVector2Array([Vector2(px - 22, py - 24), Vector2(px + 22, py - 24), Vector2(px, py)])
		var tri_ink := PackedVector2Array([Vector2(px - 30, py - 29), Vector2(px + 30, py - 29), Vector2(px, py + 6)])
		c.draw_colored_polygon(tri_ink, INK)
		c.draw_colored_polygon(tri, UIKit.YELLOW)
	# hints
	var hint := "◀ ▶ / A D  SELECT   ·   ENTER / J  FIGHT   ·   L  RANDOM   ·   ESC / K  BACK"
	var hw := bf.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	UIKit.draw_text_outlined(c, Vector2(vs.x * 0.5 - hw * 0.5, vs.y - 12.0), hint, 22, Color(0.9, 0.92, 1.0), 5, HORIZONTAL_ALIGNMENT_LEFT, -1.0, bf)
	if _msg_t > 0.0:
		_stamp(c, r.get_center() + Vector2(0, 60), _msg, 48, UIKit.YELLOW, 0.04)
	# confirm flash
	if _confirm_t >= 0.0:
		var k := clampf(_confirm_t / 0.2, 0.0, 1.0)
		var pop := 1.0 + maxf(0.0, 0.3 - _confirm_t) * 2.0
		c.draw_set_transform(vs * 0.5, -0.08, Vector2.ONE * pop * k)
		UIKit.draw_star(c, Vector2.ZERO, 360.0, 230.0, UIKit.YELLOW, 18, t * 0.6, 0.2, 13, 12.0)
		var txt := "LET'S BRAWL!"
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 110).x
		UIKit.draw_text_outlined(c, Vector2(-tw * 0.5, 38.0), txt, 110, UIKit.RED, 20)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var fade := clampf((_confirm_t - 0.6) / 0.3, 0.0, 1.0)
		if fade > 0.0:
			c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, fade))


func _stamp(c: Control, center: Vector2, text: String, fs: int, col: Color, rot: float) -> void:
	var f: Font = Game.font_display
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_set_transform(center, rot, Vector2.ONE)
	var box := UIKit.para(-tw * 0.5 - 30.0, tw * 0.5 + 30.0, -float(fs) * 0.9, float(fs) * 1.25, 14.0)
	var sh := PackedVector2Array()
	for p in box:
		sh.append(p + Vector2(8, 8))
	c.draw_colored_polygon(sh, INK)
	c.draw_colored_polygon(box, INK)
	UIKit.draw_text_outlined(c, Vector2(-tw * 0.5, float(fs) * 0.18), text, fs, col, 8)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ================================================================ stage card
class StageCard extends Control:
	## Comic thumbnail card for one stage (or RANDOM).

	signal hovered(index: int)
	signal clicked(index: int)

	var index: int = 0
	var info: Dictionary = {}
	var is_random: bool = false
	var available: bool = true
	var selected: bool = false:
		set(v):
			if v != selected:
				selected = v
				kick = 0.6 if v else 0.0
	var base_pos: Vector2 = Vector2.ZERO
	var lift: float = 0.0
	var kick: float = 0.0
	var _t: float = 0.0

	func setup(i: int, d: Dictionary, random_card: bool, avail: bool) -> void:
		index = i
		info = d
		is_random = random_card
		available = avail
		rotation = (float(i % 3) - 1.0) * 0.012
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		mouse_entered.connect(func() -> void: hovered.emit(index))
		resized.connect(func() -> void: pivot_offset = size * 0.5)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				clicked.emit(index)
				accept_event()

	func _process(delta: float) -> void:
		_t += delta
		kick = maxf(0.0, kick - delta * 3.0)
		var s := 1.0 + kick * 0.08 + (0.04 if selected else 0.0)
		scale = Vector2(s, s)
		z_index = 2 if selected else 0
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var ink := UIKit.INK
		draw_rect(Rect2(Vector2(9, 9), size), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(Vector2.ZERO, size), ink)
		var art := Rect2(Vector2(7, 7), Vector2(w - 14.0, h - 58.0))
		var sid: String = info.get("id", "")
		var cols: Array = info.get("colors", [UIKit.YELLOW, UIKit.RED])
		draw_art(self, art, sid, cols, _t, is_random)
		if not selected:
			draw_rect(art, Color(0, 0, 0, 0.3))
		# name strip
		var strip_y := h - 50.0
		var sc := UIKit.YELLOW if selected else UIKit.PAPER
		draw_rect(Rect2(7, strip_y, w - 14.0, 43.0), sc)
		draw_line(Vector2(7, strip_y), Vector2(w - 7.0, strip_y), ink, 5.0)
		var nm: String = info.get("short", "")
		var f: Font = Game.font_display
		var fs := 30
		var tw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > w - 30.0:
			fs = maxi(12, int(float(fs) * (w - 30.0) / tw))
		draw_string(f, Vector2(12, strip_y + 33.0), nm, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, fs, ink)
		if not available:
			draw_set_transform(Vector2(w * 0.5, h * 0.38), -0.18, Vector2.ONE)
			var ss := "SOON"
			var sw := f.get_string_size(ss, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
			draw_rect(Rect2(-sw * 0.5 - 14.0, -36.0, sw + 28.0, 50.0), ink)
			draw_string(f, Vector2(-sw * 0.5, 4.0), ss, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UIKit.RED)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if selected:
			var pulse := 0.5 + 0.5 * sin(_t * 8.0)
			draw_rect(Rect2(Vector2(-4, -4), size + Vector2(8, 8)), UIKit.YELLOW, false, 6.0 + pulse * 3.0)
			draw_rect(Rect2(Vector2(-9, -9), size + Vector2(18, 18)), ink, false, 4.0)

	## Draws a stylized comic thumbnail of a stage into rect r of canvas ci.
	static func draw_art(ci: CanvasItem, r: Rect2, sid: String, cols: Array, t: float, random_art: bool) -> void:
		var c0: Color = cols[0] if cols.size() > 0 else UIKit.YELLOW
		var c1: Color = cols[1] if cols.size() > 1 else UIKit.RED
		var ink := UIKit.INK
		var x0 := r.position.x
		var y0 := r.position.y
		var w := r.size.x
		var h := r.size.y
		# sky gradient: dark top -> bright horizon
		var top := c1.darkened(0.2)
		var hor := c0.lightened(0.05)
		ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, y0), r.end, Vector2(x0, r.end.y)]),
			PackedColorArray([top, top, hor, hor]))
		# halftone
		var step := maxf(8.0, w / 36.0)
		var yy := y0 + step * 0.5
		var row := 0
		while yy < r.end.y:
			var xx := x0 + step * 0.5 + (step * 0.5 if row % 2 == 1 else 0.0)
			while xx < r.end.x:
				var g := (yy - y0) / h
				ci.draw_circle(Vector2(xx, yy), step * 0.32 * (1.0 - g), Color(0, 0, 0, 0.18))
				xx += step
			yy += step
			row += 1
		if random_art:
			var ctr := r.get_center()
			var rr := minf(w, h) * 0.4
			UIKit.draw_star(ci, ctr, rr, rr * 0.66, UIKit.YELLOW, 14, t * 0.4, 0.15, 3, 6.0)
			var fs := int(rr * 1.4)
			UIKit.draw_text_outlined(ci, Vector2(ctr.x - rr, ctr.y + float(fs) * 0.36), "?", fs, UIKit.RED, 10, HORIZONTAL_ALIGNMENT_CENTER, rr * 2.0)
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(sid)
		match sid:
			"metro_rooftop":
				# setting sun, skyline with lit windows, smoke, rooftop ledge
				ci.draw_circle(Vector2(x0 + w * 0.68, y0 + h * 0.62), h * 0.26, c0.lightened(0.35))
				var bx := x0
				while bx < r.end.x:
					var bw := rng.randf_range(w * 0.05, w * 0.11)
					var bh := rng.randf_range(h * 0.25, h * 0.62)
					var by := r.end.y - bh
					var bwc := minf(bw, r.end.x - bx)
					ci.draw_rect(Rect2(bx, by, bwc, bh), ink)
					if rng.randf() < 0.35 and bwc > 6.0:
						# broken top: jagged spikes
						ci.draw_colored_polygon(PackedVector2Array([Vector2(bx, by + 1.0), Vector2(bx + bwc * 0.35, by - h * 0.07), Vector2(bx + bwc * 0.55, by + 1.0)]), ink)
						ci.draw_colored_polygon(PackedVector2Array([Vector2(bx + bwc * 0.5, by + 1.0), Vector2(bx + bwc * 0.8, by - h * 0.04), Vector2(bx + bwc, by + 1.0)]), ink)
					var wy := by + h * 0.05
					while wy < r.end.y - h * 0.08:
						var wx := bx + bwc * 0.2
						while wx < bx + bwc * 0.8:
							if rng.randf() < 0.45:
								ci.draw_rect(Rect2(wx, wy, maxf(2.0, w * 0.008), maxf(2.0, h * 0.025)), Color(1.0, 0.85, 0.35))
							wx += maxf(5.0, w * 0.022)
						wy += maxf(6.0, h * 0.06)
					bx += bw + rng.randf_range(0.0, w * 0.01)
				for k in 4:
					var sx := x0 + w * (0.15 + 0.22 * float(k))
					for m in 4:
						var sy := r.end.y - h * (0.55 + 0.1 * float(m)) - sin(t * 0.8 + float(k)) * h * 0.02
						ci.draw_circle(Vector2(sx + float(m) * w * 0.02, sy), h * (0.05 + 0.02 * float(m)), Color(0.3, 0.27, 0.32, 0.55))
				ci.draw_rect(Rect2(x0, r.end.y - h * 0.1, w, h * 0.1), ink)
			"valley_end":
				# waterfall between cliffs, two great statues facing each other
				var wf_x := x0 + w * 0.4
				var wf_w := w * 0.2
				ci.draw_rect(Rect2(wf_x, y0 + h * 0.25, wf_w, h * 0.75), Color(0.75, 0.9, 1.0))
				for k in 7:
					var lx := wf_x + wf_w * (float(k) + 0.5) / 7.0
					var off := fposmod(t * 60.0 + float(k) * 17.0, h * 0.2)
					ci.draw_line(Vector2(lx, y0 + h * 0.25 + off), Vector2(lx, y0 + h * 0.25 + off + h * 0.3), Color(0.4, 0.6, 0.8), maxf(1.5, w * 0.006))
				for side in [-1.0, 1.0]:
					var s: float = side
					var cx := x0 + w * 0.5 + s * w * 0.3
					var cliff := PackedVector2Array([Vector2(cx - s * w * 0.1, r.end.y), Vector2(cx - s * w * 0.1, y0 + h * 0.4),
						Vector2(cx + s * w * 0.25, y0 + h * 0.35), Vector2(cx + s * w * 0.25, r.end.y)])
					ci.draw_colored_polygon(cliff, ink)
					# statue: body, head, outstretched arm toward the centre
					var base_y := y0 + h * 0.38
					ci.draw_rect(Rect2(cx - w * 0.045, base_y - h * 0.3, w * 0.09, h * 0.3), ink)
					ci.draw_circle(Vector2(cx, base_y - h * 0.34), w * 0.032, ink)
					ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, base_y - h * 0.26), Vector2(cx - s * w * 0.1, base_y - h * 0.3),
						Vector2(cx - s * w * 0.1, base_y - h * 0.25), Vector2(cx, base_y - h * 0.2)]), ink)
				ci.draw_rect(Rect2(x0, r.end.y - h * 0.08, w, h * 0.08), Color(0.3, 0.5, 0.7))
				ci.draw_rect(Rect2(x0, r.end.y - h * 0.08, w, h * 0.012), ink)
			"latveria_castle":
				# castle towers, big gothic arch framing a throne, banners
				for k in 5:
					var tx := x0 + w * (0.08 + 0.21 * float(k))
					var th := h * rng.randf_range(0.35, 0.6)
					ci.draw_rect(Rect2(tx, r.end.y - th, w * 0.07, th), ink.lightened(0.08))
					ci.draw_colored_polygon(PackedVector2Array([Vector2(tx - w * 0.01, r.end.y - th), Vector2(tx + w * 0.035, r.end.y - th - h * 0.12),
						Vector2(tx + w * 0.08, r.end.y - th)]), ink.lightened(0.08))
				var ax := x0 + w * 0.5
				var aw := w * 0.36
				var arch := PackedVector2Array()
				arch.append(Vector2(x0, r.end.y))
				arch.append(Vector2(x0, y0))
				arch.append(Vector2(r.end.x, y0))
				arch.append(Vector2(r.end.x, r.end.y))
				arch.append(Vector2(ax + aw * 0.5, r.end.y))
				arch.append(Vector2(ax + aw * 0.5, y0 + h * 0.4))
				arch.append(Vector2(ax + aw * 0.3, y0 + h * 0.16))
				arch.append(Vector2(ax, y0 + h * 0.06))
				arch.append(Vector2(ax - aw * 0.3, y0 + h * 0.16))
				arch.append(Vector2(ax - aw * 0.5, y0 + h * 0.4))
				arch.append(Vector2(ax - aw * 0.5, r.end.y))
				ci.draw_colored_polygon(arch, ink)
				# throne
				var tw := w * 0.1
				ci.draw_rect(Rect2(ax - tw * 0.5, r.end.y - h * 0.42, tw, h * 0.42), Color(0.05, 0.12, 0.07))
				ci.draw_rect(Rect2(ax - tw * 0.8, r.end.y - h * 0.2, tw * 1.6, h * 0.2), Color(0.05, 0.12, 0.07))
				ci.draw_circle(Vector2(ax, r.end.y - h * 0.36), tw * 0.18, Color(0.95, 0.75, 0.2))
				# banners
				for side in [-1.0, 1.0]:
					var s: float = side
					var bxx := ax + s * aw * 0.75
					var sway := sin(t * 1.5 + s) * w * 0.005
					ci.draw_colored_polygon(PackedVector2Array([Vector2(bxx - w * 0.035, y0 + h * 0.2), Vector2(bxx + w * 0.035, y0 + h * 0.2),
						Vector2(bxx + w * 0.035 + sway, y0 + h * 0.7), Vector2(bxx + sway, y0 + h * 0.62), Vector2(bxx - w * 0.035 + sway, y0 + h * 0.7)]), c0)
				ci.draw_rect(Rect2(x0, r.end.y - h * 0.06, w, h * 0.06), Color(0.15, 0.08, 0.08))
			"noir_alley":
				# moon, brick walls, fire escapes, neon sign, rain
				ci.draw_circle(Vector2(x0 + w * 0.62, y0 + h * 0.3), h * 0.22, Color(0.95, 0.92, 0.8))
				ci.draw_circle(Vector2(x0 + w * 0.66, y0 + h * 0.26), h * 0.2, top.lerp(hor, 0.3))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + w * 0.3, y0 + h * 0.05),
					Vector2(x0 + w * 0.3, r.end.y), Vector2(x0, r.end.y)]), ink)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, y0 + h * 0.1), Vector2(r.end.x - w * 0.24, y0 + h * 0.15),
					Vector2(r.end.x - w * 0.24, r.end.y), Vector2(r.end.x, r.end.y)]), ink)
				for k in 4:
					var fy := y0 + h * (0.25 + 0.17 * float(k))
					ci.draw_line(Vector2(x0 + w * 0.3, fy), Vector2(x0 + w * 0.4, fy), ink, maxf(2.0, h * 0.015))
					ci.draw_line(Vector2(x0 + w * 0.4, fy), Vector2(x0 + w * 0.4, fy - h * 0.06), ink, maxf(1.5, h * 0.01))
				var neon := Rect2(r.end.x - w * 0.21, y0 + h * 0.3, w * 0.15, h * 0.12)
				var flick := 0.75 + 0.25 * sin(t * 13.0)
				ci.draw_rect(neon, Color(c0.r, c0.g, c0.b, flick))
				ci.draw_rect(neon, ink, false, maxf(2.0, h * 0.012))
				for k in 40:
					var rx := x0 + rng.randf() * w
					var ry := y0 + fposmod(rng.randf() * h + t * h * 1.5, h)
					var ln := h * 0.08
					var ex := minf(r.end.x, rx - ln * 0.3)
					var ey := minf(r.end.y, ry + ln)
					ci.draw_line(Vector2(rx, ry), Vector2(ex, ey), Color(0.8, 0.9, 1.0, 0.45), maxf(1.0, w * 0.0025))
				ci.draw_rect(Rect2(x0, r.end.y - h * 0.07, w, h * 0.07), Color(0.05, 0.08, 0.12))
			_:
				ci.draw_rect(Rect2(x0, r.end.y - h * 0.3, w, h * 0.3), ink)
