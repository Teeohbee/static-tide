// Window glass for merged facade meshes. Vertex COLOR.rgb is the room light
// (black = dark window), COLOR.a picks curtains / blinds / plain.
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float energy = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void fragment() {
	vec3 room = COLOR.rgb;
	float style = COLOR.a;
	vec2 uv = UV;
	float glow = 1.0 - 0.5 * length((uv - vec2(0.5, 0.35)) * vec2(1.2, 1.0));
	if (style < 0.33) {
		// blinds
		glow *= 0.55 + 0.45 * step(0.4, fract(uv.y * 14.0));
	} else if (style < 0.66) {
		// curtains drawn to the sides
		float gap = smoothstep(0.18, 0.28, uv.x) * smoothstep(0.82, 0.72, uv.x);
		glow *= mix(0.35, 1.0, gap);
		// a silhouette of something on the sill
		glow *= 1.0 - 0.8 * step(uv.y, 0.25) * step(0.55, uv.x) * step(uv.x, 0.7);
	}
	// mullion cross
	float bar = step(abs(uv.x - 0.5), 0.02) + step(abs(uv.y - 0.62), 0.02);
	glow *= 1.0 - clamp(bar, 0.0, 1.0);
	ALBEDO = vec3(0.02, 0.025, 0.03);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	EMISSION = room * glow * energy;
}
