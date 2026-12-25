shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The dust in the air under the floor, where lamplight comes through a crack: a sheet for each crack, thin as a thread from
// the front and wide from aside.
#include "farm.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float flat_ = 0.0; // 1: the narrow one at the cut, that is seen whole
uniform float ground = -1.20;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	if (world.z > 0.03 || world.x < 2.02 || world.x > 12.98 || world.y > UNDER + 0.01 || world.y < ground) discard;
	vec2 f = on_floor(world);
	float n = floor(f.x + 0.5);
	float gap = width_at(n, f.y);
	float now = parted(gaps[int(clamp(n, 0.0, 14.0))]);
	float light = open_at(f) * strength(world) * spare(world, gaps[int(clamp(n, 0.0, 14.0))]) * mix(0.55, 1.0, now);
	float deep = (world.y - UNDER) / (ground - UNDER);
	float dust = texture(noise, vec2(world.z * 0.16 + TIME * 0.006, world.y * 0.22 + f.x * 0.37 - TIME * 0.010)).r;
	dust = 0.25 + 1.6 * dust * dust;
	float a;
	if (flat_ > 0.5) {
		float across = abs(UV.x - 0.5) * 2.0;
		float wide = clamp(gap / 0.16, 0.0, 1.0);
		a = smoothstep(wide * (0.55 + 0.45 * deep) + 0.02, wide * 0.15, across) * smoothstep(0.02, 0.14, wide) * mix(0.80, 0.22, deep);
	} else {
		vec3 v = normalize(CAMERA_POSITION_WORLD - world);
		a = clamp(gap * 0.75 / max(0.10, abs(dot(world_normal, v))), 0.0, 0.42) * mix(1.0, 0.35, deep) * smoothstep(-5.2, -3.4, world.z);
	}
	ALBEDO = lamp_colour() * lamp_colour() * light * dust * a * 0.95;
}
