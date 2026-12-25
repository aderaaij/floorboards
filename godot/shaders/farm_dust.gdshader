shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Grains in the air under the floor. They are there all the time, and seen in the light of a crack. drift 1: they hang there
// by themselves. 0: they came down from under a boot, and room.gd moves them.
#include "farm.gdshaderinc"
uniform float drift = 1.0;
uniform vec3 low = vec3(2.0, -1.16, -5.0);
uniform vec3 size = vec3(11.0, 1.06, 5.0);
varying vec3 tone;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 p = MODEL_MATRIX[3].xyz;
	float big = 0.017 + 0.016 * r.a;
	if (drift > 0.5) {
		p = low + fract(r.rgb + vec3(sin(TIME * 0.06 + r.a * 9.0) * 0.012, -TIME * (0.004 + 0.006 * r.a), cos(TIME * 0.05 + r.g * 9.0) * 0.02)) * size;
		tone = lamp_colour() * through(p) * (0.5 + 0.9 * r.a);
	} else {
		tone = (lamp_colour() * (0.10 + min(through(p), 0.8) * 1.0) + vec3(0.03, 0.05, 0.08)) * r.r;
		big = 0.022 + 0.024 * r.a;
	}
	big *= step(0.004, tone.r);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * big, 1.0)).xyz;
}

void fragment() {
	ALBEDO = tone * smoothstep(1.0, 0.1, length(UV - 0.5) * 2.0);
}
