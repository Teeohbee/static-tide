// How the ward's surfaces take light. Colours are display (sRGB) values throughout. Shared by the ward and its people.
// Outputs: ALBEDO is the lit colour with six bits of the shape's id in its lowest bits; ROUGHNESS carries the other
// five and what kind of thing it is, for the ink (ward_picture.glsl).

global uniform float ward_time;
global uniform float ward_broken_signs;  // 1 in a storm
global uniform vec4 ward_sunlight;   // a: rain
global uniform vec4 ward_light_up;   // a: night
global uniform vec4 ward_light_down; // a: day
global uniform vec4 ward_zenith;     // a: lamps
global uniform vec4 ward_horizon;    // a: city
global uniform vec4 ward_sun;        // a: adverts
global uniform vec4 ward_shadow_x;   // World to shadow map: each row dots with vec4(world, 1)
global uniform vec4 ward_shadow_y;
global uniform vec4 ward_shadow_z;
global uniform vec4 ward_tug_lamp;   // Where the tug's lamps are, and how strong: they light what the volume doesn't reach
#ifdef OUT_AT_SEA
#include "res://night/night_lights.gdshaderinc"
#endif
uniform float flicker = 1.0;  // 0 holds failing tubes steady
const float STUTTERS = 5.0;  // Changes a second at most, on or off: over three flashes a second can bring on a fit
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D shadow_map : filter_nearest, repeat_disable;
uniform sampler2D advert_sheet : filter_linear_mipmap, repeat_disable;
uniform sampler3D lamp_light : filter_linear, repeat_disable;
uniform sampler3D lamp_direction : filter_linear, repeat_disable;

const vec3 LIGHT_BOX_AT = vec3(-17.0, -1.0, -44.0);
const vec3 LIGHT_BOX = vec3(34.0, 25.0, 52.0);

const vec3 SODIUM = vec3(1.0, 0.80, 0.54);
const int WALL = 0;
const int METAL = 3;
const int GLASS = 1;
const int LIT = 2;
const int LEAF = 6;
const int PERSON = 7;
const int LAMP = 8;
const int TUG = 10;
const int TANK = 11;
const int CITY = 12;
const int AD = 16;
const int STRIP = 17;
const int CROWD = 18;
const int WHITE = 19;
const int NEON = 20;
const int GARDEN = 21;
const int SALVAGE = 22;

const int KIND_SOLID = 0;
const int KIND_THIN = 1;
const int KIND_LIT = 2;    // In the city: an advert
const int KIND_LIGHT = 3;  // In the city: a light strip

varying vec3 v_world;
varying vec3 v_normal;
varying flat vec4 v_extra;  // Role, signed id, random, sway
varying flat vec2 v_size;

vec4 nz(vec2 p) {
	return texture(noise_map, p);
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

bool is_city(int r) {
	return r == CITY || (r >= AD && r <= WHITE) || r == GARDEN;
}

float lamp_on(float moment) {
	return smoothstep(moment * 0.92, moment * 0.92 + 0.07, ward_zenith.a);
}

vec3 lamplight(vec3 p, out vec3 from) {
	vec3 q = (p - LIGHT_BOX_AT) / LIGHT_BOX;
	vec3 e = smoothstep(vec3(0.0), vec3(0.04), q) * (1.0 - smoothstep(vec3(0.96), vec3(1.0), q));
	float inside = e.x * e.y * e.z;
	vec3 to_tug = ward_tug_lamp.xyz - p;
	vec3 light = vec3(1.0, 0.78, 0.45) * ward_tug_lamp.w * (1.0 - inside) / (1.0 + dot(to_tug, to_tug) * 0.22);
	from = normalize(to_tug + vec3(1e-4));
	if (inside > 0.0) {
		light += textureLod(lamp_light, q, 0.0).rgb * inside;
		from = normalize(textureLod(lamp_direction, q, 0.0).xyz * inside + to_tug * (1.0 - inside) * 0.1 + vec3(1e-4));
	}
#ifdef OUT_AT_SEA
	light += night_lights(p);
#endif
	return light;
}

float in_sun(vec3 n, vec2 pixel) {
#ifdef OUT_AT_SEA
	const float SHADOWS_END = -235.0;
#else
	const float SHADOWS_END = -75.0;
#endif
	if (v_world.z < SHADOWS_END) {
		return 1.0;
	}
	vec4 at = vec4(v_world + n * 0.09, 1.0);
	vec3 p = vec3(dot(ward_shadow_x, at), dot(ward_shadow_y, at), dot(ward_shadow_z, at));
	if (any(lessThan(p.xy, vec2(0.0))) || any(greaterThan(p.xy, vec2(1.0)))) {
		return 1.0;
	}
	float lit = 0.0;
	float a = hash(pixel) * 6.28;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	for (int i = 0; i < 6; i++) {
		float f = float(i) + 0.5;
		vec2 off = turn * vec2(cos(f * 2.4), sin(f * 2.4)) * sqrt(f / 6.0) * 0.0007;
		lit += step(p.z - 0.0016, textureLod(shadow_map, p.xy + off, 0.0).r);
	}
	return lit / 6.0;
}

// The city's light: sodium, with cyan and magenta swelling through every building at once
vec3 show(float y) {
	float swell = 0.5 + 0.5 * sin(y * 0.035 - ward_time * 0.42);
	vec3 c = mix(vec3(0.46, 0.25, 0.11), vec3(0.10, 0.40, 0.50), smoothstep(0.30, 0.85, swell));
	return mix(c, vec3(0.56, 0.15, 0.44), smoothstep(0.70, 1.0, 0.5 + 0.5 * sin(y * 0.021 - ward_time * 0.21 + 1.0)) * 0.8);
}

// The adverts turn over together, every six seconds. Out at sea each keeps its own time, 4 to 11 seconds
vec3 advert(vec2 q, float cell, float distance_away) {
#ifdef OUT_AT_SEA
	float own = fract(cell * 8.0);
	float b = ward_time / mix(11.0, 4.0, own) + own * 37.0;
#else
	float b = ward_time / 6.0;
#endif
	float n = floor(b);
	float f = fract(b);
	float a = floor(cell * 8.0);
	float w = smoothstep(0.0, 0.13, f);
	float k = mod(a + n + 7.0 + step(1.0 - w, q.y), 8.0);
	vec2 u = vec2(q.x + 0.012 * sin(ward_time * 0.7), q.y);
	u = (u - 0.5) * (1.0 - 0.05 * f) + 0.5;
#ifdef OUT_AT_SEA
	u.y = (u.y - 0.5) * min(1.0, 2.0 * v_size.y / v_size.x) + 0.5;  // A wide one shows a band across the picture's middle
#endif
	vec2 g = (vec2(mod(k, 4.0), 1.0 - floor(k / 4.0)) + clamp(u, 0.01, 0.99)) / vec2(4.0, 2.0);
	vec3 c = textureLod(advert_sheet, vec2(g.x, 1.0 - g.y), clamp(log2(distance_away / 70.0) + 0.6, 0.0, 4.0)).rgb;
	float sheen = 1.0 - smoothstep(0.0, 0.10, abs(q.x + q.y * 0.4 - fract(b + 0.35) * 2.2 + 0.4));
	return c + sheen * 0.16 + (1.0 - smoothstep(0.0, 0.03, abs(q.y - 1.0 + w))) * step(w, 0.999) * 0.8;
}

// Fifty years of rain and sun: streaks down the walls, blotches, a little rust
vec3 worn(vec3 c, vec3 n) {
	bool level = abs(n.y) > 0.6;
	vec2 at = level ? v_world.xz : vec2(v_world.x + v_world.z, v_world.y);
	float streak = nz(at * (level ? vec2(0.11) : vec2(0.23, 0.028))).r;
	float patchy = streak * 0.6 + nz(at * 0.05).g * 0.4;
	c *= 0.90 + 0.18 * smoothstep(0.25, 0.75, patchy) - 0.10 * (1.0 - nz(at * 1.7).r);
	return mix(c, vec3(0.36, 0.20, 0.11), smoothstep(0.66, 0.78, streak) * 0.25);
}

// Years on the bed. `at` is in the find's own metres, so the marks swing with it; `foot` is how far below its hook it
// ends, negative if somebody is missing it and it gets a lighter coat
vec3 drowned(vec3 c, vec3 n, vec2 at, float foot) {
	float coat = foot < 0.0 ? 0.55 : 1.0;
	foot = abs(foot);
	vec4 patches = nz(at * 0.52 + foot * 3.7);
	float streak = nz(at * vec2(0.8, 0.09) + foot).r;
	float silt = 1.0 - smoothstep(0.05, 0.6, at.y + foot + (patches.g - 0.5) * 1.1);
	c *= 1.0 - 0.24 * coat * smoothstep(0.46, 0.60, streak);
	c = mix(c, vec3(0.40, 0.19, 0.09), smoothstep(0.64, 0.68, patches.r) * 0.6 * coat);
	c = mix(c, vec3(0.19, 0.25, 0.15), max(silt, 0.55 * step(0.6, n.y)) * 0.65 * coat);
	return c;
}

#ifdef OUT_AT_SEA
// Out at sea each tower has a light of its own, carried in its random number: NightSkyline.random_for
const vec3 TOWER_LIGHTS[5] = vec3[](vec3(1.0, 0.56, 0.20), vec3(1.0, 0.86, 0.62), vec3(0.30, 0.62, 1.0), vec3(0.95, 0.32, 0.66), vec3(0.42, 0.50, 0.62));
const int DARK = 4;
const float ODD_WINDOWS = 0.07;
const int BANDS = 1;
const int CROWN = 2;

bool is_tower() {
	return v_extra.z >= 1.0;
}

int tower_light() {
	return int((v_extra.z - 1.0) * 5.0);
}

// How it lights up, then a number of its own: how high it is, if it has a crown
int tower_finish(out float own) {
	float f = fract((v_extra.z - 1.0) * 5.0) * 3.0;
	own = (fract(f) - 0.05) / 0.9;
	return int(f);
}

// How brightly a wall shines all over: in bands right round it, or at the top
float tower_shine(vec3 n) {
	float own;
	int finish = tower_finish(own);
	if (abs(n.y) > 0.9 || tower_light() == DARK) {
		return 0.0;
	}
	if (finish == BANDS) {
		float y = v_world.y / 8.0;
		float soft = max(fwidth(y), 0.02);
		return 0.62 * mix(smoothstep(0.80 - soft, 0.80 + soft, fract(y)) * (1.0 - smoothstep(1.0 - soft, 1.0, fract(y))), 0.2, smoothstep(0.3, 0.8, soft));
	}
	if (finish == CROWN) {
		float high = own * 260.0;
		float up = (v_world.y - 9.0) / high;
		return up < 0.84 ? 0.0 : mix(0.30, 0.72, smoothstep(0.84, 1.0, up));
	}
	return 0.0;
}

bool has_windows() {
	float own;
	return tower_finish(own) != BANDS;
}

// Pink on the water means a special find, so the city's own turns to a dim mauve there
vec3 on_the_water(vec3 c) {
	float pink = max(min(c.r, c.b) - c.g, 0.0);
	return max(c - pink * vec3(1.6, 0.0, 0.5), 0.0);
}

// Any advert redder than it is green goes cool and dim there: red and pink, and amber and cream too
vec3 advert_on_the_water(vec3 c) {
	return mix(c, dot(c, vec3(0.33)) * vec3(0.50, 0.60, 0.68), smoothstep(0.02, 0.12, c.r - c.g));
}

// Its neon signs sink to embers there. Nearer neon is the ward's own
bool is_sign(int r) {
	return r == NEON && (v_world.z < -240.0 || v_world.x < -810.0);
}
#endif

vec3 city_colour(vec3 c, vec3 n, int r, vec2 uv, float distance_away) {
	float city = ward_horizon.a;
	float day_amount = ward_light_down.a;
	float l = step(0.08, dot(n, ward_sun.xyz));
	vec3 day = c * (mix(ward_light_down.rgb, ward_light_up.rgb, n.y * 0.5 + 0.5) + ward_sunlight.rgb * l * 1.1);
	float up = exp(-max(v_world.y - 9.0, 0.0) / 34.0);
	if (r == AD) {
		vec3 a = advert(clamp(uv / v_size, 0.0, 1.0), v_extra.z, distance_away);
		vec3 by_day = mix(vec3(dot(a, vec3(0.33))), a, 0.62) * vec3(0.60, 0.53, 0.44) + vec3(0.22, 0.19, 0.15);
#ifdef OUT_AT_SEA
		bool faces_us = abs(n.y) < 0.4;  // The city is on three sides out there
#else
		bool faces_us = n.z > 0.6;
#endif
		return faces_us ? mix(by_day, mix(vec3(dot(a, vec3(0.33))), a, 0.90) * vec3(1.08, 0.94, 0.90), ward_sun.a) * mix(1.0, 0.90, ward_sunlight.a) : day;
	}
	if (r == STRIP) {
		vec3 glow = show(v_world.y) * 0.9 + vec3(0.22, 0.13, 0.06);
#ifdef OUT_AT_SEA
		if (is_tower()) {
			glow = mix(glow, TOWER_LIGHTS[tower_light()] * (tower_light() == DARK ? 0.25 : 0.62), 0.85);
		}
#endif
		return mix(day * 1.04, glow, city) * (1.0 + 0.12 * sin(ward_time * 2.1) * city);
	}
	if (r == CROWD) {
		return day + c * vec3(0.50, 0.36, 0.22) * city;
	}
	if (r == WHITE) {
		return day + city * (vec3(0.07, 0.045, 0.03) + show(v_world.y) * 0.20 * up);
	}
	if (r == GARDEN) {
		return day + city * c * vec3(0.30, 0.26, 0.14);
	}
	vec2 q = uv * vec2(0.20, 0.31);
	float rib = step(0.42, fract(q.y));
	vec2 i = floor(vec2(q.x + hash(vec2(floor(q.y), v_extra.y)) * 3.0, q.y));
	float mullion = step(0.06, fract(q.x * 2.0));
	float h = hash(i + v_extra.y * 0.7);
	vec3 glass = mix(ward_zenith.rgb * 0.55 + 0.42, c, 0.35) * (ward_light_up.rgb + ward_sunlight.rgb * l);
	day = mix(day, glass, rib * mullion * 0.42 * (1.0 - city * 0.4));
	float hh = fract(h * 7.0);
	vec3 tint = hh < 0.36 ? vec3(1.0, 0.60, 0.25) : hh < 0.62 ? vec3(0.95, 0.80, 0.55) : hh < 0.86 ? vec3(0.22, 0.80, 0.84) : vec3(0.95, 0.32, 0.66);
#ifdef OUT_AT_SEA
	bool is_dark = tower_light() == DARK;
	vec3 own = TOWER_LIGHTS[tower_light()];
	tint = fract(h * 31.0) < ODD_WINDOWS ? TOWER_LIGHTS[int(hh * 4.0)] : own;
#endif
	float windowed = 1.0;
#ifdef OUT_AT_SEA
	float shine = tower_shine(n);
	windowed = has_windows() && shine == 0.0 ? 1.0 : 0.0;
#endif
	vec3 e = tint * windowed * rib * mullion * step(0.52, h) * (0.35 + 0.85 * fract(h * 13.0) * fract(h * 13.0) + 0.30 * step(0.93, h));
	float gleam = pow(max(1.0 - abs(fract(uv.x / v_size.x + v_extra.z) - 0.5) * 2.6, 0.0), 3.0) * day_amount;
	day += gleam * ward_sunlight.rgb * 0.55 + 0.05 * day_amount;
	vec3 wave = show(v_world.y + v_extra.z * 14.0);
	float led = (1.0 - smoothstep(0.03, 0.10, abs(fract(q.x * 0.5 + 0.25) - 0.5))) * step(0.35, fract(v_extra.z * 5.3));
	vec3 lit = day * (1.0 - 0.30 * city) + city * (e * 0.80 + wave * (0.16 + 0.46 * up)
		+ wave * led * (0.30 + 0.45 * pow(0.5 + 0.5 * sin(v_world.y * 0.09 - ward_time * 0.9), 4.0)));
#ifdef OUT_AT_SEA
	// Near black by night, coloured only at the foot, with a few sharp windows that melt into a glow too far off to tell apart
	float share = mix(0.10, 0.34, step(0.72, hash(vec2(i.y, v_extra.y)))) * (is_dark ? 0.3 : 1.0);
	float melts = smoothstep(0.35, 0.9, max(fwidth(q.x), fwidth(q.y)));
	vec3 windows = mix(tint * rib * mullion * step(1.0 - share, h) * (0.75 + 0.6 * fract(h * 13.0)), own * share * 0.62, melts);
	vec3 dark = day * 0.22 + city * (windows * windowed * 1.25 + wave * 0.62 * exp(-max(v_world.y - 9.0, 0.0) / 16.0)
		+ (is_dark ? vec3(0.0) : own * windowed) * led * step(0.7, fract(v_extra.z * 9.7)) * 0.5);
	return mix(lit + city * own * shine * 0.6, dark + city * own * shine, ward_light_up.a);
#else
	return lit;
#endif
}

// Panes, bulbs and bent tubes. Each has its own moment of coming on.
bool is_lamp(vec3 c, int r, vec2 uv, vec3 to_eye, out vec3 e) {
	float m = v_extra.z;
	if (r == LIT) {
		if (v_world.y < 0.0) {
			e = mix(vec3(1.0, 0.70, 0.32), vec3(0.42, 0.86, 0.70), step(0.5, m)) * (0.72 + 0.35 * nz(uv * 0.2 + m).r);
			return true;
		}
		float o = lamp_on(m);
		if (o < 0.03) {
			return false;
		}
		float curtain = nz(vec2(uv.x * 0.5 + m, uv.y * 0.05)).r;
		float who = (1.0 - smoothstep(0.14, 0.18, length((uv - vec2(v_size.x * (0.3 + 0.4 * m), v_size.y * 0.26)) * vec2(1.0, 0.60))))
			* step(0.70, fract(m * 9.0)) * step(1.0, v_size.x);
		vec3 w = mix(vec3(1.0, 0.66, 0.27), vec3(1.0, 0.84, 0.50), fract(m * 5.0)) * (0.88 + 0.34 * curtain);
		e = mix(vec3(0.24, 0.30, 0.40), w * 0.92 * mix(1.0, 0.42, who), o);
		return true;
	}
	if (r == LAMP) {
		e = mix(c * (ward_light_up.rgb + ward_sunlight.rgb * 0.6) * 0.92, mix(c * vec3(0.98, 0.66, 0.36), c * vec3(1.06, 1.0, 0.86), smoothstep(0.15, 0.85, abs(dot(normalize(v_normal), to_eye)))), lamp_on(m));
		return true;
	}
	if (r == NEON) {
		float d = 0.0;
		float held = floor(ward_time * STUTTERS) / STUTTERS;
		if (m < 0.79) {
			d = lamp_on(m / 0.78);
			float f = nz(vec2(held * 0.09, m * 5.3)).b;
			float g = nz(vec2(held * 0.03 + m * 2.0, m)).r;
			d *= mix(1.0, 0.15, ward_broken_signs * step(0.52, g) * step(0.45, f));
		} else if (m < 0.93) {
			d = lamp_on((m - 0.80) / 0.12);
			float f = nz(vec2(held * 0.13, m * 3.7)).b;
			float g = nz(vec2(held * 0.021 + m, m)).r;
			d *= mix(1.0, 0.12, flicker * step(0.60, g) * step(0.38, f));
		}
		vec3 off = mix(c, vec3(1.0), 0.35) * (ward_light_up.rgb + ward_sunlight.rgb * 0.5) * mix(0.86, 0.55, step(0.95, m));
		float core = pow(abs(dot(normalize(v_normal), to_eye)), 3.0);
		e = mix(off, mix(c * c * 1.15, mix(c, vec3(1.0, 0.97, 0.92), 0.35), core * 0.75) * 1.65, d);
		return true;
	}
	return false;
}

vec3 ward_colour(vec3 c, vec3 n, int r, float sun) {
	float night = ward_light_up.a;
	float l = step(0.10, dot(n, ward_sun.xyz)) * step(0.5, sun);
	float f = abs(n.y) > 0.6 ? 1.0 : abs(n.x) > abs(n.z) ? 0.0 : 0.5;
	vec3 o = c * (mix(ward_light_down.rgb, ward_light_up.rgb, f) + ward_sunlight.rgb * l * 1.1);
	vec3 from;
	vec3 g = lamplight(v_world + n * 0.5, from) * SODIUM;
	float level = max(max(g.r, g.g), g.b) + 1e-4;
	float t = level * (dot(n, from) > -0.25 ? 1.0 : 0.35);
	vec3 h = mix(vec3(1.0), g / level, 0.75);
	float a = smoothstep(0.05, 1.5, t) * 0.62;
	o += c * h * vec3(1.1, 0.95, 0.8) * a * (1.0 - ward_light_down.a);
#ifdef OUT_AT_SEA
	o += c * beam_light(v_world, n, r == TANK || r == LEAF) * (1.0 - 0.6 * ward_light_down.a);
#endif
	if (r == TUG || r == PERSON) {
		o += c * c * vec3(0.42, 0.30, 0.24) * night;
	}
	return o;
}

int kind_of(int r, bool thin) {
	if (r == LIT || r == AD) {
		return KIND_LIT;
	}
	if (r == NEON || r == LAMP || r == STRIP) {
		return KIND_LIGHT;
	}
	return thin ? KIND_THIN : KIND_SOLID;
}

float packed_kind(int kind, int id) {
	return float(kind * 32 + (id & 31)) / 127.0;
}

vec3 packed_colour(vec3 c, int id) {
	int high = id >> 5;
	uvec3 bits = uvec3(packHalf2x16(vec2(max(c.r, 0.002), 0.0)), packHalf2x16(vec2(max(c.g, 0.002), 0.0)), packHalf2x16(vec2(max(c.b, 0.002), 0.0)));
	bits = (bits & uvec3(0xfffcu)) | uvec3(uint(high & 3), uint((high >> 2) & 3), uint((high >> 4) & 3));
	return vec3(unpackHalf2x16(bits.r).x, unpackHalf2x16(bits.g).x, unpackHalf2x16(bits.b).x);
}
