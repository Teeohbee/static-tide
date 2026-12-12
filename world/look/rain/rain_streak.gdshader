// Rain streak drawn on a 1x1 QuadMesh per particle, stretched along the fall
// direction and turned to face the camera around that axis.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec4 rain_color : source_color = vec4(0.62, 0.72, 0.88, 0.35);
uniform vec3 fall_velocity = vec3(1.4, -22.0, 0.5);
uniform float streak_length = 0.6;
uniform float streak_width = 0.012;
uniform float near_fade = 1.2;

varying vec2 v_uv;
varying float v_fade;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 axis = normalize(-fall_velocity);
	vec3 to_cam = CAMERA_POSITION_WORLD - p;
	float dist = length(to_cam);
	vec3 side = normalize(cross(axis, to_cam / max(dist, 1e-3)));
	// Widen with distance so far drops stay a pixel or so wide instead of shimmering.
	float w = streak_width * (1.0 + dist * 0.06);
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y);
	VERTEX = p + side * q.x * w + axis * q.y * streak_length;
	v_uv = UV;
	v_fade = smoothstep(0.3, near_fade, dist);
}

void fragment() {
	float across = 1.0 - abs(v_uv.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.35, v_uv.y) * smoothstep(1.0, 0.7, v_uv.y);
	ALBEDO = rain_color.rgb;
	ALPHA = rain_color.a * across * along * v_fade;
}
