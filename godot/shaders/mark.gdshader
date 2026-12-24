shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lines and rings drawn over the world: the hovered tile, the giveaway, the way it took.
uniform vec4 colour : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float dash = 0.0; // dots per unit along UV.x, 0 for a solid line
uniform float run = 0.0; // how fast the dots travel
uniform float reveal = 1.0; // how much of the line is drawn, 0 to 1 along UV2.x
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float behind = 1.0; // strength where something is in the way

void fragment() {
	if (UV2.x > reveal) discard;
	float a = colour.a * COLOR.a;
	if (dash > 0.0) {
		vec2 p = vec2(fract(UV.x * dash - TIME * run) - 0.5, (UV.y - 0.5) * 0.9);
		a *= smoothstep(0.42, 0.34, length(p));
	}
	if (behind < 1.0) {
		float d = texture(depth_tex, SCREEN_UV).r;
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
		if (-(v.z / v.w) < -VERTEX.z - 0.03) a *= behind;
	}
	ALBEDO = colour.rgb * COLOR.rgb;
	ALPHA = a;
}
