shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Everything in the farmhouse that is not alive: a flat colour per vertex, in the light or out of it. The lines come from farm_ink.
#include "farm.gdshaderinc"
uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int along = 3; // 0 x, 1 y, 2 z: wood with its grain that way. 3 plain, 4 plaster, 5 earth
uniform float much = 1.0;
varying vec3 own;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	own = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = ink_colour(pow(COLOR.rgb, vec3(2.2)));
	vec3 w = abs(normalize(world_normal));
	if (along < 3) { // the planks of the floor lie still; everything else takes its grain along when it is moved
		vec3 p = along == 2 ? world : own + COLOR.gbr * 9.0;
		vec2 g = along == 0 ? vec2(p.y + p.z, p.x) : along == 1 ? vec2(p.x + p.z, p.y) : vec2(p.x + p.y, p.z);
		c *= 0.86 + 0.28 * wash(g * vec2(3.0, 0.55));
		c = mix(c, c * vec3(0.34, 0.27, 0.26), strokes(g) * (along == 2 ? 0.50 : 0.75) * much);
	} else {
		vec2 uv = w.y > 0.6 ? world.xz : w.x > 0.6 ? world.zy : world.xy;
		float two = wash(uv * 0.9) * 0.6 + wash(uv * vec2(2.6, 3.4) + 5.0) * 0.4;
		c *= along == 3 ? 0.93 + 0.14 * two : 0.84 + 0.32 * two;
	}
	vec3 n = FRONT_FACING ? normalize(world_normal) : -normalize(world_normal);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 side = abs(n.y) > 0.6 ? vec3(0.0, sign(n.y), 0.0) : abs(n.x) > 0.6 ? vec3(sign(n.x) * 0.5, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 e = around(world, side) * 1.15;
	if (world.z < -0.012) e += lamp_colour() * 1.1 * smoothstep(0.06, 0.08, through(world + n * 0.01));
	float mist = day * 0.8 * smoothstep(-6.5, -25.0, world.z);
	ALBEDO = c * (1.0 - mist);
	EMISSION = mix(c * e, vec3(0.34, 0.39, 0.415), mist);
}

void light() {
	bool warm = LIGHT_COLOR.r > LIGHT_COLOR.b;
	float mask = warm && world.y < -0.03 ? 0.0 : 1.0; // it comes through the cracks, or not at all
	float d = lit_step(clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
