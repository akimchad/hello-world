// FALLEN TITANS - Inked smoke / dark energy (Amaterasu flames, Kamui voids,
// hell-smoke, dust clouds). Alpha-blended with posterized noise and a hard
// ink edge so it reads like a printed comic panel.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 smoke_color : source_color = vec4(0.06, 0.04, 0.08, 1.0);
uniform vec4 edge_color : source_color = vec4(0.6, 0.1, 0.9, 1.0);
uniform float edge_glow = 1.5;
uniform float alpha : hint_range(0.0, 1.0) = 0.9;
uniform float noise_scale = 3.0;
uniform float speed = 1.2;
uniform float swirl = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = UV - 0.5;
	float ang = atan(uv.y, uv.x) + swirl * TIME * 2.0 + length(uv) * swirl * 6.0;
	vec2 suv = vec2(cos(ang), sin(ang)) * length(uv) + 0.5;
	vec2 p = mix(UV, suv, clamp(swirl, 0.0, 1.0)) * noise_scale + vec2(0.0, -TIME * speed);
	float n = fbm(p);
	float facing = abs(dot(NORMAL, VIEW));
	float mask = n * (0.6 + facing * 0.6);
	float body = step(0.42, mask);
	float edge = step(0.36, mask) - body;
	if (body + edge < 0.5) {
		discard;
	}
	vec3 col = smoke_color.rgb * body + edge_color.rgb * edge * edge_glow;
	ALBEDO = col;
	ALPHA = alpha;
}
