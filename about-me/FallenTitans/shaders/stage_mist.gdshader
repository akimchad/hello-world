// FALLEN TITANS - Soft volumetric mist / spray billboard for CPUParticles3D.
// Camera-facing puff with a noisy, slowly churning silhouette, soft depth
// intersection (no hard lines where mist meets water or rock) and a lightning
// flash response. Particle COLOR (incl. color_ramp alpha) drives tint/opacity.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float opacity = 1.0;
uniform float softness : hint_range(0.05, 1.0) = 0.55;
uniform float noise_scale = 2.2;
uniform float churn = 0.25;
uniform float depth_fade = 1.2;
uniform float glow = 0.0;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.85, 0.9, 1.0, 1.0);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying float v_seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x;
	mw = mw * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	v_seed = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.73 + float(INSTANCE_ID) * 0.618);
}

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float n = noise(UV * noise_scale + v_seed * 17.0 + vec2(TIME * churn, -TIME * churn * 0.7)) * 0.6
		+ noise(UV * noise_scale * 2.3 - v_seed * 9.0 + vec2(-TIME * churn * 1.3, TIME * churn)) * 0.4;
	float shape = 1.0 - smoothstep(1.0 - softness, 1.0, r + (n - 0.5) * 0.7);
	shape *= 0.55 + n * 0.6;
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -vp.z / vp.w;
	float soft = clamp((scene_z + VERTEX.z) / max(depth_fade, 0.001), 0.0, 1.0);
	vec3 col = tint.rgb * COLOR.rgb;
	col = mix(col, flash_color.rgb * 1.4, flash * 0.6);
	ALBEDO = col * (1.0 + glow);
	ALPHA = clamp(shape * COLOR.a * tint.a * opacity * soft, 0.0, 1.0);
}
