shader_type spatial;
render_mode specular_disabled;
// Hills: flat facets that sink into the night with distance.
uniform vec3 near_c : source_color = vec3(0.13, 0.19, 0.20);
uniform vec3 far_c : source_color = vec3(0.13, 0.185, 0.24);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = clamp((-world.z - 5.0) / 150.0, 0.0, 1.0);
	ALBEDO = mix(near_c, far_c, sqrt(d)) * (0.8 + COLOR.g * 0.4) * mix(0.75, 1.15, d);
	ROUGHNESS = 1.0;
	// the cliff the block was pulled out of
	if (world.y < -0.05 && world.z > -5.2) ALBEDO = mix(vec3(0.035, 0.033, 0.045), vec3(0.008, 0.01, 0.016), clamp(-world.y / 14.0, 0.0, 1.0));
}
