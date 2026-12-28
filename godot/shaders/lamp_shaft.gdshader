shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The light of the lantern as it falls down the shaft: two flat sheets with an edge, one inside the other, and dust in it.
uniform vec3 colour : source_color = vec3(1.0, 0.66, 0.28);
uniform float power = 1.0;
uniform float long_ = 5.0;
void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float edge = 0.62 + 0.36 * UV.y;
	float soft = fwidth(across) * 1.2;
	float a = 0.15 * (1.0 - smoothstep(edge - soft, edge, across)) + 0.12 * (1.0 - smoothstep(edge * 0.55 - soft, edge * 0.55, across));
	vec2 at = vec2(UV.x * 5.0 + 0.4 * sin(UV.y * long_ * 0.7 + TIME * 0.3), UV.y * long_ * 5.0 + TIME * 0.35);
	vec2 cell = floor(at);
	float r = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float mote = step(0.86, r) * (1.0 - smoothstep(0.05, 0.09, length(fract(at) - 0.5))) * step(across, edge);
	ALBEDO = colour * (a + 0.5 * mote) * power;
}
