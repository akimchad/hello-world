class_name HUD
extends Control
## In-game HUD in a sleek anime-fighter style (GG Strive / FighterZ inspired):
## slanted gradient health bars with damage trails, angular character plates,
## hexagonal timer, rhombus round markers, segmented super meters with glow,
## FATAL indicator, italic combo counter, side callouts (COUNTER, THROW TECH,
## REFLECT...), letterboxed announcer, ultimate cut-in band, live split-screen
## cut-in panels and subtitle captions. No floating comic text.

const BG := Color(0.03, 0.03, 0.06, 0.82)
const EDGE := Color(1, 1, 1, 0.9)

var battle: Battle
var canvas: DrawCanvas
var shown_hp: Array = [1.0, 1.0]
var trail_hp: Array = [1.0, 1.0]
var trail_delay: Array = [0, 0]
var combo_shown: Array = [0, 0]
var combo_hold: Array = [0.0, 0.0]
var combo_pop: Array = [0.0, 0.0]
var combo_dmg: Array = [0, 0]
var combo_n: Array = [0, 0]
var move_timers: Array = [0.0, 0.0]
var move_text: Array = ["", ""]
var callout_text: Array = ["", ""]
var callout_col: Array = [Color.WHITE, Color.WHITE]
var callout_time: Array = [0.0, 0.0]
var ann_text: String = ""
var ann_col: Color = Color.WHITE
var ann_time: float = 0.0
var ann_dur: float = 1.0
var ann_size: float = 1.0
var caption_text: String = ""
var caption_time: float = 0.0
var banner: DrawCanvas
var banner_time: float = 0.0
var banner_fighter: Fighter = null
var banner_fatal: bool = false
var banner_name: String = ""
var panels: Control = null
var panel_time: float = 0.0
var panel_cams: Array = []
var time: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(b: Battle) -> void:
	battle = b
	canvas = DrawCanvas.new(Callable(self, "_draw_hud"))
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(canvas)
	banner = DrawCanvas.new(Callable(self, "_draw_banner"))
	banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner.visible = false
	add_child(banner)


func on_round_start(_n: int) -> void:
	shown_hp = [1.0, 1.0]
	trail_hp = [1.0, 1.0]
	combo_shown = [0, 0]


func _f() -> Font:
	return Game.font_hud


# ---------------------------------------------------------------- per frame
func refresh() -> void:
	if battle == null:
		return
	for i in 2:
		var f: Fighter = battle.fighters[i]
		var r := f.health_ratio()
		shown_hp[i] = r
		if r < float(trail_hp[i]):
			trail_delay[i] = int(trail_delay[i]) + 1
			if int(trail_delay[i]) > 30 and not f.is_in_stun():
				trail_hp[i] = maxf(r, float(trail_hp[i]) - 0.006)
		else:
			trail_hp[i] = r
			trail_delay[i] = 0
		if f.combo_count > int(combo_shown[i]):
			combo_shown[i] = f.combo_count
			if f.combo_count >= 2:
				combo_n[i] = f.combo_count
				combo_dmg[i] = int(f.combo_damage)
				combo_hold[i] = 1.7
				combo_pop[i] = 1.0
		elif f.combo_count == 0 and int(combo_shown[i]) > 0:
			combo_shown[i] = 0
			combo_hold[i] = minf(float(combo_hold[i]), 0.9)


func _process(delta: float) -> void:
	if battle == null:
		return
	time += delta
	for i in 2:
		combo_hold[i] = float(combo_hold[i]) - delta
		combo_pop[i] = maxf(0.0, float(combo_pop[i]) - delta * 7.0)
		move_timers[i] = float(move_timers[i]) - delta
		callout_time[i] = float(callout_time[i]) - delta
	ann_time = maxf(0.0, ann_time - delta)
	caption_time = maxf(0.0, caption_time - delta)
	if banner_time > 0.0:
		banner_time -= delta
		banner.queue_redraw()
		if banner_time <= 0.0:
			banner.visible = false
	if panels != null:
		panel_time -= delta
		_update_panel_cams()
		if panel_time <= 0.0:
			panels.queue_free()
			panels = null
			panel_cams.clear()
	canvas.queue_redraw()


# ---------------------------------------------------------------- drawing helpers
func _text(c: CanvasItem, pos: Vector2, text: String, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, outline: int = 6, outline_col: Color = Color(0.02, 0.02, 0.05, 0.95)) -> void:
	if outline > 0:
		c.draw_string_outline(_f(), pos, text, align, width, size, outline, outline_col)
	c.draw_string(_f(), pos, text, align, width, size, col)


func _hexagon(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := PI / 6.0 + float(i) * PI / 3.0
		pts.append(center + Vector2(cos(a) * r * 1.08, sin(a) * r))
	return pts


func _outline_poly(c: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	c.draw_polyline(closed, col, w, true)


# ---------------------------------------------------------------- main HUD
func _draw_hud(c: DrawCanvas) -> void:
	var sz := get_viewport_rect().size
	if sz.x < 10.0:
		return
	var m := 46.0
	var bw := sz.x * 0.36
	var y := 52.0
	var h := 30.0
	var slant := 18.0
	for i in 2:
		var f: Fighter = battle.fighters[i]
		var right := i == 1
		var x0: float = m + 118.0
		var x1: float = x0 + bw
		if right:
			x1 = sz.x - m - 118.0
			x0 = x1 - bw
		var s := -slant if right else slant
		var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		var accent := f.data.aura_color
		# backing + frame
		c.draw_colored_polygon(UIKit.para(x0 - 6, x1 + 6, y - 6, h + 12, s), BG)
		var hp: float = shown_hp[i]
		var tr: float = trail_hp[i]
		var fill_a := Color(1.0, 0.86, 0.3)
		var fill_b := Color(1.0, 0.55, 0.12)
		if hp < Fighter.FATAL_THRESHOLD:
			var pulse := 0.5 + 0.5 * sin(time * 9.0)
			fill_a = Color(1.0, 0.35, 0.25).lerp(Color(1, 0.7, 0.5), pulse * 0.4)
			fill_b = Color(0.85, 0.08, 0.12)
		var tx0 := x1 - bw * tr if right else x0
		var tx1 := x1 if right else x0 + bw * tr
		if tr > 0.0:
			c.draw_colored_polygon(UIKit.para(tx0, tx1, y, h, s), Color(0.95, 0.95, 1.0, 0.85))
		if hp > 0.0:
			var fx0 := x1 - bw * hp if right else x0
			var fx1 := x1 if right else x0 + bw * hp
			c.draw_colored_polygon(UIKit.para(fx0, fx1, y, h, s), fill_b)
			c.draw_colored_polygon(UIKit.para(fx0, fx1, y, h * 0.5, s * 0.5), fill_a)
			c.draw_colored_polygon(UIKit.para(fx0, fx1, y + 3, 3, s * 0.1), Color(1, 1, 1, 0.65))
		_outline_poly(c, UIKit.para(x0 - 6, x1 + 6, y - 6, h + 12, s), EDGE, 2.0)
		var lx0 := x0 + bw * 0.5 if right else x0
		c.draw_line(Vector2(lx0, y + h + 12), Vector2(lx0 + bw * 0.5, y + h + 12), accent, 3.0)
		# character plate
		var bc := Vector2(sz.x - m - 62.0, y + 16) if right else Vector2(m + 62.0, y + 16)
		var hexp := _hexagon(bc, 50)
		c.draw_colored_polygon(hexp, BG)
		c.draw_colored_polygon(_hexagon(bc, 44), f.data.color_primary.darkened(0.15))
		c.draw_colored_polygon(_hexagon(bc + Vector2(0, -10), 26), f.data.color_secondary.lerp(f.data.color_primary, 0.3))
		_outline_poly(c, hexp, accent.lightened(0.3), 3.0)
		_text(c, Vector2(bc.x - 50, bc.y + 16), UIKit.initials(f.data.display_name), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 100, 7)
		# name
		var nx := x1 - 412.0 if right else x0 + 12.0
		_text(c, Vector2(nx, y + h + 44), f.data.display_name.to_upper(), 30, Color.WHITE, align, 400, 6)
		# move name strip
		var mt: float = move_timers[i]
		if mt > 0.0:
			var a := clampf(mt / 0.3, 0.0, 1.0)
			var mx0 := x1 - 460.0 if right else x0
			c.draw_colored_polygon(UIKit.para(mx0, mx0 + 460.0, y + h + 56, 34, s), Color(0.02, 0.02, 0.05, 0.7 * a))
			c.draw_rect(Rect2(mx0 + (456.0 if right else 0.0), y + h + 56, 4, 34), Color(accent.r, accent.g, accent.b, a))
			_text(c, Vector2(mx0 + 16.0, y + h + 82), str(move_text[i]), 24, Color(1, 1, 1, a), align, 428, 0)
		# round markers
		for r in Game.rounds_to_win:
			var px := (x0 + 30.0 + r * 30.0) if right else (x1 - 30.0 - r * 30.0)
			var py := y + h + 26
			var dia := PackedVector2Array([Vector2(px, py - 10), Vector2(px + 8, py), Vector2(px, py + 10), Vector2(px - 8, py)])
			c.draw_colored_polygon(dia, accent if f.round_wins > r else Color(0.15, 0.15, 0.22, 0.9))
			_outline_poly(c, dia, EDGE, 1.5)
		# callout
		var ct: float = callout_time[i]
		if ct > 0.0:
			var slide := clampf((1.2 - ct) * 8.0, 0.0, 1.0)
			var alpha := clampf(ct / 0.25, 0.0, 1.0)
			var cc: Color = callout_col[i]
			var cy := sz.y * 0.28
			var cw := 380.0
			var cx0 := sz.x - slide * (cw + m) if right else -cw + slide * (cw + m)
			c.draw_colored_polygon(UIKit.para(cx0, cx0 + cw, cy, 62, -20.0 if right else 20.0), Color(0.02, 0.02, 0.05, 0.78 * alpha))
			c.draw_colored_polygon(UIKit.para(cx0, cx0 + cw, cy + 56, 6, 2.0), Color(cc.r, cc.g, cc.b, alpha))
			_text(c, Vector2(cx0 + 24.0, cy + 46), str(callout_text[i]), 44, Color(cc.r, cc.g, cc.b, alpha), HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 6)
		# combo counter
		var hold: float = combo_hold[i]
		if hold > 0.0:
			var ca := clampf(hold / 0.35, 0.0, 1.0)
			var pop: float = combo_pop[i]
			var n: int = combo_n[i]
			var big := int(96.0 * (1.0 + pop * 0.35))
			var cx := sz.x - m - 330.0 if right else m + 30.0
			var cyy := sz.y * 0.47
			var col := Color(1, 0.88, 0.35)
			if n >= 10:
				col = Color(1, 0.25, 0.35)
			elif n >= 6:
				col = Color(1, 0.55, 0.2)
			_text(c, Vector2(cx, cyy), str(n), big, Color(col.r, col.g, col.b, ca), align, 220, 8)
			_text(c, Vector2(cx + (226.0 if right else 6.0), cyy - 8), "HITS", 30, Color(1, 1, 1, ca), HORIZONTAL_ALIGNMENT_LEFT, 120, 5)
			c.draw_rect(Rect2(cx, cyy + 12, 300, 3), Color(col.r, col.g, col.b, ca * 0.8))
			_text(c, Vector2(cx, cyy + 44), "%d DAMAGE" % int(combo_dmg[i]), 22, Color(1, 1, 1, ca * 0.9), align, 300, 4)
		# super meter
		var my := sz.y - 70.0
		var seg := 148.0
		var mx := sz.x - m - 96.0 - seg * 3.0 - 16.0 if right else m + 96.0
		for k in 3:
			var sx := mx + k * (seg + 8.0)
			var ms := -10.0 if right else 10.0
			c.draw_colored_polygon(UIKit.para(sx - 3, sx + seg + 3, my - 3, 22, ms), BG)
			var segfill := clampf((f.meter - k * Fighter.BAR) / Fighter.BAR, 0.0, 1.0)
			if segfill > 0.0:
				var mc := accent
				if segfill >= 1.0:
					mc = accent.lightened(0.15 + 0.2 * sin(time * 7.0 + k))
				var a0 := sx + seg * (1.0 - segfill) if right else sx
				var a1 := sx + seg if right else sx + seg * segfill
				c.draw_colored_polygon(UIKit.para(a0, a1, my, 16, ms), mc)
				c.draw_colored_polygon(UIKit.para(a0, a1, my, 5, ms * 0.3), Color(1, 1, 1, 0.5))
			_outline_poly(c, UIKit.para(sx - 3, sx + seg + 3, my - 3, 22, ms), Color(1, 1, 1, 0.5), 1.5)
		var bars := f.meter_bars()
		var lx := sz.x - m - 84.0 if right else m + 20.0
		var hexc := Vector2(lx + 32.0, my + 8)
		c.draw_colored_polygon(_hexagon(hexc, 30), BG)
		_outline_poly(c, _hexagon(hexc, 30), accent if bars > 0 else Color(1, 1, 1, 0.4), 2.5)
		_text(c, Vector2(hexc.x - 30, hexc.y + 15), str(bars), 42, accent.lightened(0.3) if bars >= 3 else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60, 5)
		var lab := "ULTIMATE READY" if bars >= 3 else "SUPER"
		_text(c, Vector2(mx, my - 12), lab, 20, accent.lightened(0.3) if bars >= 3 else Color(0.85, 0.88, 0.95), align, seg * 3.0 + 16.0, 4)
		if f.fatal_available() and bars < 3 and fmod(time, 0.7) < 0.5:
			_text(c, Vector2(mx, my - 40), "FATAL ULTIMATE READY", 24, Color(1, 0.25, 0.25), align, seg * 3.0 + 16.0, 5)
	# hexagonal timer
	var tc := Vector2(sz.x * 0.5, 70)
	c.draw_colored_polygon(_hexagon(tc, 52), BG)
	_outline_poly(c, _hexagon(tc, 52), EDGE, 2.5)
	_outline_poly(c, _hexagon(tc, 44), Color(1, 1, 1, 0.25), 1.5)
	var secs := "∞" if battle.training else str(int(ceil(battle.timer_frames / 60.0)))
	var tcol := Color.WHITE if (battle.timer_frames > 600 or battle.training) else Color(1, 0.3, 0.3)
	_text(c, Vector2(tc.x - 60, tc.y + 22), secs, 58, tcol, HORIZONTAL_ALIGNMENT_CENTER, 120, 5)
	if battle.training:
		_text(c, Vector2(sz.x * 0.5 - 400, 160), "TRAINING  ·  health & meter refill  ·  Esc: move list", 22, Color(0.8, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 800, 4)
	# announcer (letterbox band)
	if ann_time > 0.0:
		var t := 1.0 - ann_time / ann_dur
		var a2 := clampf(ann_time / 0.25, 0.0, 1.0) * clampf(t * 10.0, 0.0, 1.0)
		var band_h := 150.0 * clampf(t * 8.0, 0.0, 1.0)
		var cy2 := sz.y * 0.45
		c.draw_rect(Rect2(0, cy2 - band_h * 0.5, sz.x, band_h), Color(0.02, 0.02, 0.05, 0.62 * a2))
		c.draw_rect(Rect2(0, cy2 - band_h * 0.5, sz.x, 2), Color(1, 1, 1, 0.6 * a2))
		c.draw_rect(Rect2(0, cy2 + band_h * 0.5 - 2, sz.x, 2), Color(1, 1, 1, 0.6 * a2))
		var fs := int(120.0 * ann_size * lerpf(1.25, 1.0, clampf(t * 6.0, 0.0, 1.0)))
		_text(c, Vector2(0, cy2 + fs * 0.36), ann_text, fs, Color(ann_col.r, ann_col.g, ann_col.b, a2), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 12, Color(0.02, 0.02, 0.05, a2))
	# subtitle caption
	if caption_time > 0.0:
		var a3 := clampf(caption_time / 0.3, 0.0, 1.0)
		var w := minf(sz.x * 0.7, 120.0 + float(caption_text.length()) * 20.0)
		c.draw_rect(Rect2(sz.x * 0.5 - w * 0.5, sz.y * 0.8, w, 56), Color(0.02, 0.02, 0.05, 0.65 * a3))
		_text(c, Vector2(sz.x * 0.5 - w * 0.5, sz.y * 0.8 + 38), caption_text, 30, Color(1, 1, 1, a3), HORIZONTAL_ALIGNMENT_CENTER, w, 0)


func _draw_banner(c: Control) -> void:
	var sz := get_viewport_rect().size
	if sz.x < 10.0 or banner_fighter == null:
		return
	var f := banner_fighter
	var t := 1.0 - banner_time / 0.85
	var slide := clampf(t * 6.0, 0.0, 1.0)
	var out := clampf((t - 0.82) * 6.0, 0.0, 1.0)
	var dir := -1.0 if f.player == 1 else 1.0
	var off := ((1.0 - slide) - out) * sz.x * dir
	var y := sz.y * 0.5 - 90.0
	var col := Color(0.95, 0.1, 0.12) if banner_fatal else f.data.aura_color
	c.draw_colored_polygon(UIKit.para(-200 + off, sz.x + 200 + off, y, 180, 60), Color(0.02, 0.02, 0.05, 0.85))
	c.draw_colored_polygon(UIKit.para(-200 + off, sz.x + 200 + off, y + 6, 6, 4), col)
	c.draw_colored_polygon(UIKit.para(-200 + off, sz.x + 200 + off, y + 168, 6, 4), col)
	for k in 18:
		var lx := fposmod(float(k) * sz.x / 17.0 + off + time * 1400.0 * dir, sz.x + 200.0) - 100.0
		c.draw_line(Vector2(lx, y + 20), Vector2(lx - 50, y + 160), Color(col.r, col.g, col.b, 0.18), 3.0)
	_text(c, Vector2(off, y + 112), banner_name.to_upper(), 96, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 10, Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, 1.0))
	var sub := ("FATAL ULTIMATE  /  " if banner_fatal else "ULTIMATE  /  ") + f.data.display_name.to_upper()
	_text(c, Vector2(off, y + 152), sub, 30, col.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 4)


# ---------------------------------------------------------------- API used by Battle / Director
func callout(player: int, text: String, color: Color) -> void:
	callout_text[player] = text
	callout_col[player] = color
	callout_time[player] = 1.2


func announce(text: String, color: Color, frames: int = 60, size: float = 1.0) -> void:
	ann_text = text
	ann_col = color
	ann_size = size
	ann_dur = float(frames) / 60.0
	ann_time = ann_dur


func show_move_name(player: int, text: String) -> void:
	move_text[player] = text.to_upper()
	move_timers[player] = 1.1


func show_caption(text: String, frames: int) -> void:
	caption_text = text.replace("*", "")
	caption_time = float(frames) / 60.0


func show_superflash(f: Fighter, ult_name: String, fatal: bool) -> void:
	banner_fighter = f
	banner_fatal = fatal
	banner_name = ult_name
	banner.visible = true
	banner_time = 0.85
	if f.data.ultimate_quote != "":
		show_caption("\"" + f.data.ultimate_quote + "\"", 70)


func show_ultimate_banner(f: Fighter, _ult_name: String, fatal: bool) -> void:
	if fatal:
		callout(f.player, "FATAL", Color(1, 0.2, 0.2))


## Anime cut-in: two live close-up panels (SubViewports sharing the battle
## World3D) framed with thin white borders, plus a dark title strip.
func show_panels(text: String, color: Color, frames: int, quote: String = "") -> void:
	if panels != null:
		panels.queue_free()
	panel_cams.clear()
	panels = Control.new()
	panels.set_anchors_preset(Control.PRESET_FULL_RECT)
	panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panels)
	move_child(panels, banner.get_index())
	panel_time = float(frames) / 60.0
	var sz := get_viewport_rect().size
	var world := battle.get_viewport().world_3d
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panels.add_child(dim)
	var specs := [
		{"rect": Rect2(sz.x * 0.04, sz.y * 0.12, sz.x * 0.43, sz.y * 0.48), "rot": -0.035, "who": 0},
		{"rect": Rect2(sz.x * 0.53, sz.y * 0.18, sz.x * 0.43, sz.y * 0.48), "rot": 0.03, "who": 1},
	]
	for sp in specs:
		var r: Rect2 = sp["rect"]
		var frame := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.95, 0.95, 1.0)
		frame.add_theme_stylebox_override("panel", sb)
		frame.position = r.position - Vector2(5, 5)
		frame.size = r.size + Vector2(10, 10)
		frame.pivot_offset = frame.size * 0.5
		frame.rotation = sp["rot"]
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panels.add_child(frame)
		var svc := SubViewportContainer.new()
		svc.stretch = true
		svc.position = Vector2(5, 5)
		svc.size = r.size
		svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(svc)
		var sv := SubViewport.new()
		sv.world_3d = world
		sv.size = Vector2i(int(r.size.x), int(r.size.y))
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		svc.add_child(sv)
		var cam := Camera3D.new()
		cam.fov = 28.0
		sv.add_child(cam)
		cam.current = true
		panel_cams.append({"cam": cam, "who": sp["who"]})
	var strip := DrawCanvas.new(Callable(self, "_draw_cutin_strip"))
	strip.set_meta("text", text)
	strip.set_meta("color", color)
	strip.set_meta("quote", quote)
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	panels.add_child(strip)
	panels.scale = Vector2(1.06, 1.06)
	panels.pivot_offset = sz * 0.5
	var tw := panels.create_tween()
	tw.tween_property(panels, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_update_panel_cams()


func _draw_cutin_strip(cv: Control) -> void:
	var sz := get_viewport_rect().size
	var text: String = cv.get_meta("text")
	var color: Color = cv.get_meta("color")
	var quote: String = cv.get_meta("quote")
	var yy := sz.y * 0.7
	cv.draw_colored_polygon(UIKit.para(-50, sz.x + 50, yy, 150, 40), Color(0.02, 0.02, 0.05, 0.9))
	cv.draw_colored_polygon(UIKit.para(-50, sz.x + 50, yy + 4, 5, 2), color)
	_text(cv, Vector2(0, yy + 92), text.to_upper(), 84, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8, Color(color.r * 0.35, color.g * 0.35, color.b * 0.35, 1.0))
	if quote != "":
		_text(cv, Vector2(0, yy + 132), "\"" + quote + "\"", 26, Color(0.85, 0.88, 0.95), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 0)


func _update_panel_cams() -> void:
	if battle == null or battle.director == null:
		return
	var d := battle.director
	if d.att == null:
		return
	for pc in panel_cams:
		var cam: Camera3D = pc["cam"]
		if not is_instance_valid(cam) or not cam.is_inside_tree():
			continue
		var f: Fighter = d.att if int(pc["who"]) == 0 else d.def
		var face := f.rig.get_eye_global()
		var side := float(f.facing)
		cam.global_position = face + Vector3(side * 1.3, 0.1, 1.2)
		cam.look_at(face + Vector3(0, -0.12, 0), Vector3.UP)
