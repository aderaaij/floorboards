shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Dust in the air of the cellar. It is only seen where light from a window falls on it.
#include "windows.gdshaderinc"
uniform vec3 low = vec3(-8.0, -6.4, -8.6);
uniform vec3 size = vec3(32.0, 15.0, 8.4);
varying vec3 tone;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 at = fract(r.rgb + vec3(sin(TIME * 0.05 + r.a * 9.0) * 0.02, -TIME * (0.0012 + 0.002 * r.a), cos(TIME * 0.04 + r.g * 9.0) * 0.02));
	vec3 p = low + at * size;
	p += vec3(sin(TIME * 0.7 + r.r * 40.0), cos(TIME * 0.5 + r.g * 40.0), 0.0) * 0.12;
	float r_b = length(vec2(p.x - 4.5, (p.z + 1.6) / 0.42));
	float moon = moon_through(p), warm = lamp_through(p);
	float show = (moon + warm) * step(5.7, r_b);
	tone = (MOONBEAM * moon + LAMPBEAM * warm * 1.4) * (0.35 + 0.65 * r.a) * (0.6 + 0.4 * sin(TIME * (0.6 + r.b) + r.a * 30.0));
	float wide = (0.022 + 0.02 * r.a) * step(0.05, show);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * wide, 1.0)).xyz;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = tone * smoothstep(1.0, 0.0, d);
}
