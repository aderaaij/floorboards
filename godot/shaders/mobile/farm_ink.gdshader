shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The ink for phones. Their renderer keeps no directions and no marks for what is alive, only the depth, so the direction of a
// face is worked out from the depth round it. Compare forward/farm_ink.gdshader: there the lines inside a figure are finer.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform int taps = 8;
uniform float thick = 1.0;

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

float far(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(deep, uv).r, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = vec2(1.0) / VIEWPORT_SIZE;
	vec2 one = px * max(1.0, VIEWPORT_SIZE.y / 900.0);
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(deep, SCREEN_UV).r, 1.0);
	vec3 at = v.xyz / v.w;
	vec3 world = (INV_VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float z = -at.z;
	// Across a flat face 1/z changes evenly, so two opposite steps cancel out. What is left is an edge or a fold.
	float line = 0.0;
	float pool = 0.0;
	float limit = 0.11 / z / z;
	for (int i = 0; i < taps / 2; i++) {
		float a = float(i) / float(taps) * TAU;
		vec2 way = vec2(cos(a), sin(a)) * one;
		vec2 near_ = way * 1.2 * thick;
		float bend = abs(1.0 / far(SCREEN_UV + near_, INV_PROJECTION_MATRIX) + 1.0 / far(SCREEN_UV - near_, INV_PROJECTION_MATRIX) - 2.0 / z);
		line += smoothstep(limit, limit * 1.8, bend);
		vec2 wide = way * (i % 2 == 0 ? 4.0 : 8.0);
		bend = abs(1.0 / far(SCREEN_UV + wide, INV_PROJECTION_MATRIX) + 1.0 / far(SCREEN_UV - wide, INV_PROJECTION_MATRIX) - 2.0 / z);
		pool += smoothstep(limit, limit * 3.0, bend);
	}
	vec2 hand = world.xy * 1.7 + world.z;
	float press = 0.5 + 0.5 * sin(hand.x * 2.1 + sin(hand.y * 2.7)) * sin(hand.y * 1.9 + sin(hand.x * 1.3));
	line = smoothstep(0.2 + 0.10 * (1.0 - press), 0.6 + 0.14 * (1.0 - press), line / float(taps / 2));
	pool = smoothstep(0.05, 0.8, pool / float(taps / 2));
	float close_ = smoothstep(-26.0, -8.0, world.z);
	if (world.y > -0.05) close_ *= 0.2 + 0.8 * smoothstep(0.3, 0.6, world.y); // the grass: blades are strokes already
	line *= close_;
	c *= mix(vec3(1.0), world.y < -0.05 ? vec3(0.62, 0.66, 0.78) : vec3(0.70, 0.52, 0.44), pool * 0.5 * close_);
	vec3 ink = world.y < -0.05 ? vec3(0.004, 0.008, 0.018) : min(vec3(0.040, 0.014, 0.009), c * 0.30);
	ALBEDO = mix(c, ink + c * 0.06, line * 0.92);
}
