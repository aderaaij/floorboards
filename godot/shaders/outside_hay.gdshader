shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The front of the haystack, with its skin on. Like the outside in hay.gdshader, but seen flat on. It leaves out what is open.
#include "stack.gdshaderinc"
#include "paint.gdshaderinc"

uniform sampler2D packed_tex : filter_linear_mipmap_anisotropic, repeat_enable; // rg normal, b height, a how light
uniform sampler2D loose_tex : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec4 p = texture(packed_tex, world.yx / vec2(4.3, 4.3));
	vec4 l = texture(loose_tex, world.xy / 3.6);
	vec2 stray = (l.rg - 0.5) * 0.34 + (p.rg - 0.5) * vec2(0.08, 0.2);
	vec4 a = around(world.xy + stray);
	if (a.r < 0.5) discard;
	vec4 t = around(world.xy + stray * 0.8);
	float upset = min(t.b * 1.8, 1.0);
	vec2 uv = world.yx;
	p = vec4(0.5, 0.5, wash(uv * 0.9), 0.42 + 0.12 * step(0.5, wash(uv * vec2(0.7, 2.6) + 5.0)));
	l = vec4(0.5, 0.5, wash(uv * 1.7 + 3.0), 0.60 + 0.22 * step(0.5, wash(uv * vec2(1.6, 2.4) + 8.0)));
	float w = clamp((upset * 1.5 - (1.0 - l.b) * 0.6) * 2.4, 0.0, 1.0);
	vec4 h = mix(p, l, w);
	float light = mix(0.30 + p.a * 0.95, 0.10 + l.a * 1.25, w);
	vec3 c = mix(packed_c, loose_c, w);
	float skin = 1.0 - smoothstep(0.12, 0.42, upset);
	c = mix(c, crust_c * (0.8 + 0.4 * p.b), skin * 0.86);
	float broad = sin(world.x * 1.3 + world.y * 0.7) * sin(world.y * 1.9 - world.x * 0.4);
	c *= light * (1.0 + 0.09 * broad);
	// thatched in courses, one hanging over the next: pale above, where the rain washes it, and dark and damp at the foot
	float course = fract((world.y + sin(world.x * 0.8) * 0.18 + (l.b - 0.5) * 0.5) * 0.62);
	c *= mix(1.0, mix(0.74, 1.10, smoothstep(0.0, 0.35, course)), skin);
	c *= mix(0.62, 1.10, smoothstep(0.0, 6.0, world.y - middle.y + (p.b - 0.5) * 1.5));
	// it darkens a little where somebody dug into it
	c *= mix(0.5, 1.0, smoothstep(0.5, 0.95, a.r));
	c = ink_colour(c) * 1.1;
	float pen = strokes(vec2(world.x * 0.55 + (wash(world.xy * 0.6) - 0.5) * 0.3, world.y * 0.9)) * 0.65 * (1.0 - w);
	pen = max(pen, max(strokes(vec2(uv.x + uv.y, uv.y - uv.x) * 0.75), strokes(vec2(uv.x - uv.y * 0.8, uv.x * 0.8 + uv.y) * 0.8 + 4.0)) * w);
	c = mix(c, c * vec3(0.42, 0.32, 0.26), pen * 0.70);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec2 bump = (h.rg * 2.0 - 1.0) * 0.0;
	vec3 wn = normalize(n + vec3(bump.y, bump.x, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	EMISSION = c * room_light * 0.16;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	// no hard edge to the light here: the stack is rounded off in steps, and every one would show
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
