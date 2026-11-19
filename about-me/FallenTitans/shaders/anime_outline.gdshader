// FALLEN TITANS - Thin anime keyframe ink line (inverted hull) for fighters.
// Winding-independent: draws both faces of the pushed-out hull but discards
// every fragment whose normal faces the camera, leaving only the silhouette.
// Line weight stays crisp and nearly constant in screen space.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;

uniform vec4 ink_color : source_color = vec4(0.05, 0.03, 0.08, 1.0);
uniform float outline_width = 0.007;
uniform float distance_scale = 0.11;
uniform float max_width = 0.03;

varying vec3 v_normal;
varying vec3 v_pos;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = max(-view_pos.z, 0.0);
	float w = min(outline_width * (1.0 + dist * distance_scale), max_width);
	view_pos.xyz += view_n * w;
	v_normal = view_n;
	v_pos = view_pos.xyz;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	if (dot(normalize(v_normal), normalize(-v_pos)) > 0.0) {
		discard;
	}
	ALBEDO = ink_color.rgb;
}
