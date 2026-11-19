class_name UIKit
extends RefCounted
## Comic-book UI helpers: ink-outlined labels, slanted panels, halftone
## backgrounds, star bursts and button styles shared by every screen.

const INK := Color(0.03, 0.02, 0.05)
const PAPER := Color(0.98, 0.95, 0.86)
const YELLOW := Color(1.0, 0.85, 0.12)
const RED := Color(0.92, 0.12, 0.12)
const BLUE := Color(0.15, 0.45, 0.95)
const HALFTONE := preload("res://shaders/ui_halftone.gdshader")


static func label(text: String, size: int = 32, color: Color = Color.WHITE, outline: int = 8, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = font if font != null else Game.font_display
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = INK
	ls.shadow_size = 0
	ls.shadow_color = INK
	ls.shadow_offset = Vector2(4, 4)
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func body_label(text: String, size: int = 22, color: Color = Color.WHITE) -> Label:
	var l := label(text, size, color, 5, Game.font_body)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func halftone_rect(a: Color, b: Color, dot: float = 10.0, burst: float = 0.0, streaks: float = 0.0) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = HALFTONE
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("dot_scale", dot)
	m.set_shader_parameter("burst", burst)
	m.set_shader_parameter("streaks", streaks)
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func panel_style(bg: Color, border: Color = INK, width: int = 6, skew: float = 0.0, radius: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.skew = Vector2(skew, 0)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 0
	s.shadow_offset = Vector2(8, 8)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func style_button(b: Button, size: int = 40, base: Color = YELLOW) -> void:
	b.add_theme_font_override("font", Game.font_display)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 6)
	var normal := panel_style(base, INK, 6, -0.25)
	normal.shadow_size = 1
	var hover := panel_style(RED, INK, 6, -0.25)
	hover.shadow_size = 1
	hover.shadow_offset = Vector2(12, 12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", panel_style(INK, RED, 6, -0.25))
	b.focus_mode = Control.FOCUS_ALL


static func star_points(center: Vector2, r_out: float, r_in: float, spikes: int = 12, rot: float = 0.0, jitter: float = 0.0, seed_v: int = 0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in spikes * 2:
		var a := rot + float(i) * PI / float(spikes)
		var r := r_out if i % 2 == 0 else r_in
		r *= 1.0 + rng.randf_range(-jitter, jitter)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


static func draw_star(ci: CanvasItem, center: Vector2, r_out: float, r_in: float, fill: Color, spikes: int = 12, rot: float = 0.0, jitter: float = 0.15, seed_v: int = 1, ink_w: float = 6.0) -> void:
	var outer := star_points(center, r_out + ink_w, r_in + ink_w, spikes, rot, jitter, seed_v)
	ci.draw_colored_polygon(outer, INK)
	ci.draw_colored_polygon(star_points(center, r_out, r_in, spikes, rot, jitter, seed_v), fill)


## Slanted parallelogram from x0..x1 at y with height h and slant s (px).
static func para(x0: float, x1: float, y: float, h: float, s: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0 + s, y), Vector2(x1 + s, y), Vector2(x1, y + h), Vector2(x0, y + h)])


static func draw_text_outlined(ci: CanvasItem, pos: Vector2, text: String, size: int, color: Color, outline: int = 8, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font: Font = null) -> void:
	var f: Font = font if font != null else Game.font_display
	ci.draw_string_outline(f, pos, text, align, width, size, outline, INK)
	ci.draw_string(f, pos, text, align, width, size, color)


static func initials(n: String) -> String:
	var parts := n.split(" ", false)
	if parts.size() >= 2:
		return (parts[0].substr(0, 1) + parts[1].substr(0, 1)).to_upper()
	return n.substr(0, 2).to_upper()
