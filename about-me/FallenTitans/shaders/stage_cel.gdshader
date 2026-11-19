// FALLEN TITANS - Stage cel shader (anime / inked 2.5D look).
// Crisp 3-tone cel ramp with a cool shadow tint, painterly world-space albedo
// breakup (no flat plastic surfaces), optional rock strata, thin ink cracks,
// moss on up-facing faces, water grime near the base, procedural micro-bump,
// atmospheric haze, a fight-plane focus darkening for floors and a lightning
// "flash" uniform driven by StageBase. Pair with stage_ink.gdshader.
shader_type spatial;
render_mode depth_draw_opaque, cull_back;

group_uniforms Base;
uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.52, 1.0);
uniform vec4 shade_color : source_color = vec4(0.42, 0.46, 0.66, 1.0);
uniform vec4 ink_color : source_color = vec4(0.02, 0.02, 0.035, 1.0);

group_uniforms Toon_Ramp;
uniform float band_lit : hint_range(0.0, 1.0) = 0.38;
uniform float band_shadow : hint_range(0.0, 1.0) = 0.08;
uniform float band_soft : hint_range(0.0, 0.3) = 0.03;
uniform float mid_tone : hint_range(0.0, 1.0) = 0.45;
uniform float light_gain = 1.0;

group_uniforms Surface_Detail;
uniform float noise_scale = 0.6;
uniform float noise_amount : hint_range(0.0, 1.0) = 0.22;
uniform float bump_amount : hint_range(0.0, 2.0) = 0.0;
uniform float bump_scale = 1.4;
uniform float strata_amount : hint_range(0.0, 1.0) = 0.0;
uniform float strata_scale = 0.7;
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;
uniform float crack_scale = 0.5;
uniform float crack_width = 0.035;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 moss_color : source_color = vec4(0.18, 0.3, 0.16, 1.0);
uniform float grime_amount : hint_range(0.0, 1.0) = 0.0;
uniform float grime_y0 = -1.0;
uniform float grime_y1 = 2.0;
uniform vec4 grime_color : source_color = vec4(0.08, 0.1, 0.12, 1.0);

group_uniforms Composition;
uniform float focus_dark : hint_range(0.0, 1.0) = 0.0;
uniform float focus_z = 0.0;
uniform float focus_width = 3.0;
uniform vec4 haze_color : source_color = vec4(0.3, 0.38, 0.45, 1.0);
uniform float haze_density = 0.0;
uniform float haze_start = 10.0;
uniform float haze_max : hint_range(0.0, 1.0) = 0.85;

group_uniforms Highlights;
uniform float rim_strength = 0.4;
uniform vec4 rim_color : source_color = vec4(1.0, 0.9, 0.8, 1.0);
uniform float rim_width : hint_range(0.0, 1.0) = 0.3;
uniform float specular_strength = 0.0;
uniform float specular_size : hint_range(0.0, 1.0) = 0.2;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

group_uniforms Emission_And_Flash;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength = 0.0;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float flash_gain = 0.35;

varying vec3 world_pos;
varying vec3 world_nrm;
varying vec3 geo_n;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x),
				mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x),
				mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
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
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_nrm);
	geo_n = NORMAL;
	vec3 alb = base_color.rgb * COLOR.rgb;

	// painterly value breakup: two scales of soft noise, slightly posterized
	if (noise_amount > 0.0) {
		float n = fbm3(world_pos * noise_scale);
		float n2 = noise3(world_pos * noise_scale * 5.0);
		float v = (n - 0.5) * 1.6 + (n2 - 0.5) * 0.5;
		v = mix(v, floor(v * 4.0 + 0.5) / 4.0, 0.35);
		alb *= 1.0 + v * noise_amount;
		// hue drift toward the shade tint in the low spots
		alb = mix(alb, alb * shade_color.rgb * 1.4, clamp(-v, 0.0, 1.0) * noise_amount * 0.5);
	}

	// sedimentary rock layers, warped
	if (strata_amount > 0.0) {
		float warp = fbm3(world_pos * vec3(0.12, 0.05, 0.12)) * 3.0;
		float s = world_pos.y * strata_scale + warp;
		float layer = floor(s);
		float f = fract(s);
		alb *= 1.0 + (hash21(vec2(layer, 3.1)) - 0.5) * 0.35 * strata_amount;
		float line = 1.0 - smoothstep(0.0, 0.05 + fwidth(s) * 1.5, f);
		alb = mix(alb, ink_color.rgb, line * 0.55 * strata_amount * (1.0 - abs(wn.y)));
	}

	// thin ink cracks on the dominant projection plane
	if (crack_amount > 0.0) {
		vec3 an = abs(wn);
		vec2 cp = an.y > max(an.x, an.z) ? world_pos.xz : (an.x > an.z ? world_pos.zy : world_pos.xy);
		vec2 q = cp * crack_scale + vec2(fbm3(world_pos * 0.9) * 0.6);
		float e = voronoi_edge(q);
		float aa = fwidth(e) * 1.2;
		float crack = 1.0 - smoothstep(crack_width, crack_width + aa, e);
		// break the network up so it doesn't read as a tiled grid
		crack *= smoothstep(0.35, 0.55, noise3(world_pos * crack_scale * 0.7 + 4.0));
		alb = mix(alb, ink_color.rgb, crack * crack_amount);
	}

	// moss / lichen on up-facing surfaces
	if (moss_amount > 0.0) {
		float up = smoothstep(0.35, 0.8, wn.y);
		float mn = fbm3(world_pos * 1.3 + 11.0);
		float m = smoothstep(0.55 - moss_amount * 0.35, 0.62 - moss_amount * 0.35, mn) * up;
		alb = mix(alb, moss_color.rgb * (0.85 + mn * 0.3), m);
	}

	// water grime / ambient-occlusion darkening toward the base
	if (grime_amount > 0.0) {
		float g = 1.0 - smoothstep(grime_y0, grime_y1, world_pos.y + (noise3(world_pos * vec3(2.0, 0.4, 2.0)) - 0.5) * 0.8);
		alb = mix(alb, grime_color.rgb, g * grime_amount);
	}

	// darken away from the fight plane so the fighters sit in a pool of light
	if (focus_dark > 0.0) {
		float fz = smoothstep(focus_width, focus_width * 3.2, abs(world_pos.z - focus_z));
		alb *= 1.0 - fz * focus_dark;
	}

	// micro-bump from a 3D noise gradient (world space, tangent-free)
	if (bump_amount > 0.0) {
		vec3 bp = world_pos * bump_scale;
		float e = 0.12;
		float h0 = noise3(bp);
		vec3 g = vec3(noise3(bp + vec3(e, 0, 0)) - h0, noise3(bp + vec3(0, e, 0)) - h0, noise3(bp + vec3(0, 0, e)) - h0) / e;
		g -= wn * dot(g, wn);
		wn = normalize(wn - g * bump_amount * 0.25);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}

	float haze = 0.0;
	if (haze_density > 0.0) {
		float d = length(world_pos - CAMERA_POSITION_WORLD);
		haze = min(1.0 - exp(-max(d - haze_start, 0.0) * haze_density), haze_max);
	}

	ALBEDO = alb * (1.0 - haze);
	ROUGHNESS = mix(roughness_value, 0.08, wetness);
	METALLIC = 0.0;
	SPECULAR = mix(0.25, 0.7, wetness);
	EMISSION = emission_color.rgb * emission_strength + haze_color.rgb * haze
		+ flash_color.rgb * flash * flash_gain * (1.0 - haze * 0.5);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float v = clamp(ndl, 0.0, 1.0) * ATTENUATION;
	float lit_m = smoothstep(band_lit - band_soft, band_lit + band_soft, v);
	float mid_m = smoothstep(band_shadow - band_soft, band_shadow + band_soft, v);
	float tone = mix(0.0, mix(mid_tone, 1.0, lit_m), mid_m);
	vec3 tint = mix(shade_color.rgb, vec3(1.0), lit_m);
	vec3 lc = LIGHT_COLOR * light_gain;
	DIFFUSE_LIGHT += lc * tint * tone;

	if (specular_strength > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float edge = 1.0 - specular_size * 0.12;
		float spec = smoothstep(edge - 0.004, edge + 0.004, nh) * lit_m;
		SPECULAR_LIGHT += lc * spec * specular_strength * ATTENUATION;
	}

	if (rim_strength > 0.0) {
		// rim from the smooth geometric normal so bump noise can't speckle it
		vec3 gn = normalize(geo_n);
		float rim = 1.0 - clamp(dot(gn, VIEW), 0.0, 1.0);
		float rim_m = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.04, rim);
		float rim_l = rim_m * smoothstep(-0.05, 0.2, dot(gn, LIGHT)) * ATTENUATION;
		SPECULAR_LIGHT += rim_color.rgb * lc * rim_l * rim_strength * 0.5;
	}
}
