shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Chalk on wood, seen by moonlight, and ink on a tag. COLOR is its colour.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float rough = 1.0; // 0: an even coat
uniform float bright = 0.8;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g = texture(grain_tex, world.xy * vec2(0.55, 0.16)).g;
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * bright;
	ALPHA = COLOR.a * mix(1.0, clamp(0.5 + g * 1.6, 0.0, 1.0), rough);
}
