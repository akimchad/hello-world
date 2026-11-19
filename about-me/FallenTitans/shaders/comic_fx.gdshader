// FALLEN TITANS - Additive energy FX (beams, auras, projectiles, sparks).
// Bright core, colored fresnel shell, scrolling energy bands and halftone
// sparkle. Values above 1.0 feed the WorldEnvironment glow for bloom.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 fx_color : source_color = vec4(1.0, 0.55, 0.1, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 0.9, 1.0);
uniform float intensity = 2.2;
uniform float alpha : hint_range(0.0, 1.0) = 1.0;
uniform float scroll_speed = 2.5;
uniform float stripes = 5.0;
uniform float fresnel_power = 1.6;
uniform float core_size : hint_range(0.0, 1.0) = 0.55;
uniform float halftone_scale = 5.0;
uniform float pulse = 0.0;

float halftone(vec2 fragcoord, float coverage) {
	vec2 p = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * (fragcoord / halftone_scale);
	vec2 cell = fract(p) - 0.5;
	return 1.0 - step(sqrt(clamp(coverage, 0.0, 1.0)) * 0.72, length(cell));
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float fres = pow(1.0 - facing, fresnel_power);
	float core = smoothstep(1.0 - core_size, 1.0 - core_size + 0.08, facing);
	float band = 0.5 + 0.5 * sin((UV.x * stripes - TIME * scroll_speed) * 6.28318);
	float band2 = 0.5 + 0.5 * sin((UV.y * stripes * 0.7 + TIME * scroll_speed * 0.6) * 6.28318);
	float energy = clamp(0.55 + 0.45 * band * band2, 0.0, 1.0);
	vec3 col = mix(fx_color.rgb * (0.6 + fres * 1.2), core_color.rgb, core);
	float dots = halftone(FRAGCOORD.xy, fres * 0.8);
	col += fx_color.rgb * dots * 0.6;
	float p = 1.0 + pulse * sin(TIME * 30.0) * 0.3;
	ALBEDO = col * energy * intensity * alpha * p;
}
