// FALLEN TITANS - Inverted-hull ink outline.
// Used as next_pass on comic_cel materials. The hull is pushed out along
// view-space normals and the width grows gently with camera distance so the
// line weight stays bold and consistent in screen space.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 ink_color : source_color = vec4(0.02, 0.015, 0.035, 1.0);
uniform float outline_width = 0.012;
uniform float distance_scale = 0.09;
uniform float max_width = 0.07;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = max(-view_pos.z, 0.0);
	float w = min(outline_width * (1.0 + dist * distance_scale), max_width);
	view_pos.xyz += view_n * w;
	// nudge back slightly so the hull never pokes through the front faces
	view_pos.z -= w * 0.5;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	ALBEDO = ink_color.rgb;
}
