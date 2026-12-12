// Full-screen stylisation used for art-direction mock-ups.
// mode 0: plain grade  1: low-res retro (pixelate, ordered dither, palette)
// mode 2: anime cel (posterize + ink outlines)  3: painterly noir (Kuwahara + grade)
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform int mode = 0;
uniform vec3 shadow_tint : source_color = vec3(0.0);
uniform vec3 highlight_tint : source_color = vec3(1.0);
uniform float lift = 0.0;
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float vignette = 0.3;
uniform float grain = 0.0;
uniform float letterbox = 0.0;   // fraction of height per bar
uniform float pixel_height = 240.0;
uniform float levels = 6.0;
uniform float ink = 1.0;
uniform float paint_radius = 3.0;

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[idx]) + 0.5) / 16.0;
}

vec3 tex(vec2 uv) { return texture(screen_tex, uv).rgb; }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c;
	if (mode == 1) {
		float aspect = px.y / px.x;
		vec2 res = vec2(pixel_height * aspect, pixel_height);
		vec2 cell = floor(uv * res);
		c = tex((cell + 0.5) / res);
		float d = bayer4(cell) - 0.5;
		c = floor(c * levels + d + 0.5) / levels;
	} else if (mode == 2) {
		c = tex(uv);
		// posterize luminance in bands but keep hue, for flat cel colour
		float l = luma(c);
		float band = floor(l * levels + 0.5) / levels;
		c = c / max(l, 1e-3) * band;
		// ink: luminance edges
		float tl = luma(tex(uv + px * vec2(-1, -1))), t = luma(tex(uv + px * vec2(0, -1))), tr = luma(tex(uv + px * vec2(1, -1)));
		float ml = luma(tex(uv + px * vec2(-1, 0))), mr = luma(tex(uv + px * vec2(1, 0)));
		float bl = luma(tex(uv + px * vec2(-1, 1))), b = luma(tex(uv + px * vec2(0, 1))), br = luma(tex(uv + px * vec2(1, 1)));
		float gx = -tl - 2.0 * ml - bl + tr + 2.0 * mr + br;
		float gy = -tl - 2.0 * t - tr + bl + 2.0 * b + br;
		float e = smoothstep(0.08, 0.25, length(vec2(gx, gy)));
		c = mix(c, vec3(0.02, 0.0, 0.04), e * ink);
	} else if (mode == 3) {
		// Kuwahara: pick the calmest of four quadrants -> brush-stroke look
		vec3 mean[4];
		float var_[4];
		int r = int(paint_radius);
		for (int q = 0; q < 4; q++) {
			vec2 dir = vec2(q % 2 == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
			vec3 s = vec3(0.0); vec3 s2 = vec3(0.0); float n = 0.0;
			for (int j = 0; j <= r; j++) {
				for (int i = 0; i <= r; i++) {
					vec3 v = tex(uv + vec2(float(i), float(j)) * dir * px * 1.5);
					s += v; s2 += v * v; n += 1.0;
				}
			}
			mean[q] = s / n;
			vec3 vv = s2 / n - mean[q] * mean[q];
			var_[q] = vv.r + vv.g + vv.b;
		}
		c = mean[0]; float best = var_[0];
		for (int q = 1; q < 4; q++) { if (var_[q] < best) { best = var_[q]; c = mean[q]; } }
	} else {
		c = tex(uv);
	}
	float l = luma(c);
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c = mix(shadow_tint, highlight_tint, clamp(c, 0.0, 1.0));
	c = c + lift * (1.0 - c);
	vec2 v = uv - 0.5;
	c *= 1.0 - vignette * dot(v, v) * 2.2;
	float n = fract(sin(dot(uv * 1000.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * grain;
	if (abs(uv.y - 0.5) > 0.5 - letterbox) c = vec3(0.0);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
