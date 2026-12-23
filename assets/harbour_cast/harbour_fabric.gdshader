// Harbour Cast: flat, hard-lit facets with crisp fabric prints.
// Same recipe as styles "Flat" and "Fabric" in the web viewer.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 glow : source_color = vec3(0.0);        // unlit colour for lamps, eels and screens
uniform float gloss : hint_range(0.0, 1.0) = 0.0;    // cloth 0, leather and satin 0.5, metal 1
uniform float is_skin : hint_range(0.0, 1.0) = 0.0;  // lifts faces out of cast shadow
#include "dye.gdshaderinc"

group_uniforms look;
uniform vec3 ambient_tint = vec3(0.45, 0.4625, 0.575);          // cool fill, linear
uniform vec3 key_tint = vec3(0.877, 0.774, 0.654);              // warm key, linear
uniform vec3 rim_tint : source_color = vec3(0.878, 0.333, 0.604);
uniform vec3 rim_direction = vec3(-0.75, 0.35, -0.75);          // world space, from behind left

varying vec3 facet;
varying vec3 fill_light;   // Compatibility only: fill carried into the light pass
varying vec3 rim_light;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 to_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}

void fragment() {
	// true facet normal, so posed cloth stays planed
	facet = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(facet, VIEW) < 0.0) {
		facet = -facet;
	}
	NORMAL = facet;
	// Forward+ and Mobile work in linear; Compatibility hands over and expects sRGB.
	vec3 cloth = texture(fabric, UV).rgb;
	vec3 lamp = glow;
	vec3 rim_colour = rim_tint;
	if (OUTPUT_IS_SRGB) {
		cloth = to_linear(cloth);
		lamp = to_linear(lamp);
		rim_colour = to_linear(rim_colour);
	}
	vec3 base = dye.a > 0.0 ? to_linear(dyed(to_srgb(COLOR.rgb * cloth))) : COLOR.rgb * cloth;
	bool glowing = dot(glow, vec3(1.0)) > 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 rim_dir = normalize((VIEW_MATRIX * vec4(rim_direction, 0.0)).xyz);
	float hemi = 0.5 + 0.5 * dot(facet, up);
	float fill = max(dot(facet, VIEW), 0.0);
	float rim = pow(max(dot(facet, rim_dir), 0.0), 1.5) * smoothstep(0.15, 0.8, 1.0 - fill);
	float face_lift = 1.0 + is_skin * 0.24 * fill;
	fill_light = ambient_tint * (0.42 + 0.42 * hemi + 0.34 * fill) * face_lift;
	rim_light = rim_colour * rim * (0.08 + base * 0.36) * face_lift;
	vec3 lit = base * fill_light + rim_light;
	if (OUTPUT_IS_SRGB) {
		lit = vec3(0.0); // added in light(), because this renderer sums its passes in sRGB
	}
	vec3 emitted = glowing ? lamp * 1.25 : lit;
	vec3 surface = glowing ? vec3(0.0) : base;
	EMISSION = OUTPUT_IS_SRGB ? to_srgb(emitted) : emitted;
	ALBEDO = OUTPUT_IS_SRGB ? to_srgb(surface) : surface;
}

void light() {
	float shade = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = mix(ATTENUATION, 1.0, is_skin * 0.7);
	}
	if (OUTPUT_IS_SRGB && LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += fill_light;
		SPECULAR_LIGHT += rim_light;
	}
	vec3 colour = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * shade * colour * key_tint;
	float sheen = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 20.0) * 0.6 * gloss;
	DIFFUSE_LIGHT += sheen * shade * colour;
}
