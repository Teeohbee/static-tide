// Thirty years under water: pale silt on whatever lies level, dark streaks and algae down the walls, thicker with depth.
// Only the ordinary city: the shopping street and the temple keep their own murk

const vec3 SILT = vec3(0.385, 0.37, 0.285);
const vec3 ALGAE = vec3(0.10, 0.17, 0.10);
const vec3 STAIN = vec3(0.10, 0.12, 0.10);

vec3 silted(vec3 c, vec3 paint, vec3 n, vec3 p, int role, vec2 uv, vec2 size) {
	float sunk = smoothstep(0.4, 1.4, -p.y) * (1.0 - over_ruins(p.xz));
	if (sunk <= 0.0) {
		return c;
	}
	float deeper = smoothstep(1.0, 13.0, -p.y);
	vec3 was = c;
	if (role == WALL) {
		c = mix(c, paint * vec3(0.50, 0.58, 0.48), 0.45);
	}
	if (n.y > 0.6) {
		float drift = nz(p.xz * 0.036).r * 0.62 + nz(p.xz * 0.13).g * 0.38;
		float from = mix(0.56, 0.46, deeper);
		float growth = nz(p.xz * 0.06 + 0.37).r * 0.7 + nz(p.xz * 0.19).g * 0.3;
		c = mix(c, ALGAE, 0.8 * smoothstep(0.51, 0.53, growth));
		c = mix(c, SILT * 0.72, 0.85 * smoothstep(from - 0.05, from - 0.02, drift));
		c = mix(c, SILT, smoothstep(from + 0.01, from + 0.04, drift));
	} else {
		float along = p.x + p.z;
		float streak = nz(vec2(along * 0.21, p.y * 0.022)).r;
		float fringe = size.y - uv.y - 3.4 * nz(vec2(along * 0.17, 0.3)).g;
		c = mix(c, STAIN, mix(0.55, 0.85, deeper) * smoothstep(0.50, 0.56, streak));
		c = mix(c, ALGAE * 1.25, 0.8 * step(2.0, size.y) * (1.0 - smoothstep(-0.2, 0.1, fringe)));
	}
	return mix(was, c, sunk * (role == WALL ? 1.0 : 0.45));
}
