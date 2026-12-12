// Far lights and structures across the estuary (the Halcyon Bridge, ships at anchor): unshaded and out of the
// scene's fog like the skyline, so they read across the water. Vertex colour with alpha 1 is a light, scaled by
// energy; alpha 0 is structure, hazed like the skyline. Lights dim by day; structure greys into the overcast.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled;

uniform float day : hint_range(0.0, 1.0) = 0.0;
uniform vec3 haze_color : source_color = vec3(0.2, 0.09, 0.2);
uniform vec3 day_haze : source_color = vec3(0.6, 0.62, 0.66);
uniform float haze = 0.5;
instance uniform float energy = 2.2;

void fragment() {
	vec3 light = COLOR.rgb * energy * (1.0 - day * 0.8);
	vec3 structure = mix(COLOR.rgb, mix(haze_color, day_haze, day), haze + day * 0.3);
	ALBEDO = mix(structure, light, step(0.5, COLOR.a));
}
