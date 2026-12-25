shader_type spatial;
render_mode specular_disabled;
// The letters of the title: boards, painted white a few winters ago.
#include "paint.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.80, 0.86, 0.88);
uniform vec3 wood : source_color = vec3(0.30, 0.31, 0.34);
varying vec3 world;
varying vec3 out_way;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = NORMAL;
}
void fragment() {
	float row = floor(world.y / 0.42);
	float seam = smoothstep(0.0, 0.035, abs(fract(world.y / 0.42) - 0.5) * -0.84 + 0.42);
	float grain = 0.5;
	float worn = noise(vec2(world.x * 3.1 + row * 5.0, world.y * 9.0)) * 0.65 + noise(vec2(world.x * 11.0, world.y * 30.0)) * 0.35;
	float gone = smoothstep(0.76, 0.82, worn + 0.12 * smoothstep(2.4, 0.8, world.y));
	vec3 c = mix(paint * (0.88 + 0.12 * hash(vec2(row, 3.0))) * (0.93 + 0.07 * grain), wood * (0.7 + 0.5 * grain), gone);
	if (abs(out_way.z) < 0.5) c *= 0.55; // the sides were never painted well
	c *= 0.92 + 0.14 * wash(world.xy * vec2(1.2, 2.0));
	c = mix(c, c * vec3(0.42, 0.36, 0.36), strokes(vec2(world.y * 1.1 + row * 3.0, world.x * 0.8)) * 0.55 * step(0.5, abs(out_way.z)));
	ALBEDO = c * mix(0.35, 1.0, seam);
	ROUGHNESS = 1.0;
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	d = lit_step(d);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
