class_name ComicMat
extends RefCounted
## Factory for every material in the game. All 3D surfaces go through here so the
## comic-ink look (cel bands + halftone + ink outline) stays consistent.

const CEL := preload("res://shaders/comic_cel.gdshader")
const OUTLINE := preload("res://shaders/comic_outline.gdshader")
const FX := preload("res://shaders/comic_fx.gdshader")
const SMOKE := preload("res://shaders/comic_smoke.gdshader")
const BACKDROP := preload("res://shaders/comic_backdrop.gdshader")
const WATER := preload("res://shaders/water_flow.gdshader")

static var _outline_cache: Dictionary = {}
static var _cel_cache: Dictionary = {}


## Shared ink outline pass. width is in world units at ~1m distance.
static func outline(width: float = 0.012, ink: Color = Color(0.02, 0.015, 0.035)) -> ShaderMaterial:
	var key := "%.4f_%s" % [width, ink.to_html()]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var m := ShaderMaterial.new()
	m.shader = OUTLINE
	m.set_shader_parameter("outline_width", width)
	m.set_shader_parameter("ink_color", ink)
	m.render_priority = -1
	_outline_cache[key] = m
	return m


## Main cel material. opts keys map 1:1 to comic_cel.gdshader uniforms, plus
## "outline" (float width, 0 = none) and "cache" (bool, share identical mats).
static func cel(color: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var use_cache: bool = opts.get("cache", true)
	var key := ""
	if use_cache:
		key = color.to_html() + str(opts)
		if _cel_cache.has(key):
			return _cel_cache[key]
	var m := ShaderMaterial.new()
	m.shader = CEL
	m.set_shader_parameter("base_color", color)
	# shadow tint: cooler, more saturated version of the base
	var shade := Color.from_hsv(fposmod(color.h + 0.06, 1.0), clampf(color.s + 0.15, 0.0, 1.0), clampf(color.v * 0.75, 0.0, 1.0))
	shade = shade.lerp(Color(0.45, 0.4, 0.75), 0.45)
	m.set_shader_parameter("shade_color", shade)
	for k in opts.keys():
		if k == "outline" or k == "cache":
			continue
		m.set_shader_parameter(k, opts[k])
	var ow: float = opts.get("outline", 0.012)
	if ow > 0.0:
		m.next_pass = outline(ow)
	if use_cache:
		_cel_cache[key] = m
	return m


## Character skin/armor presets.
static func character_opts(kind: String) -> Dictionary:
	match kind:
		"metal":
			return {"fresnel_ink": 0.18, "specular_size": 0.4, "specular_strength": 0.6, "metallic_sheen": 0.6, "rim_strength": 0.5, "outline": 0.014}
		"skin":
			return {"fresnel_ink": 0.16, "specular_size": 0.1, "specular_strength": 0.12, "rim_strength": 0.35, "outline": 0.013}
		"glow":
			return {"emission_strength": 2.5, "outline": 0.0}
		"ink":
			return {"fresnel_ink": 0.0, "specular_strength": 0.0, "rim_strength": 0.25, "outline": 0.013}
		"thin":
			return {"fresnel_ink": 0.12, "specular_strength": 0.15, "rim_strength": 0.35, "outline": 0.006}
	return {"fresnel_ink": 0.2, "specular_size": 0.18, "specular_strength": 0.22, "rim_strength": 0.4, "outline": 0.013}


## unique = true gives the caller its own material instance (needed for hit flashes).
static func character(color: Color, kind: String = "cloth", unique: bool = false) -> ShaderMaterial:
	var o := character_opts(kind)
	if kind == "glow":
		o["emission_color"] = color
	if unique:
		o["cache"] = false
	return cel(color, o)


## Stage material: no fresnel ink (it would black-out grazing floors).
static func stage(color: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var o := {"fresnel_ink": 0.0, "rim_strength": 0.35, "specular_strength": 0.2, "outline": 0.02}
	for k in opts.keys():
		o[k] = opts[k]
	return cel(color, o)


## Additive glowing energy material (not cached: callers animate it).
static func energy(color: Color, intensity: float = 2.2, core: Color = Color(1, 1, 0.92)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FX
	m.set_shader_parameter("fx_color", color)
	m.set_shader_parameter("core_color", core)
	m.set_shader_parameter("intensity", intensity)
	return m


static func smoke(color: Color, edge: Color, alpha: float = 0.9, swirl: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SMOKE
	m.set_shader_parameter("smoke_color", color)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("swirl", swirl)
	return m


static func backdrop(params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BACKDROP
	for k in params.keys():
		m.set_shader_parameter(k, params[k])
	return m


static func water(params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WATER
	for k in params.keys():
		m.set_shader_parameter(k, params[k])
	return m


## Flat unshaded color, for signs, decals and silhouettes.
static func flat(color: Color, emission: float = 0.0, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if emission > 0.0:
		m.albedo_color = Color(color.r * emission, color.g * emission, color.b * emission, color.a)
	if transparent or color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Converts imported .glb materials to the comic cel look, preserving albedo
## color and texture. Called on custom character models and props.
static func convert_model(root: Node, outline_width: float = 0.012) -> void:
	for child in root.get_children():
		convert_model(child, outline_width)
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh == null:
			return
		for s in mi.mesh.get_surface_count():
			var src: Material = mi.get_active_material(s)
			var col := Color(0.8, 0.8, 0.8)
			var tex: Texture2D = null
			if src is BaseMaterial3D:
				col = (src as BaseMaterial3D).albedo_color
				tex = (src as BaseMaterial3D).albedo_texture
			var m := ShaderMaterial.new()
			m.shader = CEL
			m.set_shader_parameter("base_color", col)
			m.set_shader_parameter("fresnel_ink", 0.15)
			if tex != null:
				m.set_shader_parameter("albedo_texture", tex)
				m.set_shader_parameter("use_texture", true)
			if outline_width > 0.0:
				m.next_pass = outline(outline_width)
			mi.set_surface_override_material(s, m)
