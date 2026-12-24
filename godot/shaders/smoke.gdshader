shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// Smoke and lamplight in the air, marched through the block. Both come straight from the rules.
#include "lit.gdshaderinc"

uniform sampler3D smoke_a : filter_linear, repeat_disable;
uniform sampler3D smoke_b : filter_linear, repeat_disable;
uniform sampler3D room : filter_linear, repeat_disable;
uniform sampler3D noise : filter_linear_mipmap, repeat_enable;
uniform float smoke_mix = 1.0;
uniform vec3 lantern = vec3(0.0);
uniform float lantern_power = 0.0;
uniform vec3 ember = vec3(0.0);
uniform float ember_power = 0.0;
uniform vec3 smoke_dark : source_color = vec3(0.34, 0.39, 0.46);
uniform vec3 smoke_light : source_color = vec3(0.66, 0.73, 0.79);
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.30);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform vec3 low = vec3(0.0, -15.0, -5.0); // the box around everything that is open
uniform vec3 high = vec3(40.0, 5.0, 0.0);
uniform int steps = 56; // fewer on slower computers
uniform float drift = 0.6; // how far the wind takes it, above the grass

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 dir = normalize(world - eye);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float solid = length(v.xyz / v.w);
	vec3 a = (low - eye) / dir, b = (high - eye) / dir;
	vec3 lo = min(a, b), hi = max(a, b);
	float from = max(max(max(lo.x, lo.y), lo.z), 0.0), to = min(min(min(hi.x, hi.y), hi.z), solid);
	if (to <= from) discard;
	float stride = (to - from) / float(steps);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float t = from + stride * jitter;
	float through = 1.0;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < steps; i++) {
		vec3 p = eye + dir * t;
		// above the grass it spreads, leans with the wind and comes apart
		float over = max(p.y - 0.2, 0.0);
		vec3 q = p;
		if (over > 0.0) {
			float torn = texture(noise, p * 0.11 + vec3(-TIME * 0.03 * (0.5 + drift), -TIME * 0.05, 0.0)).r - 0.5;
			float torn_b = texture(noise, p * 0.27 + vec3(-TIME * 0.05, -TIME * 0.09, 0.3)).r - 0.5;
			q.x -= drift * over * over * 0.07 + torn * min(over, 3.0) * 1.0 + torn_b * min(over, 2.0) * 0.6;
			q.z += torn_b * min(over, 2.0) * 0.6;
		}
		vec3 uv = tile_uv(q);
		float open = texture(room, uv).r;
		float inside = smoothstep(0.36, 0.62, open);
		if (inside > 0.0) {
			float s = mix(texture(smoke_a, uv).r, texture(smoke_b, uv).r, smoke_mix) / max(open, 0.35);
			float l = lit_at(p) * inside * smoothstep(0.7, -0.1, p.y);
			float curl = texture(noise, p * 0.23 + vec3(TIME * 0.015, -TIME * 0.045, 0.0)).r * 0.6
				+ texture(noise, p * 0.61 + vec3(-TIME * 0.02, -TIME * 0.08, TIME * 0.01)).r * 0.4;
			curl = smoothstep(0.28, 0.72, curl);
			float thick = clamp(s, 0.0, 1.0) * inside * (0.45 + curl * 1.2);
			thick *= mix(1.0, (0.35 + 0.65 * curl) * 1.5 * exp(-over * 0.24), smoothstep(0.2, 1.4, over));
			float density = thick * 2.6 + l * 0.05 * lantern_power;
			if (density > 0.0005) {
				vec3 to_lamp = p - lantern;
				float lamp = lantern_power * l / (0.8 + dot(to_lamp, to_lamp) * 0.55);
				vec3 to_ember = p - ember;
				float coal = ember_power / (0.12 + dot(to_ember, to_ember) * 3.0);
				vec3 c = mix(smoke_dark, smoke_light, curl) * (0.5 + 0.3 * smoothstep(-6.0, 1.0, p.y)) + warm * lamp * 0.6 + vec3(1.0, 0.42, 0.16) * coal * (0.26 + 0.10 * sin(TIME * 5.0 + curl * 6.0));
				float k = exp(-density * stride);
				sum += through * (1.0 - k) * c;
				through *= k;
				if (through < 0.02) break;
			}
		}
		t += stride;
	}
	ALBEDO = sum / max(1.0 - through, 0.0001);
	ALPHA = 1.0 - through;
}
