shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A bank of mist that lies in the valley: thick at the bottom, torn at the top.
#include "night.gdshaderinc"
uniform vec3 colour : source_color = vec3(0.40, 0.49, 0.58);
uniform float amount = 0.4;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(world.x * 0.035 + world.z * 0.37 - TIME * (0.012 + 0.03 * wind), world.y * 0.22);
	float n = night_noise(p) * 0.55 + night_noise(p * 2.7 + vec2(TIME * 0.01, 5.0)) * 0.3 + night_noise(p * 6.1) * 0.15;
	float high = 1.0 - UV.y; // 1 at the top edge
	float body = smoothstep(1.0, 0.25, high + (0.5 - n) * 0.9) * smoothstep(0.0, 0.22, high);
	ALBEDO = colour * (0.85 + 0.3 * n);
	ALPHA = clamp(body * (0.35 + n * 0.8) * amount, 0.0, 0.85) * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
}
