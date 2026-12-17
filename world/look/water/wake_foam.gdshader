// The barge's wake ribbon (BargeWake): two foam lines along its edges and faint churn between, added over the
// water. UV.x runs across the ribbon, UV.y is its age (0 at the stern, 1 at LIFETIME); COLOR.a fades it with age and speed.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 foam : source_color = vec3(0.75, 0.9, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.25;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = UV.x;
	float edges = smoothstep(0.0, 0.06, x) * smoothstep(0.22, 0.08, x) + smoothstep(1.0, 0.94, x) * smoothstep(0.78, 0.92, x);
	float churn = smoothstep(0.45, 0.0, abs(x - 0.5)) * 0.35;
	float breakup = value_noise(world_pos.xz * 2.5 + vec2(TIME * 0.4, 0.0));
	float flecks = value_noise(world_pos.xz * 6.0 - vec2(0.0, TIME * 0.6));
	float from_stern = smoothstep(0.0, 0.12, UV.y);
	ALBEDO = foam * (edges * flecks * flecks * 2.0 + churn * breakup) * COLOR.a * from_stern * intensity;
}
