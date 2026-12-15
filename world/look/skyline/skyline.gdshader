// Upper Halcyon across the estuary: far towers drawn flat and cheap. Unshaded, out of the scene's fog, with
// their own haze that thickens toward the water, so the skyline reads as a layer of light through the rain at
// any distance. Windows are a grid in world space, lit at random per tower; day turns them down and lifts the
// haze to an overcast grey. Aviation lights on the roofs blink.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled;

uniform vec3 body_color : source_color = vec3(0.025, 0.03, 0.055);
uniform vec3 haze_color : source_color = vec3(0.2, 0.09, 0.2);
uniform vec3 day_body : source_color = vec3(0.26, 0.29, 0.35);
uniform vec3 day_haze : source_color = vec3(0.6, 0.62, 0.66);
uniform float day : hint_range(0.0, 1.0) = 0.0;
uniform float haze : hint_range(0.0, 1.0) = 0.62;
uniform float haze_top = 160.0;  // Height (m) by which the haze has thinned out
uniform float window_energy = 0.9;
uniform vec2 cell = vec2(2.6, 3.2);
uniform float depth_haze = 0.28;  // Extra haze on the farther of the three layers
uniform vec2 depth_span = vec2(330.0, 510.0);  // Nearest to farthest layer, in world x  // Window grid in metres: along the facade, floor height

// Drawn as one MultiMesh of unit boxes. Per tower: INSTANCE_CUSTOM = (seed, share of windows lit, unused, crown
// band strength), and its colour is the crown band's neon.

varying vec3 wpos;
varying vec3 wnorm;
varying float top_y;
varying float seed;
varying float lit_share;
varying vec4 accent;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	top_y = (MODEL_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).y;  // The box mesh's top face, at local y = 0.5
	seed = INSTANCE_CUSTOM.x;
	lit_share = INSTANCE_CUSTOM.y;
	accent = vec4(COLOR.rgb, INSTANCE_CUSTOM.w);
}

void fragment() {
	float wall = 1.0 - step(0.5, abs(wnorm.y));
	float u = abs(wnorm.x) > 0.5 ? wpos.z : wpos.x;
	vec2 g = vec2(u, wpos.y) / cell;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.28, f.y) * step(f.y, 0.78);
	float lit = step(1.0 - lit_share, hash(id + seed * 17.13));
	float floor_on = step(0.22, hash(vec2(id.y * 3.1, seed)));  // Whole dark floors break up the grid
	vec3 warm = mix(vec3(1.0, 0.72, 0.42), vec3(0.6, 0.82, 1.0), step(0.78, hash(id * 1.37 + seed)));
	vec3 col = mix(body_color, day_body, day);
	col += win * lit * floor_on * wall * warm * window_energy * (1.0 - day);
	col -= win * wall * day * 0.08;  // By day, just the darker glass
	// A neon band around the crown, and a blinking red light on the roof edge
	float below_top = top_y - wpos.y;
	col += accent.rgb * accent.a * wall * step(2.0, below_top) * step(below_top, 3.2) * (1.0 - day * 0.6);
	float blink = step(0.5, fract(TIME * 0.5 + seed * 0.37));
	col += vec3(2.5, 0.15, 0.1) * blink * step(below_top, 0.8) * step(0.9, fract(u / 7.0)) * (1.0 - day);
	// Haze thickest on the water, thinning upward; heavier still in the grey of day
	float h = haze * (1.0 - 0.55 * smoothstep(0.0, haze_top, wpos.y)) + 0.25 * (1.0 - smoothstep(0.0, 45.0, wpos.y));
	h += depth_haze * smoothstep(depth_span.x, depth_span.y, wpos.x);
	h = clamp(h + day * 0.05, 0.0, 0.95);
	ALBEDO = mix(col, mix(haze_color, day_haze, day), h);
}
