// The terminal's CRT, over the fullscreen view: faint scanlines and a slow flicker. Ported from Deadcast's
// deck_crt.gdshader. scan_alpha is the strength (the settings menu will offer it, plan row S4).
shader_type canvas_item;

uniform float scan_alpha : hint_range(0.0, 1.0) = 0.05;

void fragment() {
	float line = step(0.5, fract(FRAGCOORD.y / 4.0));
	float flicker = 0.99 + 0.01 * sin(TIME * 12.0);
	COLOR = vec4(0.0, 0.0, 0.0, scan_alpha * line * flicker);
}
