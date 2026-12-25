shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
// Stalks on the front of the haystack. INSTANCE_CUSTOM: r a random number, g 0 combed down and 1 torn, ba the tile.
#include "stack.gdshaderinc"
varying vec3 tone;
varying float glint;

void vertex() {
	vec4 t = texelFetch(tiles, ivec2(INSTANCE_CUSTOM.ba + 1.5), 0);
	float r = INSTANCE_CUSTOM.r;
	bool torn = INSTANCE_CUSTOM.g > 0.5;
	float upset = min(t.b * 1.8, 1.0);
	float show = step(torn ? 0.35 : 0.55, fract(r * 5.3)) * smoothstep(0.93, 1.0, t.r) * (torn ? smoothstep(r * 0.8, r * 0.8 + 0.15, upset) : 1.0 - smoothstep(r * 0.5, r * 0.5 + 0.2, upset));
	vec3 root = MODEL_MATRIX[3].xyz;
	VERTEX = root + (VERTEX - root) * show;
	tone = (torn ? loose_c : crust_c) * (fract(r * 7.31) > 0.5 ? 1.12 : 0.74) ;
	tone *= torn ? 1.0 : mix(0.62, 1.12, smoothstep(0.0, 6.0, root.y - middle.y));
	glint = step(0.86, fract(r * 17.7)) * UV.y * (0.65 + 0.35 * sin(TIME * (0.4 + r) + r * 40.0));
	NORMAL = normalize(vec3(0.0, 0.25, 1.0) + NORMAL * 0.6);
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.05;
	EMISSION = tone * room_light * 0.17 + vec3(0.72, 0.86, 1.0) * room_light * glint * 0.12;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
