shader_type spatial;
render_mode specular_disabled;
// The mown field round the stack: trodden earth and stubble near by, pale rows further off.
#include "night.gdshaderinc"
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 near_c : source_color = vec3(0.250, 0.262, 0.225);
uniform vec3 far_c : source_color = vec3(0.170, 0.225, 0.265);
varying vec3 world;
varying float open_sky;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = clamp((-world.z - 4.0) / 150.0, 0.0, 1.0);
	float s = dot(texture(soil, world.xz * 0.11).rgb, vec3(0.333)) * 0.6 + dot(texture(soil, world.xz * 0.031).rgb, vec3(0.333)) * 0.4;
	float rows = 0.5 + 0.5 * sin((world.x * 0.92 + world.z * 0.38) * 2.1 + sin(world.z * 0.11) * 1.5);
	float fade = smoothstep(0.75, 0.1, d);
	vec3 c = mix(near_c, far_c, sqrt(d)) * mix(1.0, 0.55 + s * 1.5, fade) * (0.86 + 0.24 * rows * smoothstep(0.02, 0.10, d) * fade);
	c *= 0.86 + COLOR.g * 0.28;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	open_sky = moon_through(world, TIME);
	EMISSION = c * vec3(0.05, 0.075, 0.12);
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? open_sky : 1.0);
}
