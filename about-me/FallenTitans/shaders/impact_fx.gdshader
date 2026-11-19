// FALLEN TITANS - Anime impact effects drawn procedurally on a camera-facing
// quad: sharp starburst flash, clean shockwave ring, crescent slash arc and
// soft glow disc. Additive, unshaded, HDR (feeds the glow/bloom pass).
//   mode 0 = starburst   1 = ring   2 = slash arc   3 = glow disc
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform int mode = 0;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity = 3.0;
uniform float alpha : hint_range(0.0, 1.0) = 1.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin = 0.0;
uniform float points = 4.0;
uniform float thickness = 0.06;
uniform bool billboard = true;
uniform float seed = 0.0;

float hash(float n) { return fract(sin(n * 91.345 + seed * 13.1) * 43758.5453); }

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	}
	float c = cos(spin);
	float s = sin(spin);
	VERTEX.xy = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float v = 0.0;
	float core = 0.0;
	if (mode == 0) {
		// main star: sharp tapered points + thin secondary rays
		float star = pow(abs(cos(a * points * 0.5)), 18.0);
		float len_main = mix(0.35, 1.0, star);
		float main_s = 1.0 - smoothstep(len_main * 0.15, len_main, r);
		main_s *= mix(0.25, 1.0, star);
		float idx = floor((a + 3.14159) / 6.28318 * 24.0);
		float ray_len = 0.45 + hash(idx) * 0.55;
		float ray = step(0.88, fract((a + 3.14159) / 6.28318 * 24.0 + 0.06)) * (1.0 - smoothstep(0.0, ray_len, r));
		v = max(main_s, ray * 0.7);
		core = 1.0 - smoothstep(0.0, 0.22, r);
	} else if (mode == 1) {
		float rr = mix(0.15, 0.95, progress);
		float t = thickness * (1.0 - progress * 0.6);
		v = 1.0 - smoothstep(0.0, t, abs(r - rr));
		v += (1.0 - smoothstep(0.0, t * 0.35, abs(r - rr * 0.82))) * 0.5;
		v *= step(r, 1.0);
	} else if (mode == 2) {
		// crescent slash: thick in the middle, tapering to both tips, revealed by progress
		float ang = (a + 3.14159) / 6.28318;
		float span = clamp(progress * 1.4, 0.0, 1.0);
		float along = (ang - 0.1) / 0.55;
		float inside = step(0.0, along) * step(along, span);
		float taper = sin(clamp(along, 0.0, 1.0) * 3.14159);
		float rr2 = 0.78;
		float w = thickness * 1.6 * taper;
		v = (1.0 - smoothstep(w * 0.4, w, abs(r - rr2))) * inside;
		core = (1.0 - smoothstep(0.0, w * 0.35, abs(r - rr2))) * inside;
	} else {
		v = pow(1.0 - clamp(r, 0.0, 1.0), 2.2);
		core = pow(1.0 - clamp(r, 0.0, 1.0), 6.0);
	}
	vec3 col = color.rgb * v + core_color.rgb * core;
	ALBEDO = col * intensity * alpha;
}
