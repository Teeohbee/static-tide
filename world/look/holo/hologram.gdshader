// A hologram: additive light, brighter at the edges, a scan rolling up it, a slow turn and the odd jitter
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float energy = 1.0;
uniform float spin = 0.35;

varying float height;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	float a = TIME * spin;
	VERTEX.xz = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * VERTEX.xz;
	NORMAL.xz = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * NORMAL.xz;
	float glitch = step(0.93, hash(floor(TIME * 9.0)));
	VERTEX.x += glitch * 0.08 * sin(VERTEX.y * 25.0 + TIME * 60.0);
	height = VERTEX.y;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float scan = 0.55 + 0.45 * sin(height * 22.0 - TIME * 5.0);
	float sweep = smoothstep(0.92, 1.0, fract(height * 0.25 - TIME * 0.35));
	ALBEDO = tint.rgb * energy * (0.03 + rim * 0.9 + sweep * 0.5) * scan;
}
