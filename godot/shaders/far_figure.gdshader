shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled;
// People far off on the road. The haze would swallow them, so it leaves them out: dark against the hills, warm on the lantern's side.
uniform vec3 edge : source_color = vec3(0.42, 0.52, 0.66);
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 0.8;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = edge * 0.22 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 0.35 : 1.0);
}
