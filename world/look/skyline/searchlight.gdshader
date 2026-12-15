// A searchlight beam sweeping the sky over Upper Halcyon: an additive cone, tilted and turned in the shader
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float energy = 0.35;
uniform float tilt = 0.55;  // From straight up, in radians
uniform float sweep = 0.18;  // Radians a second
uniform float reach = 260.0;  // The beam's length, as built

varying float along;

void vertex() {
	along = clamp(VERTEX.y / reach, 0.0, 1.0);
	vec3 v = VERTEX;
	v.xy = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * v.xy;
	float a = TIME * sweep;
	v.xz = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * v.xz;
	VERTEX = v;
}

void fragment() {
	float core = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = tint.rgb * energy * core * pow(1.0 - along, 1.6);
}
