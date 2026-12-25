shader_type sky;
// The night sky: a moon with thin clouds drifting past it, and stars where it is clear. What is near the hills is all the player
// sees of it, so the clouds are drawn as long low streaks.
uniform vec3 top : source_color = vec3(0.045, 0.062, 0.125);
uniform vec3 low : source_color = vec3(0.225, 0.285, 0.375);
uniform vec3 ground : source_color = vec3(0.05, 0.065, 0.095);
uniform vec3 moonlight : source_color = vec3(0.78, 0.86, 0.90);
uniform vec3 moon_dir = vec3(-0.058, 0.0485, -0.997);
uniform float moon_size = 0.0150; // the sine of half its width
uniform float clouds = 0.35; // 0: clear, 1: closed
uniform float drift = 0.6;
uniform float stars = 1.0;
uniform float day = 0.0; // 1: the moon has paled, and it grows light behind the hills
uniform vec3 rose : source_color = vec3(0.98, 0.74, 0.68);
uniform vec3 straw : source_color = vec3(1.0, 0.93, 0.80);

float hash(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(vec3(i, 1.0)), hash(vec3(i + vec2(1.0, 0.0), 1.0)), f.x), mix(hash(vec3(i + vec2(0.0, 1.0), 1.0)), hash(vec3(i + vec2(1.0), 1.0)), f.x), f.y);
}
float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * vec2(2.1, 2.4) + 3.1) * 0.27 + noise(p * vec2(4.3, 5.1) + 9.7) * 0.11 + 0.06;
}

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(low, top, smoothstep(-0.02, 0.20, h));
	c = mix(c, ground, smoothstep(0.0, -0.35, h));
	if (AT_CUBEMAP_PASS) {
		COLOR = c;
	} else {
		vec3 m = normalize(moon_dir);
		float near = max(dot(EYEDIR, m), 0.0);
		float apart = length(EYEDIR - m);
		vec2 p = vec2(atan(EYEDIR.x, -EYEDIR.z) * 7.0 - TIME * 0.018 * drift, h * 46.0 + EYEDIR.x * 3.0);
		float thick = cloud(p);
		float edge = 0.70 - clouds * 0.42;
		float cover = (0.45 * smoothstep(edge, edge + 0.035, thick) + 0.55 * smoothstep(edge + 0.10, edge + 0.135, thick)) * smoothstep(-0.02, 0.03, h);
		// stars
		vec3 g = EYEDIR * 330.0, cell = floor(g);
		float r = hash(cell);
		if (r > 0.9935 && h > 0.0) {
			float d = length(fract(g) - 0.5);
			float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + r * 3.0) + r * 900.0);
			c += vec3(0.80, 0.87, 0.95) * smoothstep(0.42, 0.05, d) * (0.25 + 0.75 * hash(cell + 3.0)) * twinkle * smoothstep(0.015, 0.08, h)
				* stars * (1.0 - cover) * smoothstep(0.03, 0.12, apart);
		}
		// now and then, on a very clear night, a star falls
		if (stars > 1.2) {
			float turn = TIME / 41.0 + 0.72, n = floor(turn), go = fract(turn) * 41.0 / 0.8;
			if (go < 1.0) {
				vec2 from = vec2(-0.30 + 0.5 * hash(vec3(n, 3.0, 1.0)), 0.095), way = vec2(0.11, -0.035);
				vec2 at = vec2(EYEDIR.x, h) - from;
				float along = clamp(dot(at, way) / dot(way, way), max(go - 0.35, 0.0), go);
				c += vec3(0.7, 0.8, 0.9) * smoothstep(0.0016, 0.0002, length(at - way * along)) * sin(go * PI) * (along / max(go, 0.01)) * (1.0 - cover);
			}
		}
		// the moon and the light round it
		c += moonlight * (0.20 * exp(-apart * 13.0) + 0.10 * exp(-apart * 4.2)) * (1.0 - 0.8 * day);
		// where the sun will come up: a pale place low down, and rose to both sides of it
		vec2 away = vec2(atan(EYEDIR.x, -EYEDIR.z) - atan(m.x, -m.z), h);
		c = mix(c, rose, day * 0.75 * exp(-max(h, 0.0) * 13.0) * exp(-away.x * away.x * 2.2));
		c = mix(c, straw, day * 0.9 * exp(-max(h, 0.0) * 24.0) * exp(-away.x * away.x * 14.0));
		float face = smoothstep(moon_size, moon_size * 0.94, apart) * (1.0 - 0.94 * day);
		vec2 on = vec2(EYEDIR.x - m.x, EYEDIR.y - m.y) / moon_size;
		float seas = noise(on * 1.7 + 4.0) * 0.6 + noise(on * 4.3 + 1.0) * 0.4;
		vec3 disc = moonlight * vec3(1.75, 1.72, 1.58) * (1.0 - 0.28 * smoothstep(0.42, 0.70, seas)) * (1.0 - 0.18 * dot(on, on));
		c = mix(c, disc, face);
		// clouds: dark in the body, silver where the moon is behind a thin part
		float thin = 1.0 - smoothstep(edge + 0.02, edge + 0.32, thick);
		vec3 body = mix(low * 0.92, top * 1.5, smoothstep(0.0, 0.14, h));
		vec3 lit = body + moonlight * (0.10 + 0.55 * thin) * (exp(-apart * 9.0) * 0.8 + exp(-apart * 2.6) * 0.14);
		lit = mix(lit, mix(rose * 1.02, top * 1.9, smoothstep(0.02, 0.16, h)), day * 0.75);
		c = mix(c, lit, cover * mix(0.62, 0.86, clouds) * mix(1.0, mix(0.6, 1.05, clouds), face));
		COLOR = c;
	}
}
