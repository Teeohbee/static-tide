shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Rings spreading from where a fish broke the surface, ragged with the rain: age runs from 0 as it rises to 1 as the
// water settles

uniform vec3 foam_colour : source_color = vec3(0.72, 0.86, 0.95);
instance uniform float age = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float ring(float reach, float radius) {
	return smoothstep(0.09, 0.0, abs(reach - radius)) * step(0.02, radius);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float reach = length(at);
	float out_to = 0.9 * sqrt(age);
	float foam = ring(reach, out_to) + 0.7 * ring(reach, out_to * 0.62) + 0.5 * ring(reach, out_to * 0.3);
	foam *= smoothstep(0.25, 0.6, noise(at * 5.0 + 3.0));
	float splash = smoothstep(0.5, 0.0, reach) * smoothstep(0.4, 0.1, age) * smoothstep(0.35, 0.6, noise(at * 14.0));
	ALBEDO = foam_colour;
	ALPHA = clamp(foam + splash, 0.0, 1.0) * (1.0 - age * age) * smoothstep(1.0, 0.85, reach);
}
