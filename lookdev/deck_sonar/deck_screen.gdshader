// A bulging old tube: the picture bows, blooms a little and falls off to dark rounded corners
shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://lookdev/night/night_surface.gdshaderinc"

uniform sampler2D screen_texture : filter_linear_mipmap, repeat_disable;
uniform float bow = 0.10;
uniform float lines = 240.0;
uniform float gain = 1.08;
uniform bool is_round = false;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 bowed = p * (1.0 + bow * dot(p.yx, p.yx) * vec2(0.55, 0.8));
	vec2 u = bowed * 0.5 + 0.5;
	vec3 c = texture(screen_texture, u).rgb;
	c += textureLod(screen_texture, u, 3.0).rgb * 0.28 + textureLod(screen_texture, u, 5.0).rgb * 0.30;
	c *= 0.90 + 0.10 * step(0.35, fract(u.y * lines));
	vec2 corner = max(abs(bowed) - vec2(0.86, 0.82), 0.0) / vec2(0.14, 0.18);
	float inside = 1.0 - smoothstep(0.90, 1.0, length(corner));
	c *= mix(0.72, 1.0, 1.0 - smoothstep(0.55, 1.35, length(p))) * inside * gain;
	float shine = smoothstep(0.02, 0.0, abs(length(p - vec2(-0.55, 1.25)) - 0.62)) * inside;
	c += vec3(0.10, 0.085, 0.06) * shine;
	if (is_round && length(p) > 0.99) {
		discard;
	}
	ROUGHNESS = packed_kind(KIND_LIGHT, 1959);
	ALBEDO = packed_colour(c, 1959);
}
