shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The little moonlight that finds its way down the well.
uniform vec3 colour : source_color = vec3(0.42, 0.60, 0.74);
uniform float power = 1.0;
void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float dust = 0.8 + 0.2 * sin(UV.y * 21.0 - TIME * 0.4 + UV.x * 7.0);
	ALBEDO = colour * smoothstep(0.0, 0.7, across) * pow(1.0 - UV.y, 1.6) * smoothstep(0.0, 0.06, UV.y) * dust * 0.20 * power;
}
