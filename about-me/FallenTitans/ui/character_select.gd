extends Control
## Character select: 5x3 comic grid of Portrait tiles (+ a "?" RANDOM tile),
## big live RigPreviews for P1 (left, facing right) and P2 / CPU (right,
## facing left) with name, stats and moveset, then a VS splash before the
## stage select.
## Controls: P1 p1_* (WASD, J confirm, K back, L random) - P2 p2_* in VS
## PLAYER. In VS CPU / TRAINING / CPU VS CPU, P1 picks the opponent too.
## Mouse: hover + click tiles. Keyboard ui_accept / ui_cancel also work.

const INK := UIKit.INK
const COLS := 5
const STAT_NAMES := ["POWER", "SPEED", "DEFENSE", "RANGE", "TECHNIQUE"]
const TILE := Vector2(148, 172)
const GAP := 10.0
const VS_TIME := 1.9
const REPEAT_DELAY := 0.36
const REPEAT_RATE := 0.085

var t: float = 0.0
var ids: Array[String] = []
var rows: int = 3
var random_index: int = 15
var tiles: Array[Portrait] = []
var cursor: Array[int] = [0, 1]
var locked: Array[bool] = [false, false]
var last_col: Array[int] = [2, 2]
var previews: Array[RigPreview] = []
var info: Array[DrawCanvas] = []
var stat_disp: Array[PackedFloat32Array] = [PackedFloat32Array([0, 0, 0, 0, 0]), PackedFloat32Array([0, 0, 0, 0, 0])]
var name_kick: Array[float] = [0.0, 0.0]
var lock_t: Array[float] = [-10.0, -10.0]
var panel_rects: Array[Rect2] = [Rect2(), Rect2()]
var grid_rect: Rect2 = Rect2()
var bg: ColorRect
var back_fx: DrawCanvas
var front_fx: DrawCanvas
var vs_canvas: DrawCanvas
var _hold: Dictionary = {}
var _vs_t: float = -1.0
var _input_lock: float = 0.25
var _intro: float = 0.0
var _msg: String = ""
var _msg_t: float = 0.0
var _leaving: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	for cid in Game.ROSTER_IDS:
		ids.append(cid)
	random_index = ids.size()
	rows = maxi(1, int(ceil(float(ids.size()) / float(COLS))))

	bg = UIKit.halftone_rect(Color(0.12, 0.08, 0.26), Color(0.03, 0.02, 0.08), 10.0, 0.5, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	back_fx = DrawCanvas.new(_draw_back)
	back_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back_fx)

	for i in ids.size():
		var cid := ids[i]
		var d: CharacterData = Game.roster.get(cid, null)
		var p := Portrait.new()
		p.setup(i, cid, d)
		p.size = TILE
		_wire_tile(p)
		add_child(p)
		tiles.append(p)
	var rp := Portrait.new()
	rp.setup(random_index, "random", null, true)
	rp.size = Vector2(TILE.x * 1.25, TILE.y * 0.72)
	_wire_tile(rp)
	add_child(rp)
	tiles.append(rp)

	for side in 2:
		var ic := DrawCanvas.new(func(c: Control) -> void: _draw_info(c, side))
		add_child(ic)
		info.append(ic)
	vs_canvas = DrawCanvas.new(_draw_vs)
	vs_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	vs_canvas.visible = false
	add_child(vs_canvas)
	for side in 2:
		var pv := RigPreview.new()
		pv.facing_right = side == 0
		pv.framing = "full"
		add_child(pv)
		previews.append(pv)
	front_fx = DrawCanvas.new(_draw_front)
	front_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(front_fx)

	var tags := _tags()
	for tile in tiles:
		tile.p1_tag = tags[0]
		tile.p2_tag = tags[1]

	cursor[0] = maxi(0, ids.find(Game.p1_character))
	cursor[1] = maxi(0, ids.find(Game.p2_character))
	if cursor[1] == cursor[0] and ids.size() > 1:
		cursor[1] = (cursor[0] + 1) % ids.size()
	resized.connect(_layout)
	_layout()
	_refresh(0)
	_refresh(1)


func _wire_tile(p: Portrait) -> void:
	p.hovered.connect(_on_tile_hovered)
	p.clicked.connect(_on_tile_clicked)


func _tags() -> Array[String]:
	var out: Array[String] = ["1P", "CPU"]
	match Game.mode:
		Game.Mode.VS_PLAYER:
			out[1] = "2P"
		Game.Mode.CPU_VS_CPU:
			out[0] = "CPU1"
			out[1] = "CPU2"
	return out


func _side_title(side: int) -> String:
	match Game.mode:
		Game.Mode.VS_PLAYER:
			return "PLAYER 1" if side == 0 else "PLAYER 2"
		Game.Mode.CPU_VS_CPU:
			return "CPU 1" if side == 0 else "CPU 2"
		Game.Mode.TRAINING:
			return "PLAYER 1" if side == 0 else "DUMMY"
	if side == 0:
		return "PLAYER 1"
	var dn: String = Game.DIFFICULTY_NAMES[clampi(Game.cpu_difficulty, 1, 5)]
	return "CPU · " + dn


func _mode_name() -> String:
	match Game.mode:
		Game.Mode.VS_PLAYER:
			return "VS PLAYER"
		Game.Mode.TRAINING:
			return "TRAINING"
		Game.Mode.CPU_VS_CPU:
			return "CPU VS CPU"
	return "VS CPU"


# ---------------------------------------------------------------- layout
func _vs() -> Vector2:
	var s := size
	if s.x < 16.0 or s.y < 16.0:
		s = get_viewport_rect().size
	return s


func _layout() -> void:
	var vs := _vs()
	var gw := TILE.x * float(COLS) + GAP * float(COLS - 1)
	var gh := TILE.y * float(rows) + GAP * float(rows - 1)
	var gx := vs.x * 0.5 - gw * 0.5
	var gy := 166.0
	grid_rect = Rect2(gx, gy, gw, gh)
	for i in ids.size():
		var col := i % COLS
		var row := floori(float(i) / float(COLS))
		var p := tiles[i]
		p.size = TILE
		p.position = Vector2(gx + float(col) * (TILE.x + GAP), gy + float(row) * (TILE.y + GAP))
	var rt := tiles[random_index]
	rt.position = Vector2(vs.x * 0.5 - rt.size.x * 0.5, gy + gh + 22.0)

	var side_w := clampf((vs.x - gw - 90.0) * 0.5, 380.0, 720.0)
	var info_h := 486.0
	var info_y := vs.y - info_h - 16.0
	var top := 70.0
	for side in 2:
		var x := 22.0 if side == 0 else vs.x - 22.0 - side_w
		panel_rects[side] = Rect2(x, top, side_w, info_y - top + 30.0)
		var pv := previews[side]
		if _vs_t < 0.0:
			pv.position = Vector2(x, top + 18.0)
			pv.size = Vector2(side_w, info_y - top + 10.0)
		var ic := info[side]
		ic.position = Vector2(x, info_y)
		ic.size = Vector2(side_w, info_h)


# ---------------------------------------------------------------- state helpers
func _slot1_active() -> bool:
	return Game.mode == Game.Mode.VS_PLAYER or locked[0]


func _available(idx: int) -> bool:
	return idx >= 0 and idx < ids.size() and Game.roster.has(ids[idx])


func _data_at(idx: int) -> CharacterData:
	if not _available(idx):
		return null
	var d: CharacterData = Game.roster[ids[idx]]
	return d


func _available_indices() -> Array[int]:
	var out: Array[int] = []
	for i in ids.size():
		if _available(i):
			out.append(i)
	return out


## Which cursor a player's directional/confirm input drives (-1 = none).
func _slot_for(p: int) -> int:
	if Game.mode == Game.Mode.VS_PLAYER:
		return -1 if locked[p] else p
	if p != 0:
		return -1
	if not locked[0]:
		return 0
	if not locked[1]:
		return 1
	return -1


func _mouse_slot() -> int:
	return _slot_for(0) if Game.mode != Game.Mode.VS_PLAYER else (0 if not locked[0] else (1 if not locked[1] else -1))


func _refresh(slot: int) -> void:
	var active := slot == 0 or _slot1_active()
	for i in tiles.size():
		var tile := tiles[i]
		tile.hover_p1 = cursor[0] == i
		tile.hover_p2 = _slot1_active() and cursor[1] == i
		tile.locked_p1 = locked[0]
		tile.locked_p2 = locked[1]
	var pv := previews[slot]
	if not active:
		pv.clear()
		return
	var d := _data_at(cursor[slot])
	if d != pv.data:
		pv.set_character(d)
		name_kick[slot] = 1.0


func _set_cursor(slot: int, idx: int) -> void:
	if slot < 0 or locked[slot]:
		return
	if idx == cursor[slot]:
		return
	cursor[slot] = idx
	_refresh(slot)


func _move(slot: int, dx: int, dy: int) -> void:
	if slot < 0 or locked[slot]:
		return
	var idx := cursor[slot]
	if idx == random_index:
		if dy != 0:
			var row := rows - 1 if dy < 0 else 0
			idx = mini(row * COLS + last_col[slot], ids.size() - 1)
		elif dx != 0:
			idx = mini((rows - 1) * COLS + (0 if dx > 0 else COLS - 1), ids.size() - 1)
	else:
		var col := idx % COLS
		var row := floori(float(idx) / float(COLS))
		if dx != 0:
			var row_len := mini(COLS, ids.size() - row * COLS)
			col = wrapi(col + dx, 0, row_len)
			idx = row * COLS + col
		if dy != 0:
			row += dy
			if row >= rows or row < 0:
				last_col[slot] = col
				idx = random_index
			else:
				idx = mini(row * COLS + col, ids.size() - 1)
	_set_cursor(slot, idx)


func _confirm(slot: int, force_random: bool = false) -> void:
	if slot < 0 or locked[slot] or _vs_t >= 0.0:
		return
	var idx := cursor[slot]
	if force_random or idx == random_index:
		var pool := _available_indices()
		if pool.is_empty():
			_flash_msg("ROSTER STILL LOADING…")
			return
		idx = pool[randi() % pool.size()]
		cursor[slot] = idx
		_refresh(slot)
	if not _available(idx):
		_flash_msg("COMING SOON!")
		return
	locked[slot] = true
	lock_t[slot] = t
	_refresh(slot)
	previews[slot].lock_pop()
	tiles[idx]._kick = 1.0
	if slot == 0 and Game.mode != Game.Mode.VS_PLAYER:
		_refresh(1)
		name_kick[1] = 1.0
	if locked[0] and locked[1]:
		_begin_vs()


func _back(p: int) -> void:
	if _vs_t >= 0.0 or _leaving:
		return
	if Game.mode == Game.Mode.VS_PLAYER:
		if locked[p]:
			locked[p] = false
			_refresh(p)
		elif p == 0:
			_leave(Game.SCENE_MAIN_MENU)
		return
	if p != 0:
		return
	if locked[1]:
		locked[1] = false
		_refresh(1)
	elif locked[0]:
		locked[0] = false
		_refresh(0)
		_refresh(1)
	else:
		_leave(Game.SCENE_MAIN_MENU)


func _leave(scene: String) -> void:
	_leaving = true
	Game.goto(scene)


func _flash_msg(m: String) -> void:
	_msg = m
	_msg_t = 1.4


func _begin_vs() -> void:
	Game.p1_character = ids[cursor[0]]
	Game.p2_character = ids[cursor[1]]
	_vs_t = 0.0
	vs_canvas.visible = true
	for tile in tiles:
		tile.visible = false
	var vs := _vs()
	for side in 2:
		var pv := previews[side]
		var w := vs.x * 0.42
		var tw := create_tween().set_parallel(true)
		var x := vs.x * 0.04 if side == 0 else vs.x * 0.96 - w
		tw.tween_property(pv, "position", Vector2(x, vs.y * 0.04), 0.35).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(pv, "size", Vector2(w, vs.y * 0.9), 0.35).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- mouse
func _on_tile_hovered(idx: int) -> void:
	if _vs_t >= 0.0 or _input_lock > 0.0:
		return
	_set_cursor(_mouse_slot(), idx)


func _on_tile_clicked(idx: int) -> void:
	if _vs_t >= 0.0 or _input_lock > 0.0:
		return
	var slot := _mouse_slot()
	if slot < 0:
		return
	_set_cursor(slot, idx)
	_confirm(slot)


# ---------------------------------------------------------------- input
func _ui_ok(p: int) -> bool:
	return p == 0 and Game.mode != Game.Mode.VS_PLAYER


func _just(p: int, act: String) -> bool:
	if Input.is_action_just_pressed(Game.action_name(p, act)):
		return true
	if _ui_ok(p) and InputMap.has_action("ui_" + act) and Input.is_action_just_pressed("ui_" + act):
		return true
	return false


func _held(p: int, act: String) -> bool:
	if Input.is_action_pressed(Game.action_name(p, act)):
		return true
	if _ui_ok(p) and InputMap.has_action("ui_" + act) and Input.is_action_pressed("ui_" + act):
		return true
	return false


func _dir_fire(p: int, act: String, delta: float) -> bool:
	var key := "%d_%s" % [p, act]
	if _just(p, act):
		_hold[key] = 0.0
		return true
	if _held(p, act):
		var h: float = _hold.get(key, 0.0)
		h += delta
		if h >= REPEAT_DELAY:
			_hold[key] = REPEAT_DELAY - REPEAT_RATE
			return true
		_hold[key] = h
	else:
		_hold[key] = 0.0
	return false


func _poll(p: int, delta: float) -> void:
	var accept := Input.is_action_just_pressed(Game.action_name(p, "light"))
	var cancel := Input.is_action_just_pressed(Game.action_name(p, "heavy"))
	if _ui_ok(p):
		accept = accept or Input.is_action_just_pressed("ui_accept")
		cancel = cancel or Input.is_action_just_pressed("ui_cancel")
	if cancel:
		_back(p)
		return
	if accept:
		_confirm(_slot_for(p))
		return
	if Input.is_action_just_pressed(Game.action_name(p, "special")):
		_confirm(_slot_for(p), true)
		return
	var slot := _slot_for(p)
	var dx := 0
	var dy := 0
	if _dir_fire(p, "left", delta):
		dx -= 1
	if _dir_fire(p, "right", delta):
		dx += 1
	if _dir_fire(p, "up", delta):
		dy -= 1
	if _dir_fire(p, "down", delta):
		dy += 1
	if (dx != 0 or dy != 0) and slot >= 0:
		_move(slot, dx, 0)
		_move(slot, 0, dy)


func _unhandled_input(event: InputEvent) -> void:
	# In VS PLAYER the generic ui_* actions would also fire from P2's pad, so
	# only keyboard Enter / Esc are honoured for P1 here.
	if Game.mode != Game.Mode.VS_PLAYER or _input_lock > 0.0 or _vs_t >= 0.0:
		return
	if event is InputEventKey and not event.is_echo():
		if event.is_action_pressed("ui_cancel"):
			_back(0)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			_confirm(_slot_for(0))
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	t += delta
	_intro = minf(1.0, _intro + delta * 2.0)
	_input_lock = maxf(0.0, _input_lock - delta)
	_msg_t = maxf(0.0, _msg_t - delta)
	for side in 2:
		name_kick[side] = maxf(0.0, name_kick[side] - delta * 4.0)
		var d := _shown_data(side)
		var vals := _stats(d)
		var sd: PackedFloat32Array = stat_disp[side]
		for k in 5:
			sd[k] = lerpf(sd[k], vals[k], minf(1.0, delta * 9.0))
		stat_disp[side] = sd
	if _vs_t >= 0.0:
		_vs_t += delta
		if _vs_t >= VS_TIME and not _leaving:
			_leave(Game.SCENE_STAGE_SELECT)
	elif _input_lock <= 0.0 and not _leaving:
		_poll(0, delta)
		if Game.mode == Game.Mode.VS_PLAYER:
			_poll(1, delta)
	# slide-in intro
	var k := 1.0 - pow(1.0 - _intro, 3.0)
	for side in 2:
		var off := (1.0 - k) * (-700.0 if side == 0 else 700.0)
		info[side].position.x = panel_rects[side].position.x + off
		if _vs_t < 0.0:
			previews[side].position.x = panel_rects[side].position.x + off
	back_fx.queue_redraw()
	front_fx.queue_redraw()
	for ic in info:
		ic.queue_redraw()
	if _vs_t >= 0.0:
		vs_canvas.queue_redraw()


func _shown_data(side: int) -> CharacterData:
	if side == 1 and not _slot1_active():
		return null
	return _data_at(cursor[side])


func _stats(d: CharacterData) -> PackedFloat32Array:
	if d == null:
		return PackedFloat32Array([0, 0, 0, 0, 0])
	return PackedFloat32Array([d.stat_power, d.stat_speed, d.stat_defense, d.stat_range, d.stat_technique])


# ---------------------------------------------------------------- drawing
func _side_color(side: int) -> Color:
	return UIKit.RED if side == 0 else UIKit.BLUE


func _draw_back(c: Control) -> void:
	var vs := c.size
	# diagonal comic gutters
	c.draw_colored_polygon(PackedVector2Array([Vector2(vs.x * 0.5 - 520.0, 0), Vector2(vs.x * 0.5 + 520.0, 0),
		Vector2(vs.x * 0.5 + 470.0, vs.y), Vector2(vs.x * 0.5 - 470.0, vs.y)]), Color(0, 0, 0, 0.25))
	# header
	var f: Font = Game.font_display
	var title := "SELECT YOUR TITAN"
	var fs := 78
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var hx := vs.x * 0.5
	c.draw_set_transform(Vector2(hx, 84.0), -0.025, Vector2.ONE)
	UIKit.draw_star(c, Vector2(-tw * 0.5 - 40.0, -22.0), 48.0, 26.0, UIKit.YELLOW, 10, t * 0.5, 0.15, 3, 5.0)
	UIKit.draw_star(c, Vector2(tw * 0.5 + 40.0, -22.0), 48.0, 26.0, UIKit.YELLOW, 10, -t * 0.5, 0.15, 4, 5.0)
	c.draw_string_outline(f, Vector2(-tw * 0.5 + 6.0, 6.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 22, Color(0, 0, 0, 0.6))
	UIKit.draw_text_outlined(c, Vector2(-tw * 0.5, 0.0), title, fs, UIKit.YELLOW, 18)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mode := _mode_name()
	var ms := 28
	var mw := f.get_string_size(mode, HORIZONTAL_ALIGNMENT_LEFT, -1, ms).x
	var mp := UIKit.para(hx - mw * 0.5 - 26.0, hx + mw * 0.5 + 26.0, 104.0, 40.0, 10.0)
	c.draw_colored_polygon(mp, INK)
	c.draw_string(f, Vector2(hx - mw * 0.5 + 5.0, 135.0), mode, HORIZONTAL_ALIGNMENT_LEFT, -1, ms, Color.WHITE)
	# preview panels behind the 3D fighters
	for side in 2:
		_draw_preview_panel(c, side)


func _draw_preview_panel(c: Control, side: int) -> void:
	var r := panel_rects[side]
	var k := 1.0 - pow(1.0 - _intro, 3.0)
	r.position.x += (1.0 - k) * (-700.0 if side == 0 else 700.0)
	if _vs_t >= 0.0:
		return
	var d := _shown_data(side)
	var prim := Color(0.25, 0.22, 0.3)
	var sec := Color(0.5, 0.48, 0.55)
	if d != null:
		prim = d.color_primary
		sec = d.color_secondary
	elif side == 0 or _slot1_active():
		prim = Color(0.75, 0.6, 0.1)
		sec = UIKit.RED
	var s := 18.0 if side == 0 else -18.0
	var pts := PackedVector2Array([r.position + Vector2(maxf(s, 0.0), 0), r.position + Vector2(r.size.x + minf(s, 0.0), 0),
		r.end - Vector2(maxf(s, 0.0), 0), Vector2(r.position.x - minf(s, 0.0), r.end.y)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(10, 10))
	c.draw_colored_polygon(sh, Color(0, 0, 0, 0.55))
	c.draw_colored_polygon(pts, INK)
	var inner := PackedVector2Array()
	var ctr := r.get_center()
	for p in pts:
		inner.append(p + (ctr - p).normalized() * 9.0)
	var top_c := prim.darkened(0.1)
	var bot_c := prim.darkened(0.75)
	c.draw_polygon(inner, PackedColorArray([top_c, top_c, bot_c, bot_c]))
	# burst behind the fighter
	var bc := Vector2(r.get_center().x, r.position.y + r.size.y * 0.42)
	var rays := 18
	var rot := t * (0.12 if side == 0 else -0.12)
	for i in rays:
		var a0 := rot + float(i) * TAU / float(rays)
		var a1 := a0 + TAU / float(rays) * 0.5
		var tri := PackedVector2Array([bc, bc + Vector2(cos(a0), sin(a0)) * 900.0, bc + Vector2(cos(a1), sin(a1)) * 900.0])
		for poly in Geometry2D.intersect_polygons(tri, inner):
			c.draw_colored_polygon(poly, Color(sec.r, sec.g, sec.b, 0.22))
	var glow := r.size.x * 0.3 * (1.0 + sin(t * 2.4) * 0.03)
	c.draw_circle(bc, glow, Color(1, 1, 1, 0.12))
	# side title banner
	var f: Font = Game.font_display
	var title := _side_title(side)
	var fs := 34
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bx := r.position.x + 24.0 if side == 0 else r.end.x - tw - 60.0
	var bp := UIKit.para(bx, bx + tw + 36.0, r.position.y - 16.0, 46.0, 10.0)
	var bsh := PackedVector2Array()
	for p in bp:
		bsh.append(p + Vector2(5, 5))
	c.draw_colored_polygon(bsh, INK)
	c.draw_colored_polygon(bp, _side_color(side))
	UIKit.draw_text_outlined(c, Vector2(bx + 20.0, r.position.y + 20.0), title, fs, Color.WHITE, 7)


func _draw_front(c: Control) -> void:
	var vs := c.size
	if _vs_t >= 0.0:
		_draw_vs_front(c)
		var fade := clampf((_vs_t - (VS_TIME - 0.3)) / 0.3, 0.0, 1.0)
		if fade > 0.0:
			c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, fade))
		return
	var f: Font = Game.font_display
	# placeholders for empty previews
	for side in 2:
		var pv := previews[side]
		if pv.data != null:
			continue
		var ctr := pv.position + Vector2(pv.size.x * 0.5, pv.size.y * 0.45)
		var waiting := side == 1 and not _slot1_active()
		var pulse := 1.0 + sin(t * 4.0) * 0.04
		UIKit.draw_star(c, ctr, 150.0 * pulse, 100.0 * pulse, UIKit.YELLOW if not waiting else Color(0.5, 0.5, 0.6), 14, t * 0.3, 0.15, 9 + side, 7.0)
		UIKit.draw_text_outlined(c, ctr + Vector2(-100, 60), "?", 190, UIKit.RED if not waiting else Color(0.3, 0.3, 0.38), 14, HORIZONTAL_ALIGNMENT_CENTER, 200.0)
		var sub := "AWAITING CHALLENGER" if waiting else ("RANDOM FIGHTER" if cursor[side] == random_index else "COMING SOON")
		var sw := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		UIKit.draw_text_outlined(c, ctr + Vector2(-sw * 0.5, 210), sub, 34, Color.WHITE, 8)
	# LOCKED IN stamps
	for side in 2:
		if not locked[side]:
			continue
		var pv := previews[side]
		var age := t - lock_t[side]
		var sc := 1.0 + maxf(0.0, 0.35 - age) * 3.0
		var pos := pv.position + Vector2(pv.size.x * 0.5, pv.size.y * 0.8)
		c.draw_set_transform(pos, -0.12 if side == 0 else 0.12, Vector2.ONE * sc)
		var txt := "LOCKED IN!"
		var fs := 56
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var box := UIKit.para(-tw * 0.5 - 26.0, tw * 0.5 + 26.0, -52.0, 70.0, 12.0)
		var sh := PackedVector2Array()
		for p in box:
			sh.append(p + Vector2(7, 7))
		c.draw_colored_polygon(sh, INK)
		c.draw_colored_polygon(box, UIKit.YELLOW)
		UIKit.draw_text_outlined(c, Vector2(-tw * 0.5, 4.0), txt, fs, UIKit.RED, 9)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# prompt + hints under the grid
	var rt := tiles[random_index]
	var py := rt.position.y + rt.size.y + 64.0
	var prompt := _prompt()
	var ps := 50
	var pw := f.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x
	var pulse2 := 1.0 + sin(t * 6.0) * 0.035
	c.draw_set_transform(Vector2(vs.x * 0.5, py), -0.02, Vector2.ONE * pulse2)
	var pc := UIKit.YELLOW
	if Game.mode != Game.Mode.VS_PLAYER and locked[0] and not locked[1]:
		pc = Color(0.55, 0.8, 1.0)
	UIKit.draw_text_outlined(c, Vector2(-pw * 0.5, 0), prompt, ps, pc, 12)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _msg_t > 0.0:
		var mw := f.get_string_size(_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var my := grid_rect.get_center().y
		var bx := UIKit.para(vs.x * 0.5 - mw * 0.5 - 30.0, vs.x * 0.5 + mw * 0.5 + 30.0, my - 44.0, 60.0, 12.0)
		c.draw_colored_polygon(bx, INK)
		UIKit.draw_text_outlined(c, Vector2(vs.x * 0.5 - mw * 0.5 + 6.0, my), _msg, 40, UIKit.YELLOW, 6)
	var hints := _hints()
	var hy := py + 50.0
	for line in hints:
		var hl: String = line
		var hw := Game.font_body.get_string_size(hl, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		UIKit.draw_text_outlined(c, Vector2(vs.x * 0.5 - hw * 0.5, hy), hl, 21, Color(0.9, 0.92, 1.0), 5, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Game.font_body)
		hy += 30.0


func _prompt() -> String:
	if Game.roster.is_empty():
		return "ROSTER LOADING…"
	if locked[0] and locked[1]:
		return "GET READY!"
	match Game.mode:
		Game.Mode.VS_PLAYER:
			if locked[0]:
				return "PLAYER 2 — CHOOSE!"
			if locked[1]:
				return "PLAYER 1 — CHOOSE!"
			return "CHOOSE YOUR TITANS"
		Game.Mode.CPU_VS_CPU:
			return "PICK CPU 2" if locked[0] else "PICK CPU 1"
	return "CHOOSE YOUR OPPONENT" if locked[0] else "CHOOSE YOUR TITAN"


func _hints() -> Array[String]:
	var out: Array[String] = []
	out.append("P1  WASD MOVE · J CONFIRM · K BACK · L RANDOM")
	if Game.mode == Game.Mode.VS_PLAYER:
		out.append("P2  ARROWS MOVE · B CONFIRM · N BACK · M RANDOM")
	else:
		out.append("ARROWS / PAD ALSO MOVE · ENTER CONFIRM · ESC BACK · CLICK A TILE")
	return out


func _fit_size(f: Font, text: String, fs: int, max_w: float) -> int:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w <= max_w or w <= 0.0:
		return fs
	return maxi(10, int(float(fs) * max_w / w))


func _draw_info(c: Control, side: int) -> void:
	if _vs_t >= 0.0:
		return
	var W := c.size.x
	var H := c.size.y
	var d := _shown_data(side)
	var f: Font = Game.font_display
	var bf: Font = Game.font_body
	var prim := Color(0.3, 0.28, 0.35)
	if d != null:
		prim = d.color_primary
	# panel
	var pts := PackedVector2Array([Vector2(16, 0), Vector2(W, 0), Vector2(W - 16, H), Vector2(0, H)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(10, 10))
	c.draw_colored_polygon(sh, Color(0, 0, 0, 0.6))
	c.draw_colored_polygon(pts, INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(22, 6), Vector2(W - 6, 6), Vector2(W - 22, H - 6), Vector2(6, H - 6)]), UIKit.PAPER)
	# name band
	var band := PackedVector2Array([Vector2(22, 6), Vector2(W - 6, 6), Vector2(W - 9, 92), Vector2(19, 92)])
	c.draw_polygon(band, PackedColorArray([prim.lightened(0.1), prim.darkened(0.3), prim.darkened(0.55), prim.darkened(0.1)]))
	var step := 10.0
	var yy := 12.0
	while yy < 90.0:
		var xx := W * 0.45
		while xx < W - 12.0:
			var g := (xx - W * 0.45) / (W * 0.55)
			c.draw_circle(Vector2(xx, yy), g * 3.6, Color(0, 0, 0, 0.3))
			xx += step
		yy += step
	c.draw_line(Vector2(19, 94), Vector2(W - 9, 94), INK, 5.0)
	var kick := name_kick[side]
	var title := "???"
	var real := ""
	var arch := ""
	if d != null:
		title = d.display_name.to_upper()
		real = d.real_name
		arch = d.archetype.to_upper()
	elif side == 0 or _slot1_active():
		if cursor[side] == random_index:
			title = "RANDOM"
			real = "Let fate pick your fighter."
			arch = "WILD CARD"
		else:
			title = ids[cursor[side]].replace("_", " ").to_upper() if cursor[side] < ids.size() else "???"
			real = "This titan is still being inked."
			arch = "COMING SOON"
	else:
		real = "Waiting for Player 1 to lock in."
		arch = "CPU"
	var nfs := _fit_size(f, title, 64, W - 70.0)
	UIKit.draw_text_outlined(c, Vector2(34.0 - kick * 60.0, 72.0), title, nfs, Color.WHITE, 12)
	# real name + archetype tag
	if real != "":
		var rfs := _fit_size(bf, real, 23, W - 70.0)
		c.draw_string(bf, Vector2(30, 124), real, HORIZONTAL_ALIGNMENT_LEFT, -1, rfs, INK)
	if arch != "":
		var afs := _fit_size(f, arch, 22, W - 90.0)
		var aw := f.get_string_size(arch, HORIZONTAL_ALIGNMENT_LEFT, -1, afs).x
		var ax := 40.0
		var ap := UIKit.para(ax - 12.0, ax + aw + 12.0, 134.0, 30.0, 8.0)
		c.draw_colored_polygon(ap, _side_color(side))
		c.draw_polyline(_closed(ap), INK, 3.0)
		c.draw_string(f, Vector2(ax + 2.0, 157.0), arch, HORIZONTAL_ALIGNMENT_LEFT, -1, afs, Color.WHITE)
	# stats
	var sy := 174.0
	var bar_x := 168.0
	var bar_w := W - bar_x - 64.0
	for k in 5:
		var y := sy + float(k) * 27.0
		var nm: String = STAT_NAMES[k]
		c.draw_string(f, Vector2(30, y + 22.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
		var v: float = stat_disp[side][k]
		_draw_bar(c, Vector2(bar_x, y + 3.0), bar_w, 22.0, v, side)
		var vi := roundi(v)
		c.draw_string(f, Vector2(W - 54.0, y + 23.0), str(vi) if d != null else "-", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
	# moveset
	var my := sy + 5.0 * 27.0 + 8.0
	var hp := UIKit.para(26.0, 190.0, my, 30.0, 8.0)
	c.draw_colored_polygon(hp, INK)
	c.draw_string(f, Vector2(40, my + 25.0), "MOVESET", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UIKit.YELLOW)
	var ry := my + 38.0
	var rows_h := 27.0
	if d != null:
		var n := mini(d.specials.size(), CharacterData.SPECIAL_INPUTS.size())
		for i in n:
			var m: MoveData = d.specials[i]
			var inp: String = CharacterData.SPECIAL_INPUTS[i]
			var mname := "—"
			if m != null:
				mname = m.display_name.to_upper()
			_move_row(c, Vector2(28, ry), W, inp, mname, INK, Color(0.18, 0.15, 0.25))
			ry += rows_h
		var uname := d.ultimate_name.to_upper()
		_move_row(c, Vector2(28, ry + 2.0), W, "ULT", uname, UIKit.RED, UIKit.RED.darkened(0.2))
	else:
		c.draw_string(bf, Vector2(30, ry + 18.0), "Moves revealed on selection.", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.3, 0.28, 0.35))


func _move_row(c: Control, pos: Vector2, W: float, inp: String, mname: String, box: Color, txt: Color) -> void:
	var f: Font = Game.font_display
	var bf: Font = Game.font_body
	var bp := UIKit.para(pos.x, pos.x + 96.0, pos.y, 24.0, 5.0)
	c.draw_colored_polygon(bp, box)
	var iw := bf.get_string_size(inp, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	c.draw_string(bf, Vector2(pos.x + 50.0 - iw * 0.5, pos.y + 19.0), inp, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
	var fs := _fit_size(f, mname, 24, W - pos.x - 150.0)
	c.draw_string(f, Vector2(pos.x + 112.0, pos.y + 21.0), mname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, txt)


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var o := p.duplicate()
	o.append(p[0])
	return o


func _draw_bar(c: Control, pos: Vector2, w: float, h: float, v: float, side: int) -> void:
	var segs := 10
	var gap := 4.0
	var sw := (w - gap * float(segs - 1) - 8.0) / float(segs)
	for i in segs:
		var x := pos.x + float(i) * (sw + gap)
		var outer := UIKit.para(x - 2.0, x + sw + 2.0, pos.y - 2.0, h + 4.0, 7.0)
		c.draw_colored_polygon(outer, INK)
		var fill_k := clampf(v - float(i), 0.0, 1.0)
		var inner := UIKit.para(x + 1.0, x + sw - 1.0, pos.y + 1.0, h - 2.0, 6.0)
		c.draw_colored_polygon(inner, Color(0.78, 0.75, 0.68))
		if fill_k > 0.01:
			var hot := float(i) / float(segs - 1)
			var col := UIKit.YELLOW.lerp(_side_color(side) if side == 0 else Color(0.2, 0.6, 1.0), hot * 0.85)
			var fi := UIKit.para(x + 1.0, x + 1.0 + (sw - 2.0) * fill_k, pos.y + 1.0, h - 2.0, 6.0)
			c.draw_colored_polygon(fi, col)
			c.draw_line(Vector2(x + 7.0, pos.y + 4.0), Vector2(x + 1.0 + (sw - 2.0) * fill_k + 4.0, pos.y + 4.0), Color(1, 1, 1, 0.5), 2.0)


func _draw_vs(c: Control) -> void:
	var vs := c.size
	var f: Font = Game.font_display
	var k := clampf(_vs_t / 0.28, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	var mid := vs.x * 0.5
	var slope := vs.y * 0.18
	var lpoly := PackedVector2Array([Vector2(-20, -20), Vector2(mid + slope, -20), Vector2(mid - slope, vs.y + 20), Vector2(-20, vs.y + 20)])
	var rpoly := PackedVector2Array([Vector2(mid + slope, -20), Vector2(vs.x + 20, -20), Vector2(vs.x + 20, vs.y + 20), Vector2(mid - slope, vs.y + 20)])
	var lo := Vector2(-(1.0 - e) * vs.x, 0)
	var ro := Vector2((1.0 - e) * vs.x, 0)
	var lp := PackedVector2Array()
	for p in lpoly:
		lp.append(p + lo)
	var rp := PackedVector2Array()
	for p in rpoly:
		rp.append(p + ro)
	c.draw_colored_polygon(lp, Color(0.75, 0.06, 0.08))
	c.draw_colored_polygon(rp, Color(0.08, 0.25, 0.75))
	# speed streaks
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40:
		var y := rng.randf() * vs.y
		var ln := rng.randf_range(200.0, 600.0)
		var spd := rng.randf_range(900.0, 1800.0)
		var x := fposmod(rng.randf() * vs.x + _vs_t * spd * (1.0 if i % 2 == 0 else -1.0), vs.x + ln) - ln
		c.draw_rect(Rect2(x, y, ln, rng.randf_range(2.0, 6.0)), Color(1, 1, 1, 0.18))
	c.draw_line(Vector2(mid + slope, -20) + lo, Vector2(mid - slope, vs.y + 20) + lo, INK, 18.0)


## Names + VS burst, drawn above the 3D fighters.
func _draw_vs_front(c: Control) -> void:
	var vs := c.size
	var f: Font = Game.font_display
	var k := clampf(_vs_t / 0.28, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	var mid := vs.x * 0.5
	var lo := Vector2(-(1.0 - e) * vs.x, 0)
	var ro := Vector2((1.0 - e) * vs.x, 0)
	# names
	var n1 := ""
	var n2 := ""
	var d1 := _data_at(cursor[0])
	var d2 := _data_at(cursor[1])
	if d1 != null:
		n1 = d1.display_name.to_upper()
	if d2 != null:
		n2 = d2.display_name.to_upper()
	var nfs := _fit_size(f, n1, 104, vs.x * 0.42)
	UIKit.draw_text_outlined(c, Vector2(60.0, vs.y - 70.0) + lo, n1, nfs, UIKit.YELLOW, 18)
	var nfs2 := _fit_size(f, n2, 104, vs.x * 0.42)
	var w2 := f.get_string_size(n2, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs2).x
	UIKit.draw_text_outlined(c, Vector2(vs.x - 60.0 - w2, 130.0) + ro, n2, nfs2, Color.WHITE, 18)
	# VS burst
	var k2 := clampf((_vs_t - 0.22) / 0.25, 0.0, 1.0)
	if k2 > 0.0:
		var pop := (1.0 - pow(1.0 - k2, 3.0)) * (1.0 + sin(_vs_t * 10.0) * 0.02) + maxf(0.0, 0.4 - (_vs_t - 0.22)) * 0.6
		var ctr := Vector2(mid, vs.y * 0.5)
		UIKit.draw_star(c, ctr, 230.0 * pop, 150.0 * pop, UIKit.YELLOW, 16, _vs_t * 0.6, 0.2, 31, 10.0)
		var vfs := int(220.0 * pop)
		if vfs > 4:
			var vw := f.get_string_size("VS", HORIZONTAL_ALIGNMENT_LEFT, -1, vfs).x
			var o := ctr + Vector2(-vw * 0.5, f.get_ascent(vfs) * 0.36)
			c.draw_string_outline(f, o + Vector2(10, 10), "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, vfs, 30, INK)
			c.draw_string_outline(f, o, "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, vfs, 26, INK)
			c.draw_string(f, o, "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, vfs, UIKit.RED)
