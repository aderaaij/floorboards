shader_type spatial;
render_mode cull_back, specular_disabled;
// The cut face, the carved walls, the stone and the lawn. COLOR.r is what it is, COLOR.g a random shade per facet.
#include "lit.gdshaderinc"
#include "paint.gdshaderinc"

uniform sampler2D soil_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// the ground from the top down: black earth, a bleached band, rust, grey-brown loam, a seam of clay, and slate-coloured marl
uniform vec3 humus : source_color = vec3(0.245, 0.200, 0.205);
uniform vec3 ash : source_color = vec3(0.440, 0.400, 0.395);
uniform vec3 rust : source_color = vec3(0.430, 0.325, 0.275);
uniform vec3 loam : source_color = vec3(0.355, 0.310, 0.305);
uniform vec3 seam : source_color = vec3(0.405, 0.328, 0.312);
uniform vec3 marl : source_color = vec3(0.255, 0.245, 0.280);
uniform vec3 cave_dirt : source_color = vec3(0.400, 0.300, 0.250);
uniform vec3 stone : source_color = vec3(0.455, 0.505, 0.54);
uniform vec3 stone_dark : source_color = vec3(0.255, 0.30, 0.345);
uniform vec3 grass : source_color = vec3(0.215, 0.335, 0.285);
uniform float fade = 1.0;
uniform float front = 0.0;
uniform sampler3D room : filter_linear, repeat_disable; // what is open, for the edges of the holes in the cut
uniform float has_room = 0.0;
uniform float grid = 0.0; // 1 while building: small crosses where four tiles meet
uniform float beyond = 0.0; // 1 for the ground beside and under the block, which goes dark
uniform float beam = 0.0; // 1 while he searches: what the lantern reaches is painted in its colour, with an edge
uniform vec3 room_light = vec3(0.42, 0.55, 0.74);

varying vec3 world;
varying vec3 world_normal;
varying float lit_here;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float sheet(float from, float at) { return smoothstep(from, from + 0.045, at); }
// The layers of the ground at a depth, cut out of paper: one colour, an edge, the next.
vec3 layers(float at) {
	vec3 c = mix(humus, ash, sheet(1.1, at));
	c = mix(c, rust, sheet(2.0, at));
	c = mix(c, mix(rust, loam, 0.5), sheet(4.1, at));
	c = mix(c, loam, sheet(5.7, at));
	c = mix(c, seam, sheet(7.6, at) * (1.0 - sheet(8.8, at)));
	c = mix(c, mix(loam, marl, 0.55), sheet(8.8, at));
	return mix(c, marl * 0.95, sheet(11.6, at));
}
// The pen along those edges, pressed harder here than there.
float seams(float at, float x) {
	float wide = 0.028 + 0.03 * wash(vec2(x * 0.8, at));
	float d = min(min(min(abs(at - 1.12), abs(at - 2.02)), min(abs(at - 4.12), abs(at - 5.72))), min(min(abs(at - 7.62), abs(at - 8.82)), abs(at - 11.62)));
	return 1.0 - smoothstep(wide, wide + max(0.012, fwidth(at)), d);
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
	float shade = mix(0.5, COLOR.g, 0.4);
	vec2 on = w.z > 0.5 ? world.xy : w.y > 0.5 ? world.xz : world.zy;
	float soil = 0.27 + 0.055 * smoothstep(0.50, 0.53, wash(on * vec2(0.42, 1.25))) + 0.04 * smoothstep(0.66, 0.69, wash(on * vec2(0.8, 2.4) + 9.0));
	float dash_ = strokes(vec2(on.y * 0.32 + 3.0, on.x * 0.8)); // short strokes along the layers
	vec3 bump = vec3(0.0);
	vec3 c;
	if (kind == 2) {
		float r = 0.16 + 0.14 * wash(on * 2.4);
		c = mix(stone_dark, stone, world.z > front - 0.3 ? 0.30 + 0.65 * smoothstep(0.35, 0.65, wash(on * 0.7 + 4.0)) : 0.25 + shade * 0.75) * (0.72 + r * 1.5);
		if (world.z > front - 0.3) c *= 1.0 - 0.45 * strokes(vec2(on.x + on.y * 0.6, on.y - on.x * 0.4) * 0.7);
		bump *= 0.35;
	} else if (kind == 3) {
		c = grass * (0.62 + soil * 1.5) * (0.85 + shade * 0.3);
	} else {
		// strata that run through the whole block
		float x = world.x + world.z * 0.7;
		float band = -world.y + sin(x * 0.17) * 0.5 + sin(x * 0.6 + 1.7) * 0.12;
		float s = sin(band * 2.9) * 0.5 + sin(band * 1.37 + 2.0) * 0.5;
		float fine = sin(band * 11.0 + sin(x * 0.9) * 0.8);
		if (kind == 0) {
			c = layers(band) * (1.0 + 0.07 * smoothstep(0.1, 0.14, s) + 0.02 * fine);
			c *= 0.5 + soil * 1.65;
			// turf hangs over the edge
			float edge = 0.15 + 0.05 * sin(x * 7.3) * sin(x * 3.1 + 2.0) + 0.07 * texture(soil_color, vec2(x * 0.35, 0.3)).g + 0.045 * abs(sin(x * 19.0 + sin(x * 5.0) * 2.0));
			c = mix(c, grass * 0.95, step(-edge, world.y));
			c = mix(c, c * 0.62, smoothstep(edge + 0.35, edge, -world.y) * step(edge, -world.y));
			if (world_normal.z > 0.8 && world.z > front - 0.1) {
				vec2 cell = fract(world.xy);
				vec2 off = min(cell, 1.0 - cell);
				float px = fwidth(world.x);
				float cross_ = max(step(off.x, max(0.018, px * 0.7)) * step(off.y, 0.10), step(off.y, max(0.018, px * 0.7)) * step(off.x, 0.10));
				c *= 1.0 + 0.42 * grid * cross_ * step(world.y, -0.5);
			}
			if (has_room > 0.5 && world_normal.z > 0.8) {
				// fresh earth shows pale round a hole, with the dark of the hole beyond it
				float open = texture(room, tile_uv(vec3(world.xy, world.z - 0.5))).r * smoothstep(-0.75, -1.0, world.y);
				c = mix(c, (layers(band) + 0.05) * 1.3, smoothstep(0.36, 0.39, open) * 0.7);
			}
		} else {
			// the marks of the spade, one stroke beside the other
			float stroke = abs(fract((world.x + world.y * 0.35 + world.z) * 3.1 + shade * 0.35) - 0.5) * 2.0;
			c = mix(cave_dirt, layers(band), 0.35) * (0.70 + shade * 0.42) * (0.55 + soil * 1.35) * (0.86 + 0.22 * smoothstep(0.1, 0.9, stroke));
		}
	}
	c = ink_colour(c);
	if (kind == 0 && world.y < -0.3) c *= (1.0 - 0.24 * dash_) * (1.0 - 0.6 * seams(-world.y + sin((world.x + world.z * 0.7) * 0.17) * 0.5 + sin((world.x + world.z * 0.7) * 0.6 + 1.7) * 0.12, world.x));
	ALBEDO = c;
	ROUGHNESS = kind == 2 && world.z > front - 0.3 ? 0.86 : 1.0; // the ink finds the edge of a stone by it
	// moonlight hardly finds its way into a room
	bool within = kind == 1 || (kind == 2 && world.z < front - 0.3);
	float back = clamp((front - world.z) * 0.8, 0.0, 1.0);
	AO = within ? mix(0.8, 0.5, back) : 1.0;
	AO_LIGHT_AFFECT = 0.3;
	// but some of it comes back off the floor, so that a room has a back wall and corners
	if (within) EMISSION = c * (kind == 2 ? 0.6 : 1.0) * room_light * (0.35 + 0.4 * max(world_normal.y, 0.0) + 0.3 * max(world_normal.z, 0.0) + 0.12 * world_normal.x) * mix(1.0, 0.55, back);
	else if (kind == 0 && world.z < front - 0.3) EMISSION = c * room_light * (0.3 + 0.25 * max(world_normal.z, 0.0) + 0.25 * max(world_normal.y, 0.0));
	if (beyond > 0.5) {
		float off = max(max(-world.x, world.x - 40.0), (-15.0 - world.y) * 1.3);
		float left = pow(1.0 - smoothstep(0.0, 13.0, off), 1.6);
		ALBEDO = c * left;
		EMISSION = vec3(0.0070, 0.0080, 0.0130) * (1.0 - left);	}
	float lamp = beam * smoothstep(0.42, 0.50, lit_at(world + world_normal * 0.42)) * smoothstep(0.0, -0.05, world.y);
	EMISSION += c * vec3(1.35, 0.78, 0.30) * lamp * (kind == 2 ? 0.75 : 1.5) * (0.7 + 0.6 * max(world_normal.y, 0.0));
	vec3 n = normalize(world_normal + (vec3(bump.x, bump.y, 0.0) * w.z + vec3(bump.x, 0.0, bump.y) * w.y + vec3(0.0, bump.y, bump.x) * w.x) * 0.45);
	if (kind == 2 && world.z > front - 0.3 && n.z > 0.35 && world.y < 0.0) n = vec3(0.0, 0.0, 1.0); // one stone, not a heap of triangles
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	lit_here = max(lit_at(world + world_normal * 0.42), smoothstep(-0.35, 0.0, world.y));
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.18) / 1.18, 0.0, 1.0);
	d = lit_step(d);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
