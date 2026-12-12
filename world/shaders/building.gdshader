shader_type spatial;
// Tower facades: a dark wall with a grid of windows, some lit warm, some cool, some dark, chosen per window
// by a hash so every building looks lived in without any textures.

uniform vec3 wall_color : source_color = vec3(0.05, 0.05, 0.08);
uniform float window_light = 1.0; // 1 at night, lower by day
uniform float seed = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453);
}

void fragment() {
	ALBEDO = wall_color;
	ROUGHNESS = 0.85;
	if (abs(world_normal.y) < 0.5) {
		float across = abs(world_normal.x) > 0.5 ? world_pos.z : world_pos.x;
		vec2 cell = vec2(across / 1.8, (world_pos.y - 1.5) / 2.6);
		vec2 id = floor(cell);
		vec2 f = fract(cell);
		float is_window = step(0.25, f.x) * step(f.x, 0.75) * step(0.3, f.y) * step(f.y, 0.7) * step(0.0, id.y);
		float h = hash(id + floor(world_pos.xz / 40.0));
		float lit = step(0.62, h);
		vec3 warm = vec3(1.0, 0.62, 0.3);
		vec3 cool = vec3(0.35, 0.75, 1.0);
		vec3 pink = vec3(1.0, 0.3, 0.7);
		vec3 tint = h > 0.92 ? pink : (h > 0.72 ? cool : warm);
		// A blind halfway down some windows
		float blind = step(0.85, fract(h * 13.0)) * step(0.5, f.y);
		float glow = is_window * lit * (1.0 - blind) * (0.6 + 0.4 * fract(h * 7.0));
		ALBEDO = mix(ALBEDO, vec3(0.02, 0.03, 0.05), is_window * (1.0 - lit));
		METALLIC = is_window * 0.6;
		ROUGHNESS = mix(0.85, 0.15, is_window);
		EMISSION = tint * glow * 1.3 * window_light;
	}
}
