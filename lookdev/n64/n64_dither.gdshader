shader_type canvas_item;
render_mode unshaded;

uniform sampler2D framebuffer : hint_screen_texture, filter_nearest, repeat_disable;

void fragment() {
	const int bayer[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	float threshold = (float(bayer[cell.x + cell.y * 4]) + 0.5) / 16.0 - 0.5;
	vec3 rgb = clamp(texture(framebuffer, SCREEN_UV).rgb, 0.0, 1.0);
	vec3 rgb555 = floor(rgb * 31.0 + 0.5 + threshold * 0.6) / 31.0;
	COLOR = vec4(rgb555, 1.0);
}
