// FALLEN TITANS - Comic sky / backdrop panels.
// Posterized gradient, banded cel clouds, halftone sky dots, stars, a big
// comic moon and a lightning flash uniform driven by the stage script.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform vec4 top_color : source_color = vec4(0.12, 0.08, 0.25, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.95, 0.45, 0.2, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.3, 0.1, 0.15, 1.0);
uniform float horizon : hint_range(0.0, 1.0) = 0.35;
uniform float gradient_steps = 6.0;
uniform float halftone_scale = 9.0;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.35;
uniform vec4 cloud_color : source_color = vec4(0.25, 0.15, 0.3, 1.0);
uniform vec4 cloud_light : source_color = vec4(0.9, 0.5, 0.4, 1.0);
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.5;
uniform float cloud_scale = 3.0;
uniform float cloud_speed = 0.02;
uniform float cloud_height = 0.55;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float moon_radius = 0.0;
uniform vec2 moon_pos = vec2(0.7, 0.3);
uniform vec4 moon_color : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.02, 0.05, 1.0);
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.85, 0.9, 1.0, 1.0);
uniform float brightness = 1.0;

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
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.02; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;
	vec3 col;
	if (y > horizon) {
		float t = (y - horizon) / max(1.0 - horizon, 0.001);
		t = floor(t * gradient_steps) / gradient_steps;
		col = mix(horizon_color.rgb, top_color.rgb, t);
	} else {
		float t = y / max(horizon, 0.001);
		t = floor(t * gradient_steps) / gradient_steps;
		col = mix(bottom_color.rgb, horizon_color.rgb, t);
	}

	// halftone dots denser toward the top of the sky
	vec2 hp = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * (FRAGCOORD.xy / halftone_scale);
	float hd = length(fract(hp) - 0.5);
	float cov = clamp((y - horizon) * 1.4, 0.0, 1.0) * halftone_strength;
	col = mix(col, col * 0.72, 1.0 - step(sqrt(cov) * 0.72, hd));

	// stars
	if (stars > 0.0) {
		vec2 sp = uv * vec2(160.0, 90.0);
		float s = step(0.996, hash(floor(sp)));
		float tw = 0.6 + 0.4 * sin(TIME * 3.0 + hash(floor(sp)) * 20.0);
		col += vec3(s * tw * stars) * step(horizon, y);
	}

	// moon with crater ink
	if (moon_radius > 0.0) {
		vec2 mp = (uv - moon_pos) * vec2(2.0, 1.0);
		float md = length(mp);
		float moon = 1.0 - smoothstep(moon_radius - 0.003, moon_radius, md);
		float halo = (1.0 - smoothstep(moon_radius, moon_radius * 1.6, md)) * 0.35;
		float crater = step(0.62, fbm(mp * 18.0 + 3.0));
		vec3 mcol = mix(moon_color.rgb, moon_color.rgb * 0.78, crater);
		float rim_ink = smoothstep(moon_radius - 0.012, moon_radius - 0.004, md) * moon;
		mcol = mix(mcol, ink_color.rgb, rim_ink);
		col = mix(col, moon_color.rgb, halo);
		col = mix(col, mcol, moon);
	}

	// banded cel clouds
	if (cloud_amount > 0.0) {
		vec2 cp = vec2(uv.x * cloud_scale + TIME * cloud_speed, uv.y * cloud_scale * 2.2);
		float n = fbm(cp);
		float band_mask = 1.0 - smoothstep(0.0, 0.35, abs(y - cloud_height));
		float c = n * band_mask * 1.4 * cloud_amount;
		float body = step(0.45, c);
		float lit = step(0.62, c + (fbm(cp + vec2(0.0, 0.15)) - n) * 2.0);
		float edge = step(0.41, c) - body;
		col = mix(col, cloud_color.rgb, body);
		col = mix(col, cloud_light.rgb, body * lit * 0.7);
		col = mix(col, ink_color.rgb, edge * 0.8);
	}

	col = mix(col, flash_color.rgb * 1.6, flash);
	ALBEDO = col * brightness;
}
