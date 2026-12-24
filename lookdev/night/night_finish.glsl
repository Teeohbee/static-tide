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
#include "res://world_v2/look/ward_picture_lib.glslinc"
#include "res://lookdev/night/night_sea.glslinc"

// Glow, rain in the air, water on the lens, and a soft shoulder on the brightest lights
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

// Drops, kept to the edges so the way ahead stays clear. Returns how far to bend, and how much light a drop holds
vec3 drops(vec2 q, float cell, float wet, float seed) {
	vec2 g = q / cell;
	vec2 at = floor(g);
	float h = hash(at + seed);
	float life = fract(uT * (0.10 + 0.08 * h) + h * 13.0);
	vec2 middle = vec2(hash(at + 5.0 + floor(uT * (0.10 + 0.08 * h) + h * 13.0)), hash(at + 9.0)) * 0.5 + 0.25;
	middle.y -= smoothstep(0.55, 1.0, life) * 0.25;
	vec2 d = (fract(g) - middle) * vec2(1.0, 0.82);
	float size = mix(0.10, 0.24, fract(h * 31.0)) * (1.0 - smoothstep(0.75, 1.0, life));
	float inside = step(length(d), size) * step(1.0 - wet, fract(h * 7.0 + 0.13));
	return vec3(-d * inside, inside * (0.22 + step(length(d - size * vec2(-0.35, 0.40)), size * 0.26)));
}

void main() {
	vec2 bend = vec2(0.0);
	float rim = 0.0;
	if (sea.lens.x > 0.01 || sea.lens.y > 0.01) {
		vec2 p = uv * vec2(ward.size.x / ward.size.y, 1.0);
		vec2 out_from = (uv - vec2(0.5, 0.42)) * vec2(1.0, 1.15);
		float edge = smoothstep(0.24, 0.62, length(out_from));
		vec3 a = drops(p, 0.085, sea.lens.x * edge * 0.75, 1.0);
		vec3 b = drops(p + 3.7, 0.036, sea.lens.x * edge * 0.55, 2.0);
		float run = sea.lens.y * smoothstep(0.10, 0.45, length(out_from));
		float sheet = sin((uv.x + sin(uv.y * 5.0 + sea.lens.z) * 0.05) * 34.0 + sea.lens.z) * sin(uv.y * 9.0 - (1.0 - sea.lens.y) * 7.0 + sea.lens.z);
		bend = a.xy * 0.34 + b.xy * 0.16 + vec2(sheet * 0.016, sheet * 0.010) * run;
		rim = max(a.z, b.z) + step(0.72, sheet) * run * 0.4;
	}
	vec2 seen = clamp(uv + bend, vec2(0.001), vec2(0.999));
	vec3 glow = textureLod(glow_map, vec2(seen.x, 1.0 - seen.y), 0.0).rgb;
	vec3 c = to_display(texelFetch(colour_map, ivec2(vec2(seen.x, 1.0 - seen.y) * ward.size.xy), 0).rgb) + glow * 0.42;
	c = mix(c, ward.light_up.rgb * 0.8 + 0.25, clamp(rim, 0.0, 1.0) * 0.38);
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
