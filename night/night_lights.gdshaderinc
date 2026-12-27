// The lights out at sea that the lamp volume doesn't reach. night_picture.glsl has the same ones for the water
global uniform vec4 ward_work_lamp;    // Over the tug's line, and how strong
global uniform vec4 ward_sonar_light;  // What the sonar's screen throws on whoever stands at it

// The lantern at Washline, the buoy, then NightLandmarks: machine, street (two), temple, bus, roofs
const int LAMP_COUNT = 8;
const vec4 LAMPS[LAMP_COUNT] = {
	vec4(-538.5, 5.0, 183.0, 16.0),
	vec4(-1.8, 2.6, 9.8, 3.0),
	vec4(-116.6, 1.9, 51.6, 9.0),
	vec4(-188.0, -6.0, 65.0, 60.0),
	vec4(-220.0, -6.0, 65.0, 60.0),
	vec4(-300.0, 4.0, -9.5, 10.0),
	vec4(-201.0, 4.0, 282.0, 9.0),
	vec4(-392.0, 5.5, 93.0, 5.0)};
const vec3 LAMP_COLOURS[LAMP_COUNT] = {
	vec3(0.18, 0.88, 0.82),
	vec3(1.0, 0.9, 0.7),
	vec3(1.0, 0.75, 0.45),
	vec3(1.0, 0.62, 0.34),
	vec3(0.95, 0.5, 0.42),
	vec3(1.3, 0.6, 0.28),
	vec3(1.0, 0.78, 0.45),
	vec3(1.2, 0.72, 0.32)};

const vec2 FLASH = vec2(4.0, 0.5);  // As NightOut has it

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

vec3 night_lights(vec3 p) {
	return far_lamps(p, ward_zenith.a) + work_lamp(p) + sonar_light(p);
}
