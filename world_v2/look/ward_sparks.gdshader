shader_type spatial;
render_mode unshaded, fog_disabled, world_vertex_coords;
#include "ward_surface.gdshaderinc"

const int SPARK_ID = 1999;

varying vec3 v_spark;

void vertex() {
	float burst = floor(COLOR.r * 8.0 + 0.5);
	float t = ward_time / 4.8 + burst * 0.333;
	float n = floor(t);
	float f = fract(t);
	vec3 heart = vec3(-46.0 + fract(sin(n * 3.1 + burst * 7.7) * 91.7) * 130.0, 112.0 + fract(sin(n * 5.3 + burst * 2.1) * 47.3) * 52.0, -268.0);
	float k = 1.0 - pow(1.0 - min(f * 1.5, 1.0), 3.0);
	VERTEX = heart + VERTEX * (12.0 + COLOR.g * 13.0) * k - vec3(0.0, f * f * 13.0, 0.0);
	float h = fract(n * 0.37 + burst * 0.29);
	vec3 c = mix(mix(vec3(0.55, 0.9, 1.0), vec3(1.0, 0.62, 0.92), step(0.4, h)), vec3(1.0, 0.93, 0.70), step(0.75, h));
	float l = (1.0 - smoothstep(0.35, 1.0, f)) * step(0.02, f) * ward_horizon.a * smoothstep(0.3, 0.6, ward_light_up.a);
	v_spark = c * 1.5 * l;
	POINT_SIZE = (2.1 * l + 0.4) * max(1.0, VIEWPORT_SIZE.y / 1080.0);
	if (l < 0.04) {
		VERTEX = vec3(0.0, -1e4, 0.0);
	}
}

void fragment() {
	vec2 q = POINT_COORD - 0.5;
	if (dot(q, q) > 0.25) {
		discard;
	}
	ROUGHNESS = packed_kind(KIND_LIGHT, SPARK_ID);
	ALBEDO = packed_colour(v_spark, SPARK_ID);
}
