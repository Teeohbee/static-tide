shader_type spatial;
// Canal water: near black, glassy and rippled by rain, so it carries the reflections of the signs.

uniform vec3 deep_color : source_color = vec3(0.02, 0.03, 0.05);
uniform sampler2D ripple_noise : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D drop_noise : filter_linear_mipmap, repeat_enable;
uniform float ripple_strength = 0.35;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz;
	vec3 n1 = texture(ripple_noise, uv * 0.06 + vec2(TIME * 0.01, TIME * 0.008)).rgb;
	vec3 n2 = texture(ripple_noise, uv * 0.11 - vec2(TIME * 0.012, -TIME * 0.006)).rgb;
	// Rain: little rings that pop up and fade across the surface
	float drops = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 duv = uv * (1.1 + float(i) * 0.37) + vec2(float(i) * 3.1);
		vec2 cell = floor(duv);
		vec2 f = fract(duv) - 0.5;
		float t = fract(TIME * 0.9 + texture(drop_noise, cell * 0.137).r * 7.0);
		float r = length(f);
		drops += smoothstep(0.05, 0.0, abs(r - t * 0.4)) * (1.0 - t) * step(0.55, texture(drop_noise, cell * 0.071).r);
	}
	NORMAL_MAP = normalize(mix(n1, n2, 0.5) + vec3(0.0, 0.0, 0.0));
	NORMAL_MAP_DEPTH = ripple_strength + drops * 1.5;
	ALBEDO = deep_color + vec3(drops * 0.05);
	METALLIC = 0.4;
	ROUGHNESS = 0.03 + drops * 0.2;
	SPECULAR = 0.7;
}
