shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

// A sign's colour smeared on wet water: a flat strip that always runs from the sign's foot toward the camera,
// broken into streaks that shiver with the rain
uniform vec3 tint : source_color = vec3(1.0, 0.2, 0.6);
uniform float energy = 1.0;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 toward = CAMERA_POSITION_WORLD - origin;
	toward.y = 0.0;
	vec3 along = normalize(toward + vec3(0.0001, 0.0, 0.0));
	vec3 across = vec3(along.z, 0.0, -along.x);
	vec3 world = origin + across * VERTEX.x + along * VERTEX.z;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	float x = UV.x - 0.5;
	float along = UV.y;
	// Soft vertical streaks: a few sines across the strip that drift, so it reads as light broken by ripples
	float streaks = 0.55 + 0.25 * sin(x * 23.1 + TIME * 0.7) + 0.2 * sin(x * 57.3 - TIME * 1.3);
	float shiver = 0.85 + 0.15 * sin(along * 60.0 - TIME * 6.0 + x * 9.0);
	float body = exp(-x * x * 18.0);
	float fade = pow(sin(3.14159 * along), 1.5);
	ALBEDO = tint * energy * body * fade * streaks * shiver;
}
