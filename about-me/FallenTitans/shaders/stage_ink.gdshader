// FALLEN TITANS - Stage ink contour (inverted hull, screen-constant width).
// Anime-keyframe line weight: the hull is pushed out in clip space along the
// projected normal so lines stay a crisp ~1-2 px whether the prop is 3 m or
// 120 m from the camera (thick comic borders on far giants are avoided).
// Use as next_pass on stage_cel / stone_brick materials.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 ink_color : source_color = vec4(0.015, 0.012, 0.025, 1.0);
// line width in pixels at 1080p (scaled with the viewport height)
uniform float width_px = 1.6;
// world-space cap so close-ups never get chunky lines
uniform float max_world = 0.05;
// fades the line toward ink_far_color with distance (atmospheric lines)
uniform vec4 ink_far_color : source_color = vec4(0.06, 0.08, 0.1, 1.0);
uniform float far_fade_start = 60.0;
uniform float far_fade_end = 180.0;

varying float v_dist;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = max(-view_pos.z, 0.01);
	v_dist = dist;
	// pixel width -> view-space width at this depth
	float px = width_px * VIEWPORT_SIZE.y / 1080.0;
	float view_h = 2.0 * dist / PROJECTION_MATRIX[1][1];
	float w = min(px * view_h / VIEWPORT_SIZE.y, max_world);
	view_pos.xyz += view_n * w;
	view_pos.z -= w * 0.6;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	float t = smoothstep(far_fade_start, far_fade_end, v_dist);
	ALBEDO = mix(ink_color.rgb, ink_far_color.rgb, t);
}
