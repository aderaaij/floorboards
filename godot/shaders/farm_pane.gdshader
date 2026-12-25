shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The night behind the kitchen window, or behind the whole house, with rain in it. On the glass drops stand still, and then run.
uniform float glass = 1.0;
uniform float day = 0.0;
uniform vec2 size = vec2(1.9, 1.9);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float hill(float x) { return sin(x * 1.7) * 0.5 + sin(x * 3.9 + 1.0) * 0.3 + sin(x * 8.3) * 0.12; }

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y) * size;
	float up = 1.0 - UV.y;
	vec3 high = mix(vec3(0.010, 0.020, 0.044), vec3(0.17, 0.20, 0.235), day);
	vec3 low = mix(vec3(0.050, 0.085, 0.135), vec3(0.44, 0.49, 0.515), day);
	vec3 c = mix(low, high, smoothstep(0.25, 1.0, up)) * (glass > 0.5 ? 1.0 : mix(0.55, 1.0, day));
	float far = glass > 0.5 ? 1.0 : 0.22;
	float ridge = 0.32 + 0.05 * hill(p.x * far * 2.0 + 0.7);
	c = mix(c, c * mix(0.45, 0.82, day), smoothstep(ridge + 0.01, ridge - 0.01, up));
	float near = 0.26 + 0.09 * abs(hill(p.x * far * 6.0)) * step(0.3, hash(vec2(floor(p.x * far * 5.0), 2.0)));
	c = mix(c, c * mix(0.35, 0.62, day), smoothstep(near + 0.008, near - 0.008, up));
	float fall = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = 1.0 + float(i) * 0.7;
		vec2 q = vec2(p.x * 9.0 * k + p.y * 0.9, p.y * 0.9 * k + TIME * (3.4 + k));
		float h = hash(floor(q) + float(i) * 17.0);
		fall += step(0.72, h) * smoothstep(0.5, 0.0, abs(fract(q.x) - 0.5) * 9.0) * smoothstep(0.0, 0.3, fract(q.y)) * smoothstep(0.9, 0.5, fract(q.y));
	}
	c += vec3(0.10, 0.15, 0.22) * (1.0 - 0.6 * day) * fall * (glass > 0.5 ? 0.55 : 0.0);
	if (glass > 0.5) {
		vec2 g = vec2(p.x * 8.0, p.y * 3.2);
		float id = hash(vec2(floor(g.x), 7.0));
		g.y += TIME * (0.10 + 0.35 * id) * step(0.45, id) + id * 9.0;
		vec2 cell = floor(g);
		vec2 d = fract(g) - vec2(0.3 + 0.4 * hash(cell), 0.5);
		float drop = smoothstep(0.17, 0.05, length(d * vec2(1.0, 1.5)));
		float run = smoothstep(0.05, 0.0, abs(d.x)) * step(0.0, d.y) * step(0.45, id) * 0.5;
		c += vec3(0.16, 0.22, 0.30) * (drop * 0.9 + run * 0.35);
		c += vec3(0.20, 0.13, 0.06) * (1.0 - day) * drop * smoothstep(0.0, 0.15, d.y); // the lamp, upside down in every drop
	}
	ALBEDO = c;
}
