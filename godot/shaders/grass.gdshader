shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Blades of grass. Gusts run through them, and where one bends over it shows its pale side.
#include "night.gdshaderinc"
uniform vec3 base : source_color = vec3(0.13, 0.20, 0.19);
uniform vec3 tip : source_color = vec3(0.37, 0.51, 0.44);
uniform float cut_z = 10.0;
varying float up;
varying float shade;
varying float bend;
varying float open_sky;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	up = UV.y;
	shade = INSTANCE_CUSTOM.r;
	if (root.z > cut_z) VERTEX = vec3(0.0);
	float gust = gust_at(root.xz, TIME);
	bend = gust * min(wind, 1.6);
	float sway = sin(TIME * (0.9 + wind * 0.8) + root.x * 0.6 + root.z) * 0.5 + sin(TIME * (2.0 + wind) + root.x * 1.7) * 0.2;
	// the wind blows one way, however the blade is turned
	vec3 push = inverse(mat3(MODEL_MATRIX)) * vec3(sway * (0.03 + 0.03 * wind) + bend * bend * 0.13, 0.0, 0.0);
	VERTEX += push * UV.y * UV.y;
	VERTEX.y -= bend * bend * 0.025 * UV.y;
	open_sky = moon_through(root, TIME);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(base, tip, 0.25 * up + 0.75 * smoothstep(0.34, 0.44, up)) * (shade > 0.5 ? 1.12 : 0.86) * (0.88 + 0.5 * bend * up);
	ROUGHNESS = 0.05;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? open_sky : 1.0);
}
