// Two adverts taking turns on a screen: shapes and ward-script glyphs scrolling, scanlines, a burst of static at each cut
shader_type spatial;
render_mode unshaded, shadows_disabled;

instance uniform float seed = 0.0;
instance uniform vec4 tint_a : source_color = vec4(1.0, 0.25, 0.6, 1.0);
instance uniform vec4 tint_b : source_color = vec4(0.2, 0.85, 1.0, 1.0);
instance uniform float level = 1.0;
uniform float energy = 2.2;
uniform float cut_period = 9.0;
// Far screens across the water haze and fade by day like the skyline around them; near ones leave these at 0
uniform float haze = 0.0;
uniform float day : hint_range(0.0, 1.0) = 0.0;
uniform vec3 haze_color : source_color = vec3(0.2, 0.09, 0.2);
uniform vec3 day_haze : source_color = vec3(0.6, 0.62, 0.66);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// A row of ward-script-like glyphs: each cell is a few bars, picked by its hash
float glyphs(vec2 uv, float row_seed) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float h = hash(cell + row_seed);
	float g = 0.0;
	g = max(g, step(0.5, fract(h * 3.0)) * step(abs(f.y - 0.8), 0.08) * step(0.15, f.x) * step(f.x, 0.85));
	g = max(g, step(0.5, fract(h * 7.0)) * step(abs(f.x - 0.5), 0.07) * step(0.15, f.y) * step(f.y, 0.85));
	g = max(g, step(0.5, fract(h * 13.0)) * step(abs(f.y - 0.2), 0.08) * step(0.15, f.x) * step(f.x, 0.85));
	g = max(g, step(0.4, fract(h * 17.0)) * step(abs(f.x - f.y), 0.09) * step(0.15, f.y) * step(f.y, 0.85));
	return g;
}

vec3 advert_one(vec2 uv, float t) {
	vec3 col = tint_a.rgb * (0.12 + 0.18 * uv.y);
	vec2 c = vec2(0.3 + 0.08 * sin(t * 1.3), 0.6 + 0.08 * cos(t * 1.7));
	col += tint_b.rgb * smoothstep(0.2, 0.18, distance(uv * vec2(1.6, 1.0), c * vec2(1.6, 1.0)));
	float band = step(0.08, uv.y) * step(uv.y, 0.3);
	col = mix(col, tint_a.rgb, band * glyphs(vec2(uv.x * 6.0 + t * 1.5, (uv.y - 0.08) / 0.22), seed));
	return col;
}

vec3 advert_two(vec2 uv, float t) {
	float stripes = step(0.5, fract((uv.x + uv.y) * 5.0 - t * 0.4));
	vec3 col = mix(tint_b.rgb * 0.1, tint_b.rgb * 0.3, stripes);
	float block = step(0.15, uv.x) * step(uv.x, 0.85) * step(0.35, uv.y) * step(uv.y, 0.85);
	col = mix(col, tint_a.rgb, block * glyphs(vec2(uv.x * 4.0, uv.y * 3.0 - t * 0.6), seed + 9.0));
	return col;
}

void fragment() {
	float t = TIME + seed * 7.3;
	float phase = mod(t, cut_period * 2.0);
	float local = mod(t, cut_period);
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 col = phase < cut_period ? advert_one(uv, local) : advert_two(uv, local);
	float noise = hash(floor(uv * vec2(80.0, 50.0)) + floor(TIME * 24.0));
	col = mix(col, vec3(noise) * 0.6, step(cut_period - 0.25, local));
	col *= 0.78 + 0.22 * sin(uv.y * 260.0);
	col *= energy * level * (1.0 - day * 0.75);
	ALBEDO = mix(col, mix(haze_color, day_haze, day), clamp(haze + day * 0.3 * step(0.001, haze), 0.0, 0.95));
}
