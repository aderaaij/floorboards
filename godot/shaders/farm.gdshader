shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Everything in the farmhouse that is not alive: a flat colour per vertex, and a grain along one of the axes.
#include "farm.gdshaderinc"
uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int along = 3; // 0 x, 1 y, 2 z: wood with its grain that way. 3 plain, 4 plaster, 5 earth
uniform float much = 1.0;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 n = FRONT_FACING ? world_normal : -world_normal;
	vec3 w = abs(n);
	if (along < 3) {
		vec3 p = along == 0 ? world.yzx : along == 1 ? world.xzy : world.xyz;
		float g = texture(grain_tex, vec2((p.x + p.y) * 0.31 + COLOR.g * 3.0, p.z * 0.028)).g * 0.6 + texture(grain_tex, vec2((p.x + p.y) * 0.93 + COLOR.r * 5.0, p.z * 0.07)).g * 0.4;
		c *= mix(1.0, 0.45 + g * 1.7, much);
	} else if (along > 3) {
		vec2 uv = w.y > 0.6 ? world.xz : w.x > 0.6 ? world.zy : world.xy;
		float g = texture(grain_tex, uv * (along == 4 ? 0.07 : 0.16)).g;
		c *= mix(1.0, 0.55 + g * (along == 4 ? 1.35 : 1.5), much);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 e = around(world, n);
	float t = through(world + n * 0.01);
	if (t > 0.0) e += lamp_colour() * t * 1.5 * clamp(dot(n, normalize(lamp - world)) * 0.8 + 0.35, 0.0, 1.0);
	float mist = day * 0.8 * smoothstep(-6.5, -25.0, world.z);
	ALBEDO *= 1.0 - mist;
	EMISSION = mix(c * e, vec3(0.34, 0.39, 0.415), mist);
}

void light() {
	bool warm = LIGHT_COLOR.r > LIGHT_COLOR.b;
	float mask = warm && world.y < -0.03 ? 0.0 : 1.0; // it comes through the cracks, or not at all
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
