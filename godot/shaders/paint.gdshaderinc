// The hand that paints: washes, pen strokes, and light that is either on or off.
vec3 ink_colour(vec3 c) { return max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.22), vec3(0.0)); }
float lit_step(float d) { return mix(0.20, 1.0, smoothstep(0.42, 0.46, d)); }
float dab(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float wash(vec2 p) { // a wash of paint: slow and uneven
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dab(i), dab(i + vec2(1.0, 0.0)), f.x), mix(dab(i + vec2(0.0, 1.0)), dab(i + vec2(1.0, 1.0)), f.x), f.y);
}
// The grain as somebody would put it down with a pen: a few long strokes that begin and end thin. x across the wood, y along it.
float strokes(vec2 p) {
	float all = 0.0;
	for (int k = 0; k < 2; k++) {
		float dense = k == 0 ? 5.5 : 9.0;
		float x = p.x * dense + (wash(vec2(p.x * 1.3, p.y * 1.1) + 7.0 * float(k)) - 0.5) * 0.9;
		float n = floor(x);
		float long_ = 1.3 + 1.6 * dab(vec2(n, 3.0 + float(k)));
		float y = p.y / long_ + dab(vec2(n, 11.0)) * 9.0;
		float there = step(k == 0 ? 0.30 : 0.62, dab(vec2(n, floor(y) + 40.0 * float(k))));
		float ends = fract(y);
		float wide = 0.075 * there * smoothstep(0.02, 0.35, ends) * smoothstep(0.98, 0.55, ends);
		float away = abs(fract(x) - 0.5);
		float soft = clamp(fwidth(x), 0.004, 0.5);
		all = max(all, (1.0 - smoothstep(wide, wide + soft, away)) * min(1.0, wide / soft * 1.6) * smoothstep(0.7, 0.25, soft));
	}
	return all;
}

