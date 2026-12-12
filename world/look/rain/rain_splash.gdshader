// Tiny splash crown spawned where a raindrop hits something.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec4 splash_color : source_color = vec4(0.7, 0.8, 0.95, 0.5);
uniform float size = 0.14;

varying vec2 v_uv;
varying float v_age;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 to_cam = CAMERA_POSITION_WORLD - p;
	vec3 fwd = normalize(vec3(to_cam.x, 0.0, to_cam.z) + vec3(1e-4, 0.0, 0.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
	v_age = INSTANCE_CUSTOM.y;
	float s = size * (0.4 + v_age);
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);
	VERTEX = p + side * q.x * s + vec3(0.0, 1.0, 0.0) * q.y * s * 0.6;
	v_uv = UV;
}

void fragment() {
	vec2 c = vec2(v_uv.x - 0.5, 1.0 - v_uv.y) * 2.0;
	// a crown: a thin arc of droplets rising from the hit point
	float r = length(c * vec2(1.0, 1.6));
	float ring = smoothstep(0.25, 0.0, abs(r - 0.6 * (0.3 + v_age))) * step(0.0, c.y);
	float spikes = 0.5 + 0.5 * sin(atan(c.y, c.x) * 9.0);
	ALBEDO = splash_color.rgb;
	ALPHA = splash_color.a * ring * mix(0.5, 1.0, spikes) * (1.0 - v_age);
}
