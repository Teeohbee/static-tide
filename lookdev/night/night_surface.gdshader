shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords;
#include "night_surface.gdshaderinc"

uniform float blow = 0.0;  // The wind, 0 to 1: washing streams out along it and snaps

// A lamp swung from its node's origin, downwind and across. Turning the node itself dims it: the picture stops taking a moving thing for a light.
instance uniform vec2 swing = vec2(0.0);

vec3 swung(vec3 p) {
	vec3 down = vec3(0.954, 0.0, 0.298);
	vec3 across = vec3(-0.298, 0.0, 0.954);
	vec3 q = vec3(dot(p, down), p.y, dot(p, across));
	q = vec3(q.x * cos(swing.x) - q.y * sin(swing.x), q.x * sin(swing.x) + q.y * cos(swing.x), q.z);
	q = vec3(q.x, q.y * cos(swing.y) + q.z * sin(swing.y), q.z * cos(swing.y) - q.y * sin(swing.y));
	return down * q.x + across * q.z + vec3(0.0, q.y, 0.0);
}

void vertex() {
	v_extra = CUSTOM0;
	v_size = UV2;
	float s = CUSTOM0.w;
	vec3 p = VERTEX;
	if (s > 0.0) {
		float gust = 0.6 + 0.4 * sin(ward_time * 0.37 + p.x * 0.11);
		p.z += s * gust * 0.26 * sin(ward_time * 1.55 + p.x * 1.1 + p.y * 0.8 + CUSTOM0.z * 2.0);
		p.x += s * 0.09 * sin(ward_time * 1.15 + p.x * 0.6 + CUSTOM0.z * 5.0);
		p.y += s * s * 0.03 * sin(ward_time * 1.6 + p.x);
		float snap = sin(ward_time * 9.0 + p.y * 3.0 + CUSTOM0.z * 9.0) * 0.16 + sin(ward_time * 5.3 + p.x * 0.7) * 0.12;
		p += vec3(0.954, 0.0, 0.298) * s * blow * (0.62 + snap);
		p.y += s * blow * (0.34 + snap * 0.6);
	}
	if (int(CUSTOM0.x + 0.5) == CROWD) {
		float stroll = abs(mod(ward_time * (0.05 + CUSTOM0.z * 0.12) + CUSTOM0.z * 17.0, 2.0) - 1.0);
		p.x += (stroll - 0.5) * (CUSTOM0.z > 0.35 ? 10.0 : 0.6);
		p.y += abs(sin(ward_time * 3.1 + CUSTOM0.z * 6.283 * 0.25)) * 0.28 * step(CUSTOM0.z, 0.6);
	}
	if (swing != vec2(0.0)) {
		p = MODEL_MATRIX[3].xyz + swung(p - MODEL_MATRIX[3].xyz);
		NORMAL = swung(NORMAL);
	}
	VERTEX = p;
	v_world = p;
	v_normal = NORMAL;
}

void fragment() {
	// The mirror's camera hangs under the water, and must not see what is down there with it
	bool in_mirror = CAMERA_POSITION_WORLD.y < 0.0;
	if (in_mirror && v_world.y < -0.02) {
		discard;
	}
	vec3 n = normalize(v_normal);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - v_world);
	if (!in_mirror && dot(n, to_eye) < 0.0) {
		n = -n;
	}
	int r = int(v_extra.x + 0.5);
	int id = int(abs(v_extra.y) + 0.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = packed_kind(kind_of(r, v_extra.y < 0.0), id);
	vec3 c = COLOR.rgb;
	vec3 o;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		o = vec3(0.0);
	} else if (is_city(r)) {
		o = city_colour(c, n, r, UV, -VERTEX.z);
	} else if (!is_lamp(c, r, UV, to_eye, o)) {
		if (r == LIT || r == GLASS) {
			c = vec3(0.19, 0.18, 0.16);
		}
		if (r == WALL) {
			float y = v_world.y + (nz(vec2(v_world.x + v_world.z, 0.0) * 0.05).r - 0.5) * 0.7;
			c = mix(c, vec3(0.24, 0.28, 0.20), step(y, 1.35));
			c = mix(c, c * 0.86, step(y, 2.35));
		}
		o = ward_colour(r == LEAF ? c : worn(c, n), n, r, in_sun(n, FRAGCOORD.xy));
	}
	ALBEDO = packed_colour(o, id);
}
