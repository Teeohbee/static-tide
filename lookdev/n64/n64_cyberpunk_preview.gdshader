shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 tiles = vec2(1.0);

void fragment() {
	ALBEDO = texture(albedo_texture, UV * tiles).rgb * tint.rgb;
	ROUGHNESS = 1.0;
}
