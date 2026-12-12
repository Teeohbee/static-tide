// Emissive parts in merged meshes: lantern bulbs, sign faces, light strips.
// Vertex COLOR is the light colour; alpha scales brightness.
shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform float energy = 4.0;

void fragment() {
	ALBEDO = COLOR.rgb * 0.3;
	EMISSION = COLOR.rgb * energy * COLOR.a;
	ROUGHNESS = 0.3;
}
