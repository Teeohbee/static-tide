shader_type spatial;
// People: flat-shaded facets, light in hard bands like a printed comic, and a thin rim where a lamp or a
// neon sign catches the edge. Colour comes from the vertices (FigureKit paints each part).

uniform float band_soft = 0.06;      // How hard the edge between light and shadow is
uniform float mid_band = 0.45;       // How much light the middle band gets
uniform float rim_strength = 0.8;
uniform float ambient_lift = 0.12;   // A little self light so faces don't go to pure black
instance uniform float lift = 0.0;   // Extra self light, so the fisher still reads from behind at night

void fragment() {
	ALBEDO = COLOR.rgb;
	// One normal per triangle, whatever the mesh says: the facets are the look
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	EMISSION = COLOR.rgb * (ambient_lift * 0.1 + lift);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, band_soft, nl) * mid_band + smoothstep(0.55, 0.55 + band_soft, nl) * (1.0 - mid_band);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * lit / PI;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.55, 0.75, edge) * smoothstep(-0.3, 0.2, nl);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * rim * rim_strength * 0.25 / PI;
}
