// The lights out at sea that the lamp volume doesn't reach. night_picture.glsl has the same ones for the water
global uniform vec4 ward_work_lamp;    // Over the tug's line, and how strong
global uniform vec4 ward_sonar_light;  // What the sonar's screen throws on whoever stands at it

// The lantern at Washline, then home
const int LAMP_COUNT = 5;
const vec4 LAMPS[LAMP_COUNT] = {vec4(-538.5, 5.0, 183.0, 16.0), vec4(-29.0, 6.0, 20.0, 5.0), vec4(-46.0, 5.0, 28.0, 4.0), vec4(-58.0, 7.0, 10.0, 6.0), vec4(34.0, 6.0, 6.0, 5.0)};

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
		light += (i == 0 ? vec3(0.18, 0.88, 0.82) : vec3(1.0, 0.65, 0.3)) * LAMPS[i].w * on / (1.0 + dot(to_lamp, to_lamp) * 0.10);
	}
	return light;
}

vec3 night_lights(vec3 p) {
	return far_lamps(p, ward_zenith.a) + work_lamp(p) + sonar_light(p);
}
