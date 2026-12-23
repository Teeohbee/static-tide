// The harbour cast under the ward's light: flat facets, with a woven or printed cloth over the vertex colours
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "ward_surface.gdshaderinc"

uniform sampler2D fabric : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 glow : source_color = vec3(0.0);
uniform bool carried = false;  // Held or worn, so it has no hem to get wet
#include "res://assets/harbour_cast/dye.gdshaderinc"

const int FIRST_PERSON = 1960;
const vec3 KEY = vec3(0.504, 0.655, 0.605);

vec3 display(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_extra = vec4(float(PERSON), carried ? 9.0 : VERTEX.y, 0.0, 0.0);
	v_size = vec2(1.0);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && v_world.y < -0.02) {
		discard;
	}
	vec3 n = normalize(cross(dFdy(v_world), dFdx(v_world)));
	n = dot(n, CAMERA_POSITION_WORLD - v_world) < 0.0 ? -n : n;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	bool glowing = dot(glow, vec3(1.0)) > 0.0;
	ROUGHNESS = packed_kind(glowing ? KIND_LIGHT : KIND_SOLID, FIRST_PERSON);
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		ALBEDO = packed_colour(vec3(0.0), FIRST_PERSON);
	} else {
		vec3 c = dyed(display(COLOR.rgb) * texture(fabric, UV).rgb);
		float tide = 0.2 + 0.05 * sin(v_world.x * 31.0 + v_world.z * 23.0);
		c *= mix(vec3(0.6, 0.62, 0.66), vec3(1.0), smoothstep(tide - 0.03, tide + 0.05, v_extra.y));
		vec3 lit = ward_colour(c, n, PERSON, in_sun(n, FRAGCOORD.xy));
		lit = lit * (0.66 + 0.62 * max(dot(n, KEY), 0.0)) + c * vec3(0.08, 0.06, 0.03);
		ALBEDO = packed_colour(glowing ? display(glow) * 1.2 : lit, FIRST_PERSON);
	}
}
