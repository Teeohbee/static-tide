// The lights out at sea that the lamp volume doesn't reach. night_picture.glsl has the same ones for the water
global uniform vec4 ward_work_lamp;    // Over the tug's line, and how strong
global uniform vec4 ward_sonar_light;  // What the sonar's screen throws on whoever stands at it
global uniform vec4 ward_beam;         // Which way the tug's lamp points: x, z, then how bright and how far
global uniform vec4 ward_beam_from;

// The lantern at Washline, the buoy, then NightLandmarks: machine, street (two), temple and its yard, bus, roofs
const int LAMP_COUNT = 9;
const vec4 LAMPS[LAMP_COUNT] = {
	vec4(-538.5, 5.0, 183.0, 16.0),
	vec4(-1.8, 7.6, 9.8, 8.0),
	vec4(-116.6, 1.9, 51.6, 9.0),
	vec4(-214.4, -6.0, 108.2, 20.0),
	vec4(-249.3, -6.0, 90.1, 20.0),
	vec4(-460.1, 4.0, -55.7, 10.0),
	vec4(-458.3, -5.0, -47.4, 26.0),
	vec4(-201.0, 4.0, 282.0, 9.0),
	vec4(-392.0, 5.5, 93.0, 5.0)};
const vec3 LAMP_COLOURS[LAMP_COUNT] = {
	vec3(0.18, 0.88, 0.82),
	vec3(0.22, 1.0, 0.34),
	vec3(1.0, 0.75, 0.45),
	vec3(1.0, 0.62, 0.34),
	vec3(0.95, 0.5, 0.42),
	vec3(1.3, 0.6, 0.28),
	vec3(1.2, 0.58, 0.32),
	vec3(1.0, 0.78, 0.45),
	vec3(1.2, 0.72, 0.32)};

const vec2 STREET = vec2(-232.0, 104.3);  // DrownedStreet.MIDDLE
const vec2 TEMPLE_YARD = vec2(-459.2, -51.3);  // TempleTop.YARD_MIDDLE along from the tower
const vec2 STREET_ENDS = vec2(46.0, 58.0);  // Metres from the middle, where its own light and murk start to go, and are gone
const vec2 YARD_ENDS = vec2(23.0, 33.0);

// The sunken street and temple have light of their own, in murk of their own
float over_ruins(vec2 p) {
	return max(1.0 - smoothstep(STREET_ENDS.x, STREET_ENDS.y, distance(p, STREET)), 1.0 - smoothstep(YARD_ENDS.x, YARD_ENDS.y, distance(p, TEMPLE_YARD)));
}

const vec2 FLASH = vec2(3.0, 1.0);  // As NightOut has it

float flashing(float time) {
	return step(mod(time, FLASH.x), FLASH.y);
}

vec3 sonar_light(vec3 p) {
	vec3 to_screen = ward_sonar_light.xyz - p;
	return vec3(1.0, 0.58, 0.20) * ward_sonar_light.w / (1.0 + dot(to_screen, to_screen) * 3.0);
}

vec3 work_lamp(vec3 p) {
	vec3 to_lamp = ward_work_lamp.xyz - p;
	return vec3(1.0, 0.72, 0.38) * ward_work_lamp.w / (1.0 + dot(to_lamp, to_lamp) * 0.34);
}

vec3 far_lamps(vec3 p, float on) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < LAMP_COUNT; i++) {
		vec3 to_lamp = LAMPS[i].xyz - p;
		light += LAMP_COLOURS[i] * (i == 1 ? flashing(ward_time) : 1.0) * LAMPS[i].w * on / (1.0 + dot(to_lamp, to_lamp) * 0.10);
	}
	return light;
}

const vec2 WEDGE = vec2(0.21, 0.17);  // Radians off the lamp's middle where its light ends, and where it's full
const float ON_ROOFS = 0.7;  // The lamp only grazes a level roof, which would leave it dark
const float SMALL_THINGS = 0.5;  // Lamps and clutter under water, which would look switched on beside the roofs
const float DEEP_SMALL_THINGS = 2.0;  // How much more of her own glow they take far down by night, or the lamps would vanish

// The tug's lamp on whatever stands above the water, in line with its light on the sea, and on the city under it
vec3 beam_light(vec3 p, vec3 n, bool is_small) {
	vec3 to_lamp = ward_beam_from.xyz - p;
	float away = length(to_lamp.xz);
	float across = acos(clamp(dot(-to_lamp.xz / max(away, 0.1), ward_beam.xy), -1.0, 1.0));
	float reach = ward_beam.w;
	float inside = (1.0 - smoothstep(WEDGE.y, WEDGE.x, across)) * (1.0 - smoothstep(reach * 0.75, reach, away)) * smoothstep(4.0, 8.0, away);
	float height = smoothstep(-0.3, 0.2, p.y) * (1.0 - smoothstep(10.0, 22.0, p.y));
	float facing = max(smoothstep(0.0, 0.5, dot(n, normalize(to_lamp))), ON_ROOFS * step(0.6, n.y));
	float sunk = smoothstep(0.0, 0.6, -p.y) * (1.0 - over_ruins(p.xz));
	height = max(height, sunk * exp(0.05 * p.y));
	vec3 round_her = vec3(0.62, 0.95, 0.80) * sunk * exp(0.02 * p.y - away / 24.0) * max(n.y, 0.35);
	round_her *= is_small ? mix(1.0, DEEP_SMALL_THINGS, smoothstep(3.0, 5.0, -p.y) * smoothstep(0.6, 1.0, ward_light_up.a)) : 1.0;
	return vec3(1.0, 0.82, 0.52) * ward_beam.z * inside * height * facing * mix(1.0, is_small ? SMALL_THINGS : 2.0, sunk) + round_her;
}

vec3 night_lights(vec3 p) {
	return far_lamps(p, ward_zenith.a) + work_lamp(p) + sonar_light(p);
}
