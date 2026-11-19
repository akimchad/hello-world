// FALLEN TITANS - Cel-shaded flowing water (waterfalls, rivers, puddles).
// Flow-distorted cel bands with thin ink band lines, fast streaky current
// lines, a procedural flow normal (feeds SSR + lighting), fresnel-weighted
// sky/reflection tint, razor-sharp specular glints from the sun / lightning,
// foam around rocks (world-space foam spots with downstream wakes), along UV
// edges (waterfall lip / base) and along a shoreline, plus haze and a
// lightning flash response. flow_dir selects the scroll direction in UV space.
// All original uniforms keep their meaning; new ones default to safe values.
shader_type spatial;
render_mode depth_draw_opaque, cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.08, 0.25, 0.4, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.3, 0.65, 0.8, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform vec4 reflect_color : source_color = vec4(0.5, 0.45, 0.7, 1.0);
uniform vec4 ink_color : source_color = vec4(0.02, 0.03, 0.06, 1.0);
uniform vec2 flow_dir = vec2(0.0, 1.0);
uniform float flow_speed = 1.2;
uniform float band_scale = 6.0;
uniform float foam_amount : hint_range(0.0, 1.0) = 0.4;
uniform float wave_height = 0.03;
uniform float reflect_amount : hint_range(0.0, 1.0) = 0.25;
uniform float emission_boost = 0.35;

group_uniforms Look;
uniform float cel_bands = 4.0;
uniform float band_ink : hint_range(0.0, 1.0) = 0.3;
uniform float streak_amount : hint_range(0.0, 1.0) = 0.25;
uniform float streak_stretch = 7.0;
uniform float streak_speed = 1.6;
uniform float distortion : hint_range(0.0, 2.0) = 0.8;
uniform float normal_strength : hint_range(0.0, 4.0) = 0.7;
uniform float roughness : hint_range(0.0, 1.0) = 0.06;
uniform float fresnel_power = 4.0;
uniform float fresnel_strength : hint_range(0.0, 1.0) = 0.55;
uniform float diffuse_amount : hint_range(0.0, 1.0) = 0.35;
uniform float glint_strength = 1.2;
uniform float glint_size : hint_range(0.0, 1.0) = 0.25;

group_uniforms Foam;
// xy = world xz centre, z = radius, w = strength
uniform vec4 foam_spots[12];
uniform int foam_spot_count = 0;
// world xz direction the current carries foam (wakes trail this way)
uniform vec2 wake_dir = vec2(0.0, 1.0);
// left, right, top, bottom foam widths in UV units
uniform vec4 uv_edge_foam = vec4(0.0);
// foam where world z climbs past shore_z (e.g. water lapping under a ledge)
uniform float shore_z = 100000.0;
uniform float shore_width = 1.0;

group_uniforms Atmosphere;
uniform vec4 haze_color : source_color = vec4(0.3, 0.38, 0.45, 1.0);
uniform float haze_density = 0.0;
uniform float haze_start = 10.0;
uniform float haze_max : hint_range(0.0, 1.0) = 0.8;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.8, 0.88, 1.0, 1.0);

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float height_at(vec2 q, float t) {
	return noise(vec2(q.x, (q.y + t) * 0.35) * 2.0) * 0.6 + noise(q * 4.0 + vec2(0.0, t * 1.6)) * 0.4;
}

void vertex() {
	float w = sin(VERTEX.x * 2.0 + TIME * 2.0) * cos(VERTEX.z * 1.5 + TIME * 1.6);
	VERTEX.y += w * wave_height;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 dir = normalize(flow_dir + vec2(0.0001));
	vec2 perp = vec2(-dir.y, dir.x);
	vec2 uv = UV * band_scale;
	float t = TIME * flow_speed;
	// flow-aligned coordinates (x across, y along the current)
	vec2 fc = vec2(dot(uv, perp), dot(uv, dir));
	vec2 warp = vec2(noise(fc * 0.7 + vec2(0.0, t * 0.5)), noise(fc * 0.7 + vec2(5.2, t * 0.5 + 1.3))) - 0.5;
	vec2 q = fc + warp * distortion;

	float n = height_at(q, t);
	float e = 0.06;
	float gx = (height_at(q + vec2(e, 0.0), t) - n) / e;
	float gy = (height_at(q + vec2(0.0, e), t) - n) / e;
	vec2 grad = perp * gx + dir * gy;

	// crisp but anti-aliased cel bands
	float bx = n * cel_bands;
	float bw = max(fwidth(bx), 0.001);
	float bands = (floor(bx) + smoothstep(1.0 - bw, 1.0, fract(bx))) / cel_bands;
	bands = clamp(bands, 0.0, 1.0);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, bands);
	float fb = fract(bx);
	float band_line = 1.0 - smoothstep(0.0, bw * 1.5, min(fb, 1.0 - fb));
	col = mix(col, ink_color.rgb, band_line * band_ink);

	// fast streaky current lines
	vec2 qs = fc + warp * distortion * 0.3;
	float streak_n = noise(vec2(qs.x * streak_stretch * 0.5, (qs.y + t * streak_speed) * 0.3));
	float patch = noise(vec2(qs.x * 1.1, (qs.y + t * streak_speed) * 0.12) + 17.0);
	streak_n *= 0.45 + 1.1 * patch * patch;
	float sw = max(fwidth(streak_n), 0.002);
	float s_thr = 0.8 - streak_amount * 0.08;
	float streak_line = smoothstep(s_thr - sw, s_thr + sw, streak_n) * min(streak_amount * 1.4, 1.0);
	// classic foam streaks (original look)
	float streak = step(1.0 - foam_amount * 0.5, noise(vec2(uv.x * 3.0, (fc.y + t) * 1.5) * vec2(2.5, 0.5)));

	// fresnel reflection tint from the perturbed view normal
	vec3 np = normalize(NORMAL + (TANGENT * -grad.x + BINORMAL * -grad.y) * normal_strength * 0.15);
	float fres = pow(1.0 - clamp(dot(np, VIEW), 0.0, 1.0), fresnel_power);
	col = mix(col, reflect_color.rgb, clamp(reflect_amount * (1.0 - bands) + fres * fresnel_strength, 0.0, 1.0));

	// foam: rocks (+ wakes), UV edges, shoreline
	float foam = max(streak * foam_amount * 2.0, streak_line);
	float fnoise = noise(world_pos.xz * 2.2 + wake_dir * -TIME * flow_speed * 1.4) * 0.6
		+ noise(world_pos.xz * 5.0 - wake_dir * TIME * flow_speed * 2.0) * 0.4;
	vec2 wperp = vec2(-wake_dir.y, wake_dir.x);
	for (int i = 0; i < 12; i++) {
		if (i >= foam_spot_count) {
			break;
		}
		vec4 s = foam_spots[i];
		if (s.z <= 0.01) {
			continue;
		}
		vec2 rel = world_pos.xz - s.xy;
		float d = length(rel);
		float ring = 1.0 - smoothstep(s.z * 0.9, s.z * 1.35 + fnoise * s.z * 0.5, d);
		float along = dot(rel, wake_dir);
		float across = abs(dot(rel, wperp));
		// small obstacles trail a streaky V wake; big churn zones (r > 4) don't
		float wake = step(0.0, along) * step(s.z, 4.0) * exp(-along / (s.z * 3.0))
			* (1.0 - smoothstep(s.z * 0.45, s.z * 0.8 + along * 0.06, across));
		float wstreak = smoothstep(0.55, 0.62, noise(vec2(across * 3.0, along * 0.4 - TIME * flow_speed * 1.5)));
		float m = max(ring, wake * wstreak);
		foam = max(foam, m * s.w * smoothstep(0.25, 0.45, fnoise + ring * 0.3));
	}
	vec4 ef = uv_edge_foam;
	float edge_f = 0.0;
	edge_f = max(edge_f, (1.0 - smoothstep(0.0, max(ef.x, 1e-4), UV.x)) * step(1e-5, ef.x));
	edge_f = max(edge_f, (1.0 - smoothstep(0.0, max(ef.y, 1e-4), 1.0 - UV.x)) * step(1e-5, ef.y));
	edge_f = max(edge_f, (1.0 - smoothstep(0.0, max(ef.z, 1e-4), UV.y)) * step(1e-5, ef.z));
	edge_f = max(edge_f, (1.0 - smoothstep(0.0, max(ef.w, 1e-4), 1.0 - UV.y)) * step(1e-5, ef.w));
	float shore = smoothstep(shore_z - shore_width, shore_z, world_pos.z);
	edge_f = max(edge_f, shore);
	foam = max(foam, smoothstep(0.3, 0.5, edge_f * (0.55 + fnoise * 0.7)));
	foam = clamp(foam, 0.0, 1.0);
	col = mix(col, foam_color.rgb, foam);

	float haze = 0.0;
	if (haze_density > 0.0) {
		haze = min(1.0 - exp(-max(length(world_pos - CAMERA_POSITION_WORLD) - haze_start, 0.0) * haze_density), haze_max);
	}
	NORMAL_MAP = normalize(vec3(-grad.x * normal_strength * (1.0 - foam), -grad.y * normal_strength * (1.0 - foam), 4.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = col * (1.0 - haze);
	ROUGHNESS = mix(roughness, 0.7, foam);
	SPECULAR = mix(0.6, 0.2, foam);
	EMISSION = (col * emission_boost + foam_color.rgb * foam * 0.12) * (1.0 - haze) + haze_color.rgb * haze
		+ flash_color.rgb * flash * (0.25 + fres * 0.6);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, 0.1, ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(0.35, 1.0, lit) * diffuse_amount;
	vec3 r = reflect(-LIGHT, NORMAL);
	float rv = clamp(dot(r, VIEW), 0.0, 1.0);
	// glint cone half-angle in radians -> cosine threshold (razor sharp)
	float theta = 0.006 + glint_size * 0.045;
	float edge = 1.0 - theta * theta * 0.5;
	float g = smoothstep(edge - theta * theta * 0.08, edge + theta * theta * 0.08, rv);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * g * glint_strength;
}
