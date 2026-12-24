shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// What the dog smells: thin wisps that creep from the player to the foot of the stack.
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
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xy;
	vec2 drift = vec2(noise(p * 0.9 + TIME * 0.22), noise(p * 0.9 + 7.0 - TIME * 0.18)) - 0.5;
	float s = texture(scent, UV + drift * vec2(0.045, 0.07)).r;
	float n = noise(p * vec2(1.5, 2.3) + drift * 3.0 - vec2(TIME * 0.35, 0.0)) * 0.6 + noise(p * vec2(4.1, 5.3) - drift * 4.0 + TIME * 0.25) * 0.4;
	float strands = smoothstep(0.80, 1.0, 1.0 - abs(2.0 * n - 1.0)); // thin where the noise turns over
	vec2 rim = smoothstep(vec2(0.0), vec2(0.045, 0.07), min(UV, 1.0 - UV));
	float edge = smoothstep(0.02, 0.10, s);
	ALBEDO = colour.rgb;
	ALPHA = edge * rim.x * (0.03 + 0.12 * s + strands * (0.10 + 0.42 * s * s)) * (1.0 - 0.5 * smoothstep(0.85, 1.0, s)) * strength;
}
