shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Hay that lies in a heap: beside the stack, on the cart, in cocks on the field. COLOR.r is 1 for single stalks, COLOR.g a shade.
uniform sampler2D loose_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hay : source_color = vec3(0.87, 0.785, 0.53);
uniform float sheen = 0.12;
varying vec3 local;
varying vec3 local_normal;
void vertex() { local = VERTEX; local_normal = NORMAL; }
void fragment() {
	vec3 a = abs(local_normal);
	vec2 uv = a.y > 0.6 ? local.xz : a.x > a.z ? local.zy : local.xy;
	vec4 l = texture(loose_tex, uv / 3.6);
	vec3 c = hay * mix(0.10 + l.a * 1.2, 0.45 + 0.7 * COLOR.g, COLOR.r);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(NORMAL + vec3((l.rg * 2.0 - 1.0) * 0.7 * (1.0 - COLOR.r), 0.0));
	EMISSION = c * vec3(0.42, 0.55, 0.74) * sheen;
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
