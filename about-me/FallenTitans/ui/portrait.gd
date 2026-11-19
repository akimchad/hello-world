class_name Portrait
extends Control
## Hand-drawn comic grid tile for the character select: burst + halftone
## background in the character's colors, inked bust silhouette with an
## emblem, a slanted name banner and P1 / P2 cursor frames.

signal clicked(index: int)
signal hovered(index: int)

const INK := UIKit.INK

var index: int = 0
var cid: String = ""
var data: CharacterData = null
## The "?" random tile.
var is_random: bool = false
var hover_p1: bool = false:
	set(v):
		if v != hover_p1:
			hover_p1 = v
			_kick = 1.0
			queue_redraw()
var hover_p2: bool = false:
	set(v):
		if v != hover_p2:
			hover_p2 = v
			_kick = 1.0
			queue_redraw()
var p1_tag: String = "1P"
var p2_tag: String = "2P"
var locked_p1: bool = false
var locked_p2: bool = false
var dim: bool = false

var _t: float = 0.0
var _kick: float = 0.0
var _seed: int = 0
var _jit: PackedVector2Array = PackedVector2Array()


func setup(i: int, character_id: String, d: CharacterData, random_tile: bool = false) -> void:
	index = i
	cid = character_id
	data = d
	is_random = random_tile
	_seed = hash(character_id + str(i))
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_jit.clear()
	for k in 4:
		_jit.append(Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0)))
	rotation = rng.randf_range(-0.022, 0.022)
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: hovered.emit(index))
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	pivot_offset = size * 0.5


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(index)
			accept_event()


func _process(delta: float) -> void:
	_t += delta
	if _kick > 0.0:
		_kick = maxf(0.0, _kick - delta * 5.0)
	if hover_p1 or hover_p2 or _kick > 0.0:
		queue_redraw()
	var target := 1.0
	if hover_p1 or hover_p2:
		target = 1.07
	var s := lerpf(scale.x, target + _kick * 0.06, minf(1.0, delta * 14.0))
	scale = Vector2(s, s)
	z_index = 2 if (hover_p1 or hover_p2) else 0


func _primary() -> Color:
	if is_random:
		return Color(0.95, 0.8, 0.1)
	if data == null:
		return Color(0.35, 0.33, 0.4)
	return data.color_primary


func _secondary() -> Color:
	if is_random:
		return Color(0.9, 0.15, 0.15)
	if data == null:
		return Color(0.2, 0.19, 0.24)
	return data.color_secondary


func _quad(inset: float) -> PackedVector2Array:
	var w := size.x
	var h := size.y
	var pts := PackedVector2Array([
		Vector2(inset + 6.0, inset), Vector2(w - inset, inset),
		Vector2(w - inset - 6.0, h - inset), Vector2(inset, h - inset)])
	if _jit.size() == 4:
		for k in 4:
			pts[k] += _jit[k] * 0.5
	return pts


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 8.0 or h < 8.0:
		return
	var prim := _primary()
	var sec := _secondary()
	var outer := _quad(0.0)
	var inner := _quad(6.0)
	# ink plate + shadow
	var shadow := PackedVector2Array()
	for p in outer:
		shadow.append(p + Vector2(7, 7))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	draw_colored_polygon(outer, INK)
	# background: gradient + burst
	var bg_a := prim.darkened(0.15)
	var bg_b := prim.darkened(0.7)
	draw_polygon(inner, PackedColorArray([bg_a, bg_a.lerp(bg_b, 0.5), bg_b, bg_a.lerp(bg_b, 0.5)]))
	var c := Vector2(w * 0.5, h * 0.42)
	var rays := 14
	var ray_col := Color(sec.r, sec.g, sec.b, 0.28)
	for k in rays:
		var a0 := float(k) * TAU / float(rays) + float(_seed % 7) * 0.1
		var a1 := a0 + TAU / float(rays) * 0.45
		var tri := PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * w * 1.2, c + Vector2(cos(a1), sin(a1)) * w * 1.2])
		var clipped := Geometry2D.intersect_polygons(tri, inner)
		for poly in clipped:
			draw_colored_polygon(poly, ray_col)
	# halftone dots growing toward the lower-right
	var step := 9.0
	var dot_col := Color(0, 0, 0, 0.28)
	var y := 10.0
	var row := 0
	while y < h - 8.0:
		var x := 10.0 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < w - 8.0:
			var g := clampf((x / w) * 0.5 + (y / h) * 0.5, 0.0, 1.0)
			var r := g * g * step * 0.45
			if r > 0.5:
				draw_circle(Vector2(x, y), r, dot_col)
			x += step
		y += step
		row += 1
	if is_random:
		_draw_random(w, h)
	else:
		_draw_bust(w, h, prim, sec)
	_draw_banner(w, h)
	if dim:
		draw_colored_polygon(inner, Color(0, 0, 0, 0.45))
	_draw_frames(outer, w, h)


func _ink_circle(center: Vector2, r: float, col: Color, ink: float = 4.0) -> void:
	draw_circle(center, r + ink, INK)
	draw_circle(center, r, col)


func _ink_poly(pts: PackedVector2Array, col: Color, ink: float = 4.0) -> void:
	var ctr := Vector2.ZERO
	for p in pts:
		ctr += p
	ctr /= float(pts.size())
	var big := PackedVector2Array()
	for p in pts:
		big.append(p + (p - ctr).normalized() * ink)
	draw_colored_polygon(big, INK)
	draw_colored_polygon(pts, col)


func _draw_bust(w: float, h: float, prim: Color, sec: Color) -> void:
	var skin := Color(0.85, 0.7, 0.6)
	var hair := Color(0.12, 0.1, 0.1)
	var eyes := Color.WHITE
	var accent := INK
	if data != null:
		skin = data.color_skin
		hair = data.color_hair
		eyes = data.color_eyes
		accent = data.color_accent
	var bulk := 1.0
	var head_k := 1.0
	if data != null:
		bulk = clampf(data.bulk, 0.7, 1.5)
		head_k = clampf(data.head_size, 0.8, 1.3)
	var cx := w * 0.5
	var base_y := h - 34.0
	# shoulders / torso
	var sw := w * 0.36 * bulk
	var top_y := h * 0.56
	var torso := PackedVector2Array([
		Vector2(cx - sw, base_y + 2.0), Vector2(cx - sw * 0.92, top_y + 22.0),
		Vector2(cx - sw * 0.6, top_y + 4.0), Vector2(cx - sw * 0.2, top_y),
		Vector2(cx + sw * 0.2, top_y), Vector2(cx + sw * 0.6, top_y + 4.0),
		Vector2(cx + sw * 0.92, top_y + 22.0), Vector2(cx + sw, base_y + 2.0)])
	_ink_poly(torso, prim)
	# collar / chest panel
	var collar := PackedVector2Array([
		Vector2(cx - sw * 0.3, top_y + 2.0), Vector2(cx + sw * 0.3, top_y + 2.0),
		Vector2(cx, top_y + (base_y - top_y) * 0.55)])
	draw_colored_polygon(collar, sec)
	# neck
	var nr := w * 0.075 * head_k
	draw_rect(Rect2(cx - nr - 3.0, top_y - 16.0, nr * 2.0 + 6.0, 20.0), INK)
	draw_rect(Rect2(cx - nr, top_y - 14.0, nr * 2.0, 18.0), skin.darkened(0.15))
	# head
	var hr := w * 0.15 * head_k
	var hc := Vector2(cx, top_y - 16.0 - hr * 0.85)
	_ink_circle(hc, hr, skin)
	# hair cap
	var cap := PackedVector2Array()
	for k in 13:
		var a := PI + float(k) / 12.0 * PI
		var rr := hr + 3.0
		if k % 3 == 1:
			rr += hr * 0.35
		cap.append(hc + Vector2(cos(a), sin(a)) * rr)
	cap.append(hc + Vector2(hr * 0.9, -hr * 0.05))
	cap.append(hc + Vector2(-hr * 0.9, -hr * 0.05))
	draw_colored_polygon(cap, hair)
	# mask band + eyes
	draw_rect(Rect2(hc.x - hr * 0.95, hc.y - hr * 0.02, hr * 1.9, hr * 0.38), accent.darkened(0.2))
	var ey := hc.y + hr * 0.16
	for sx in [-1.0, 1.0]:
		var sxf: float = sx
		var eye := PackedVector2Array([
			Vector2(hc.x + sxf * hr * 0.12, ey - hr * 0.02), Vector2(hc.x + sxf * hr * 0.62, ey - hr * 0.14),
			Vector2(hc.x + sxf * hr * 0.55, ey + hr * 0.1)])
		draw_colored_polygon(eye, eyes)
	# emblem on chest
	var em_c := Vector2(cx, top_y + (base_y - top_y) * 0.42)
	var em_r := minf(w, h) * 0.12
	UIKit.draw_star(self, em_c, em_r, em_r * 0.62, sec.lightened(0.15), 5, -PI * 0.5, 0.0, _seed, 3.0)
	var ini := "?"
	if data != null:
		ini = UIKit.initials(data.display_name)
	elif cid != "":
		ini = UIKit.initials(cid.replace("_", " "))
	var fs := int(em_r * 0.95)
	UIKit.draw_text_outlined(self, Vector2(em_c.x - em_r, em_c.y + fs * 0.36), ini, fs, Color.WHITE, 5, HORIZONTAL_ALIGNMENT_CENTER, em_r * 2.0)


func _draw_random(w: float, h: float) -> void:
	var c := Vector2(w * 0.5, h * 0.42)
	var r := minf(w, h) * 0.36
	UIKit.draw_star(self, c, r, r * 0.68, UIKit.YELLOW, 12, _t * 0.4, 0.12, 7, 5.0)
	var fs := int(r * 1.5)
	UIKit.draw_text_outlined(self, Vector2(c.x - r, c.y + fs * 0.36), "?", fs, UIKit.RED, 10, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)


func _display_name() -> String:
	if is_random:
		return "RANDOM"
	if data != null:
		return data.display_name.to_upper()
	return cid.replace("_", " ").to_upper()


func _draw_banner(w: float, h: float) -> void:
	var bh := 30.0
	var y := h - bh - 6.0
	var pts := UIKit.para(4.0, w - 10.0, y, bh, 6.0)
	draw_colored_polygon(pts, INK)
	var inner := UIKit.para(8.0, w - 14.0, y + 3.0, bh - 6.0, 5.0)
	var bc := UIKit.YELLOW
	if hover_p1 and hover_p2:
		bc = Color(1, 1, 1)
	elif hover_p1:
		bc = Color(1.0, 0.55, 0.5)
	elif hover_p2:
		bc = Color(0.6, 0.78, 1.0)
	draw_colored_polygon(inner, bc)
	var n := _display_name()
	var fs := 21
	var f: Font = Game.font_display
	var tw := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var max_w := w - 26.0
	if tw > max_w:
		fs = maxi(11, int(float(fs) * max_w / tw))
	draw_string(f, Vector2(10.0, y + bh * 0.5 + float(fs) * 0.36), n, HORIZONTAL_ALIGNMENT_CENTER, w - 22.0, fs, INK)


func _draw_frames(outer: PackedVector2Array, w: float, h: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 9.0)
	var loop := outer.duplicate()
	loop.append(outer[0])
	if hover_p1 and hover_p2:
		var wd := 7.0 + pulse * 3.0
		# left/top red, right/bottom blue
		draw_polyline(PackedVector2Array([outer[3], outer[0], outer[1]]), UIKit.RED, wd, true)
		draw_polyline(PackedVector2Array([outer[1], outer[2], outer[3]]), UIKit.BLUE, wd, true)
		_tag(Vector2(-8.0, -16.0), p1_tag, UIKit.RED, locked_p1, false)
		_tag(Vector2(w + 8.0, -16.0), p2_tag, UIKit.BLUE, locked_p2, true)
	elif hover_p1:
		draw_polyline(loop, UIKit.RED, 7.0 + pulse * 3.0, true)
		_tag(Vector2(-8.0, -16.0), p1_tag, UIKit.RED, locked_p1, false)
	elif hover_p2:
		draw_polyline(loop, UIKit.BLUE, 7.0 + pulse * 3.0, true)
		_tag(Vector2(w + 8.0, -16.0), p2_tag, UIKit.BLUE, locked_p2, true)


func _tag(at: Vector2, text: String, col: Color, locked: bool, right_align: bool) -> void:
	var f: Font = Game.font_display
	var fs := 24
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw := tw + 20.0
	var pos := at
	if right_align:
		pos.x -= bw + 6.0
	var bp := UIKit.para(pos.x, pos.x + bw, pos.y, 32.0, 6.0)
	var ink := PackedVector2Array()
	for p in bp:
		ink.append(p + Vector2(3, 3))
	draw_colored_polygon(ink, INK)
	draw_colored_polygon(bp, col if not locked else UIKit.YELLOW)
	draw_string_outline(f, Vector2(pos.x + 11.0, pos.y + 26.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, INK)
	draw_string(f, Vector2(pos.x + 11.0, pos.y + 26.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
