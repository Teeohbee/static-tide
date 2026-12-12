// Soft steam puff: billboarded per particle, grows and fades with age,
// lit by nearby neon so vents glow in the sign colours.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec3 color : source_color = vec3(0.75, 0.78, 0.85);
uniform float opacity = 0.22;

varying vec2 v_uv;
varying float v_age;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - p);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 up = cross(to_cam, side);
	v_age = INSTANCE_CUSTOM.y;
	float s = length(MODEL_MATRIX[0].xyz) * (0.4 + 1.6 * v_age);
	VERTEX = p + (side * (UV.x - 0.5) + up * (0.5 - UV.y)) * s;
	v_uv = UV;
}

float n2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 c = v_uv - 0.5;
	float d = length(c) * 2.0;
	float puff = smoothstep(1.0, 0.2, d);
	puff *= 0.75 + 0.25 * n2(floor(v_uv * 6.0));
	ALBEDO = color;
	ALPHA = puff * opacity * smoothstep(0.0, 0.15, v_age) * (1.0 - v_age);
	ROUGHNESS = 1.0;
}
