// FALLEN TITANS - Procedural gothic stone / ashlar brick + marble tile shader.
// Pattern comes from world position on the dominant projection plane, so any
// box, column or arch block gets continuous coursed masonry:
//   * running-bond ashlar with per-course random block widths
//   * per-block colour / value variation + fine stone grain
//   * recessed mortar lines (anti-aliased, world-unit width)
//   * beveled block edges: the normal is tilted toward each block's nearest
//     edge (procedural bevel normal map) + per-block face tilt and grain bump,
//     so cel bands break across every block like hand-inked masonry
//   * chipped corners, soot / damp grime toward the floor
//   * floor faces switch to large polished tiles (optional checker + veins)
// Lighting is the same crisp cel ramp as the rest of the stage set.
// Pair with stage_ink.gdshader (or ComicMat.outline) as next_pass.
shader_type spatial;
render_mode depth_draw_opaque, cull_back;

group_uniforms Colors;
uniform vec4 base_color : source_color = vec4(0.36, 0.34, 0.4, 1.0);
uniform vec4 alt_color : source_color = vec4(0.3, 0.3, 0.27, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.07, 0.065, 0.08, 1.0);
uniform vec4 shade_color : source_color = vec4(0.4, 0.42, 0.62, 1.0);
uniform vec4 ink_color : source_color = vec4(0.015, 0.012, 0.025, 1.0);
uniform float color_variation : hint_range(0.0, 1.0) = 0.45;
uniform float value_variation : hint_range(0.0, 1.0) = 0.22;
uniform float grain_amount : hint_range(0.0, 1.0) = 0.2;

group_uniforms Pattern;
// wall blocks (width, height) in metres
uniform vec2 brick_size = vec2(1.1, 0.42);
// floor / top-face tiles (x, z) in metres
uniform vec2 tile_size = vec2(2.0, 2.0);
uniform float row_offset : hint_range(0.0, 1.0) = 0.5;
uniform float irregularity : hint_range(0.0, 1.0) = 0.35;
uniform float mortar_width = 0.03;
uniform float tile_grout = 0.012;
uniform vec3 pattern_offset = vec3(0.0);

group_uniforms Bevel;
uniform float bevel_width = 0.07;
uniform float bevel_strength : hint_range(0.0, 3.0) = 1.1;
uniform float face_tilt : hint_range(0.0, 1.0) = 0.12;
uniform float grain_bump : hint_range(0.0, 1.0) = 0.25;
uniform float chip_amount : hint_range(0.0, 1.0) = 0.35;

group_uniforms Floor_Tiles;
uniform float checker_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 checker_color : source_color = vec4(0.05, 0.12, 0.09, 1.0);
uniform float vein_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vein_color : source_color = vec4(0.75, 0.75, 0.7, 1.0);
uniform float floor_roughness : hint_range(0.0, 1.0) = 0.35;

group_uniforms Grime;
uniform float grime_amount : hint_range(0.0, 1.0) = 0.35;
uniform float grime_height = 2.2;
uniform vec4 grime_color : source_color = vec4(0.06, 0.06, 0.08, 1.0);
uniform float top_soot : hint_range(0.0, 1.0) = 0.0;
uniform float soot_start = 7.0;

group_uniforms Toon_Ramp;
uniform float band_lit : hint_range(0.0, 1.0) = 0.38;
uniform float band_shadow : hint_range(0.0, 1.0) = 0.08;
uniform float band_soft : hint_range(0.0, 0.3) = 0.03;
uniform float mid_tone : hint_range(0.0, 1.0) = 0.45;
uniform float light_gain = 1.0;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.0;
uniform float halftone_scale = 5.0;

group_uniforms Highlights;
uniform float rim_strength = 0.25;
uniform vec4 rim_color : source_color = vec4(0.85, 0.9, 1.0, 1.0);
uniform float rim_width : hint_range(0.0, 1.0) = 0.25;
uniform float specular_strength = 0.0;
uniform float specular_size : hint_range(0.0, 1.0) = 0.2;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;

group_uniforms Flash;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float flash_gain = 0.3;

varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.07 + vec2(5.3, 1.9);
		a *= 0.5;
	}
	return v;
}

float halftone(vec2 fragcoord, float coverage) {
	vec2 p = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * (fragcoord / max(halftone_scale, 1.0));
	float d = length(fract(p) - 0.5);
	float r = sqrt(clamp(coverage, 0.0, 1.0)) * 0.72;
	return 1.0 - smoothstep(r - 0.07, r + 0.07, d);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_nrm);
	vec3 an = abs(wn);
	vec3 wp = world_pos + pattern_offset;
	bool is_floor = an.y > max(an.x, an.z);

	// projection plane + its world-space axes
	vec2 p;
	vec3 ax_u;
	vec3 ax_v;
	vec2 cell_size;
	if (is_floor) {
		p = wp.xz;
		ax_u = vec3(1.0, 0.0, 0.0);
		ax_v = vec3(0.0, 0.0, 1.0);
		cell_size = tile_size;
	} else if (an.x > an.z) {
		p = wp.zy;
		ax_u = vec3(0.0, 0.0, 1.0);
		ax_v = vec3(0.0, 1.0, 0.0);
		cell_size = brick_size;
	} else {
		p = wp.xy;
		ax_u = vec3(1.0, 0.0, 0.0);
		ax_v = vec3(0.0, 1.0, 0.0);
		cell_size = brick_size;
	}

	// coursed ashlar: each course gets its own block width + offset
	float row = floor(p.y / cell_size.y);
	float rh = hash21(vec2(row, 7.3));
	float bw = cell_size.x;
	float shift = 0.0;
	if (!is_floor) {
		bw = cell_size.x * (1.0 + (rh - 0.5) * irregularity * 1.2);
		shift = mod(row, 2.0) * row_offset + rh * irregularity;
	}
	float u = p.x / bw + shift;
	float col = floor(u);
	vec2 f = vec2(fract(u), fract(p.y / cell_size.y));
	vec2 cid = vec2(col, row);
	float h1 = hash21(cid + 0.37);
	float h2 = hash21(cid * 1.91 + 3.7);
	float h3 = hash21(cid * 0.73 + 11.1);

	// distance to the block edge in metres
	float dx_l = f.x * bw;
	float dx_r = (1.0 - f.x) * bw;
	float dy_b = f.y * cell_size.y;
	float dy_t = (1.0 - f.y) * cell_size.y;
	float dx = min(dx_l, dx_r);
	float dy = min(dy_b, dy_t);
	float edge = min(dx, dy);
	float mw = is_floor ? tile_grout : mortar_width;
	// chipped corners: a few blocks lose a rounded bite at one corner
	float corner = length(vec2(dx, dy));
	float chip = step(1.0 - chip_amount * 0.6, h3) * (1.0 - smoothstep(0.08, 0.16 + h2 * 0.08, corner));
	float aa = max(fwidth(edge), 0.0008) * 1.2;
	float mortar = 1.0 - smoothstep(mw - aa, mw + aa, edge);
	mortar = max(mortar, chip * 0.85);

	// --- albedo
	vec3 alb = mix(base_color.rgb, alt_color.rgb, h1 * color_variation);
	alb *= 1.0 + (h2 - 0.5) * 2.0 * value_variation;
	float grain = fbm2(p * 3.1 + cid * 3.7);
	float fine = noise2(p * 23.0 + cid * 1.3);
	alb *= 1.0 + ((grain - 0.5) * 1.2 + (fine - 0.5) * 0.4) * grain_amount;
	if (is_floor) {
		float chk = mod(cid.x + cid.y, 2.0);
		alb = mix(alb, checker_color.rgb * (0.9 + h2 * 0.2), chk * checker_amount);
		if (vein_amount > 0.0) {
			float vn = fbm2(p * 0.9 + cid * 5.1);
			float vline = 1.0 - smoothstep(0.0, 0.025 + fwidth(vn) * 1.5, abs(vn - 0.5));
			alb = mix(alb, vein_color.rgb * mix(1.0, 0.45, chk * checker_amount), vline * vein_amount);
		}
	}
	// soft inner edge darkening (worn arrises collect dirt)
	float inner = 1.0 - smoothstep(mw, mw + bevel_width * 1.6, edge);
	alb *= 1.0 - inner * 0.18;
	alb = mix(alb, mortar_color.rgb, mortar);
	if (!is_floor && grime_amount > 0.0) {
		float g = 1.0 - smoothstep(0.0, grime_height, world_pos.y + (noise2(p * vec2(1.5, 0.3)) - 0.5) * 1.2);
		alb = mix(alb, grime_color.rgb, g * grime_amount);
	}
	if (!is_floor && top_soot > 0.0) {
		float s = smoothstep(soot_start, soot_start + 5.0, world_pos.y + (noise2(p * 0.4) - 0.5) * 2.0);
		alb = mix(alb, grime_color.rgb, s * top_soot);
	}

	// --- procedural bevel normal
	vec3 tilt = vec3(0.0);
	float bev = (1.0 - smoothstep(mw, mw + bevel_width, edge)) * (1.0 - mortar);
	if (dx < dy) {
		tilt += ax_u * (dx_l < dx_r ? -1.0 : 1.0) * bev;
	} else {
		tilt += ax_v * (dy_b < dy_t ? -1.0 : 1.0) * bev;
	}
	tilt *= bevel_strength;
	// rough-hewn faces: each block leans a little + grain bump
	tilt += (ax_u * (h1 - 0.5) + ax_v * (h3 - 0.5)) * face_tilt * 2.0;
	float ge = 0.04;
	float g0 = fbm2(p * 2.3 + cid);
	vec2 gg = vec2(fbm2((p + vec2(ge, 0.0)) * 2.3 + cid) - g0, fbm2((p + vec2(0.0, ge)) * 2.3 + cid) - g0) / ge;
	tilt += (ax_u * gg.x + ax_v * gg.y) * grain_bump * 0.12 * (1.0 - mortar);
	wn = normalize(wn + tilt);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	ALBEDO = alb * COLOR.rgb;
	ROUGHNESS = is_floor ? mix(floor_roughness, 0.9, mortar) : roughness_value;
	METALLIC = 0.0;
	SPECULAR = is_floor ? 0.55 : 0.3;
	EMISSION = flash_color.rgb * flash * flash_gain;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float v = clamp(ndl, 0.0, 1.0) * ATTENUATION;
	float lit_m = smoothstep(band_lit - band_soft, band_lit + band_soft, v);
	float mid_m = smoothstep(band_shadow - band_soft, band_shadow + band_soft, v);
	float tone = mix(0.0, mix(mid_tone, 1.0, lit_m), mid_m);
	if (halftone_strength > 0.0) {
		float t = clamp((band_lit - v) / max(band_lit - band_shadow, 0.001), 0.0, 1.0);
		float dots = halftone(FRAGCOORD.xy, t * halftone_strength) * (1.0 - lit_m) * mid_m;
		tone = mix(tone, tone * 0.5, dots);
	}
	vec3 tint = mix(shade_color.rgb, vec3(1.0), lit_m);
	vec3 lc = LIGHT_COLOR * light_gain;
	DIFFUSE_LIGHT += lc * tint * tone;

	if (specular_strength > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float e = 1.0 - specular_size * 0.12;
		SPECULAR_LIGHT += lc * smoothstep(e - 0.004, e + 0.004, nh) * lit_m * specular_strength * ATTENUATION;
	}
	if (rim_strength > 0.0) {
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float rim_m = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.04, rim);
		SPECULAR_LIGHT += rim_color.rgb * lc * rim_m * smoothstep(-0.05, 0.2, ndl) * ATTENUATION * rim_strength * 0.5;
	}
}
