// Low-poly building blocks: wet concrete with a grid of lit / dark windows.
// World-space so any box mesh works; set a per-instance seed to vary the lights.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://world/look/surfaces/weather_common.gdshaderinc"

uniform vec3 wall_color : source_color = vec3(0.11, 0.11, 0.13);
uniform vec3 wall_color_b : source_color = vec3(0.16, 0.14, 0.15);
uniform vec2 window_spacing = vec2(1.4, 2.2);
uniform vec2 window_size = vec2(0.42, 0.45);
uniform float ground_floor_height = 3.2; // no windows below this (shopfront level)
uniform float lit_fraction : hint_range(0.0, 1.0) = 0.26;
uniform vec3 warm_light : source_color = vec3(1.0, 0.62, 0.32);
uniform vec3 cool_light : source_color = vec3(0.45, 0.75, 1.0);
uniform vec3 pink_light : source_color = vec3(1.0, 0.35, 0.75);
uniform float window_energy = 1.4;
instance uniform float seed = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = world_normal;
	bool side = abs(n.y) < 0.5;
	float horiz = abs(n.x) > abs(n.z) ? world_pos.z : world_pos.x;
	vec2 wuv = vec2(horiz, world_pos.y) / window_spacing;
	vec2 cell = floor(wuv);
	vec2 f = fract(wuv) - 0.5;
	vec2 half_size = window_size * 0.5;
	float win = side ? (step(abs(f.x), half_size.x) * step(abs(f.y), half_size.y)) : 0.0;
	win *= step(ground_floor_height, world_pos.y);
	float mullion = 1.0 - step(abs(f.x), 0.015) * win;
	float blinds = step(0.7, st_hash12(cell + 9.1)) * (0.6 + 0.4 * step(0.5, fract(f.y * 18.0)));

	float grime = st_fbm(vec2(horiz * 0.7, world_pos.y * 0.15) + seed);
	vec3 wall = mix(wall_color, wall_color_b, grime) * COLOR.rgb;
	// rain streaks running down walls
	float streak = st_noise(vec2(horiz * 6.0, world_pos.y * 0.25 + seed));
	float wet = weather_wetness * (0.5 + 0.5 * streak);
	wall *= mix(1.0, 0.6, wet);

	float r = st_hash12(cell + vec2(seed * 13.7, seed * 3.1));
	float lit = step(1.0 - lit_fraction, r);
	float pick = st_hash12(cell * 1.7 + seed);
	vec3 lc = pick < 0.6 ? warm_light : (pick < 0.85 ? cool_light : pink_light);
	// soft curtain falloff inside the window
	float glow = 1.0 - smoothstep(0.0, 1.0, length(f / max(half_size, vec2(0.01))) * 0.8);
	vec3 emission = win * mullion * lit * lc * window_energy * (0.4 + 0.6 * glow) * (0.6 + 0.8 * fract(r * 17.0));
	emission *= blinds > 0.0 ? blinds : 1.0;

	ALBEDO = mix(wall, vec3(0.01, 0.012, 0.015), win);
	ROUGHNESS = mix(mix(0.85, 0.4, wet), 0.08, win);
	SPECULAR = 0.5;
	EMISSION = emission;
}
