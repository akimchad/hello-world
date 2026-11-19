// FALLEN TITANS - Comic-book cel shader.
// Hard 3-band toon ramp (lit / mid-tone / deep ink shadow), Ben-Day halftone
// dots in the shadow transition, fresnel inner ink line, toon specular,
// rim highlights and optional procedural patterns (checker floors, lit windows).
// Pair it with comic_outline.gdshader as next_pass for inverted-hull ink lines.
shader_type spatial;
render_mode depth_draw_opaque, cull_back;

group_uniforms Base;
uniform vec4 base_color : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, hint_default_white;
uniform bool use_texture = false;
uniform vec4 shade_color : source_color = vec4(0.55, 0.45, 0.75, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.02, 0.05, 1.0);

group_uniforms Toon_Ramp;
uniform float band_lit : hint_range(0.0, 1.0) = 0.42;
uniform float band_shadow : hint_range(0.0, 1.0) = 0.12;
uniform float band_softness : hint_range(0.0, 0.2) = 0.015;
uniform float mid_tone : hint_range(0.0, 1.0) = 0.42;
// scales every light hitting this surface (characters use < 1 so stage lights
// tuned for big flat sets don't blow out the fighters)
uniform float light_gain = 1.0;

group_uniforms Halftone;
uniform float halftone_scale = 6.0;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.75;
uniform float halftone_angle = 0.785;

group_uniforms Ink_And_Highlights;
uniform float fresnel_ink : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength = 0.7;
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float rim_width : hint_range(0.0, 1.0) = 0.28;
uniform float specular_size : hint_range(0.0, 1.0) = 0.2;
uniform float specular_strength = 0.5;
uniform float metallic_sheen : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

group_uniforms Emission_And_Flash;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength = 0.0;
uniform float flash_amount = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

group_uniforms Patterns;
uniform float checker_amount : hint_range(0.0, 1.0) = 0.0;
uniform float checker_scale = 1.0;
uniform vec4 checker_color : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform float window_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 window_grid = vec2(1.6, 1.4);
uniform vec4 window_color : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float window_lit_ratio : hint_range(0.0, 1.0) = 0.45;
uniform float window_seed = 0.0;
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;
uniform float crack_scale = 0.6;

varying vec3 world_pos;
varying vec3 world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Ben-Day halftone: returns 1.0 inside a dot. coverage 0..1.
float halftone(vec2 fragcoord, float coverage) {
	float ca = cos(halftone_angle);
	float sa = sin(halftone_angle);
	vec2 p = mat2(vec2(ca, -sa), vec2(sa, ca)) * (fragcoord / max(halftone_scale, 1.0));
	vec2 cell = fract(p) - 0.5;
	float d = length(cell);
	float r = sqrt(clamp(coverage, 0.0, 1.0)) * 0.72;
	return 1.0 - smoothstep(r - 0.07, r + 0.07, d);
}

float voronoi_edge(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = vec2(hash21(ip + o), hash21(ip + o + 17.0));
			float d = length(o + h - fp);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 c = base_color;
	if (use_texture) {
		c *= texture(albedo_texture, UV);
	}
	vec3 alb = c.rgb;

	if (checker_amount > 0.0) {
		vec2 cp = floor(world_pos.xz * checker_scale);
		float ch = mod(cp.x + cp.y, 2.0);
		alb = mix(alb, checker_color.rgb, ch * checker_amount);
		// thin ink grout lines
		vec2 g = abs(fract(world_pos.xz * checker_scale) - 0.5);
		float grout = step(0.47, max(g.x, g.y));
		alb = mix(alb, ink_color.rgb, grout * 0.6 * checker_amount);
	}

	if (crack_amount > 0.0) {
		float e = voronoi_edge(world_pos.xz * crack_scale + world_pos.y * 0.3);
		float crack = 1.0 - smoothstep(0.0, 0.05, e);
		alb = mix(alb, ink_color.rgb, crack * crack_amount);
	}

	vec3 emis = emission_color.rgb * emission_strength;

	if (window_amount > 0.0) {
		// windows on vertical faces, using world-space x/z + y grid
		float horiz = abs(world_normal.x) > abs(world_normal.z) ? world_pos.z : world_pos.x;
		vec2 wp = vec2(horiz, world_pos.y) / window_grid;
		vec2 cell = floor(wp);
		vec2 f = fract(wp);
		float frame = step(0.18, f.x) * step(f.x, 0.82) * step(0.22, f.y) * step(f.y, 0.78);
		float lit = step(1.0 - window_lit_ratio, hash21(cell + window_seed));
		float flicker = 0.85 + 0.15 * sin(TIME * (2.0 + hash21(cell) * 6.0) + cell.x);
		float vertical = 1.0 - abs(world_normal.y);
		alb = mix(alb, ink_color.rgb * 1.5, frame * vertical * window_amount * (1.0 - lit));
		emis += window_color.rgb * frame * lit * vertical * window_amount * 2.2 * flicker;
	}

	// fresnel-based inner ink contour (good on round character parts)
	if (fresnel_ink > 0.0) {
		float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float ink_edge = smoothstep(1.0 - fresnel_ink, 1.0 - fresnel_ink + 0.04, fres);
		alb = mix(alb, ink_color.rgb, ink_edge);
	}

	ALBEDO = alb;
	ROUGHNESS = mix(roughness_value, 0.04, wetness);
	METALLIC = 0.0;
	SPECULAR = mix(0.3, 0.9, wetness);
	EMISSION = emis + flash_color.rgb * flash_amount * 2.5;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float v = clamp(ndl, 0.0, 1.0) * ATTENUATION;

	float lit_m = smoothstep(band_lit - band_softness, band_lit + band_softness, v);
	float mid_m = smoothstep(band_shadow - band_softness, band_shadow + band_softness, v);

	// tone: deep ink shadow (ambient only) -> mid-tone -> fully lit
	float tone = mix(0.0, mix(mid_tone, 1.0, lit_m), mid_m);

	// Ben-Day dots creep into the mid-tone as it approaches deep shadow,
	// and a lighter dot field sits right at the lit/mid border.
	float t = clamp((band_lit - v) / max(band_lit - band_shadow, 0.001), 0.0, 1.0);
	float dots = halftone(FRAGCOORD.xy, t * halftone_strength) * (1.0 - lit_m) * mid_m;
	tone = mix(tone, 0.0, dots);
	float border = (1.0 - abs(lit_m * 2.0 - 1.0));
	float border_dots = halftone(FRAGCOORD.xy + 3.0, 0.35 * halftone_strength) * border;
	tone = mix(tone, mid_tone, border_dots);

	vec3 tint = mix(shade_color.rgb, vec3(1.0), lit_m);
	vec3 lc = LIGHT_COLOR * light_gain;
	DIFFUSE_LIGHT += lc * tint * tone;

	// toon specular blob + metallic sheen band
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float spec_edge = 1.0 - specular_size * 0.12;
	float spec = smoothstep(spec_edge - 0.004, spec_edge + 0.004, nh) * lit_m;
	float sheen = smoothstep(0.80, 0.83, nh) * (1.0 - smoothstep(0.90, 0.93, nh)) * metallic_sheen;
	SPECULAR_LIGHT += lc * (spec * specular_strength + sheen * 0.6) * ATTENUATION;

	// hard rim highlight on silhouettes facing the light
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim_m = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.03, rim);
	float rim_light = rim_m * smoothstep(-0.1, 0.15, ndl) * ATTENUATION;
	SPECULAR_LIGHT += rim_color.rgb * lc * rim_light * rim_strength * 0.5;
}
