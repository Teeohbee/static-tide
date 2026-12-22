shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Water turning where a fish has the bait: flecks of foam wound into streaks round a hollow, which is dark, or lit
// from below by the fish

uniform vec3 foam_colour : source_color = vec3(0.5, 0.66, 0.78);
uniform vec3 hollow : source_color = vec3(0.01, 0.03, 0.05);
uniform float strength = 0.0;
uniform float turned = 0.0;
uniform float grain = 5.0;  // Flecks across: more for a bigger swirl, so they stay the same size on the water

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

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float reach = length(at);
	float turn = turned + 2.4 * log(max(reach, 0.05));
	vec2 wound = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at;
	float flecks = noise(wound * grain) * 0.65 + noise(wound * grain * 2.3 + 7.0) * 0.35;
	float foam = smoothstep(0.54, 0.8, flecks);
	foam *= smoothstep(1.0, 0.55, reach) * smoothstep(0.08, 0.3, reach);
	float pit = smoothstep(0.75, 0.0, reach) * 0.8;
	ALBEDO = mix(hollow, foam_colour, foam);
	ALPHA = strength * max(pit, foam * 0.75);
}
