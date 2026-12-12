// Glowing shop window: warm interior gradient, mullions and a dark lower sill,
// with silhouettes of shelves so it reads as a room rather than a light panel.
// Map onto a thin box or quad; uses UV (0..1 across the front face).
shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 interior_color : source_color = vec3(1.0, 0.62, 0.36);
uniform vec3 interior_color_top : source_color = vec3(1.0, 0.82, 0.6);
uniform float energy = 0.9;
uniform float panes = 3.0;
instance uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float sd = seed + COLOR.r * 10.0; // merged meshes carry the seed in vertex colour
	vec3 col = mix(interior_color, interior_color_top, uv.y < 0.5 ? 1.0 - uv.y * 2.0 : 0.0);
	// shelves: dark horizontal bands with blocky "products"
	float shelf_y = fract(uv.y * 4.0);
	float shelf = step(0.82, shelf_y) * step(uv.y, 0.85);
	float goods = step(0.5, hash(floor(vec2(uv.x * 30.0, uv.y * 4.0)) + sd)) * step(0.45, shelf_y) * step(shelf_y, 0.82) * step(0.3, uv.y);
	col *= 1.0 - 0.75 * max(shelf, goods * 0.6);
	// window frame and mullions
	float px = fract(uv.x * panes);
	float frame = step(px, 0.02) + step(0.98, px) + step(uv.y, 0.03) + step(0.97, uv.y);
	float sill = step(0.82, uv.y);
	col *= (1.0 - clamp(frame, 0.0, 1.0)) * (1.0 - sill * 0.9);
	// condensation / rain on the glass
	col *= 0.85 + 0.15 * hash(floor(uv * vec2(120.0, 60.0)));
	ALBEDO = col * energy;
}
