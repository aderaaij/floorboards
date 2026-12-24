shader_type spatial;
render_mode cull_back, specular_disabled;
// Falling wine: streaks that run down it.
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xz += vec2(sin(world.y * 9.0 + TIME * 17.0), cos(world.y * 7.0 + TIME * 13.0)) * 0.008;
}
void fragment() {
	float s = sin(world.y * 11.0 + TIME * 26.0) * 0.5 + 0.5;
	vec3 c = mix(vec3(0.20, 0.012, 0.03), vec3(0.55, 0.05, 0.09), s * 0.6 + 0.2);
	ALBEDO = c;
	EMISSION = c * 0.35 + vec3(0.5, 0.35, 0.4) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.25;
}
