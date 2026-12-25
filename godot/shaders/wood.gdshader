shader_type spatial;
render_mode cull_disabled;
// Staves, planks and the walls built in the barrel. COLOR.r is what it is, COLOR.g a random shade per plank.
// UV.x runs across a plank from 0 to 1, UV.y along it in tiles.
#include "lit.gdshaderinc"
#include "windows.gdshaderinc"
#include "paint.gdshaderinc"

uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 outside : source_color = vec3(0.40, 0.325, 0.275);
uniform vec3 inside : source_color = vec3(0.345, 0.225, 0.225); // stained by years of wine
uniform vec3 sawn : source_color = vec3(0.62, 0.525, 0.43);
uniform vec3 built : source_color = vec3(0.60, 0.475, 0.36);
uniform vec3 pitch : source_color = vec3(0.055, 0.052, 0.06);
uniform vec3 room_light = vec3(0.42, 0.55, 0.74);
uniform float cellar = 0.0; // 1: it stands under the barred windows, and gets what light they let in
uniform float soaked = -100.0; // the wood of the inside is dark up to here, where the wine stood
uniform float wine_now = -100.0; // and wet down to where it stands now
uniform float polish = 0.0; // how much the staves shine, from years of hands and wine

varying vec3 world;
varying vec3 world_normal;
varying float lit_here;
varying float gloss;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	int kind = int(COLOR.r * 4.0 + 0.5); // 0 outside, 1 inside, 2 sawn, 3 built, 4 pitch
	float shade = COLOR.g;
	vec3 c = kind == 0 ? outside : kind == 1 ? inside : kind == 2 ? sawn : kind == 3 ? built : pitch;
	float across = UV.x * 0.24 + shade * 7.0;
	float g = 0.30;
	vec2 pen = vec2(UV.x + floor(shade * 97.0) * 3.0, UV.y);
	if (kind < 4) {
		c = ink_colour(c) * (0.74 + shade * 0.45) * (0.92 + 0.30 * wash(pen * vec2(2.5, 0.5)));
		c = mix(c, c * vec3(0.36, 0.28, 0.27), strokes(pen * vec2(0.8, 1.0)) * 0.7);
		float seam = min(UV.x, 1.0 - UV.x);
		c *= mix(0.3, 1.0, smoothstep(0.0, kind == 2 ? 0.03 : 0.07, seam));
	}
	gloss = polish * (kind == 0 ? 0.35 + g * 1.2 : 0.0);
	if (kind == 1 && soaked > -50.0) {
		// years of wine have eaten into it, in runs, up to a line that never quite fades
		float run = 0.2 + 0.3 * wash(vec2(across * 9.0, 0.3));
		float line = soaked - 0.05 + (run - 0.35) * 0.35;
		float under = smoothstep(line + 0.10, line - 0.05, world.y);
		c = mix(c, c * vec3(0.62, 0.30, 0.36), under * 0.9);
		c = mix(c, vec3(0.20, 0.02, 0.045), smoothstep(0.16, 0.0, abs(world.y - line)) * 0.65);
		// and where it stood a moment ago it still shines
		gloss = under * smoothstep(wine_now - 0.3, wine_now + 0.1, world.y) * (0.5 + run);
	}
	if (kind == 0 && cellar > 0.5) c = mix(c, c * vec3(0.55, 0.60, 0.58), smoothstep(-3.0, -6.4, world.y + g)); // damp at the foot
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 wn = FRONT_FACING ? world_normal : -world_normal;
	NORMAL = n;
	bool within = kind == 1 || (kind >= 3 && world.z < -0.02);
	float back = clamp(-world.z * 0.3, 0.0, 1.0);
	AO = within ? mix(0.8, 0.45, back) : 1.0;
	AO_LIGHT_AFFECT = 0.4;
	if (within) EMISSION = c * room_light * (0.38 + 0.4 * max(wn.y, 0.0) + 0.3 * max(wn.z, 0.0) + 0.14 * wn.x) * mix(1.0, 0.5, back);
	else if (kind >= 2) EMISSION = c * room_light * 0.14;
	if (cellar > 0.5 && !within) {
		vec3 beam = MOONBEAM * moon_through(world) * 0.7 + LAMPBEAM * lamp_through(world) * 2.4;
		EMISSION += c * beam * clamp(wn.y * 0.8 - wn.z * 0.6 + 0.1, 0.0, 1.0);
		float f = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
		EMISSION += vec3(0.42, 0.58, 0.80) * f * 0.07 * polish;
	}
	lit_here = within || kind >= 3 ? lit_at(world + wn * 0.42) : 1.0;
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	d = lit_step(d);
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 22.0);
	s = smoothstep(0.45, 0.5, s) * gloss * 0.6;
	DIFFUSE_LIGHT += (d + s) * ATTENUATION * LIGHT_COLOR / PI * mask;
}
