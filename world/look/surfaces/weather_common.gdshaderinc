// Shared helpers for Static Tide weather-aware materials.
// Weather inputs, pushed to every material that has them by NightRainEnvironment
// (plain uniforms rather than shader globals, so project.godot stays untouched):
//   weather_rain     0..1  how hard it is raining right now (drives ripples)
//   weather_wetness  0..1  how wet surfaces are (lags behind rain, dries slowly)
group_uniforms weather;
uniform float weather_rain : hint_range(0.0, 1.0) = 1.0;
uniform float weather_wetness : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

float st_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 st_hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float st_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(st_hash12(i), st_hash12(i + vec2(1.0, 0.0)), u.x),
			mix(st_hash12(i + vec2(0.0, 1.0)), st_hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float st_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * st_noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// Expanding raindrop rings. Returns a 2D slope (xz) to tilt a horizontal normal.
vec2 st_ripples(vec2 uv, float t) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	vec2 acc = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 h = st_hash22(cell + o);
			vec2 d = f - (o + h);
			float dist = length(d);
			float phase = fract(t + h.x * 7.13 + h.y * 3.7);
			float x = dist - phase * 0.65;
			float env = (1.0 - phase) * (1.0 - phase);
			float ring = sin(x * 38.0) * exp(-x * x * 140.0) * env;
			acc += (d / max(dist, 1e-4)) * ring;
		}
	}
	return acc;
}

// Two offset layers so rings don't line up on a grid.
vec2 st_rain_ripples(vec2 world_xz, float scale, float speed, float t) {
	vec2 a = st_ripples(world_xz * scale, t * speed);
	vec2 b = st_ripples(world_xz * scale * 1.37 + vec2(3.7, 8.1), t * speed * 1.13 + 0.5);
	return (a + b) * 0.5;
}
