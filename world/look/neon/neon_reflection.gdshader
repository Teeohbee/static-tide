shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

// A sign's colour on moving water: a flat strip that runs from the bank below the sign toward the camera, broken
// into flat glints, one to a ripple, that sway and scatter further apart the nearer they come
uniform vec3 tint : source_color = vec3(1.0, 0.2, 0.6);
uniform float energy = 1.0;
uniform vec2 size = vec2(2.0, 6.0);
uniform float ripple = 0.17; // Metres of water to a glint

varying float grazing;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 toward = CAMERA_POSITION_WORLD - origin;
	toward.y = 0.0;
	vec3 along = normalize(toward + vec3(0.0001, 0.0, 0.0));
	vec3 across = vec3(along.z, 0.0, -along.x);
	vec3 world = origin + across * VERTEX.x + along * VERTEX.z;
	vec3 view = normalize(CAMERA_POSITION_WORLD - world);
	grazing = pow(1.0 - clamp(view.y, 0.0, 1.0), 2.0);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	float x = (UV.x - 0.5) * size.x;
	float along = UV.y;
	float seed = NODE_POSITION_WORLD.x + NODE_POSITION_WORLD.z;
	float glow = 0.0;
	// Two overlapping sets of ripples, so the glints never line up as rungs
	for (int layer = 0; layer < 2; layer++) {
		float rows = along * size.y / (ripple * (1.0 + float(layer) * 0.6));
		rows += sin(x * 2.5 + TIME * 0.9 + float(layer) * 2.0) * 0.35;
		float row = floor(rows);
		float roll = hash(vec2(row, seed + float(layer)));
		float sway = sin(TIME * (0.7 + roll) + roll * 40.0);
		float centre = ((roll - 0.5) * 0.9 + sway * 0.12) * along;
		float reach = mix(0.34, 0.12 + 0.3 * hash(vec2(roll, row)), along);
		float across = 1.0 - smoothstep(reach * 0.3, reach, abs(x - centre));
		float thick = 1.0 - smoothstep(0.15, 0.5, abs(fract(rows) - 0.5));
		float shimmer = 0.55 + 0.45 * sin(TIME * (1.3 + roll * 1.7) + roll * 90.0);
		glow += across * thick * shimmer;
	}
	// Strongest at the bank, gone well before the strip ends
	float fade = smoothstep(0.0, 0.05, along) * pow(1.0 - along, 1.3);
	ALBEDO = tint * energy * glow * fade * grazing;
}
