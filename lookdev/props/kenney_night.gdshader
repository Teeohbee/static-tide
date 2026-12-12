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

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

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
	ALBEDO = mix(c * tint, vec3(0.015, 0.02, 0.025), glass);
	ROUGHNESS = mix(wet_roughness, 0.06, glass);
	SPECULAR = 0.5;
	EMISSION = glass * lit * room * window_energy * (0.5 + fract(r * 13.0));
}
