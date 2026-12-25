shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
// Single stalks, standing where they always could and shown where the tile asks for them. INSTANCE_CUSTOM: r a random number,
// g which set (0 cut, 1 cut and loose, 2 outside, 3 outside and torn, 4 hanging into a hollow, 5 the round back) plus 8 for each step of the side
// it is on (1 up, 2 left, 3 right, 4 down), ba the tile.
#include "lit.gdshaderinc"
#include "stack.gdshaderinc"

varying vec3 world;
varying vec3 tone;
varying float glint;
varying float lit_here;

void vertex() {
	int code = int(INSTANCE_CUSTOM.g + 0.5);
	int set = code % 8;
	int side = code / 8;
	vec2 dir = side == 1 ? vec2(0, -1) : side == 2 ? vec2(-1, 0) : side == 3 ? vec2(1, 0) : side == 4 ? vec2(0, 1) : vec2(0);
	ivec2 at = ivec2(INSTANCE_CUSTOM.ba + 1.5);
	vec4 t = texelFetch(tiles, at, 0);
	vec4 n = texelFetch(tiles, clamp(at + ivec2(dir), ivec2(0), ivec2(tiles_size) - 1), 0);
	float r = INSTANCE_CUSTOM.r;
	float hay = smoothstep(0.93, 1.0, t.r);
	float upset = min(t.b * 1.8, 1.0);
	float open_out = step(0.5, n.a);
	float open_in = (1.0 - step(0.5, n.a)) * (1.0 - step(0.5, n.r));
	float show = 0.0;
	if (set == 0) show = (1.0 - t.g) * step(0.86, fract(r * 5.3));
	else if (set == 1) show = t.g * step(0.45, fract(r * 5.3));
	else if (set == 2) show = open_out * (1.0 - smoothstep(r * 0.5, r * 0.5 + 0.2, upset));
	else if (set == 3) show = open_out * smoothstep(r * 0.8, r * 0.8 + 0.15, upset);
	else if (set == 5) show = 1.0;
	else show = open_in * (0.55 + 0.45 * t.g);
	if (set != 5) show *= hay;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 p = root + (VERTEX - root) * show;
	if (set == 2 || set == 3) p.xy += (middle + (root.xy - middle) * shrink(root.z)) - root.xy;
	VERTEX = p;
	world = p;
	vec3 c = set == 1 || set == 3 ? loose_c : set == 2 || set == 5 ? crust_c : mix(packed_c, loose_c, (set == 4 ? 0.65 : 0.35) + 0.35 * t.g);
	if (set == 2) c = mix(c, mix(packed_c, loose_c, 0.45), smoothstep(-0.5, 0.0, root.z) * 0.75); // the ends that were cut are still bright
	tone = c * (fract(r * 7.31) > 0.5 ? 1.12 : 0.74);
	if (set == 5) tone *= mix(0.62, 1.12, smoothstep(0.0, 6.0, root.y - middle.y));
	// here and there a stalk catches the moon, and lets it go again
	float bright = set == 1 || set == 3 ? 0.80 : set == 2 || set == 5 ? 0.86 : 0.93;
	glint = step(bright, fract(r * 17.7)) * UV.y * (0.65 + 0.35 * sin(TIME * (0.4 + r) + r * 40.0));
	vec3 face = set == 0 || set == 1 ? vec3(0.0, 0.0, 1.0) : set == 5 ? normalize(vec3((root.x - middle.x) * 0.12, 0.5, 0.35)) : set == 4 ? vec3(-dir.x * 0.3, dir.y * 0.4, 0.8) : vec3(dir.x, -dir.y, 0.25);
	NORMAL = normalize(face + NORMAL * 0.6);
	lit_here = set == 2 || set == 3 || set == 5 ? 1.0 : lit_at(vec3(INSTANCE_CUSTOM.b + 0.5 + dir.x * 0.6, 6.5 - INSTANCE_CUSTOM.a - dir.y * 0.6, -0.5));
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.05;
	EMISSION = tone * room_light * 0.17 + vec3(0.72, 0.86, 1.0) * room_light * glint * 0.12;
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
