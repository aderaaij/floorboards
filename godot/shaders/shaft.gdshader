shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Light in the dust under the windows: a few sheets one above the other for each window, which the vertex shader draws out
// along the light. UV.x runs across the window, UV.y down the beam; UV2 is the place of the sheet in the wall.
#include "windows.gdshaderinc"

uniform float lamp = 0.0; // 0: the moon, 1: the lantern in the street
uniform float strength = 0.07;
uniform sampler2D dust : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying float along;

void vertex() {
	vec3 from = vec3(UV2.x + UV.x * 1.25, UV2.y, W_WALL);
	vec3 way = lamp > 0.5 ? from - rider : moon_way;
	world = from + way * ((-6.6 - from.y) / way.y) * UV.y;
	along = UV.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float r = 5.62 - 1.15 * pow(abs(world.y - 1.0) / 6.8, 3.0);
	vec2 in_barrel = vec2(world.x - 4.5, (world.z + 1.6) / 0.42) / r;
	if (dot(in_barrel, in_barrel) < 1.0 && world.y < 7.9 || (world.z > -1.6 && abs(in_barrel.x) < 1.0)) discard;
	float soft = 0.12 + along * 0.5;
	float bar = abs(fract(UV.x * 1.25 / 0.42 + 0.5) - 0.5) * 2.0;
	float a = mix(smoothstep(0.1, 0.1 + soft, bar), 0.8, smoothstep(0.3, 1.0, along));
	a *= smoothstep(1.0, 0.75 - along * 0.35, abs(UV.x));
	float d = texture(dust, world.xy * 0.035 + vec2(TIME * 0.004, TIME * 0.0025)).r * 0.65 + texture(dust, world.xy * vec2(0.11, 0.09) - vec2(TIME * 0.007, 0.0)).r * 0.5;
	a *= 0.45 + 0.75 * smoothstep(0.30, 0.90, d);
	a *= smoothstep(0.0, 0.03, along) * pow(1.0 - along, lamp > 0.5 ? 0.9 : 0.75) + 0.02;
	if (UV2.x < -8.0) a *= smoothstep(3.0, -2.0, world.y); // a window out of the picture, whose light must not lie behind the text
	vec3 c = MOONBEAM;
	if (lamp > 0.5) {
		c = LAMPBEAM;
		float off = UV2.x - rider.x;
		a *= rider_power / (1.0 + 0.16 * off * off);
	}
	ALBEDO = c * strength * a;
}
