// An alpha of 1 leaves cream and black in the print as they are; 2 dyes them too.
// Takes a cloth's own colour out and puts another in, keeping its light and dark.
uniform vec4 dye = vec4(0.0);  // Display colour; no alpha, no dye

vec3 dyed(vec3 cloth) {
	float light = max(cloth.r, max(cloth.g, cloth.b));
	float strength = (light - min(cloth.r, min(cloth.g, cloth.b))) / max(light, 0.001);
	float body = max(dye.r, max(dye.g, dye.b));
	vec3 other = dye.rgb / max(body, 0.001) * mix(light, body, 0.5);
	return mix(cloth, other, min(dye.a, 1.0) * max(smoothstep(0.35, 0.6, strength), dye.a - 1.0));
}
