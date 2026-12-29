#[vertex]
#version 450
layout(location = 0) out vec2 uv;

void main() {
	vec2 at = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);
	uv = vec2(at.x, 1.0 - at.y);
	gl_Position = vec4(at * 2.0 - 1.0, 0.0, 1.0);
}

#[fragment]
#version 450

// Keeps what a helper camera saw. The mirror's picture: alpha 0 for nothing, 0.5 for the ward, 1 for the city.
// The sun's: how far from it, 0 to 1.
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 out_colour;
layout(set = 0, binding = 0) uniform sampler2D colour_map;
layout(set = 0, binding = 1) uniform sampler2D depth_map;
layout(push_constant, std430) uniform Push {
	vec4 lens;       // Half width and half height at 1 m, then the two numbers that turn depth into metres
	vec4 z_row;      // World z of a point in view space
	vec4 x_row;      // The same for world x
	float from_sun;
	float city_x;    // The city is west of here too
	float unused_a;
	float unused_b;
} push;

const float CITY_Z = -80.0;

void main() {
	float raw = texelFetch(depth_map, ivec2(gl_FragCoord.xy), 0).r;
	if (push.from_sun > 0.5) {
		out_colour = vec4(1.0 - raw);
		return;
	}
	if (raw <= 0.0) {
		out_colour = vec4(0.0);
		return;
	}
	float d = push.lens.w / (raw + push.lens.z);
	vec4 seen = vec4((uv * 2.0 - 1.0) * push.lens.xy * d, -d, 1.0);
	bool city = dot(push.z_row, seen) < CITY_Z || dot(push.x_row, seen) < push.city_x;
	out_colour = vec4(texelFetch(colour_map, ivec2(gl_FragCoord.xy), 0).rgb, city ? 1.0 : 0.5);
}
