shader_type spatial;
render_mode cull_back, specular_disabled;
// The cut face, the carved walls, the stone and the lawn. COLOR.r is what it is, COLOR.g a random shade per facet.
#include "lit.gdshaderinc"

uniform sampler2D soil_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dirt_top : source_color = vec3(0.40, 0.355, 0.385);
uniform vec3 dirt_low : source_color = vec3(0.225, 0.215, 0.28);
uniform vec3 cave_dirt : source_color = vec3(0.33, 0.27, 0.27);
uniform vec3 stone : source_color = vec3(0.455, 0.505, 0.54);
uniform vec3 stone_dark : source_color = vec3(0.255, 0.30, 0.345);
uniform vec3 grass : source_color = vec3(0.225, 0.34, 0.33);
uniform float fade = 1.0;
uniform float front = 0.0;
uniform vec3 room_light = vec3(0.42, 0.55, 0.74);

varying vec3 world;
varying vec3 world_normal;
varying float lit_here;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec4 triplanar(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

void fragment() {
	if (fade < 1.0) {
		float d = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (d > fade) discard;
	}
	int kind = int(COLOR.r * 4.0 + 0.5);
	vec3 w = pow(abs(world_normal), vec3(4.0));
	w /= w.x + w.y + w.z;
	float shade = COLOR.g;
	float soil = dot(triplanar(soil_color, world * 0.21, w).rgb, vec3(0.4, 0.4, 0.2));
	vec3 bump = triplanar(soil_normal, world * 0.21, w).rgb * 2.0 - 1.0;
	float deep = clamp(-world.y / 15.0, 0.0, 1.0);
	vec3 c;
	if (kind == 2) {
		float r = dot(triplanar(rock_color, world * 0.3, w).rgb, vec3(0.333));
		c = mix(stone_dark, stone, 0.25 + shade * 0.75) * (0.72 + r * 1.5);
		bump *= 0.35;
	} else if (kind == 3) {
		c = grass * (0.62 + soil * 1.5) * (0.85 + shade * 0.3);
	} else {
		// strata that run through the whole block
		float x = world.x + world.z * 0.7;
		float band = -world.y + sin(x * 0.17) * 0.5 + sin(x * 0.6 + 1.7) * 0.12;
		float s = sin(band * 2.9) * 0.5 + sin(band * 1.37 + 2.0) * 0.5;
		if (kind == 0) {
			c = mix(dirt_top, dirt_low, deep) * (0.93 + 0.15 * smoothstep(-0.1, 0.25, s) - 0.13 * smoothstep(0.35, 0.6, s));
			c *= 0.5 + soil * 1.65;
			// turf hangs over the edge
			float edge = 0.15 + 0.05 * sin(x * 7.3) * sin(x * 3.1 + 2.0) + 0.07 * texture(soil_color, vec2(x * 0.35, 0.3)).g + 0.045 * abs(sin(x * 19.0 + sin(x * 5.0) * 2.0));
			c = mix(c, grass * 0.95, step(-edge, world.y));
			c = mix(c, c * 0.62, smoothstep(edge + 0.35, edge, -world.y) * step(edge, -world.y));
		} else {
			c = mix(cave_dirt, dirt_low, deep * 0.5) * (0.72 + shade * 0.4) * (0.55 + soil * 1.35);
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	// moonlight hardly finds its way into a room
	bool within = kind == 1 || (kind == 2 && world.z < front - 0.3);
	float back = clamp((front - world.z) * 0.8, 0.0, 1.0);
	AO = within ? mix(0.8, 0.5, back) : 1.0;
	AO_LIGHT_AFFECT = 0.3;
	// but some of it comes back off the floor, so that a room has a back wall and corners
	if (within) EMISSION = c * (kind == 2 ? 0.6 : 1.0) * room_light * (0.35 + 0.4 * max(world_normal.y, 0.0) + 0.3 * max(world_normal.z, 0.0) + 0.12 * world_normal.x) * mix(1.0, 0.55, back);
	else if (kind == 0 && world.z < front - 0.3) EMISSION = c * room_light * (0.3 + 0.25 * max(world_normal.z, 0.0) + 0.25 * max(world_normal.y, 0.0));
	vec3 n = normalize(world_normal + (vec3(bump.x, bump.y, 0.0) * w.z + vec3(bump.x, 0.0, bump.y) * w.y + vec3(0.0, bump.y, bump.x) * w.x) * 0.45);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	lit_here = max(lit_at(world + world_normal * 0.42), smoothstep(-0.35, 0.0, world.y));
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.18) / 1.18, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
