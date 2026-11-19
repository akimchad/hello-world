// FALLEN TITANS - Volumetric-looking light shaft (stained glass / god rays).
// Put it on an uncapped CylinderMesh (or cone) stretched from the window to the
// floor. Additive, soft-edged by a view fresnel so the cone has no hard border,
// fades in from the window and out at the floor, with slow drifting streaks
// and twinkling dust motes floating through the beam in world space.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 shaft_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform float intensity = 0.6;
uniform float edge_softness = 1.6;
// UV.y: 0 at the top of the cylinder, 1 at the bottom
uniform float fade_top : hint_range(0.0, 1.0) = 0.08;
uniform float fade_bottom : hint_range(0.0, 1.0) = 0.3;
uniform float streak_amount : hint_range(0.0, 1.0) = 0.45;
uniform float streak_scale = 9.0;
uniform float streak_speed = 0.05;
uniform float dust_amount : hint_range(0.0, 2.0) = 0.8;
uniform float dust_density = 2.2;
uniform float dust_size = 0.035;
uniform float flicker = 0.0;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.85, 0.9, 1.0, 1.0);
uniform float depth_fade = 0.6;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec3 world_pos;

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

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// soft cone edges: the surface is brightest where we look through the
	// thickest part of the beam (normal facing the camera)
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = pow(facing, edge_softness);
	float core = pow(facing, edge_softness * 4.0);
	float along = smoothstep(0.0, fade_top, UV.y) * (1.0 - smoothstep(1.0 - fade_bottom, 1.0, UV.y));
	// drifting streaks running down the beam
	float s1 = noise2(vec2(UV.x * streak_scale, UV.y * 1.5 - TIME * streak_speed));
	float s2 = noise2(vec2(UV.x * streak_scale * 2.3 + 7.0, UV.y * 2.5 + TIME * streak_speed * 0.6));
	float streak = mix(1.0, 0.45 + s1 * 0.8 + s2 * 0.35, streak_amount);
	// dust motes: sparse 3D cells, each holding a tiny drifting, twinkling speck
	float dust = 0.0;
	if (dust_amount > 0.0) {
		vec3 dp = world_pos * dust_density + vec3(TIME * 0.05, -TIME * 0.035, TIME * 0.03);
		vec3 ci = floor(dp);
		vec3 cf = fract(dp);
		float h = hash31(ci);
		vec3 c = vec3(hash31(ci + 1.3), hash31(ci + 2.7), hash31(ci + 4.1)) * 0.6 + 0.2;
		float d = length(cf - c);
		float tw = 0.5 + 0.5 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
		dust = step(0.55, h) * (1.0 - smoothstep(0.0, dust_size * dust_density, d)) * tw;
	}
	float fl = 1.0 + flicker * (sin(TIME * 0.9 + world_pos.x) * 0.5 + sin(TIME * 2.3 + world_pos.x * 1.7) * 0.25);
	vec3 col = shaft_color.rgb * body * streak + core_color.rgb * core * 0.35;
	col *= along * intensity * fl;
	col += core_color.rgb * dust * dust_amount * along * (0.4 + body);
	col += flash_color.rgb * flash * 0.25 * body * along;
	// soft intersection with the floor / props
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -vp.z / vp.w;
	float frag_z = -VERTEX.z;
	float soft = clamp((scene_z - frag_z) / max(depth_fade, 0.001), 0.0, 1.0);
	ALBEDO = col * soft;
}
