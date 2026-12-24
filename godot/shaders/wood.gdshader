shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Staves, planks and the walls built in the barrel. COLOR.r is what it is, COLOR.g a random shade per plank.
// UV.x runs across a plank from 0 to 1, UV.y along it in tiles.
#include "lit.gdshaderinc"

uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 outside : source_color = vec3(0.40, 0.325, 0.275);
uniform vec3 inside : source_color = vec3(0.345, 0.225, 0.225); // stained by years of wine
uniform vec3 sawn : source_color = vec3(0.62, 0.525, 0.43);
uniform vec3 built : source_color = vec3(0.60, 0.475, 0.36);
uniform vec3 pitch : source_color = vec3(0.055, 0.052, 0.06);
uniform vec3 room_light = vec3(0.42, 0.55, 0.74);

varying vec3 world;
varying vec3 world_normal;
varying float lit_here;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	int kind = int(COLOR.r * 4.0 + 0.5); // 0 outside, 1 inside, 2 sawn, 3 built, 4 pitch
	float shade = COLOR.g;
	vec3 c = kind == 0 ? outside : kind == 1 ? inside : kind == 2 ? sawn : kind == 3 ? built : pitch;
	float across = UV.x * 0.24 + shade * 7.0;
	float g = texture(grain_tex, vec2(across, UV.y * 0.018 + shade * 3.0)).g * 0.65 + texture(grain_tex, vec2(across * 3.1, UV.y * 0.05)).g * 0.35;
	if (kind < 4) {
		c *= (0.72 + shade * 0.4) * (0.52 + g * 1.75);
		float seam = min(UV.x, 1.0 - UV.x);
		c *= mix(0.3, 1.0, smoothstep(0.0, kind == 2 ? 0.03 : 0.07, seam));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 wn = FRONT_FACING ? world_normal : -world_normal;
	NORMAL = n;
	bool within = kind == 1 || (kind >= 3 && world.z < -0.02);
	float back = clamp(-world.z * 0.3, 0.0, 1.0);
	AO = within ? mix(0.8, 0.45, back) : 1.0;
	AO_LIGHT_AFFECT = 0.4;
	if (within) EMISSION = c * room_light * (0.38 + 0.4 * max(wn.y, 0.0) + 0.3 * max(wn.z, 0.0) + 0.14 * wn.x) * mix(1.0, 0.5, back);
	else if (kind >= 2) EMISSION = c * room_light * 0.14;
	lit_here = within || kind >= 3 ? lit_at(world + wn * 0.42) : 1.0;
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
