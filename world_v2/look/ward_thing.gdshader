// The game's own characters, fish and props under the ward's light. The meshes keep their colours; only the light is the ward's.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "ward_surface.gdshaderinc"

uniform bool painted = true;     // The colour is in the vertices, else it's tint
uniform vec3 tint = vec3(1.0);   // Display values
uniform float shining = 0.0;     // How far it gives its own light
uniform bool a_person = false;   // Drawn in flat planes, inked where one colour meets the next
instance uniform float lift = 0.0;

const int FIRST_PERSON = 1960;
const int PEOPLE = 30;
const int FIRST_THING = 1901;
const int THINGS = 58;

vec3 display(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_extra = vec4(float(METAL), 0.0, 0.0, 0.0);
	v_size = vec2(1.0);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && v_world.y < -0.02) {
		discard;
	}
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - v_world);
	vec3 n = a_person ? normalize(cross(dFdy(v_world), dFdx(v_world))) : normalize(v_normal);
	n = dot(n, to_eye) < 0.0 ? -n : n;
	vec3 c = painted ? display(COLOR.rgb) : tint;
	ivec3 step_colour = ivec3(c * 23.0 + 0.5);
	int mixed = step_colour.r * 7 + step_colour.g * 13 + step_colour.b * 3;
	int id = a_person ? FIRST_PERSON + mixed % PEOPLE : FIRST_THING + mixed % THINGS;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = packed_kind(shining > 0.5 ? KIND_LIGHT : KIND_SOLID, id);
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		ALBEDO = packed_colour(vec3(0.0), id);
	} else {
		if (a_person) {
			c = mix(c, sqrt(c), 0.22 + 0.2 * lift);
		}
		vec3 lit = ward_colour(c, n, a_person ? PERSON : METAL, in_sun(n, FRAGCOORD.xy));
		ALBEDO = packed_colour(mix(lit, mix(c, vec3(1.0, 0.95, 0.84), 0.25) * 1.35, clamp(shining, 0.0, 1.0)), id);
	}
}
