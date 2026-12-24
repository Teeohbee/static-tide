#[vertex]
#version 450
layout(location = 0) out vec2 uv;

void main() {
	vec2 at = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);
	uv = vec2(at.x, 1.0 - at.y);
	gl_Position = vec4(at * 2.0 - 1.0, 0.0, 1.0);
}

#[fragment]
#version 450
#include "res://world_v2/look/ward_picture_lib.glslinc"

layout(set = 0, binding = 1) uniform sampler2D colour_map;
layout(set = 0, binding = 2) uniform sampler2D depth_map;
layout(set = 0, binding = 3) uniform sampler2D normal_map;
layout(set = 0, binding = 4) uniform sampler2D mirror_map;
layout(set = 0, binding = 5) uniform sampler2D noise_map;
layout(set = 0, binding = 6) uniform sampler3D lamp_light;

#include "res://lookdev/night/night_sea.glslinc"

const int THIN = 1;
const int LIT = 2;
const int LIGHT = 3;
const int FIRST_PERSON = 1960;
const int LAST_PERSON = 1989;
const float NOTHING = 1e5;

struct Sample {
	float depth;  // Metres along the view, 0 for sky
	vec3 normal;  // In view space
	int id;
	int kind;
};

vec4 nz(vec2 p) {
	return texture(noise_map, p);
}

vec4 mirrored(vec2 u) {
	return ward.size.w > 1.5 ? vec4(0.0) : texture(mirror_map, u);
}

ivec2 pixel(vec2 u) {
	ivec2 size = ivec2(ward.size.xy);
	return clamp(ivec2(vec2(u.x, 1.0 - u.y) * ward.size.xy), ivec2(0), size - 1);
}

float metres(float raw) {
	return raw <= 0.0 ? 0.0 : ward.lens.w / (raw + ward.lens.z);
}

float depth_of(vec2 u) {
	return metres(texelFetch(depth_map, pixel(u), 0).r);
}

int packed_of(ivec2 p) {
	return int(texelFetch(normal_map, p, 0).a * 255.0 + 0.5) & 127;
}

Sample look(ivec2 p) {
	p = clamp(p, ivec2(0), ivec2(ward.size.xy) - 1);
	Sample s;
	s.depth = metres(texelFetch(depth_map, p, 0).r);
	if (s.depth <= 0.0) {
		s.normal = vec3(0.0, 0.0, 1.0);
		s.id = 0;
		s.kind = 0;
		return s;
	}
	vec4 n = texelFetch(normal_map, p, 0);
	s.normal = normalize(n.xyz * 2.0 - 1.0);
	int low = int(n.a * 255.0 + 0.5) & 127;
	uvec3 bits = uvec3(floatBitsToUint(texelFetch(colour_map, p, 0).rgb)) >> 13;  // A half float's lowest bits
	s.kind = low >> 5;
	s.id = (low & 31) | (int(bits.r & 3u) << 5) | (int(bits.g & 3u) << 7) | (int(bits.b & 3u) << 9);
	return s;
}

vec3 ray(vec2 u) {
	return normalize(mat3(ward.camera) * vec3((u * 2.0 - 1.0) * ward.lens.xy, -1.0));
}

vec3 eye() {
	return ward.camera[3].xyz;
}

vec3 forwards() {
	return -ward.camera[2].xyz;
}

// True where the ray meets the water before anything else
bool meets_water(vec3 rd, float depth, out vec3 at, out float to_water, out float to_thing) {
	to_thing = depth <= 0.0 ? NOTHING : depth / dot(rd, forwards());
	to_water = to_the_sea(eye(), rd, to_thing);
	at = eye() + rd * to_water;
	return to_water < to_thing;
}

// How far below the water the thing at u is
float depth_below(vec2 u) {
	vec3 rd = ray(u);
	float d = depth_of(u);
	if (d <= 0.0) {
		return 99.0;
	}
	float far = d / dot(rd, forwards());
	vec3 at = eye() + rd * far;
	return (uSwell < 0.001 ? 0.0 : wave_height(at.xz, far)) - at.y;
}

const int LAMP_COUNT = 5;
const vec4 LAMPS[LAMP_COUNT] = vec4[](vec4(-538.5, 5.0, 183.0, 16.0), vec4(-29.0, 6.0, 20.0, 5.0), vec4(-46.0, 5.0, 28.0, 4.0), vec4(-58.0, 7.0, 10.0, 6.0), vec4(34.0, 6.0, 6.0, 5.0));

// Lights too far apart for the lamp volume: the lantern at Washline, then home
vec3 work_lamp(vec3 p) {
	vec3 to_lamp = sea.work_lamp.xyz - p;
	return vec3(1.0, 0.72, 0.38) * sea.work_lamp.w / (1.0 + dot(to_lamp, to_lamp) * 0.34);
}

vec3 far_lamps(vec3 p, float on) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < LAMP_COUNT; i++) {
		vec3 to_lamp = LAMPS[i].xyz - p;
		light += (i == 0 ? vec3(0.18, 0.88, 0.82) : vec3(1.0, 0.65, 0.3)) * LAMPS[i].w * on / (1.0 + dot(to_lamp, to_lamp) * 0.10);
	}
	return light;
}

// Metres from the city's walls, which stand on three sides
float off_the_city(vec3 p) {
	return min(p.z + 240.0, min(p.x + 810.0, 1165.0 - p.x));
}

vec3 lamplight(vec3 p) {
	vec3 q = (p - vec3(-17.0, -1.0, -44.0)) / vec3(34.0, 25.0, 52.0);
	vec3 e = smoothstep(vec3(0.0), vec3(0.06), q) * (1.0 - smoothstep(vec3(0.94), vec3(1.0), q));
	float inside = e.x * e.y * e.z;
	vec3 to_tug = ward.tug_lamp.xyz - p;
	return textureLod(lamp_light, clamp(q, 0.0, 1.0), 0.0).rgb * inside
		+ vec3(1.0, 0.78, 0.45) * ward.tug_lamp.w * (1.0 - inside) / (1.0 + dot(to_tug, to_tug) * 0.22)
		+ far_lamps(p, ward.zenith.a) + work_lamp(p);
}

vec3 show(float y) {
	float swell = 0.5 + 0.5 * sin(y * 0.035 - uT * 0.42);
	vec3 c = mix(vec3(0.46, 0.25, 0.11), vec3(0.10, 0.40, 0.50), smoothstep(0.30, 0.85, swell));
	return mix(c, vec3(0.56, 0.15, 0.44), smoothstep(0.70, 1.0, 0.5 + 0.5 * sin(y * 0.021 - uT * 0.21 + 1.0)) * 0.8);
}

// The haze over the city that catches its light, and beams that swing together
vec3 dome(vec3 d) {
	float g = exp(-max(d.y, 0.0) * 2.6) * mix(0.12, 1.0, smoothstep(0.75, -0.35, d.z));
	return show(d.y * 170.0) * g * uCity * (1.0 + 0.55 * uRain);
}

float beams(vec3 d) {
	if (d.z > -0.1) {
		return 0.0;
	}
	float s = 0.0;
	vec2 q = vec2(d.x, d.y) / -d.z;
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		float a = 0.42 * sin(uT * 0.16 + 1.2) * (i % 2 == 0 ? 1.0 : -1.0) + (f - 1.5) * 0.10;
		vec2 v = q - vec2(-0.42 + f * 0.30, 0.10);
		vec2 along = vec2(sin(a), cos(a));
		float al = dot(v, along);
		float ac = abs(dot(v, vec2(along.y, -along.x)));
		s += falling(0.014 + max(al, -0.2) * 0.055, 0.0, ac) * step(0.0, al) * exp(-al * 1.5);
	}
	return s * uCity;
}

float stars(vec3 d) {
	vec2 q = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0))) * 48.0;
	vec2 cell = floor(q);
	float h = hash(cell);
	vec2 at = vec2(hash(cell + 11.0), hash(cell + 23.0)) * 0.7 + 0.15;
	float size = mix(0.05, 0.12, fract(h * 57.0));
	float twinkle = 0.75 + 0.25 * sin(uT * (0.8 + h) + h * 90.0);
	return step(0.80, h) * falling(size, size * 0.4, length(fract(q) - at)) * twinkle * smoothstep(0.06, 0.32, d.y);
}

const float FRONT_AT = -1.75;  // Radians round from north: over Washline and the open sea south of it

float round_from(vec3 d, float azimuth) {
	float a = atan(d.x, -d.z) - azimuth;
	return abs(mod(a + 3.14159265, 6.2831853) - 3.14159265);
}

// The front: a shelf of cloud that stands in the west, then closes over the whole sky
vec3 storm_front(vec3 c, vec3 d) {
	float shows = sea.weather.y;
	if (shows < 0.01) {
		return c;
	}
	float near = sea.weather.x;
	float off = round_from(d, FRONT_AT);
	vec2 q = vec2(atan(d.x, -d.z) * 1.6, d.y * 3.0);
	float heads = 1.0 - abs(nz(q * vec2(0.34, 0.30) + vec2(uT * 0.0011, 0.3)).r * 2.0 - 1.0);  // Rounded tops, creased between
	float billow = heads * 0.60 + nz(q * 0.12 + vec2(uT * 0.0007, 0.0)).r * 0.75 - 0.72;
	float top = mix(0.40, 1.9, smoothstep(0.0, 0.8, near)) * (1.0 - smoothstep(0.75 + near * 2.0, 1.45 + near * 2.4, off)) + billow * 0.36;
	float inside = top - d.y;
	if (inside < 0.0) {
		return c;
	}
	vec3 slate = mix(ward.horizon.rgb, ward.zenith.rgb, 0.85) * vec3(0.40, 0.42, 0.62) + vec3(0.012, 0.014, 0.024);
	float shade = floor(clamp(inside * 2.4 - heads * 0.55 + 0.35, 0.0, 0.99) * 4.0) / 4.0;
	vec3 cloud = slate * mix(1.70, 0.70, shade);
	cloud = mix(cloud, mix(ward.horizon.rgb, vec3(1.0), 0.25) * 0.9, falling(0.026, 0.014, inside) * 0.75 * (1.0 - near));
	float slant = atan(d.x, -d.z) * 7.0 + d.y * 3.5;
	float rain = step(0.50, nz(vec2(slant * 0.16, 0.4)).r) * 0.5 + step(0.56, nz(vec2(slant * 0.41, 0.8)).g) * 0.5;
	float hangs = falling(0.16, 0.10, d.y + 0.05 * nz(vec2(slant * 0.05, 0.1)).r);
	cloud = mix(cloud, slate * mix(0.92, 1.22, rain), hangs * (1.0 - near));
	cloud = mix(cloud, ward.horizon.rgb * 0.85, falling(0.030, 0.012, d.y) * 0.75 * (1.0 - near));  // A last slit of light along the sea
	return mix(c, cloud, shows * mix(1.0, 0.55, near));
}

// One bolt behind the city, for as long as the flash lasts
vec3 bolt(vec3 c, vec3 d) {
	float lit = sea.weather.z;
	if (lit < 0.30 || d.y < 0.0) {
		return c;
	}
	float a = mod(atan(d.x, -d.z) - sea.weather.w + 3.14159265, 6.2831853) - 3.14159265;
	float seed = sea.weather.w * 7.0;
	float bends = (nz(vec2(d.y * 0.55 + seed, 0.2)).r - 0.5) * 0.20 + (nz(vec2(d.y * 2.6 + seed, 0.7)).g - 0.5) * 0.09;
	float fork = (nz(vec2(d.y * 0.9 + seed, 0.9)).r - 0.5) * 0.55 + (d.y - 0.30) * -0.5;
	float line = falling(0.0046, 0.0020, abs(a - bends)) * step(d.y, 0.62);
	line = max(line, falling(0.0026, 0.0010, abs(a - bends - fork * step(d.y, 0.30) * (0.30 - d.y) * 2.0)) * step(d.y, 0.30) * step(0.09, d.y));
	float halo = falling(0.10, 0.0, abs(a - bends)) * step(d.y, 0.62) * 0.35;
	return mix(c, vec3(1.0), max(line, halo) * smoothstep(0.30, 0.55, lit));
}

vec3 sky(vec3 d) {
	float y = d.y;
	vec3 zenith = ward.zenith.rgb;
	vec3 horizon = ward.horizon.rgb;
	vec3 c = mix(horizon, zenith, clamp(floor(clamp(y + 0.02, 0.0, 0.8) * 10.0) / 7.0, 0.0, 1.0) * 0.55 + 0.45 * smoothstep(-0.02, 0.62, y));
	vec2 q = vec2(atan(d.x, -d.z) * 1.4, y * 2.4);
	float n = nz(q * 0.23 + vec2(uT * 0.0006, 0.18)).r * 0.72 + nz(q * 0.8 + vec2(uT * 0.0012, 0.0)).r * 0.28;
	float m = n - 0.575 + 0.10 * falling(0.5, 0.0, abs(y - 0.38)) + 0.16 * uRain - 0.22 * (1.0 - ward.weather.y);
	c += vec3(0.85, 0.88, 0.80) * stars(d) * ward.weather.z * smoothstep(0.5, 1.0, uNight);
	vec3 cloud = min(mix(vec3(1.0), horizon, 0.42) * (ward.light_up.rgb + ward.sunlight.rgb * 0.7), vec3(1.0)) * vec3(0.97, 0.94, 0.88);
	c = mix(c, cloud, step(0.0, m) * mix(0.80, 0.45, uNight));
	c = mix(c, mix(ward.light_down.rgb * 0.62, horizon * 0.72, 0.4), falling(0.006, 0.002, abs(m)) * 0.6);
	c = bolt(storm_front(c, d), d);
	vec3 g = dome(d);
	float k = max(g.r, g.b);
	c += show(y * 170.0) * (step(0.22, k) * 0.10 + step(0.42, k) * 0.12 + step(0.66, k) * 0.12);
	return c + show(120.0) * step(0.22, beams(d)) * 0.14;
}

// City light on the water gives out before it reaches the ward
float spill(vec3 p) {
	return falling(330.0, 110.0, off_the_city(p));
}

float fog_at(float d) {
	return 1.0 - exp(-max(d - 26.0, 0.0) * ward.fog.a);
}

float stepped_fog(float k) {
	return floor(k * 6.0 + 0.5) / 6.0;
}

// --- Ink ---

struct Edges {
	float depth;
	float normal;
	float id;
};

bool is_uninked_person(Sample s) {
	return mod(ward.size.w, 2.0) < 0.5 && s.id >= FIRST_PERSON && s.id <= LAST_PERSON;
}

Edges edges(Sample c, Sample a, Sample b, Sample d, Sample f) {
	Edges e;
	if (is_uninked_person(c) || is_uninked_person(a) || is_uninked_person(b) || is_uninked_person(d) || is_uninked_person(f)) {
		return Edges(0.0, 0.0, 0.0);
	}
	vec4 z = vec4(a.depth, b.depth, d.depth, f.depth);
	vec4 iz = mix(vec4(0.0), 1.0 / max(z, vec4(0.1)), step(0.001, z));
	float i = c.depth > 0.0 ? 1.0 / c.depth : 0.0;
	float most = max(max(max(iz.x, iz.y), max(iz.z, iz.w)), i) + 1e-6;
	float l = max(abs(iz.x + iz.y - 2.0 * i), abs(iz.z + iz.w - 2.0 * i)) / most;
	float nd = 0.0;
	if (c.depth > 0.0) {
		nd = 1.0 - min(min(dot(c.normal, a.normal), dot(c.normal, b.normal)), min(dot(c.normal, d.normal), dot(c.normal, f.normal)));
	}
	e.depth = smoothstep(0.012, 0.035, l);
	e.normal = smoothstep(0.10, 0.45, nd);
	e.id = a.id != c.id || b.id != c.id || d.id != c.id || f.id != c.id ? 1.0 : 0.0;
	return e;
}

// Dark brown by default; in sun it takes the colour of what it outlines; by a lamp it goes copper, then gold
vec3 ink_at(vec3 p, vec3 under, vec3 n, float sunny, float allow) {
	vec3 brown = mix(vec3(0.055, 0.035, 0.028), vec3(0.17, 0.10, 0.07), uDay);
	float l = smoothstep(0.05, 0.3, dot(n, ward.sun.xyz)) * sunny;
	vec3 own = under * under * vec3(0.62, 0.50, 0.56) + vec3(0.05, 0.02, 0.06);
	vec3 k = mix(brown, own, uDay * (0.30 + 0.55 * l));
	vec3 g = lamplight(p);
	float level = max(max(g.r, g.g), g.b) + 1e-4;
	vec3 gold = mix(vec3(1.0, 0.70, 0.27), g / level, 0.30);
	float lu = dot(under, vec3(0.3, 0.55, 0.15));
	float can = (1.0 - uDay) * smoothstep(0.07, 0.13, lu) * allow;
	vec3 copper = gold * vec3(0.50, 0.40, 0.42);
	k = mix(k, copper, step(0.22, level) * can * 0.85);
	return mix(k, mix(gold * 0.78, copper * 0.95, smoothstep(0.42, 0.62, lu)), step(0.38, level) * can * 0.8);
}

vec3 thing(vec2 u, vec3 rd, float to_thing) {
	ivec2 p = pixel(u);
	int reach = max(1, int(0.72 * ward.size.z + 0.5));
	Sample c = look(p);
	Sample a = look(p + ivec2(reach, 0));
	Sample b = look(p - ivec2(reach, 0));
	Sample d = look(p + ivec2(0, reach));
	Sample f = look(p - ivec2(0, reach));
	Edges e = edges(c, a, b, d, f);
	if (c.depth <= 0.0) {
		return mix(sky(rd), vec3(0.12, 0.08, 0.06), e.depth * 0.5 * uDay);
	}
	vec3 at = eye() + rd * to_thing;
	bool city = off_the_city(at) < 9.0;
	bool shining = city && c.kind >= LIT;
	vec3 under = texelFetch(colour_map, p, 0).rgb;
	float fog = stepped_fog(fog_at(c.depth) * (shining ? 0.42 : c.kind == LIGHT && !city ? 0.2 : c.kind == LIT && !city ? 0.45 : 1.0));
	if (c.depth > 40.0 && !city && c.kind != LIGHT) {
		fog = max(fog, 0.22);
	}
	if (city && !shining) {
		fog = max(fog, (0.14 + 0.14 * step(rd.y * c.depth + 6.0, 38.0)) * (1.0 - 0.55 * uDay));
	}
	vec3 o = mix(under, ward.fog.rgb + dome(rd) * 0.25, fog);
	float k = city ? max(e.depth * 0.7, e.normal * 0.3)
		: max(e.depth, max(e.id * 0.72 * step(c.depth, 55.0), e.normal * 0.55 * step(c.depth, 34.0)));
	if ((city && c.kind == LIT) || (!city && c.kind == LIGHT)) {
		k *= 0.25;
	}
	k *= 1.0 - fog;
	bool thin = c.kind == THIN || a.kind == THIN || b.kind == THIN || d.kind == THIN || f.kind == THIN;
	vec4 z = vec4(a.depth, b.depth, d.depth, f.depth);
	vec4 jump = mix(vec4(1.0), abs(c.depth / max(z, 0.1) - 1.0), step(0.001, z));
	float gold = !thin && max(max(jump.x, jump.y), max(jump.z, jump.w)) > 0.0085 ? 1.0 : 0.0;
	vec3 line;
	if (city) {
		line = mix(mix(vec3(0.20, 0.14, 0.10), ward.fog.rgb, 0.55), show(at.y) * 0.9 + 0.1, uCity * 0.7);
	} else {
		float dark = 1.0 - uDay;
		if (thin) {
			k *= c.kind == THIN ? mix(1.0, 0.72, dark) : mix(1.0, 0.10, dark);
		} else if (gold < 0.5) {
			k *= mix(1.0, 0.80, dark);
		}
		line = ink_at(at, under, mat3(ward.camera) * c.normal, 1.0 - uRain, gold);
	}
	o = mix(o, line, k * mix(1.0, 0.55, smoothstep(45.0, 75.0, c.depth) * (city ? 0.0 : 1.0)));
	return o + lamplight(eye() + rd * min(to_thing * 0.85, 40.0)) * 0.03 * uNight * (1.0 + uRain);
}

// --- Water ---

vec3 ripple(vec2 p, float amount, float scale) {
	const float E = 0.012;
	vec2 q = p * scale;
	vec2 m = vec2(uT * 0.010, uT * 0.0065);
	vec2 u = q * 0.6 + m;
	vec2 v = q * 1.1 - m.yx * 1.3;
	float c = nz(u).r;
	float d = nz(v).g;
	vec2 g = vec2(nz(u + vec2(E, 0.0)).r - c, nz(u + vec2(0.0, E)).r - c)
		+ 0.7 * vec2(nz(v + vec2(E, 0.0)).g - d, nz(v + vec2(0.0, E)).g - d);
	return vec3(g.x, 0.0, g.y) * amount * 7.0;
}

vec2 bent(vec2 u, vec3 n, float to_water, float k) {
	vec2 r = u + n.xz * vec2(0.022, 0.030) * k / (0.6 + to_water * 0.03);
	return depth_below(r) > 0.0 ? r : u;
}

// Rgb is black where the mirror is empty; its alpha is 0.5 for the ward and 1 for the city
vec3 reflection(vec4 m, vec3 at, vec3 sky_colour) {
	float cover = clamp(m.a * 2.0, 0.0, 1.0);
	float city = smoothstep(0.62, 0.92, m.a);
	return m.rgb * mix(1.0, mix(0.10, 1.0, spill(at)), city * uNight) + sky_colour * (1.0 - cover);
}

vec2 rain_rings(vec2 p, float to_water, out float ring) {
	vec2 g = p * 1.5;
	vec2 cell = floor(g);
	float hh = hash(cell);
	vec2 c = fract(g) - 0.5 - (vec2(hash(cell + 3.0), hash(cell + 7.0)) - 0.5) * 0.5;
	float age = fract(uT * 1.25 + hh * 9.0);
	ring = falling(0.055, 0.02, abs(length(c) - age * 0.42)) * (1.0 - age) * uRain * falling(44.0, 12.0, to_water);
	return normalize(c + 1e-4) * ring;
}

float pen(vec3 p, float to_water) {
	float s = log(to_water) * 9.0;
	float n = nz(vec2(p.x * 0.05 / (0.35 + to_water * 0.012), s * 0.13) + vec2(uT * 0.006, 0.0)).r;
	float x = s + n * 3.5;
	return falling(0.055, 0.02, abs(fract(x) - 0.5))
		* step(0.60, nz(vec2(p.x * 0.10 / (0.35 + to_water * 0.02) + floor(x) * 0.37, floor(x) * 0.21 + uT * 0.003)).r);
}

#include "res://lookdev/night_haul/still_water.glslinc"

// The water's drawn marks: how much of the reflection shows, how far it is cut sideways, glitter and pen strokes
struct Marks {
	float band;
	float cut;
	float sway;
	float glitter;
	float pen;
	float row;
};

Marks marks_on_lens(vec3 at, float to_water, float gap) {
	float s = log(to_water) * 11.0;
	float x = s + nz(vec2(at.x * 0.022 / (0.35 + to_water * 0.012) + uT * 0.004, s * 0.03)).r * 3.0;
	float pair = floor(x * 0.5);
	Marks m;
	m.row = floor(x);
	m.cut = hash(vec2(m.row, 4.0)) - 0.5;
	m.sway = sin(uT * 0.8 + m.row);
	m.band = step(gap, fract(x));
	m.glitter = step(0.90, fract(x * 0.5)) * step(0.62, nz(vec2(at.x * 0.06 / (0.3 + to_water * 0.02) + pair * 0.37, pair * 0.21 + uT * 0.004)).r);
	m.pen = pen(at, to_water);
	return m;
}

// One size of the marks laid on the water itself, for rows `cell` metres apart; `here` thins them out as another size takes over
Marks marks_in_world(vec2 p, float cell, float here, float gap) {
	vec2 q = p / cell;
	vec4 drift = nz(q * vec2(0.020, 0.044) + vec2(uT * 0.004, 0.0));
	float x = q.y * 0.6 + drift.r * 6.0 + drift.g * 1.5;
	float pair = floor(x * 0.5);
	Marks m;
	m.row = floor(x);
	m.cut = (hash(vec2(m.row, 4.0)) - 0.5) * here;
	m.sway = sin(uT * 0.8 + m.row) * here;
	m.band = step(gap * here, fract(x));
	m.glitter = step(1.0 - 0.10 * here, fract(x * 0.5)) * step(0.60, nz(vec2(q.x * 0.075 + pair * 0.37, pair * 0.21 + uT * 0.004)).r);
	float y = q.y * 0.5 + drift.b * 5.0 + drift.r * 1.5;
	m.pen = falling(0.055 * here, 0.02 * here, abs(fract(y) - 0.5))
		* step(0.58, nz(vec2(q.x * 0.10 + floor(y) * 0.37, floor(y) * 0.21 + uT * 0.003)).r);
	return m;
}

Marks marks_at(vec3 at, float to_water, vec3 rd, float gap) {
	if (uOnLens > 0.5) {
		return marks_on_lens(at, to_water, gap);
	}
	float size = log2(max(to_water, 1.0) * mix(0.10, 0.035, smoothstep(0.15, 0.9, -rd.y)));
	float over = smoothstep(0.25, 0.75, fract(size));
	Marks a = marks_in_world(at.xz, exp2(floor(size)), 1.0 - over, gap);
	Marks b = marks_in_world(at.xz + 37.0, exp2(floor(size) + 1.0), over, gap);
	a.band *= b.band;
	a.cut += b.cut;
	a.sway += b.sway;
	a.glitter = max(a.glitter, b.glitter);
	a.pen = max(a.pen, b.pen);
	a.row = over < 0.5 ? a.row : b.row;
	return a;
}

vec3 foam_light() {
	return mix(ward.light_up.rgb, vec3(0.62, 0.70, 0.74), 0.42 * uNight);
}

// The swell in flat tones: dark in the troughs and on the faces, green where the light comes through a crest
vec3 swell_shade(vec3 c, vec3 at, vec3 wave, float to_water) {
	if (uSwell < 0.001) {
		return c;
	}
	float open_sea = shelter(at.xz);
	float wobble = (nz(at.xz * 0.045).r - 0.5) * 0.6;
	float up = wave.x / uSwell + wobble * open_sea;
	float faces = dot(wave.yz, WIND) + wobble * 0.08 * uSwell;
	vec3 lit = ward.shallow.rgb + foam_light() * 0.09;
	c = mix(c, c * 0.55, step(0.045, faces));
	c *= mix(1.0, 0.75, step(up, -0.50));
	c = mix(c, lit * vec3(0.95, 1.18, 1.12), step(faces, -0.03) * 0.42 * open_sea);
	float through = mix(0.25, 1.0, smoothstep(0.2, 0.8, uSwell));  // Only a big sea lets much light through its crests
	c = mix(c, lit * vec3(1.10, 1.50, 1.40), step(0.62, up) * 0.45 * through);
	return mix(c, lit * vec3(1.35, 2.00, 1.80), step(1.05, up) * 0.50 * through);
}

// White water: torn along the crests, then lace on the backs and long streaks down the wind
vec3 white_water(vec3 c, vec3 at, vec3 wave, float to_water, float gust) {
	float rough = sea.swell.w * shelter(at.xz);
	if (rough < 0.02 || uSwell < 0.001) {
		return c;
	}
	vec2 p = at.xz - WIND * uSea * 1.3;
	vec2 q = vec2(dot(p, WIND), dot(p, vec2(-WIND.y, WIND.x)));
	float near = 1.0 - smoothstep(60.0, 240.0, to_water);
	float torn = nz(q * vec2(0.110, 0.045)).r * 0.55 + nz(q * vec2(0.34, 0.19)).g * 0.45;
	float holes = nz(q * vec2(0.40, 0.30) + torn * 0.35).r;
	float crest = wave.x / uSwell - 1.0 + (rough - 1.0) * 0.6;
	float breaks = crest * 0.60 + (torn - 0.5) * 1.5;
	float web = abs(holes - 0.5);
	float cap = step(0.16, breaks) * step(web, 0.035 + max(breaks - 0.16, 0.0) * 0.42);
	float shade = step(0.10, breaks) * step(web, 0.075 + max(breaks - 0.10, 0.0) * 0.5);
	float lace = step(-0.16, breaks) * step(web, 0.016) * near;
	float streak = step(0.74 - 0.10 * gust, nz(q * vec2(0.032, 0.44)).g) * step(0.56 - 0.10 * gust, nz(q * vec2(0.09, 0.60) + 3.7).r)
		* step(0.46, nz(q * vec2(0.021, 0.034) + 1.3).g);
	vec3 white = foam_light();
	c = mix(c, white, streak * (0.12 + 0.26 * gust) * smoothstep(5.0, 16.0, to_water) * rough * near);
	c = mix(c, white * 0.75, lace * 0.45 * rough);
	c = mix(c, white * vec3(0.52, 0.62, 0.66), shade * min(rough * 1.5, 0.9));
	return mix(c, white * 1.12, cap * min(rough * 1.5, 0.95));
}

vec3 water(vec2 u, vec3 at, float to_water, vec3 rd) {
	vec3 deep = ward.deep.rgb;
	vec3 shallow = ward.shallow.rgb;
	vec3 n = ripple(at.xz, 0.5, 0.05);
	vec3 wave = uSwell < 0.001 ? vec3(0.0) : wave_at(at.xz, to_water);
	float beam = in_beam(at.xz);
	Sign sign = sign_at(at.xz, to_water, beam);
	n.xz *= 1.0 - sign.still;
	float ring;
	n.xz += rain_rings(at.xz, to_water, ring) * 0.5;
	vec2 r = bent(u, n, to_water, 1.1);
	float below = depth_below(r);
	ivec2 sunk = pixel(r);
	vec3 under = texelFetch(colour_map, sunk, 0).rgb;
	bool lit = below < 90.0 && (packed_of(sunk) >> 5) == LIT;
	float q = floor(clamp(below, 0.0, 24.0) / 4.0);
	vec3 c = mix(deep, mix(shallow * 0.55, under * vec3(0.70, 0.90, 0.74), 0.55), exp(-(q + 0.4) * (lit ? 0.0 : 0.75)));
	if (lit) {
		c = under * mix(vec3(0.8, 0.95, 0.8), deep * 2.0, 0.25 + 0.03 * below);
	}
	float away = to_water + (uOnLens > 0.5 ? 0.0 : (nz(at.xz * vec2(0.006, 0.013)).r - 0.5) * 46.0);
	c = mix(c, shallow, step(34.0, away) * 0.35 + step(70.0, away) * 0.30);
	c = mix(swell_shade(c, at, wave, to_water), c, max(sign.still, sign.lee));
	Marks w = marks_at(at, to_water, rd, 0.16 + 0.42 * falling(10.0, 7.0, to_water));
	w.band = mix(w.band, 1.0, sign.still);
	w.cut *= 1.0 - sign.still;
	w.sway *= 1.0 - sign.still;
	w.glitter *= 1.0 - sign.still;
	w.pen *= 1.0 - sign.still;
	wave.yz *= 1.0 - sign.still;
	vec2 slope_seen = vec2(dot(wave.yz, ward.camera[0].xz), dot(wave.yz, ward.camera[2].xz));
	vec4 m = mirrored(u + vec2(w.cut * 0.022 + 0.010 * w.sway, n.z * 0.02) + slope_seen * vec2(-0.35, 0.9) / (1.0 + to_water * 0.02));
	vec3 back = reflection(m, at, mix(ward.horizon.rgb, ward.zenith.rgb, 0.5) * mix(1.0, 0.7, uNight));
	float bright = max(max(back.r, back.g), back.b);
	float k = mix(0.14, 0.08 + 0.72 * step(0.55, bright), uNight) * step(0.25, m.a)
		* mix(1.0, step(0.4, spill(at)), step(0.75, m.a) * uNight);
	c = mix(c, back * mix(vec3(0.74, 0.80, 0.70), vec3(1.0), uNight), k * w.band);
	c += show(40.0) * uCity * step(0.35, spill(at)) * w.band * step(0.44, nz(vec2(at.x * 0.02 + w.row * 0.3, w.row * 0.2)).r) * 0.36;
	c = mix(c, mix(shallow, vec3(1.0), 0.45) * (ward.light_up.rgb + ward.sunlight.rgb), w.glitter * mix(0.35, 0.85, uDay));
	vec3 g = lamplight(at);
	float level = max(max(g.r, g.g), g.b) + 1e-4;
	vec3 stroke = mix(deep * 0.62, mix(vec3(1.0, 0.70, 0.27), g / level, 0.35), step(0.14, level) * (1.0 - uDay));
	float pool = work_lamp(at).r + (nz(at.xz * 0.06 + uT * 0.004).r - 0.5) * 0.16;
	c = mix(c, vec3(0.19, 0.31, 0.27), floor(smoothstep(0.16, 0.85, pool) * 4.0 + 0.3) / 4.0 * 0.85);
	c = mix(c, stroke, w.pen * mix(0.70, 0.85, uNight));
	c = mix(c, mix(ward.light_up.rgb * 1.1, back + 0.2, uNight * 0.6), step(0.3, ring) * 0.8);
	float gust = gust_at(at.xz) * (1.0 - sign.still);
	float ruffled = step(0.45, gust + (nz(at.xz * 0.03).g - 0.5) * 0.7) * shelter(at.xz);
	c = mix(c, deep * 0.55, ruffled * 0.55);
	c = mix(white_water(c, at, wave, to_water, gust), c, sign.still);
	vec3 calm = mix(ward.horizon.rgb, ward.zenith.rgb, 0.35) + vec3(0.015, 0.065, 0.075) * uNight;
	c = mix(c, calm, sign.still * 0.72 * smoothstep(10.0, 30.0, to_water));
	vec3 froth = mix(vec3(1.0), shallow, 0.35) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight + vec3(0.05, 0.25, 0.25) * uNight;  // Stirred water glows a little in the dark
	c = mix(c, froth, sign.foam);
	c += vec3(1.0, 0.82, 0.52) * beam * (0.10 + 0.14 * w.band * (1.0 - sign.still) + 0.5 * w.pen) * (1.0 - 0.6 * uDay);
	c = mix(c, vec3(1.0, 0.92, 0.68), sign.glint);
	float lip = fwidth(to_water) * abs(eye().y - at.y) / (to_water * to_water * ward.lens.y * 2.0 / ward.size.y);
	c = mix(c, foam_light() * 0.75, step(9.0, lip) * step(0.05, uSwell) * (1.0 - smoothstep(40.0, 150.0, to_water)) * 0.7);
	float touching = step(abs(depth_below(u)), 0.16 + 0.12 * uSwell) * step(to_water, 100.0);
	c = mix(c, mix(vec3(1.0), shallow, 0.2) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight, touching);
	return mix(c, ward.fog.rgb + dome(rd) * 0.2, stepped_fog(fog_at(to_water)));
}

// Home's lamps in the wet air, in steps like the rest of the sky's light
vec3 home_glow(vec3 rd, float far) {
	vec2 to_home = -eye().xz;
	float away = length(to_home);
	vec2 aside = vec2(atan(rd.x * to_home.y - rd.z * to_home.x, dot(rd.xz, to_home)), rd.y - 9.0 / away);
	float size = 16.0 / away + 0.035;
	float glow = falling(size * 2.4, 0.0, length(aside * vec2(0.65, rd.y > 0.0 ? 1.0 : 2.0)));
	glow = floor(glow * glow * 5.0 + 0.4 * nz(aside * 3.0).r) / 5.0;
	glow *= 0.35 + 0.65 * glow;
	return vec3(1.0, 0.46, 0.16) * glow * sea.lens.w * uNight * smoothstep(0.35, 0.8, far / away) * 0.34;
}

// A lamp's bloom in the fog, in steps, wherever the ray passes near it before it hits something
vec3 bloom(vec3 lamp, vec3 rd, float far, float power) {
	vec3 to_lamp = lamp - eye();
	float along = clamp(dot(to_lamp, rd), 0.0, far);
	vec3 off = rd * along - to_lamp;
	float wisps = nz(vec2(rd.x + rd.z, rd.y * 2.2) * 0.35 + vec2(uT * 0.003, 0.0)).r - 0.5;
	float near = 1.0 / (1.0 + dot(off, off) * (5.5 + 9.0 * wisps));
	float glow = mix(near * near, floor(near * near * 5.0 + 0.5) / 5.0, 0.35);
	return vec3(1.0, 0.60, 0.26) * glow * power;
}

void main() {
	vec3 rd = ray(uv);
	vec3 at;
	float to_water;
	float to_thing;
	bool wet = meets_water(rd, depth_of(uv), at, to_water, to_thing);
	vec3 c = wet ? water(uv, at, to_water, rd) : thing(uv, rd, to_thing);
	float far = wet ? to_water : to_thing > 0.0 ? to_thing : 1000.0;
	c += bloom(sea.work_lamp.xyz, rd, far, 0.12 * sea.work_lamp.w);
	out_colour = vec4(to_linear(c + home_glow(rd, wet ? to_water : to_thing)), 1.0);
}
