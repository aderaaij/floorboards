shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The ink. Wherever something ends, in depth or in direction, a line is drawn over the finished picture. Everything that can be
// seen through, the rain and the light in the cracks, comes after it and lies on top.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ways : hint_normal_roughness_texture, filter_linear, repeat_disable;
uniform int taps = 12;
uniform float thick = 1.0;

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

vec3 place(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(deep, uv).r, 1.0);
	return v.xyz / v.w;
}

void fragment() {
	vec2 one = vec2(1.0) / VIEWPORT_SIZE * max(1.0, VIEWPORT_SIZE.y / 900.0); // as wide on every screen, and never thinner than a pixel
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec3 at = place(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec4 here = texture(ways, SCREEN_UV);
	vec3 n = here.xyz * 2.0 - 1.0;
	bool alive = here.a < 0.8;
	float limit = alive ? 0.09 : 0.10 + 0.10 / max(abs(n.z), 0.10);
	float small = alive ? smoothstep(26.0, 44.0, -at.z) : 0.0; // somebody far away is small: a thinner pen, and only the outline
	float wide = (alive ? mix(1.5, 1.0, small) : 1.15) * thick;
	// A seam that is thinner than a pixel would come and go: on what runs away from us, only real steps count.
	float flat_ = alive ? 1.0 : smoothstep(0.12, 0.45, abs(n.z));
	float line = 0.0;
	for (int i = 0; i < taps; i++) {
		float a = float(i) / float(taps) * TAU;
		vec2 uv = SCREEN_UV + vec2(cos(a), sin(a)) * one * wide;
		vec4 there = texture(ways, uv);
		vec3 other = there.xyz * 2.0 - 1.0;
		float z = place(uv, INV_PROJECTION_MATRIX).z;
		float turns = alive ? 0.45 * (1.0 - small) * smoothstep(0.55, 0.9, 1.0 - dot(other, n)) : 0.8 * smoothstep(0.4, 0.9, 1.0 - dot(normalize(other), n)) * mix(0.35, 1.0, flat_);
		if (!alive && there.a > 0.8) turns = max(turns, smoothstep(0.04, 0.09, abs(there.a - here.a))); // a stone in the earth
		line += max(smoothstep(limit, limit * 1.6, abs(z - at.z)), turns);
	}
	// Pressed harder here than there.
	vec2 hand = world.xy * 1.7 + world.z;
	float press = 0.5 + 0.5 * sin(hand.x * 2.1 + sin(hand.y * 2.7)) * sin(hand.y * 1.9 + sin(hand.x * 1.3));
	line = smoothstep(0.12 + 0.10 * (1.0 - press), 0.42 + 0.14 * (1.0 - press), line / float(taps));
	// The paint is darker towards an edge, as if it had run there.
	float pool = 0.0;
	for (int i = 0; i < taps; i++) {
		float a = (float(i) + 0.5) / float(taps) * TAU;
		vec2 uv = SCREEN_UV + vec2(cos(a), sin(a)) * one * (i % 2 == 0 ? 4.0 : 8.0);
		float z = place(uv, INV_PROJECTION_MATRIX).z;
		float turns = smoothstep(0.35, 0.9, 1.0 - dot(texture(ways, uv).xyz * 2.0 - 1.0, n)) * mix(0.3, 1.0, flat_);
		pool += max(smoothstep(limit, limit * 2.0, abs(z - at.z)), alive ? 0.0 : turns);
	}
	pool = smoothstep(0.05, 0.75, pool / float(taps));
	float close_ = smoothstep(-26.0, -8.0, world.z);
	if (here.a < 0.12) close_ = 0.0; // blades of grass and stalks are strokes already
	line *= close_;
	c *= mix(vec3(1.0), world.y < -0.05 ? vec3(0.62, 0.66, 0.78) : vec3(0.70, 0.52, 0.44), pool * 0.62 * close_);
	vec3 ink = world.y < -0.05 ? vec3(0.004, 0.008, 0.018) : min(vec3(0.040, 0.014, 0.009), c * 0.30);
	ALBEDO = mix(c, ink + c * 0.06, line * 0.92);
}
