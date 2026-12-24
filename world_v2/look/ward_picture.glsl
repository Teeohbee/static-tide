#[vertex]
#version 450
layout(location = 0) out vec2 uv;

void main() {
	vec2 at = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);
	uv = vec2(at.x, 1.0 - at.y);
	gl_Position = vec4(at * 2.0 - 1.0, 0.0, 1.0);
}

#[fragment]
#version 450
#include "ward_picture_lib.glslinc"

const bool OUT_AT_SEA = false;
#include "ward_picture_parts.glslinc"

// True where the ray meets the water before anything else
bool meets_water(vec3 rd, float depth, out vec3 at, out float to_water, out float to_thing) {
	to_thing = depth <= 0.0 ? NOTHING : depth / dot(rd, forwards());
	to_water = rd.y < -1e-4 ? -eye().y / rd.y : 1e6;
	at = eye() + rd * to_water;
	return to_water < to_thing;
}

// How far below the water the thing at u is
float depth_below(vec2 u) {
	vec3 rd = ray(u);
	float d = depth_of(u);
	return d <= 0.0 ? 99.0 : -(eye().y + rd.y * d / dot(rd, forwards()));
}

vec3 lamplight(vec3 p) {
	vec3 q = (p - vec3(-17.0, -1.0, -44.0)) / vec3(34.0, 25.0, 52.0);
	vec3 e = smoothstep(vec3(0.0), vec3(0.06), q) * (1.0 - smoothstep(vec3(0.94), vec3(1.0), q));
	float inside = e.x * e.y * e.z;
	vec3 to_tug = ward.tug_lamp.xyz - p;
	return textureLod(lamp_light, clamp(q, 0.0, 1.0), 0.0).rgb * inside
		+ vec3(1.0, 0.78, 0.45) * ward.tug_lamp.w * (1.0 - inside) / (1.0 + dot(to_tug, to_tug) * 0.22);
}

// The haze over the city that catches its light
vec3 dome(vec3 d) {
	float g = exp(-max(d.y, 0.0) * 2.6) * exp(-pow(max(abs(d.x - 0.06) - 0.15, 0.0), 2.0) * 2.2);
	return show(d.y * 170.0) * g * uCity * (1.0 + 0.55 * uRain);
}

// City light on the water gives out before it reaches the ward
float spill(vec3 p) {
	return falling(-30.0, -74.0, p.z);
}

bool in_the_city(vec3 p) {
	return p.z < -80.0;
}

vec3 water(vec2 u, vec3 at, float to_water, vec3 rd) {
	vec3 deep = ward.deep.rgb;
	vec3 shallow = ward.shallow.rgb;
	vec3 n = ripple(at.xz, 0.5, 0.05);
	float ring;
	n.xz += rain_rings(at.xz, to_water, ring) * 0.5;
	vec2 r = bent(u, n, to_water, 1.1);
	float below = depth_below(r);
	ivec2 sunk = pixel(r);
	vec3 under = texelFetch(colour_map, sunk, 0).rgb;
	bool lit = below < 90.0 && (packed_of(sunk) >> 5) == LIT;
	float q = floor(clamp(below, 0.0, 24.0) / 4.0);
	vec3 c = mix(deep, mix(shallow * 0.55, under * vec3(0.70, 0.90, 0.74), 0.55), exp(-(q + 0.4) * (lit ? 0.0 : 0.75)));
	if (lit) {
		c = under * mix(vec3(0.8, 0.95, 0.8), deep * 2.0, 0.25 + 0.03 * below);
	}
	float away = to_water + (uOnLens > 0.5 ? 0.0 : (nz(at.xz * vec2(0.006, 0.013)).r - 0.5) * 46.0);
	c = mix(c, shallow, step(34.0, away) * 0.35 + step(70.0, away) * 0.30);
	Marks w = marks_at(at, to_water, rd, 0.16 + 0.42 * falling(10.0, 7.0, to_water));
	vec4 m = mirrored(u + vec2(w.cut * 0.022 + 0.010 * w.sway, n.z * 0.02));
	vec3 back = reflection(m, at, mix(ward.horizon.rgb, ward.zenith.rgb, 0.5) * mix(1.0, 0.7, uNight));
	float bright = max(max(back.r, back.g), back.b);
	float k = mix(0.14, 0.08 + 0.72 * step(0.55, bright), uNight) * step(0.25, m.a)
		* mix(1.0, step(0.4, spill(at)), step(0.75, m.a) * uNight);
	c = mix(c, back * mix(vec3(0.74, 0.80, 0.70), vec3(1.0), uNight), k * w.band);
	c += show(40.0) * uCity * step(0.35, spill(at)) * w.band * step(0.44, nz(vec2(at.x * 0.02 + w.row * 0.3, w.row * 0.2)).r) * 0.36;
	c = mix(c, mix(shallow, vec3(1.0), 0.45) * (ward.light_up.rgb + ward.sunlight.rgb), w.glitter * mix(0.35, 0.85, uDay));
	vec3 g = lamplight(at);
	float level = max(max(g.r, g.g), g.b) + 1e-4;
	vec3 stroke = mix(deep * 0.62, mix(vec3(1.0, 0.70, 0.27), g / level, 0.35), step(0.14, level) * (1.0 - uDay));
	c = mix(c, stroke, w.pen * mix(0.70, 0.85, uNight));
	c = mix(c, mix(ward.light_up.rgb * 1.1, back + 0.2, uNight * 0.6), step(0.3, ring) * 0.8);
	float touching = step(abs(depth_below(u)), 0.16) * step(to_water, 100.0);
	c = mix(c, mix(vec3(1.0), shallow, 0.2) * (ward.light_up.rgb + ward.sunlight.rgb * 0.6) + g * 0.3 * uNight, touching);
	return mix(c, ward.fog.rgb + dome(rd) * 0.2, stepped_fog(fog_at(to_water)));
}

void main() {
	vec3 rd = ray(uv);
	vec3 at;
	float to_water;
	float to_thing;
	bool wet = meets_water(rd, depth_of(uv), at, to_water, to_thing);
	out_colour = vec4(to_linear(wet ? water(uv, at, to_water, rd) : thing(uv, rd, to_thing)), 1.0);
}
