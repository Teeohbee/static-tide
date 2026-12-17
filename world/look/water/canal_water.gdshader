// Dark, glassy canal water. Opaque on purpose: screen-space reflections only
// work on opaque surfaces, and it's cheaper on Steam Deck than refraction.
// Neon reflections come from SSR, with a ReflectionProbe as off-screen fallback.
// Keep wave/ripple strength low: strong normals break SSR into speckles.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://world/look/surfaces/weather_common.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.01, 0.02, 0.025);
uniform vec3 shallow_tint : source_color = vec3(0.01, 0.035, 0.04);
uniform float roughness : hint_range(0.0, 0.3) = 0.025;
uniform float specular : hint_range(0.0, 1.0) = 0.65;

group_uniforms waves;
uniform vec2 flow = vec2(0.0, -0.25);
uniform float wave_scale = 0.35;
uniform float wave_strength : hint_range(0.0, 1.0) = 0.012;
uniform float bob_height = 0.0; // >0 adds a gentle swell, but makes SSR reflections shimmer

group_uniforms rain;
uniform float ripple_scale = 0.9;
uniform float ripple_speed = 1.2;
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.05;

group_uniforms wake; // Set by BargeWake: the hull's keel line (bow xz, stern xz) and its speed share
uniform vec4 wake_line = vec4(0.0, -1.0, 0.0, 1.0);
uniform float wake_share = 0.0;
uniform float wake_strength : hint_range(0.0, 0.5) = 0.08;

varying vec3 world_pos;

vec2 wake_slope(vec2 p, float t) {
	vec2 a = wake_line.xy;
	vec2 ab = wake_line.zw - a;
	vec2 away = p - (a + ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0));
	float d = length(away);
	float ring = sin(d * 5.0 - t * 7.0) * exp(-d * 0.8) * smoothstep(0.6, 1.2, d);
	return away / max(d, 1e-3) * ring * wake_strength * wake_share;
}

float wave_h(vec2 p, float t) {
	return st_noise(p * wave_scale + flow * t * wave_scale)
			+ 0.5 * st_noise(p * wave_scale * 2.3 - flow.yx * t * wave_scale * 1.7 + 4.1);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (wave_h(world_pos.xz, TIME) - 0.75) * bob_height;
}

void fragment() {
	vec2 p = world_pos.xz;
	float e = 0.1;
	float h = wave_h(p, TIME);
	vec2 slope = vec2(wave_h(p + vec2(e, 0.0), TIME) - h, wave_h(p + vec2(0.0, e), TIME) - h) / e;
	slope *= wave_strength;
	slope += st_rain_ripples(p, ripple_scale, ripple_speed, TIME) * ripple_strength * weather_rain * 0.3;
	if (wake_share > 0.001) {
		slope += wake_slope(p, TIME);
	}

	vec3 wn = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	ALBEDO = mix(deep_color, shallow_tint, st_fbm(p * 0.05 + TIME * 0.01));
	ROUGHNESS = roughness;
	SPECULAR = specular;
	METALLIC = 0.0;
}
