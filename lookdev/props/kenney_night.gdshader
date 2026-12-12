// Night look for Kenney CC0 models (assets/kenney): keeps their colour-map
// texture, darkens and wets it, and lights up the window panes. Window texels
// are found by colour (blue-ish glass) and get a random room light per window.
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(0.5);
uniform float wet_roughness : hint_range(0.0, 1.0) = 0.35;
uniform bool light_windows = true;
uniform float lit_fraction : hint_range(0.0, 1.0) = 0.35;
uniform float window_energy = 1.2;
uniform vec3 warm : source_color = vec3(1.0, 0.62, 0.32);
uniform vec3 cool : source_color = vec3(0.5, 0.75, 1.0);
uniform vec3 pink : source_color = vec3(1.0, 0.4, 0.7);

varying vec3 world_pos;
varying vec3 world_normal;

uniform float grime : hint_range(0.0, 1.0) = 0.7;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), u.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float glass = 0.0;
	if (light_windows) {
		// light-blue glass only, and only on walls (sills and roofs share texels)
		glass = smoothstep(0.15, 0.25, c.b - c.r) * step(0.5, c.b) * step(abs(world_normal.y), 0.3);
	}
	vec3 cell = floor(world_pos / vec3(1.2, 2.2, 1.2));
	float r = hash(cell);
	float lit = step(1.0 - lit_fraction, r);
	float pick = hash(cell + 7.7);
	vec3 room = pick < 0.65 ? warm : (pick < 0.88 ? cool : pink);
	// grime: leak streaks running down walls, dirt splashed up near the ground
	float along = world_pos.x + world_pos.z;
	float streak = vnoise(vec2(along * 3.0, world_pos.y * 0.25)) * vnoise(vec2(along * 0.7, world_pos.y * 0.08 + 3.0));
	float dirt = smoothstep(2.2, 0.0, world_pos.y) * 0.5 + smoothstep(0.15, 0.45, streak) * 0.6;
	dirt *= grime * step(abs(world_normal.y), 0.5);
	vec3 wall = c * tint * mix(1.0, 0.45, dirt) * mix(vec3(1.0), vec3(0.95, 0.9, 0.8), dirt);
	ALBEDO = mix(wall, vec3(0.015, 0.02, 0.025), glass);
	ROUGHNESS = mix(mix(wet_roughness, wet_roughness * 0.5, dirt), 0.06, glass);
	SPECULAR = 0.5;
	EMISSION = glass * lit * room * window_energy * (0.5 + fract(r * 13.0));
}
