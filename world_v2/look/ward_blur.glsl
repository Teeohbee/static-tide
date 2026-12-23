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

// One direction of the glow's blur. The first pass keeps only what is brighter than white.
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 out_colour;
layout(set = 0, binding = 0) uniform sampler2D source;
layout(push_constant, std430) uniform Push {
	vec2 step_size;
	float cut;
	float unused;
} push;

vec3 to_display(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void main() {
	vec2 u = vec2(uv.x, 1.0 - uv.y);
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	for (int i = -4; i <= 4; i++) {
		float k = exp(-float(i * i) * 0.12);
		vec3 s = textureLod(source, u + push.step_size * float(i), 0.0).rgb;
		if (push.cut > 0.0) {
			s = min(max(to_display(s) - push.cut, 0.0), vec3(4.0));
		}
		sum += s * k;
		weight += k;
	}
	out_colour = vec4(sum / weight, 1.0);
}
