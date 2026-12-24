shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// What the dog smells: a soft trail that drifts from the player to the foot of the stack. It fills the tiles that the scent
// reaches, and not one more.
uniform sampler2D scent : filter_linear, repeat_disable;
uniform vec4 colour : source_color = vec4(0.70, 0.90, 0.72, 1.0);
uniform float strength = 1.0;
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// 1 in a tile that the scent reaches, half at the edge of it
float reached(vec2 q) {
	ivec2 most = textureSize(scent, 0) - 1;
	vec2 i = floor(q - 0.5), f = fract(q - 0.5);
	vec4 on;
	for (int k = 0; k < 4; k++) {
		ivec2 t = ivec2(i) + ivec2(k % 2, k / 2);
		on[k] = t == clamp(t, ivec2(0), most) ? step(0.002, texelFetch(scent, t, 0).r) : 0.0;
	}
	return mix(mix(on.x, on.y, f.x), mix(on.z, on.w, f.x), f.y);
}
// where it runs easily: 1 in hollows and loose hay, 0 in packed hay
uniform sampler2D tiles : filter_linear, repeat_disable;
uniform vec2 tiles_size = vec2(17.0, 11.0);
float puffs(vec2 p) {
	return noise(p * 1.1) * 0.55 + noise(p * 2.3 + 5.0) * 0.30 + noise(p * 4.7 + 9.0) * 0.15;
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xy;
	vec2 size = vec2(textureSize(scent, 0));
	vec2 one = 0.6 / size;
	float s = texture(scent, UV).r;
	// away from the player, as the scent goes. Two copies take turns, so that it can drift for ever.
	vec2 slope = vec2(texture(scent, UV + vec2(one.x, 0.0)).r - texture(scent, UV - vec2(one.x, 0.0)).r, texture(scent, UV - vec2(0.0, one.y)).r - texture(scent, UV + vec2(0.0, one.y)).r);
	vec2 way = -slope / (length(slope) + 0.08);
	float a = fract(TIME * 0.16), b = fract(TIME * 0.16 + 0.5);
	float n = mix(puffs(p - way * a * 0.9), puffs(p - way * b * 0.9 + 13.0), abs(a * 2.0 - 1.0));
	float puff = smoothstep(0.32, 0.72, n);
	vec4 t = texture(tiles, (vec2(p.x, 7.0 - p.y) + 1.0) / tiles_size);
	float easy = smoothstep(0.25, 0.75, max(t.g, 1.0 - t.r)) * (1.0 - 0.6 * t.a);
	float on = reached(UV * size);
	float edge = smoothstep(0.48, 0.90, on);
	float border = smoothstep(0.48, 0.58, on) * (1.0 - smoothstep(0.60, 0.82, on)) * (1.0 - t.a);
	float thick = mix((0.02 + 0.09 * s) * (0.3 + 1.5 * puff), (0.12 + 0.26 * s) * (0.35 + 1.15 * puff), easy);
	ALBEDO = colour.rgb;
	ALPHA = (edge * thick * (1.0 - 0.8 * smoothstep(0.78, 0.98, s)) + border * (0.07 + 0.08 * puff)) * strength;
}
