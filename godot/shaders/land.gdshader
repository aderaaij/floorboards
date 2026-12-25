shader_type spatial;
render_mode specular_disabled;
// Hills: flat facets of meadow and heather, with the shadows of clouds sliding over them. The haze comes from the fog.
#include "night.gdshaderinc"
#include "paint.gdshaderinc"
uniform vec3 near_c : source_color = vec3(0.165, 0.245, 0.225);
uniform vec3 far_c : source_color = vec3(0.175, 0.235, 0.285);
uniform vec3 heather : source_color = vec3(0.255, 0.215, 0.285);
uniform vec3 straw : source_color = vec3(0.285, 0.275, 0.215);
varying vec3 world;
varying float open_sky;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = clamp((-world.z - 5.0) / 150.0, 0.0, 1.0);
	vec3 c = mix(near_c, far_c, sqrt(d));
	float patch_a = night_noise(world.xz * vec2(0.045, 0.075) + 11.0);
	float patch_b = night_noise(world.xz * vec2(0.03, 0.06) + 47.0);
	c = mix(c, heather, smoothstep(0.55, 0.75, patch_a) * 0.6);
	c = mix(c, straw, smoothstep(0.6, 0.8, patch_b) * 0.5);
	ALBEDO = c * (0.8 + COLOR.g * 0.4) * mix(0.9, 1.15, d);
	ALBEDO *= 0.85 + 0.30 * wash(world.xz * vec2(0.18, 0.4));
	ROUGHNESS = 1.0;
	open_sky = moon_through(world, TIME);
	// the cliff the block was pulled out of
	if (world.y < -0.05 && world.z > -5.6) ALBEDO = mix(vec3(0.020, 0.017, 0.021), vec3(0.005, 0.005, 0.008), clamp(-world.y / 14.0, 0.0, 1.0));
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.1) / 1.1, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? open_sky : 1.0);
}
