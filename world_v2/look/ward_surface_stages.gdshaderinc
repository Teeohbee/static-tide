// How a ward surface moves and what it writes, for the ward and for the night at sea
#include "ward_surface.gdshaderinc"
#ifdef OUT_AT_SEA
#include "res://night/night_silt.gdshaderinc"
#endif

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
	}
	if (int(CUSTOM0.x + 0.5) == CROWD) {
		float stroll = abs(mod(ward_time * (0.05 + CUSTOM0.z * 0.12) + CUSTOM0.z * 17.0, 2.0) - 1.0);
		p.x += (stroll - 0.5) * (CUSTOM0.z > 0.35 ? 10.0 : 0.6);
		p.y += abs(sin(ward_time * 3.1 + CUSTOM0.z * 6.283 * 0.25)) * 0.28 * step(CUSTOM0.z, 0.6);
	}
	if (int(CUSTOM0.x + 0.5) == SALVAGE) {
		vec3 own = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
		UV = vec2(own.x + own.z * 0.7, own.y);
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
#ifdef OUT_AT_SEA
		o = !in_mirror ? o : r == AD ? advert_on_the_water(o) : on_the_water(o);
#endif
	} else if (!is_lamp(c, r, UV, to_eye, o)) {
		if (r == LIT || r == GLASS) {
			c = vec3(0.19, 0.18, 0.16);
		}
		if (r == WALL) {
			float y = v_world.y + (nz(vec2(v_world.x + v_world.z, 0.0) * 0.05).r - 0.5) * 0.7;
			c = mix(c, vec3(0.24, 0.28, 0.20), step(y, 1.35));
			c = mix(c, c * 0.86, step(y, 2.35));
		}
#ifdef OUT_AT_SEA
		if (r == WALL || r == TANK) {
			c = silted(c, COLOR.rgb, n, v_world, r, UV, v_size);
		}
#endif
		o = ward_colour(r == LEAF ? c : r == SALVAGE ? drowned(c, n, UV, v_extra.z) : worn(c, n), n, r, in_sun(n, FRAGCOORD.xy));
	}
#ifdef OUT_AT_SEA
	if (in_mirror && is_sign(r)) {
		o = mix(vec3(dot(o, vec3(0.33))), o, 0.5) * 0.3;
	}
#endif
	ALBEDO = packed_colour(o, id);
}
