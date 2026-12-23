// The terminal's screen on the wheelhouse, in the ward's picture
shader_type spatial;
render_mode unshaded, fog_disabled;
#include "ward_surface.gdshaderinc"

uniform sampler2D screen_texture : filter_linear;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ROUGHNESS = packed_kind(KIND_LIGHT, 1959);
	ALBEDO = packed_colour(texture(screen_texture, UV).rgb * (0.8 + 0.2 * step(0.5, fract(UV.y * 200.0))) * 1.2, 1959);
}
