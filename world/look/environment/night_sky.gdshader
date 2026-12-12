// Overcast city night: low clouds lit from below by the city's neon haze.
shader_type sky;
render_mode use_half_res_pass;

uniform vec3 zenith_color : source_color = vec3(0.006, 0.008, 0.02);
uniform vec3 horizon_color : source_color = vec3(0.09, 0.04, 0.12);
uniform vec3 city_glow_color : source_color = vec3(0.55, 0.16, 0.42);
uniform vec3 city_glow_color_b : source_color = vec3(0.1, 0.35, 0.55);
uniform float city_glow_energy = 0.7;
uniform float cloud_contrast = 0.6;
uniform float cloud_speed = 0.004;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.1; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, -1.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, smoothstep(0.0, 0.6, h));
	// cloud deck, projected on a plane
	vec2 cuv = d.xz / max(d.y + 0.15, 0.05) * 0.6 + TIME * cloud_speed;
	float clouds = fbm(cuv * 1.5);
	float glow_mix = noise(d.xz * 2.0 + 3.0);
	vec3 glow = mix(city_glow_color, city_glow_color_b, smoothstep(0.3, 0.7, glow_mix));
	float under_lit = exp(-max(h, 0.0) * 5.0); // clouds near the horizon are lit by the city
	col += glow * city_glow_energy * under_lit * mix(1.0 - cloud_contrast, 1.0, clouds);
	col += glow * 0.04 * clouds * smoothstep(0.0, 0.3, h);
	if (h < 0.0) {
		col = mix(horizon_color * 0.5, vec3(0.0), smoothstep(0.0, -0.3, h));
	}
	COLOR = col;
}
