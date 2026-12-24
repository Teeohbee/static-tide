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

const int SIGNS = 16;
const float STILL = 1.0;
const float TIDE = 2.0;
const float GLINT = 3.0;

layout(set = 0, binding = 7, std140) uniform Finds {
	vec4 signs[SIGNS];  // x, z, how wide, and which sort of sign (0 for none)
	vec4 tide;          // Which way the tide runs: x, z
	vec4 beam;          // Which way the lamp points: x, z, then how bright and how far
	vec4 beam_from;
	vec4 davit;         // Where the davit's light falls: x, z, then how bright
} finds;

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
	to_water = rd.y < -1e-4 ? -eye().y / rd.y : 1e6;
	at = eye() + rd * to_water;
	return to_water < to_thing;
}

// How far below the water the thing at u is
float depth_below(vec2 u) {
	vec3 rd = ray(u);
	float d = depth_of(u);
	return d <= 0.0 ? 99.0 : -(eye().y + rd.y * d / dot(rd, forwards()));
}

const int LAMP_COUNT = 5;
const vec4 LAMPS[LAMP_COUNT] = vec4[](vec4(-538.5, 5.0, 183.0, 16.0), vec4(-29.0, 6.0, 20.0, 5.0), vec4(-46.0, 5.0, 28.0, 4.0), vec4(-58.0, 7.0, 10.0, 6.0), vec4(34.0, 6.0, 6.0, 5.0));

// Lights too far apart for the lamp volume: the lantern at Washline, then home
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
		+ far_lamps(p, ward.zenith.a);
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
	float fog = stepped_fog(fog_at(c.depth) * (shining ? 0.42 : c.kind == LIGHT && !city ? 0.2 : 1.0));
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

// How still the water is, and how much foam is on it, over whatever lies below
struct Sign {
	float still;
	float foam;
	float glint;
};

float in_beam(vec3 at) {
	vec2 q = at.xz - finds.beam_from.xz;
	float away = length(q);
	float across = acos(clamp(dot(q / max(away, 0.1), finds.beam.xy), -1.0, 1.0));
	return finds.beam.z * falling(0.21, 0.17, across) * falling(finds.beam.w, finds.beam.w * 0.75, away) * smoothstep(2.0, 6.0, away);
}

Sign sign_at(vec3 at, float to_water) {
	Sign s = Sign(0.0, 0.0, 0.0);
	float ragged = nz(at.xz * 0.045).r - 0.5;
	for (int i = 0; i < SIGNS; i++) {
		vec4 it = finds.signs[i];
		vec2 q = at.xz - it.xy;
		if (it.w == STILL) {
			float d = length(q) / it.z + ragged * 0.5;
			s.still = max(s.still, falling(1.0, 0.86, d));
			float line = max(0.24, to_water * 0.022) / it.z;  // Seen so flat, a thinner line would be less than a pixel
			s.foam = max(s.foam, falling(line, line * 0.6, abs(d - 1.0 - line)) * step(0.42, nz(at.xz * 0.05).g) * 0.7);
			float age = fract(uT * 0.17 + it.x * 0.37);
			float wander = length(q) / it.z + (nz(at.xz * 0.11 + it.x).g - 0.5) * 0.7;
			float parts = step(0.50, nz(at.xz * 0.07 + age * 0.4).b);
			s.foam = max(s.foam, falling(line, line * 0.5, abs(wander - age)) * (1.0 - age) * step(0.12, age) * parts * 0.8);
		} else if (it.w == TIDE) {
			float along = dot(q, finds.tide.xy);
			float across = abs(dot(q, vec2(-finds.tide.y, finds.tide.x)));
			float reach = it.z * 14.0;
			float t = along / reach;
			float arm = it.z * 0.45 + max(along, 0.0) * 0.17 + ragged * 1.6 * t;
			float wide = max(0.30, to_water * 0.026) * mix(1.0, 0.6, t);
			float broken = step(mix(0.10, 0.50, t), nz(at.xz * 0.055 - finds.tide.xy * uT * 0.02).r + 0.12);
			float round_it = length(vec2(along, across)) - it.z * 0.5;
			s.foam = max(s.foam, falling(wide, wide * 0.5, abs(across - arm)) * step(0.0, along) * step(t, 1.0) * broken);
			s.foam = max(s.foam, falling(wide, wide * 0.5, abs(round_it)) * step(along, 0.0));
			if (it.z > 4.5) {  // Something big throws a second V inside the first, so near and small can't pass for far and big
				float inner = along - it.z * 1.6;
				float second = it.z * 0.12 + max(inner, 0.0) * 0.10 + ragged * t;
				s.foam = max(s.foam, falling(wide, wide * 0.5, abs(across - second)) * step(0.0, inner) * step(t, 0.7) * broken);
			}
			s.still = max(s.still, falling(arm, arm * 0.8, across) * step(-it.z * 0.4, along) * falling(1.0, 0.3, t) * 0.75);
		} else if (it.w == GLINT) {
			float d = length(q) / it.z;
			if (d < 1.0) {
				vec2 g = at.xz * 1.1;
				vec2 cell = floor(g);
				float h = hash(cell);
				float size = 0.26 + 0.007 * to_water;
				vec2 off = (fract(g) - 0.5) * vec2(1.0, 0.55);
				s.glint = max(s.glint, step(0.55, h) * falling(size, size * 0.4, length(off)) * step(0.25, sin(uT * (2.0 + h * 3.0) + h * 40.0)));
			}
		}
	}
	float close = smoothstep(9.0, 20.0, to_water);  // From close by you see the thing itself
	s.foam *= close * mix(0.55, 1.0, smoothstep(18.0, 45.0, to_water));
	s.still *= mix(0.6, 1.0, close);
	return s;
}

vec3 water(vec2 u, vec3 at, float to_water, vec3 rd) {
	Sign sign = sign_at(at, to_water);
	vec3 deep = ward.deep.rgb;
	vec3 shallow = ward.shallow.rgb;
	vec3 n = ripple(at.xz, 0.5, 0.05);
	float ring;
	n.xz += rain_rings(at.xz, to_water, ring) * 0.5;
	n.xz *= 1.0 - sign.still;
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
	Marks w = marks_at(at, to_water, rd, 0.16 + 0.42 * falling(10.0, 7.0, to_water));
	w.band = mix(w.band, 1.0, sign.still);
	w.cut *= 1.0 - sign.still;
	w.sway *= 1.0 - sign.still;
	w.glitter *= 1.0 - sign.still;
	w.pen *= 1.0 - sign.still;
	vec4 m = mirrored(u + vec2(w.cut * 0.022 + 0.010 * w.sway, n.z * 0.02));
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
	c = mix(c, stroke, w.pen * mix(0.70, 0.85, uNight));
	c = mix(c, mix(ward.light_up.rgb * 1.1, back + 0.2, uNight * 0.6), step(0.3, ring) * 0.8);
	vec3 calm = mix(ward.horizon.rgb, ward.zenith.rgb, 0.35) + vec3(0.015, 0.065, 0.075) * uNight;
	c = mix(c, calm, sign.still * 0.72 * smoothstep(10.0, 30.0, to_water));
	vec3 froth = mix(vec3(1.0), shallow, 0.35) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight + vec3(0.05, 0.25, 0.25) * uNight;  // Stirred water glows a little in the dark
	c = mix(c, froth, sign.foam);
	float beam = in_beam(at);
	c += vec3(1.0, 0.82, 0.52) * beam * (0.10 + 0.14 * w.band + 0.5 * w.pen) * (1.0 - 0.6 * uDay);
	c = mix(c, under * vec3(1.5, 1.35, 0.95) + vec3(0.03, 0.03, 0.02), beam * falling(7.0, 3.0, below) * 0.8);
	float pool = finds.davit.z * falling(7.0, 2.5, length(at.xz - finds.davit.xy)) * (1.0 - uDay * 0.6);
	c = mix(c, under * vec3(1.8, 1.6, 1.15) + vec3(0.02, 0.045, 0.04), pool * falling(9.0, 5.0, below) * 0.85);
	c = mix(c, vec3(1.0, 0.92, 0.68), sign.glint * step(0.2, beam));
	float touching = step(abs(depth_below(u)), 0.16) * step(to_water, 100.0);
	c = mix(c, mix(vec3(1.0), shallow, 0.2) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight, touching);
	return mix(c, ward.fog.rgb + dome(rd) * 0.2, stepped_fog(fog_at(to_water)));
}

void main() {
	vec3 rd = ray(uv);
	vec3 at;
	float to_water;
	float to_thing;
	bool wet = meets_water(rd, depth_of(uv), at, to_water, to_thing);
	out_colour = vec4(to_linear(wet ? water(uv, at, to_water, rd) : thing(uv, rd, to_thing)), 1.0);
}
