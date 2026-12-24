shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Tunnels in other layers. COLOR says which of the four sides of a face are outer edges.
uniform vec4 colour : source_color = vec4(0.62, 0.78, 0.86, 1.0);
uniform float fill = 0.05;
uniform float line = 0.4;
uniform float dots = 0.0;

void fragment() {
	vec2 w = max(fwidth(UV) * 1.4, vec2(0.022));
	float e = 0.0;
	e = max(e, COLOR.r * step(UV.x, w.x));
	e = max(e, COLOR.g * step(1.0 - w.x, UV.x));
	e = max(e, COLOR.b * step(UV.y, w.y));
	e = max(e, COLOR.a * step(1.0 - w.y, UV.y));
	if (dots > 0.0) e *= step(0.5, fract((UV.x + UV.y) * dots));
	ALBEDO = colour.rgb;
	ALPHA = colour.a * max(fill, e * line);
}
