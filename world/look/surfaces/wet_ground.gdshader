// Wet paving / asphalt with puddles that pool in low spots and paver grooves.
// World-space, texture-free, so it tiles over any ground mesh in the district.
// Assumes roughly horizontal surfaces (walkways, roads, docks).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://world/look/surfaces/weather_common.gdshaderinc"

group_uniforms surface;
uniform vec3 color_a : source_color = vec3(0.075, 0.075, 0.085);
uniform vec3 color_b : source_color = vec3(0.13, 0.12, 0.13);
uniform float grain_scale = 2.0;
uniform float dry_roughness : hint_range(0.0, 1.0) = 0.85;
uniform float wet_roughness : hint_range(0.0, 1.0) = 0.32;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.35;

group_uniforms pavers;
uniform bool use_pavers = true;
uniform vec2 paver_size = vec2(1.2, 0.6);
uniform float groove_width : hint_range(0.0, 0.2) = 0.035;

group_uniforms puddles;
uniform float puddle_coverage : hint_range(0.0, 1.0) = 0.42;
uniform float puddle_scale = 0.16;
uniform float puddle_roughness : hint_range(0.0, 0.3) = 0.02;
uniform float ripple_scale = 2.4;
uniform float ripple_speed = 1.3;
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.55;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world_pos.xz;
	float grain = st_fbm(p * grain_scale);
	vec3 albedo = mix(color_a, color_b, grain);

	// Paver grooves collect water first.
	float groove = 0.0;
	if (use_pavers) {
		vec2 gp = p / paver_size;
		gp.x += step(1.0, mod(floor(gp.y), 2.0)) * 0.5; // running bond
		vec2 g = fract(gp);
		float edge = min(min(g.x, 1.0 - g.x) * paver_size.x, min(g.y, 1.0 - g.y) * paver_size.y);
		groove = 1.0 - smoothstep(0.0, groove_width, edge);
		albedo *= mix(1.0, 0.6, groove);
		// per-paver tint
		albedo *= 0.85 + 0.3 * st_hash12(floor(gp));
	}

	float wet = clamp(weather_wetness * (0.75 + 0.35 * grain) + groove * weather_wetness, 0.0, 1.0);
	float pmask = st_fbm(p * puddle_scale + vec2(7.3, 1.9));
	float threshold = 1.0 - puddle_coverage * weather_wetness;
	float puddle = smoothstep(threshold, threshold + 0.06, pmask + groove * 0.08);
	// Only top faces get puddles and the tilted normal; sides just get wet.
	float up = smoothstep(0.75, 0.95, world_normal.y);
	puddle *= up;

	// Darkening when wet, near-black glossy where puddled.
	albedo *= mix(1.0, 0.45, wet);
	albedo = mix(albedo, albedo * 0.35, puddle);

	// Dry bump from grain, flattened out by water.
	float e = 0.05;
	float hx = st_fbm((p + vec2(e, 0.0)) * grain_scale) - grain;
	float hz = st_fbm((p + vec2(0.0, e)) * grain_scale) - grain;
	vec2 slope = vec2(hx, hz) / e * 0.08 * bump_strength;
	slope *= 1.0 - max(puddle, wet * 0.6);

	// Rain ripples only in standing water.
	vec2 rip = st_rain_ripples(p, ripple_scale, ripple_speed, TIME) * ripple_strength * weather_rain;
	slope += rip * max(puddle, groove * 0.5) * 0.35;

	vec3 wn = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, vn, up));

	float rough = mix(dry_roughness, wet_roughness, wet);
	rough = mix(rough, puddle_roughness, puddle);
	ALBEDO = albedo;
	ROUGHNESS = rough;
	SPECULAR = mix(0.5, 0.6, puddle);
	METALLIC = 0.0;
}
