shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 base : source_color = vec3(0.13, 0.20, 0.205);
uniform vec3 tip : source_color = vec3(0.33, 0.47, 0.44);
uniform float cut_z = 10.0;
varying float up;
varying float shade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	up = UV.y;
	shade = INSTANCE_CUSTOM.r;
	if (root.z > cut_z) VERTEX = vec3(0.0);
	float sway = sin(TIME * 0.9 + root.x * 0.6 + root.z) * 0.5 + sin(TIME * 2.3 + root.x * 1.7) * 0.2;
	VERTEX.x += sway * 0.05 * UV.y * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(base, tip, up) * (0.7 + shade * 0.6);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
