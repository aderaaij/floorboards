// What the whole landscape shares: the wind, and the shadows of clouds that slide over it.
uniform float wind = 0.6; // 0: still, 1: a breeze, 2: a gale
uniform float cloud_cover = 0.35;

float night_hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}
float night_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(night_hash(i), night_hash(i + vec2(1.0, 0.0)), f.x), mix(night_hash(i + vec2(0.0, 1.0)), night_hash(i + vec2(1.0)), f.x), f.y);
}
// 1 in the open moonlight, less under a cloud
float moon_through(vec3 at, float time) {
	vec2 p = at.xz * vec2(0.021, 0.034) - vec2(time * (0.02 + 0.035 * wind), 0.0);
	float n = night_noise(p) * 0.65 + night_noise(p * 2.3 + 7.0) * 0.35;
	return 1.0 - 0.62 * smoothstep(0.72 - cloud_cover * 0.5, 0.86 - cloud_cover * 0.35, n);
}
// a gust that runs through the grass, 0 to 1
float gust_at(vec2 at, float time) {
	return night_noise(at * vec2(0.16, 0.22) - vec2(time * (0.35 + wind * 0.9), time * 0.12));
}
