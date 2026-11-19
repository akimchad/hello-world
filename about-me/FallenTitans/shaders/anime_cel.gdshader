// FALLEN TITANS - Anime cel shader for fighters (Guilty Gear / FighterZ style).
// Characters are lit by their own art-directed "virtual key light" so they
// read the same on every stage: a crisp 2-tone light/shadow split with a
// saturated shadow tint, a darker core shadow, soft top-down costume gradient,
// sharp specular, an anime hair "angel ring" and a bright colored rim light.
// Real stage lights only add a small tinted contribution (light_gain) so the
// fighter still sits in the environment (and receives cast shadows).
// Pair with comic_outline.gdshader (thin width) as next_pass for keyframe ink.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;

group_uniforms Base;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool use_vertex_color = true;
uniform vec4 shadow_tint : source_color = vec4(0.58, 0.5, 0.78, 1.0);
uniform float core_shadow = 0.72;

group_uniforms Virtual_Key_Light;
uniform vec3 key_dir = vec3(-0.5, 0.72, 0.55);
uniform float shadow_threshold = 0.18;
uniform float shadow_softness = 0.012;
uniform float core_threshold = -0.5;
uniform float gradient_strength = 0.16;
uniform float self_light = 1.15;
uniform float saturation = 1.2;
uniform float light_gain = 0.3;

group_uniforms Highlights;
uniform vec4 rim_color : source_color = vec4(0.35, 0.9, 1.0, 1.0);
uniform float rim_strength = 1.4;
uniform float rim_width = 0.3;
uniform vec3 rim_dir = vec3(0.8, 0.4, -0.35);
uniform vec4 rim2_color : source_color = vec4(1.0, 0.4, 0.75, 1.0);
uniform float rim2_strength = 0.45;
uniform float spec_strength = 0.0;
uniform float spec_size = 0.06;
uniform vec4 spec_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float hair_band = 0.0;
uniform float halftone_strength = 0.0;

group_uniforms Emission_And_Flash;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength = 0.0;
uniform float flash_amount = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);

varying vec3 w_pos;
varying vec3 w_norm;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 albedo = base_color.rgb;
	if (use_vertex_color) {
		// vertex colors are authored in sRGB: convert to linear like source_color uniforms
		vec3 vc = COLOR.rgb;
		albedo *= vc * (vc * (vc * 0.305306011 + 0.682171111) + 0.012522878);
	}
	vec3 N = normalize(w_norm);
	vec3 V = normalize(CAMERA_POSITION_WORLD - w_pos);
	// winding-independent: always shade the side facing the camera
	if (dot(N, V) < -0.2) {
		N = -N;
	}
	vec3 L = normalize(key_dir);
	float ndl = dot(N, L);

	// crisp 2-tone + core shadow
	float lit = smoothstep(shadow_threshold - shadow_softness, shadow_threshold + shadow_softness, ndl);
	float core = smoothstep(core_threshold - 0.02, core_threshold + 0.02, ndl);
	vec3 shade = albedo * shadow_tint.rgb;
	vec3 col = mix(mix(shade * core_shadow, shade, core), albedo, lit);

	// soft top-down gradient across costume and skin
	col *= mix(1.0 - gradient_strength, 1.0 + gradient_strength * 0.35, N.y * 0.5 + 0.5);

	// optional subtle halftone inside the shadow side
	if (halftone_strength > 0.0) {
		vec2 hp = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * (FRAGCOORD.xy / 4.5);
		float hd = length(fract(hp) - 0.5);
		float dots = 1.0 - step(0.3, hd);
		col = mix(col, col * 0.8, dots * (1.0 - lit) * halftone_strength);
	}

	// sharp specular blob
	vec3 H = normalize(L + V);
	float sp = smoothstep(1.0 - spec_size - 0.008, 1.0 - spec_size + 0.008, dot(N, H)) * lit;
	col += spec_color.rgb * sp * spec_strength;

	// anime hair "angel ring"
	if (hair_band > 0.0) {
		float ring = smoothstep(0.45, 0.52, N.y) * (1.0 - smoothstep(0.7, 0.77, N.y)) * smoothstep(0.25, 0.45, dot(N, V));
		col = mix(col, col * 1.45 + vec3(0.06), ring * hair_band * lit);
	}

	// bright colored rim lights (two sides)
	float fres = 1.0 - clamp(dot(N, V), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.035, fres);
	float side1 = smoothstep(0.0, 0.3, dot(N, normalize(rim_dir)));
	vec3 r2dir = normalize(vec3(-rim_dir.x, rim_dir.y * 0.3, rim_dir.z));
	float side2 = smoothstep(0.1, 0.4, dot(N, r2dir));
	vec3 rim_c = rim_color.rgb * rim * side1 * rim_strength + rim2_color.rgb * rim * side2 * rim2_strength;

	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = max(mix(vec3(lum), col, saturation), vec3(0.0));
	ALBEDO = albedo * light_gain;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = col * self_light + rim_c + emission_color.rgb * emission_strength + flash_color.rgb * flash_amount * 2.2;
}

void light() {
	// small, hard-edged contribution from the real stage lights (incl. cast shadows)
	float ndl = dot(NORMAL, LIGHT);
	float l = smoothstep(0.05, 0.12, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * l;
}
