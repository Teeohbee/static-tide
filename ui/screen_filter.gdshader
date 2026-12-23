shader_type canvas_item;
// The film over the whole picture: teal shadows and warm highlights, a vignette, grain, faint scanlines and a
// little colour fringing toward the edges. glitch (0..1) tears and splits the picture for a moment on a cut.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float fringe = 0.0012;
uniform float vignette = 0.45;
uniform float grain = 0.045;
uniform float scan = 0.035;
uniform float grade = 1.0;
uniform float glitch = 0.0;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - 0.5;
	float edge = dot(centered, centered);
	// Glitch: horizontal tears in a few bands
	if (glitch > 0.0) {
		float band = floor(uv.y * 24.0 + floor(TIME * 30.0));
		float tear = step(1.0 - glitch * 0.35, rand(vec2(band, floor(TIME * 20.0))));
		uv.x += (rand(vec2(band, 3.0)) - 0.5) * 0.08 * tear * glitch;
	}
	float split = fringe * smoothstep(0.05, 0.35, edge) + glitch * 0.012;  // Only toward the corners, so text stays crisp
	vec3 col;
	col.r = texture(screen, uv + vec2(split, 0.0)).r;
	col.g = texture(screen, uv).g;
	col.b = texture(screen, uv - vec2(split, 0.0)).b;
	// Grade: lift shadows toward teal, warm the highlights
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, col * vec3(0.92, 1.0, 1.06) + vec3(0.0, 0.008, 0.014), (1.0 - luma) * grade);
	col = mix(col, col * vec3(1.05, 1.0, 0.94), luma * grade);
	// Scanlines
	col *= 1.0 - scan * (0.5 + 0.5 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 3.14159));
	// Grain
	col += (rand(SCREEN_UV * 731.0 + fract(TIME * 7.3)) - 0.5) * grain;
	// Vignette
	col *= 1.0 - vignette * smoothstep(0.08, 0.6, edge);
	COLOR = vec4(col, 1.0);
}
