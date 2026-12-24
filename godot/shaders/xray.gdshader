shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled;
// Second pass for the player: a cool silhouette, only where earth is in the way.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 colour : source_color = vec4(0.55, 0.78, 0.92, 0.42);

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene = -(v.z / v.w);
	if (scene > -VERTEX.z - 0.12) discard;
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
}
