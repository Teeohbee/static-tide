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

layout(location = 0) out vec4 out_colour;
layout(set = 0, binding = 0) uniform sampler2D source;

void main() {
	out_colour = texelFetch(source, ivec2(gl_FragCoord.xy), 0);
}
