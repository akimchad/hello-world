// FALLEN TITANS - Additive glow particle (flames, embers, sparks, spray glints)
// for CPUParticles3D. shape 0 = round glow dot, 1 = licking flame tongue
// (teardrop with noisy edges that narrows over the particle's life).
// Particle COLOR (color_ramp) drives the tint; intensity pushes it into bloom.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float intensity = 2.0;
uniform float shape = 0.0;
uniform vec4 core_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float core_amount : hint_range(0.0, 1.0) = 0.5;
uniform float stretch = 1.0;
uniform float flash = 0.0;

varying float v_seed;
varying float v_age;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s * stretch, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	v_seed = fract(float(INSTANCE_ID) * 0.618 + INSTANCE_CUSTOM.z);
	v_age = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 c = UV - 0.5;
	float a;
	float coremask;
	if (shape < 0.5) {
		float r = length(c) * 2.0;
		a = pow(clamp(1.0 - r, 0.0, 1.0), 1.6);
		coremask = 1.0 - smoothstep(0.0, 0.35, r);
	} else {
		// flame tongue: wide round base at the bottom, licking tip at the top
		float yy = 1.0 - UV.y;
		float n = noise(vec2(UV.x * 3.0 + v_seed * 10.0, yy * 2.5 - TIME * 4.0));
		float w = mix(0.42, 0.02, pow(yy, 0.8)) * (0.8 + n * 0.5);
		float dx = abs(c.x + (n - 0.5) * 0.25 * yy);
		a = (1.0 - smoothstep(w * 0.6, w, dx)) * smoothstep(0.0, 0.12, yy) * (1.0 - smoothstep(0.85, 1.0, yy));
		coremask = (1.0 - smoothstep(w * 0.15, w * 0.55, dx)) * (1.0 - smoothstep(0.1, 0.55, yy));
	}
	vec3 col = mix(COLOR.rgb, core_color.rgb, coremask * core_amount);
	ALBEDO = col * a * COLOR.a * intensity * (1.0 + flash);
}
