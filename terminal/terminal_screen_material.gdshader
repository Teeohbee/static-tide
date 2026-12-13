// The console's screen in the 3D world: the terminal's picture, lit from within (unshaded, so it glows at night),
// with scanlines across it like the fullscreen CRT.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D screen_texture : source_color, filter_linear;
uniform float energy = 1.6;
uniform float scanline_count = 200.0;

void fragment() {
	vec3 picture = texture(screen_texture, UV).rgb;
	float scanline = 0.8 + 0.2 * step(0.5, fract(UV.y * scanline_count));
	ALBEDO = picture * scanline * energy;
}
