// FALLEN TITANS - UI panel background: two-tone halftone with diagonal
// gradient, scrolling speed streaks and an optional radial burst.
shader_type canvas_item;

uniform vec4 color_a : source_color = vec4(0.95, 0.15, 0.15, 1.0);
uniform vec4 color_b : source_color = vec4(0.45, 0.02, 0.08, 1.0);
uniform float dot_scale = 10.0;
uniform float angle = 0.6;
uniform float scroll = 0.15;
uniform float burst = 0.0;
uniform vec2 burst_center = vec2(0.5, 0.5);
uniform float streaks = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float g = clamp(uv.x * cos(angle) + uv.y * sin(angle), 0.0, 1.0);
	vec2 hp = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * ((FRAGCOORD.xy + vec2(TIME * scroll * 60.0, 0.0)) / dot_scale);
	float hd = length(fract(hp) - 0.5);
	float dots = 1.0 - step(sqrt(g) * 0.7, hd);
	vec3 col = mix(color_a.rgb, color_b.rgb, dots);
	if (burst > 0.0) {
		vec2 d = uv - burst_center;
		float a = atan(d.y, d.x);
		float ray = step(0.5, fract(a * 3.8197 + TIME * 0.05));
		col = mix(col, col * 1.25, ray * burst);
	}
	if (streaks > 0.0) {
		float row = floor(uv.y * 40.0);
		float s = step(0.85, hash(vec2(row, 1.0))) * step(0.4, fract(uv.x * 0.6 - TIME * (0.6 + hash(vec2(row, 2.0))) ));
		col = mix(col, vec3(1.0), s * streaks * 0.35);
	}
	COLOR = vec4(col, COLOR.a);
}
