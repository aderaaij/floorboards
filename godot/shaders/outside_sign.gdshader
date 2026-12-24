shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The answer that jumps out of a place. COLOR is its colour, as it was written.
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 0.95;
	ALPHA = COLOR.a;
}
