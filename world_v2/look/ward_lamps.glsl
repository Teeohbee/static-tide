#[compute]
#version 450
// Splats every lit bulb, pane and tube into one small volume of light, and another of where it comes from
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
layout(set = 0, binding = 0, rgba16f) uniform writeonly image3D light;
layout(set = 0, binding = 1, rgba16f) uniform writeonly image3D direction;
layout(set = 0, binding = 2, std430) readonly buffer Lamps {
	vec4 data[];  // Position and power, then colour and the moment it comes on
} lamps;
layout(set = 0, binding = 3, rgba16f) uniform readonly image3D still_light;
layout(set = 0, binding = 4, rgba16f) uniform readonly image3D still_direction;
layout(push_constant, std430) uniform Push {
	vec4 box_at;    // a: how many lamps, less than zero to add them (one fewer) to the still ones
	vec4 box_size;  // a: how far on the ward's lamps are
} push;

const float REACH = 7.6;

void main() {
	ivec3 cells = imageSize(light);
	ivec3 cell = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(cell, cells))) {
		return;
	}
	vec3 at = push.box_at.xyz + (vec3(cell) + 0.5) / vec3(cells) * push.box_size.xyz;
	vec3 sum = vec3(0.0);
	vec3 from = vec3(0.0);
	bool add = push.box_at.w < 0.0;
	int count = add ? int(-push.box_at.w) - 1 : int(push.box_at.w);
	if (add) {
		sum = imageLoad(still_light, cell).rgb;
		from = imageLoad(still_direction, cell).xyz;
	}
	for (int i = 0; i < count; i++) {
		vec4 a = lamps.data[i * 2];
		vec3 to = a.xyz - at;
		float q = dot(to, to);
		if (q > REACH * REACH) {
			continue;
		}
		vec4 b = lamps.data[i * 2 + 1];
		float moment = b.a * 0.92;
		float e = 1.0 - q / (REACH * REACH);
		float v = a.w * smoothstep(moment, moment + 0.07, push.box_size.w) * 1.05 * e * e / (1.0 + q * 0.62);
		sum += v * b.rgb;
		from += to * v / sqrt(q + 0.3);
	}
	imageStore(light, cell, vec4(sum, 0.0));
	imageStore(direction, cell, vec4(from, 0.0));
}
