shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// One raindrop streak: a soft vertical line that faces the camera around its long axis.

uniform vec3 tint : source_color = vec3(0.55, 0.65, 0.85);
uniform float brightness = 0.35;

void vertex() {
	// Billboard around Y so the streaks stay vertical
	vec3 cam = normalize(INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, cam));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0), vec4(cross(right, up), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float edge = 1.0 - abs(UV.x - 0.5) * 2.0;
	float fade = sin(UV.y * 3.14159);
	ALBEDO = tint * brightness * edge * fade;
}
