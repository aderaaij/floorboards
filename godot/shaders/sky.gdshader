shader_type sky;
// A clear cold night with a low band of light behind the hills.
uniform vec3 top : source_color = vec3(0.030, 0.052, 0.09);
uniform vec3 low : source_color = vec3(0.14, 0.205, 0.27);
uniform vec3 ground : source_color = vec3(0.05, 0.065, 0.095);

float hash(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(low, top, smoothstep(-0.02, 0.22, h));
	c = mix(c, ground, smoothstep(0.0, -0.35, h));
	vec3 g = EYEDIR * 330.0, cell = floor(g);
	float r = hash(cell);
	if (r > 0.994 && h > 0.0) {
		float d = length(fract(g) - 0.5);
		float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + r * 3.0) + r * 900.0);
		c += vec3(0.75, 0.85, 0.95) * smoothstep(0.42, 0.05, d) * (0.25 + 0.75 * hash(cell + 3.0)) * twinkle * smoothstep(0.01, 0.08, h);
	}
	COLOR = c;
}
