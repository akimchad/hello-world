// FALLEN TITANS - Cinematic cel sky backdrop (storm dusk / night storm).
// Smooth graded sky, a glowing light break (sun / moon behind clouds) with
// crepuscular rays, domain-warped storm clouds shaded in crisp anime cel tones
// (dark bellies, mid body, light-catching rims toward the glow, thin ink-dark
// edges) and lightning: "flash" (driven by StageBase) whitens the sky while
// flash_pos lights the cloud interiors around the strike.
// Put it on a big QuadMesh far behind the set.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;

group_uniforms Gradient;
uniform vec4 top_color : source_color = vec4(0.03, 0.05, 0.1, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.35, 0.3, 0.38, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.08, 0.1, 0.13, 1.0);
uniform float horizon : hint_range(0.0, 1.0) = 0.4;
uniform float horizon_sharpness = 2.2;

group_uniforms Glow;
uniform vec2 glow_pos = vec2(0.5, 0.42);
uniform vec4 glow_color : source_color = vec4(1.0, 0.55, 0.3, 1.0);
uniform float glow_core = 0.025;
uniform float glow_radius = 0.35;
uniform float glow_strength = 1.0;
uniform float ray_strength : hint_range(0.0, 1.0) = 0.35;
uniform float ray_count = 26.0;
uniform float aspect = 2.0;

group_uniforms Clouds;
uniform vec4 cloud_dark : source_color = vec4(0.06, 0.07, 0.11, 1.0);
uniform vec4 cloud_mid : source_color = vec4(0.16, 0.17, 0.24, 1.0);
uniform vec4 cloud_lit : source_color = vec4(0.75, 0.5, 0.42, 1.0);
uniform vec4 cloud_edge : source_color = vec4(0.02, 0.025, 0.04, 1.0);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.6;
uniform float cloud_scale = 3.0;
uniform float cloud_speed = 0.01;
uniform float cloud_low = 0.35;
uniform float cloud_high = 1.0;
uniform float cloud_softness : hint_range(0.001, 0.2) = 0.02;
uniform float edge_ink : hint_range(0.0, 1.0) = 0.5;

group_uniforms Lightning;
uniform float flash = 0.0;
uniform vec2 flash_pos = vec2(0.3, 0.3);
uniform vec4 flash_color : source_color = vec4(0.85, 0.9, 1.0, 1.0);
uniform float brightness = 1.0;
uniform float stars : hint_range(0.0, 1.0) = 0.0;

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
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.02 + vec2(3.1, 1.7); a *= 0.5; }
	return v;
}

float cloud_field(vec2 cp) {
	vec2 w = vec2(fbm(cp * 0.6 + vec2(TIME * cloud_speed * 0.5, 0.0)), fbm(cp * 0.6 + vec2(5.2, 1.3)));
	return fbm(cp + w * 1.6 + vec2(TIME * cloud_speed, 0.0));
}

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;
	vec3 col;
	if (y > horizon) {
		float t = pow(clamp((y - horizon) / max(1.0 - horizon, 0.001), 0.0, 1.0), 1.0 / horizon_sharpness);
		col = mix(horizon_color.rgb, top_color.rgb, t);
	} else {
		float t = clamp(y / max(horizon, 0.001), 0.0, 1.0);
		col = mix(bottom_color.rgb, horizon_color.rgb, t * t);
	}
	if (stars > 0.0) {
		vec2 sp = uv * vec2(260.0, 120.0);
		float s = step(0.997, hash(floor(sp)));
		col += vec3(s * stars * (0.5 + 0.5 * sin(TIME * 2.0 + hash(floor(sp)) * 30.0))) * smoothstep(horizon, 1.0, y);
	}

	// glow + crepuscular rays
	vec2 gd = (uv - glow_pos) * vec2(aspect, 1.0);
	float gr = length(gd);
	float halo = exp(-gr / max(glow_radius, 0.001) * 2.5);
	float core = 1.0 - smoothstep(glow_core * 0.8, glow_core, gr);
	float ang = atan(gd.y, gd.x);
	float rays = noise(vec2(ang * ray_count / 6.2831, 0.0) + vec2(TIME * 0.02, 0.0)) * noise(vec2(ang * ray_count * 0.37, 3.0));
	rays = smoothstep(0.15, 0.6, rays) * exp(-gr * 2.2) * ray_strength;
	col += glow_color.rgb * (halo * 0.9 + rays) * glow_strength;
	col = mix(col, glow_color.rgb * 1.6 + vec3(0.4), core * glow_strength);

	// storm clouds (behind the glow core they thin out into a bright break)
	vec2 cp = vec2(uv.x * cloud_scale * aspect * 0.5, y * cloud_scale * 1.6);
	float n = cloud_field(cp);
	float band = smoothstep(cloud_low - 0.12, cloud_low + 0.08, y) * (1.0 - smoothstep(cloud_high - 0.1, cloud_high + 0.05, y));
	float thr = 1.0 - cloud_cover * 0.75;
	float dens = n * band;
	dens -= halo * 0.22;
	float body = smoothstep(thr - cloud_softness, thr + cloud_softness, dens);
	float thick = smoothstep(thr + 0.07, thr + 0.12, dens);
	// light catching: sample the field offset toward the glow
	vec2 to_glow = normalize(glow_pos - uv + vec2(0.0001)) * 0.03;
	float n_l = cloud_field(cp + vec2(to_glow.x * cloud_scale * aspect * 0.5, -to_glow.y * cloud_scale * 1.6));
	float lit = smoothstep(0.015, 0.03, (n - n_l)) * (0.35 + halo * 2.0);
	lit = clamp(lit, 0.0, 1.0);
	vec3 ccol = mix(cloud_mid.rgb, cloud_dark.rgb, thick);
	ccol = mix(ccol, cloud_lit.rgb, lit * (1.0 - thick * 0.6));
	ccol += glow_color.rgb * halo * 0.25;
	float edge = body * (1.0 - smoothstep(thr + cloud_softness, thr + cloud_softness + 0.02, dens));
	ccol = mix(ccol, cloud_edge.rgb, edge * edge_ink);
	col = mix(col, ccol, body);

	// lightning: interior glow around the strike + full-sky whitening
	float fd = length((uv - flash_pos) * vec2(aspect, 1.0));
	float local = exp(-fd * 3.0) * flash;
	col += flash_color.rgb * local * (0.6 + body * 1.4);
	col = mix(col, flash_color.rgb * 1.5, flash * 0.55);
	ALBEDO = col * brightness;
}
