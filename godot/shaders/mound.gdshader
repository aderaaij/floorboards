shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Hay that lies in a heap: beside the stack, on the cart, in cocks on the field. COLOR.r is 1 for single stalks, COLOR.g a shade.
#include "paint.gdshaderinc"
uniform sampler2D loose_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hay : source_color = vec3(0.87, 0.785, 0.53);
uniform float sheen = 0.12;
varying vec3 local;
varying vec3 ball;
varying vec3 local_normal;
void vertex() { ball = MODEL_NORMAL_MATRIX * normalize(VERTEX + vec3(0.0, 0.15, 0.0)); local = VERTEX; local_normal = NORMAL; }
void fragment() {
	vec3 a = abs(local_normal);
	vec2 uv = a.y > 0.6 ? local.xz : a.x > a.z ? local.zy : local.xy;
	vec4 l = vec4(0.5, 0.5, 0.5, 0.55 + 0.20 * step(0.5, wash(uv * vec2(1.4, 1.0))));
	vec3 c = hay * mix(0.10 + l.a * 1.2, 0.45 + 0.7 * COLOR.g, COLOR.r);
	c = ink_colour(c * vec3(1.12, 1.0, 0.78));
	c = mix(c, c * vec3(0.42, 0.32, 0.26), max(strokes(vec2(uv.x * 0.42 + (wash(uv) - 0.5) * 0.25, uv.y * 0.9)), strokes(vec2(uv.x * 0.3 + uv.y * 0.12 + 5.0, uv.y * 0.8))) * 0.75 * (1.0 - COLOR.r));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(ball, 0.0)).xyz), 0.85 * (1.0 - COLOR.r))); // a heap is round, whatever it is made of
	NORMAL = normalize(NORMAL + vec3((l.rg * 2.0 - 1.0) * 0.7 * (1.0 - COLOR.r), 0.0));
	EMISSION = c * vec3(0.42, 0.55, 0.74) * sheen;
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);
	d = lit_step(d);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
