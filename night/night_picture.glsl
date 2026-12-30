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

const bool OUT_AT_SEA = true;
#include "res://world_v2/look/ward_picture_parts.glslinc"
#include "night_sea.glslinc"
#include "still_water.glslinc"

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

// Lights too far apart for the lamp volume: the lantern at Washline, the buoy, then the landmarks. night_lights.gdshaderinc has them too
const int LAMP_COUNT = 9;
const vec4 LAMPS[LAMP_COUNT] = vec4[](
	vec4(-538.5, 5.0, 183.0, 16.0),
	vec4(-1.8, 7.6, 9.8, 8.0),
	vec4(-116.6, 1.9, 51.6, 9.0),
	vec4(-214.4, -6.0, 108.2, 20.0),
	vec4(-249.3, -6.0, 90.1, 20.0),
	vec4(-460.1, 4.0, -55.7, 10.0),
	vec4(-458.3, -2.2, -47.4, 70.0),
	vec4(-201.0, 4.0, 282.0, 9.0),
	vec4(-392.0, 5.5, 93.0, 5.0));
const vec3 LAMP_COLOURS[LAMP_COUNT] = vec3[](
	vec3(0.18, 0.88, 0.82),
	vec3(0.22, 1.0, 0.34),
	vec3(1.0, 0.75, 0.45),
	vec3(1.0, 0.62, 0.34),
	vec3(0.95, 0.5, 0.42),
	vec3(1.3, 0.6, 0.28),
	vec3(1.2, 0.58, 0.32),
	vec3(1.0, 0.78, 0.45),
	vec3(1.2, 0.72, 0.32));

const vec2 STREET = vec2(-232.0, 104.3);  // DrownedStreet.MIDDLE
const vec2 TEMPLE_YARD = vec2(-459.2, -51.3);  // TempleTop.YARD_MIDDLE along from the tower
const vec2 STREET_ENDS = vec2(46.0, 58.0);  // Metres from the middle, where its own light and murk start to go, and are gone
const vec2 YARD_ENDS = vec2(23.0, 33.0);

const vec2 FLASH = vec2(3.0, 1.0);  // As NightOut has it

float flashing(float time) {
	return step(mod(time, FLASH.x), FLASH.y);
}

vec3 work_lamp(vec3 p) {
	vec3 to_lamp = sea.work_lamp.xyz - p;
	return vec3(1.0, 0.72, 0.38) * sea.work_lamp.w / (1.0 + dot(to_lamp, to_lamp) * 0.34);
}

vec3 far_lamps(vec3 p, float on) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < LAMP_COUNT; i++) {
		vec3 to_lamp = LAMPS[i].xyz - p;
		light += LAMP_COLOURS[i] * (i == 1 ? flashing(uT) : LAMPS[i].y < 0.0 ? 0.0 : i > 1 ? 0.35 : 1.0) * LAMPS[i].w * on / (1.0 + dot(to_lamp, to_lamp) * 0.10);
	}
	return light;
}

// Metres from the city's walls, which stand to the north and west
float off_the_city(vec3 p) {
	return min(p.z + 240.0, p.x + 810.0);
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

vec3 dome(vec3 d) {
	float g = exp(-max(d.y, 0.0) * 2.6) * mix(0.12, 1.0, smoothstep(0.75, -0.35, d.z));
	return show(d.y * 170.0) * g * uCity * (1.0 + 0.55 * uRain);
}

// City light on the water gives out before it reaches the ward
float spill(vec3 p) {
	return falling(330.0, 110.0, off_the_city(p));
}

// How strongly the city shows in the water: out far, bright under its walls and thinning to nothing
float city_shine(vec3 p) {
	return max(step(0.4, spill(p)) * uCity, falling(330.0, 130.0, off_the_city(p)));
}

bool in_the_city(vec3 p) {
	return off_the_city(p) < 9.0;
}

vec3 foam_light() {
	return mix(ward.light_up.rgb, vec3(0.62, 0.70, 0.74), 0.42 * uNight);
}

// The last of an amber sunset, low behind the western skyline
const vec3 AMBER = vec3(0.86, 0.38, 0.12);

float westward(vec3 rd) {
	return mix(0.15, 1.0, smoothstep(-0.1, 0.95, -rd.x / max(length(rd.xz), 0.01)));
}

vec3 afterglow(vec3 c, vec3 rd) {
	float low = exp(-max(rd.y, 0.0) * 7.0) * westward(rd) + (nz(vec2(rd.z * 0.7, rd.y * 5.0)).r - 0.5) * 0.12;
	return mix(c, AMBER, floor(clamp(low, 0.0, 1.0) * 6.0 + 0.3) / 6.0 * 0.62 * sea.air.x * uNight);
}

// Haze in flat banks over what's far off. The buoy and the lights to steer by are drawn after it
vec3 hazed(vec3 c, vec3 rd, float far) {
	float wisps = nz(vec2(atan(rd.x, -rd.z) * 0.6 + uT * 0.002, rd.y * 3.0)).r - 0.5;
	float thick = exp(-abs(rd.y) * 5.0) + wisps * 0.45;
	thick = floor(clamp(thick, 0.0, 1.0) * 5.0 + 0.3) / 5.0 * smoothstep(130.0, 330.0, far);
	return mix(c, ward.fog.rgb * 0.7 + vec3(0.22, 0.20, 0.21) * uNight, thick * 0.75 * sea.air.y);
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
	float struck = smoothstep(0.38, 0.56, lit.g) * uNight;  // Lightning shows no colour in it
	c = mix(c, c * 0.55, step(0.045, faces));
	c *= mix(1.0, 0.75, step(up, -0.50));
	c = mix(c, lit * vec3(0.95, 1.18, 1.12), step(faces, -0.03) * 0.42 * open_sea * (1.0 - struck));
	float through = mix(0.25, 1.0, smoothstep(0.2, 0.8, uSwell));  // Only a big sea lets much light through its crests
	c = mix(c, lit * vec3(1.10, 1.50, 1.40), step(0.62, up) * 0.45 * through * (1.0 - struck));
	return mix(c, lit * vec3(1.35, 2.00, 1.80), step(1.05, up) * 0.50 * through * (1.0 - struck));
}

// Where a gust has hold of the water: roughened dark behind a pale lip, and streaked the way it blows
vec3 ruffled(vec3 c, vec3 at, float to_water, float calm) {
	float blows = sea.air.z;
	if (blows <= 0.0) {
		return c;
	}
	float share = gust_at(at.xz) * (1.0 - calm);
	if (share <= 0.0) {
		return c;
	}
	vec2 way = sea.gust.zw;
	vec2 off = at.xz - sea.gust.xy;
	vec2 q = vec2(dot(at.xz, way) - uSea * 9.0, dot(at.xz, vec2(way.y, -way.x)));
	float ragged = (nz(vec2(q.y * 0.05, uSea * 0.02)).g - 0.5) * 9.0;
	float lip = smoothstep(GUST.x - 13.0, GUST.x - 6.0, dot(off, way) + ragged) * smoothstep(0.0, 0.25, share);
	float streaks = smoothstep(0.60 - 0.10 * lip, 0.66 - 0.10 * lip, nz(q * vec2(0.010, 0.42)).g) * smoothstep(0.40, 0.56, nz(q * vec2(0.030, 0.15) + 2.3).r + lip * 0.2);
	float there = min(blows / 0.25, 1.0);  // Comes and goes with the push, and whole in any gust at its height
	float near = falling(300.0, 180.0, to_water);
	vec3 pale = foam_light() * vec3(0.92, 1.22, 1.16);
	c = mix(c, ward.deep.rgb * 0.5, share * there * 0.45);
	c = mix(c, pale, lip * near * mix(0.24, 0.60, smoothstep(30.0, 100.0, to_water)) * blows);
	return mix(c, pale, share * there * streaks * near * mix(0.35, 0.60, blows) * mix(0.7, 1.4, lip));
}

// White water: torn along the crests, then lace on the backs and long streaks down the wind
vec3 white_water(vec3 c, vec3 at, vec3 wave, float to_water) {
	float rough = uSwell * shelter(at.xz);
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
	float streak = step(0.74, nz(q * vec2(0.032, 0.44)).g) * step(0.56, nz(q * vec2(0.09, 0.60) + 3.7).r)
		* step(0.46, nz(q * vec2(0.021, 0.034) + 1.3).g);
	vec3 white = foam_light();
	c = mix(c, white, streak * 0.12 * smoothstep(5.0, 16.0, to_water) * rough * near);
	c = mix(c, white * 0.75, lace * 0.45 * rough);
	c = mix(c, white * vec3(0.52, 0.62, 0.66), shade * min(rough * 1.5, 0.9));
	return mix(c, white * 1.12, cap * min(rough * 1.5, 0.95));
}

// Lights under the murk: a soft smear, fainter the deeper they are
vec3 sunken_glow(vec2 u, float to_water) {
	vec3 light = vec3(0.0);
	vec2 across = 0.75 / (to_water * ward.lens.xy * 2.0) * vec2(1.0, 0.7);
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 2.39996;
		vec2 v = u + vec2(cos(turn), sin(turn)) * across * sqrt((float(i) + 0.5) / 8.0);
		ivec2 p = pixel(v);
		float below = depth_below(v);
		if ((packed_of(p) >> 5) == LIGHT && below > 0.3) {
			light += texelFetch(colour_map, p, 0).rgb * exp(-0.17 * below);
		}
	}
	return light / 8.0;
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
	float over_ruins = max(falling(STREET_ENDS.y, STREET_ENDS.x, distance(at.xz, STREET)), falling(YARD_ENDS.y, YARD_ENDS.x, distance(at.xz, TEMPLE_YARD)));
	float from_her = distance(at.xz, sea.tug.xy);
	float nearby = falling(42.0, 12.0, from_her);
	float calmer = 1.0 - max(0.85 * over_ruins, 0.75 * max(beam, nearby) * (1.0 - over_ruins));
	vec2 r = bent(u, n * vec3(calmer, 1.0, calmer), to_water, 1.1);
	float below = depth_below(r);
	ivec2 sunk = pixel(r);
	vec3 under = texelFetch(colour_map, sunk, 0).rgb;
	bool lit = below < 90.0 && (packed_of(sunk) >> 5) >= LIT;
	bool neon = below < 90.0 && (packed_of(sunk) >> 5) == LIGHT;
	float q = floor(clamp(below, 0.0, 24.0) / 4.0);
	vec3 c = mix(deep, mix(shallow * 0.55, under * vec3(0.70, 0.90, 0.74), 0.55), exp(-(q + 0.4) * (lit ? 0.0 : 0.75)));
	if (lit) {
		c = under * mix(vec3(0.8, 0.95, 0.8), deep * 2.0, 0.25 + 0.03 * below);
	}
	if (over_ruins > 0.0) {
		float murk = exp(-0.17 * max(below, 0.0));
		c = mix(c, mix(deep, under, murk * (neon ? 0.85 : 0.5)), over_ruins);
		c += sunken_glow(r, to_water) * over_ruins * uNight;
	}
	float seen = max(beam * falling(64.0, 16.0, from_her), nearby * 0.75) * (1.0 - over_ruins) * (1.0 - sign.still) * step(below, 90.0) * (neon ? 0.0 : 1.0);
	float clear = min(exp(-0.095 * max(below - 1.0, 0.0)), mix(1.0, 0.42, uNight));  // By night even the nearest roofs lie deep
	c = mix(c, mix(deep, under, clear), seen);
	float away = to_water + (uOnLens > 0.5 ? 0.0 : (nz(at.xz * vec2(0.006, 0.013)).r - 0.5) * 46.0);
	c = mix(c, shallow, (step(34.0, away) * 0.35 + step(70.0, away) * 0.30) * (1.0 - 0.8 * seen * clear));
	c = mix(swell_shade(c, at, wave, to_water), c, max(sign.still, sign.lee));
	Marks w = marks_at(at, to_water, rd, 0.16 + 0.42 * falling(10.0, 7.0, to_water));
	w.band = mix(w.band, 1.0, sign.still);
	float shown = seen * clear;
	w.cut *= 1.0 - 0.8 * shown;
	w.pen *= 1.0 - 0.75 * shown;
	w.cut *= 1.0 - sign.still;
	w.sway *= 1.0 - sign.still;
	w.glitter *= 1.0 - sign.still;
	w.pen *= 1.0 - sign.still;
	wave.yz *= 1.0 - sign.still;
	vec2 slope_seen = vec2(dot(wave.yz, ward.camera[0].xz), dot(wave.yz, ward.camera[2].xz));
	vec4 m = mirrored(u + vec2(w.cut * 0.022 + 0.010 * w.sway, n.z * 0.02) + slope_seen * vec2(-0.35, 0.9) / (1.0 + to_water * 0.02));
	vec3 back = reflection(m, at, mix(ward.horizon.rgb, ward.zenith.rgb, 0.5) * mix(1.0, 0.7, uNight));
	float from_city = step(0.75, m.a) * uNight;
	back = mix(back, m.rgb, from_city);
	float bright = max(max(back.r, back.g), back.b);
	float k = mix(0.14, 0.08 + 0.72 * step(0.55, bright), uNight) * step(0.25, m.a)
		* mix(1.0, city_shine(at), from_city);
	c = mix(c, back * mix(vec3(0.74, 0.80, 0.70), vec3(1.0), uNight), k * w.band);
	c += show(40.0) * uCity * step(0.35, spill(at)) * w.band * step(0.44, nz(vec2(at.x * 0.02 + w.row * 0.3, w.row * 0.2)).r) * 0.36;
	c = mix(c, mix(shallow, vec3(1.0), 0.45) * (ward.light_up.rgb + ward.sunlight.rgb), w.glitter * mix(0.35, 0.85, uDay));
	vec3 g = lamplight(at);
	float level = max(max(g.r, g.g), g.b) + 1e-4;
	vec3 stroke = mix(deep * 0.62, mix(vec3(1.0, 0.70, 0.27), g / level, 0.35), step(0.14, level) * (1.0 - uDay));
	float pool = work_lamp(at).r + (nz(at.xz * 0.06 + uT * 0.004).r - 0.5) * 0.16;
	c = mix(c, vec3(0.19, 0.31, 0.27), floor(smoothstep(0.16, 0.85, pool) * 4.0 + 0.3) / 4.0 * 0.85);
	vec3 to_tug = ward.tug_lamp.xyz - at;
	float round_her = ward.tug_lamp.w / (1.0 + dot(to_tug, to_tug) * 0.022) + (nz(at.xz * 0.11 + uT * 0.006).r - 0.5) * 0.24;
	c += vec3(0.21, 0.10, 0.025) * floor(smoothstep(0.10, 0.90, round_her) * 5.0 + 0.3) / 5.0 * (0.22 + 0.5 * w.band) * uNight;
	c = mix(c, stroke, w.pen * mix(0.70, 0.85, uNight));
	c = mix(c, mix(ward.light_up.rgb * 1.1, back + 0.2, uNight * 0.6), step(0.3, ring) * 0.8);
	c = mix(c, AMBER * 0.8, westward(rd) * sea.air.x * uNight * smoothstep(25.0, 170.0, to_water) * (0.12 + 0.34 * w.band));
	c = ruffled(c, at, to_water, max(sign.still, sign.lee));
	c = mix(white_water(c, at, wave, to_water), c, sign.still);
	vec3 calm = mix(ward.horizon.rgb, ward.zenith.rgb, 0.35) + vec3(0.015, 0.065, 0.075) * uNight;
	c = mix(c, calm, sign.still * 0.72 * smoothstep(10.0, 30.0, to_water));
	vec3 froth = mix(vec3(1.0), shallow, 0.35) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight + vec3(0.05, 0.25, 0.25) * uNight;  // Stirred water glows a little in the dark
	c = mix(c, froth, sign.foam);
	c += vec3(1.0, 0.82, 0.52) * beam * ((0.10 + 0.14 * w.band * (1.0 - sign.still)) * (1.0 - 0.7 * shown) + 0.5 * w.pen) * (1.0 - 0.6 * uDay);
	c = mix(c, mix(vec3(1.0, 0.92, 0.68), vec3(1.0, 0.50, 0.85), sign.rare), sign.glint);
	float lip = fwidth(to_water) * abs(eye().y - at.y) / (to_water * to_water * ward.lens.y * 2.0 / ward.size.y);
	c = mix(c, foam_light() * 0.75, step(9.0, lip) * step(0.05, uSwell) * (1.0 - smoothstep(40.0, 150.0, to_water)) * 0.7);
	float touching = step(abs(depth_below(u)), 0.16 + 0.12 * uSwell) * step(to_water, 100.0);
	c = mix(c, mix(vec3(1.0), shallow, 0.2) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight, touching);
	return mix(c, ward.fog.rgb + dome(rd) * 0.2, stepped_fog(fog_at(to_water)));
}

const vec2 HOME = vec2(600.0, 60.0);

// Home's lamps in the wet air, far off, in steps like the rest of the sky's light
vec3 home_glow(vec3 rd, float far) {
	vec2 to_home = HOME - eye().xz;
	float away = length(to_home);
	vec2 aside = vec2(atan(rd.x * to_home.y - rd.z * to_home.x, dot(rd.xz, to_home)), rd.y - 9.0 / away);
	float size = 9.0 / away + 0.006;
	float glow = falling(size * 2.4, 0.0, length(aside * vec2(0.65, rd.y > 0.0 ? 1.0 : 2.0)));
	glow = floor(glow * glow * 5.0 + 0.4 * nz(aside * 3.0).r) / 5.0;
	glow *= 0.35 + 0.65 * glow;
	return vec3(1.0, 0.46, 0.16) * glow * uNight * smoothstep(0.35, 0.8, far / away) * 0.22;
}

// The buoy's flash, never smaller than a few pixels
float buoy_glint(vec3 rd, float far) {
	vec3 to_buoy = LAMPS[1].xyz - eye();
	float away = length(to_buoy);
	float glow = dot(rd, to_buoy) > 0.0 ? falling(1.4 / away + 0.022, 0.0, length(cross(rd, to_buoy)) / away) : 0.0;
	return min(glow * glow * flashing(uT) * step(away - 2.0, far) * 1.6, 1.0);
}

// The landmarks from far off, when their lamps are too small to steer by
vec3 far_lights(vec3 rd, float far) {
	vec3 light = vec3(0.0);
	for (int i = 2; i < LAMP_COUNT; i++) {
		vec3 to_lamp = LAMPS[i].xyz - eye();
		float away = length(to_lamp);
		if (dot(rd, to_lamp) < 0.999 * away || LAMPS[i].y < 0.0 || away > far + 12.0) {
			continue;
		}
		float off = length(cross(rd, to_lamp)) / away;
		light += LAMP_COLOURS[i] * smoothstep(60.0, 170.0, away) * (falling(0.0035, 0.0015, off) * 0.7 + 0.16 * exp(-off * off / 0.00016));
	}
	return light * uNight * ward.zenith.a;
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

// One bolt behind the city, for as long as the flash lasts
vec3 bolt(vec3 c, vec3 rd) {
	float lit = sea.swell.z;
	if (lit < 0.30 || rd.y < 0.0) {
		return c;
	}
	float aside = mod(atan(rd.x, -rd.z) - sea.swell.w + 3.14159265, 6.2831853) - 3.14159265;
	float seed = sea.swell.w * 7.0;
	float bends = (nz(vec2(rd.y * 0.55 + seed, 0.2)).r - 0.5) * 0.20 + (nz(vec2(rd.y * 2.6 + seed, 0.7)).g - 0.5) * 0.09;
	float fork = (nz(vec2(rd.y * 0.9 + seed, 0.9)).r - 0.5) * 0.55 + (rd.y - 0.30) * -0.5;
	float line = falling(0.0046, 0.0020, abs(aside - bends)) * step(rd.y, 0.62);
	line = max(line, falling(0.0026, 0.0010, abs(aside - bends - fork * max(0.30 - rd.y, 0.0) * 2.0)) * step(0.09, rd.y) * step(rd.y, 0.30));
	float halo = falling(0.10, 0.0, abs(aside - bends)) * step(rd.y, 0.62) * 0.35;
	return mix(c, vec3(1.0), max(line, halo) * smoothstep(0.30, 0.55, lit));
}

void main() {
	vec3 rd = ray(uv);
	vec3 at;
	float to_water;
	float to_thing;
	bool wet = meets_water(rd, depth_of(uv), at, to_water, to_thing);
	vec3 c = wet ? water(uv, at, to_water, rd) : thing(uv, rd, to_thing);
	if (!wet && to_thing >= NOTHING) {
		c = bolt(afterglow(c, rd), rd);
	}
	float far = wet ? to_water : to_thing > 0.0 ? to_thing : 1000.0;
	c = hazed(c, rd, far);
	c += bloom(sea.work_lamp.xyz, rd, far, 0.12 * sea.work_lamp.w);
	float glint = buoy_glint(rd, far);
	c = mix(c, mix(LAMP_COLOURS[1], vec3(0.85, 1.0, 0.85), smoothstep(0.8, 1.0, glint) * 0.7), glint);
	c += far_lights(rd, far);
	out_colour = vec4(to_linear(c + home_glow(rd, wet ? to_water : to_thing)), 1.0);
}
