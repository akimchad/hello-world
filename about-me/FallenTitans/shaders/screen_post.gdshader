// FALLEN TITANS - Full-screen comic post-process (canvas_item on a ColorRect).
// Chromatic aberration flashes, radial speed lines, monochrome ink "time stop",
// red/black Tsukuyomi inversion, color tint, paper grain and vignette.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float aberration = 0.0;
uniform float speed_lines = 0.0;
uniform vec2 speed_center = vec2(0.5, 0.5);
uniform float monochrome = 0.0;
uniform float nightmare = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_amount = 0.0;
uniform float vignette = 0.42;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float grain = 0.015;
uniform float halftone_overlay = 0.0;
// anime "impact frame": hard inverted high-contrast flash for 1-3 frames
uniform float impact = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dir = uv - 0.5;
	float ab = aberration * 0.012;
	vec3 col;
	col.r = texture(screen_tex, uv + dir * ab).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - dir * ab).b;
	// radial zoom-blur distortion during speed-line moments (anime impact feel)
	if (speed_lines > 0.0) {
		vec3 acc = col;
		for (int i = 1; i <= 4; i++) {
			acc += texture(screen_tex, uv - dir * float(i) * 0.012 * speed_lines).rgb;
		}
		col = acc / 5.0;
	}

	float l = dot(col, vec3(0.299, 0.587, 0.114));

	// monochrome ink: posterized greys with halftone in mids
	if (monochrome > 0.0) {
		vec2 hp = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * (FRAGCOORD.xy / 5.0);
		float hd = length(fract(hp) - 0.5);
		float m = l > 0.55 ? 0.95 : (l > 0.22 ? 0.6 : 0.06);
		float dots = 1.0 - step(0.33, hd);
		if (l > 0.22 && l <= 0.4) { m = mix(0.95, 0.06, dots); }
		col = mix(col, vec3(m), monochrome);
	}

	// Tsukuyomi: red sky, black ink, inverted values
	if (nightmare > 0.0) {
		float inv = 1.0 - l;
		vec3 red = vec3(0.85, 0.04, 0.06);
		vec3 n = inv > 0.55 ? red * (0.6 + inv * 0.4) : vec3(0.0);
		if (inv > 0.85) { n = vec3(1.0, 0.85, 0.85); }
		col = mix(col, n, nightmare);
	}

	col = mix(col, col * tint_color.rgb * 1.4, tint_amount);

	// radial speed lines
	if (speed_lines > 0.0) {
		vec2 d = uv - speed_center;
		d.x *= 1.777;
		float ang = atan(d.y, d.x);
		float r = length(d);
		float seg = floor(ang * 38.0);
		float rnd = hash(vec2(seg, floor(TIME * 18.0)));
		float line = step(0.72, rnd) * smoothstep(0.18 + rnd * 0.15, 0.55, r);
		col = mix(col, vec3(1.0), line * speed_lines * 0.85);
		float dark = step(0.93, hash(vec2(seg + 7.0, floor(TIME * 18.0)))) * smoothstep(0.3, 0.7, r);
		col = mix(col, vec3(0.0), dark * speed_lines * 0.6);
	}

	if (halftone_overlay > 0.0) {
		vec2 hp2 = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * (FRAGCOORD.xy / 7.0);
		float hd2 = length(fract(hp2) - 0.5);
		float cov = (1.0 - l) * halftone_overlay;
		col = mix(col, col * 0.4, 1.0 - step(sqrt(cov) * 0.7, hd2));
	}

	// paper grain + vignette + flash
	float g = (hash(FRAGCOORD.xy + fract(TIME) * 100.0) - 0.5) * grain;
	col += g;
	float vig = smoothstep(0.85, 0.25, length(dir * vec2(1.1, 1.0)));
	col *= mix(1.0 - vignette, 1.0, vig);
	col = mix(col, flash_color.rgb, clamp(flash, 0.0, 1.0));
	if (impact > 0.0) {
		float il = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 inv = vec3(step(il, 0.42)) * vec3(1.0, 0.97, 0.92);
		col = mix(col, inv, impact);
	}
	COLOR = vec4(col, 1.0);
}
