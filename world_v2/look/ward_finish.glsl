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
#include "ward_picture_lib.glslinc"

// Glow, rain in the air, and a soft shoulder on the brightest lights
layout(set = 0, binding = 1) uniform sampler2D colour_map;
layout(set = 0, binding = 2) uniform sampler2D glow_map;

float streaks(vec2 q, float scale, float speed, float width) {
	q.x += q.y * (0.08 + ward.weather.x);
	vec2 g = q * vec2(1.0, 0.0245 / ward.weather.w) * scale;
	g.y += uT * speed + hash(vec2(floor(g.x), 3.0)) * 7.0;
	float h = hash(floor(g));
	vec2 f = fract(g);
	return step(0.55, h) * falling(width, width * 0.5, abs(f.x - 0.5 - (h - 0.7) * 0.6)) * smoothstep(0.0, 0.4, f.y) * falling(1.0, 0.65, f.y);
}

void main() {
	vec3 glow = textureLod(glow_map, vec2(uv.x, 1.0 - uv.y), 0.0).rgb;
	vec3 c = to_display(texelFetch(colour_map, ivec2(gl_FragCoord.xy), 0).rgb) + glow * 0.42;
	vec2 q = uv * ward.size.xy / ward.size.z;
	float flat_enough = 1.0;
	if (uOnLens < 0.5) {
		// Round the horizon and up it, so the streaks stay put as the camera turns and close on the point below it
		vec3 rd = normalize(mat3(ward.camera) * vec3((uv * 2.0 - 1.0) * ward.lens.xy, -1.0));
		float level = max(length(rd.xz), 0.05);
		q = (vec2(atan(rd.x, -rd.z), clamp(rd.y / level, -4.0, 4.0)) + 4.0) * 1000.0;
		flat_enough = smoothstep(0.12, 0.5, level);
	}
	float r = max(streaks(q, 0.055, 2.1, 0.045), streaks(q + 31.0, 0.11, 1.9, 0.055));
	c = mix(c, mix(ward.light_up.rgb * 0.95, vec3(1.0), 0.18) + glow * 1.3, step(0.35, r) * uRain * 0.50 * flat_enough);
	out_colour = vec4(to_linear(c / (1.0 + max(c - 0.9, 0.0) * 0.4)), 1.0);
}
