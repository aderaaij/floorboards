shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The thread of smoke over a wick that was just put out.
uniform vec3 colour : source_color = vec3(0.62, 0.70, 0.80);

void fragment() {
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float mid = (sin(up * 5.0 - TIME * 0.9 + k * 1.7) * 0.32 + sin(up * 11.0 - TIME * 1.5 + k) * 0.12) * up;
		float wide = 0.035 + up * 0.16;
		a += smoothstep(wide, 0.0, abs(x - mid)) * (0.6 - 0.25 * k);
	}
	ALBEDO = colour;
	ALPHA = a * 0.42 * smoothstep(1.0, 0.35, up) * smoothstep(0.0, 0.03, up);
}
