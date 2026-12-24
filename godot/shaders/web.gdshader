shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// A cobweb across a corner: UV (0, 0) is the corner. It is hardly there until a light finds it.
uniform float seed = 0.0;

void fragment() {
	float a = atan(UV.y, UV.x) / (PI * 0.5);
	float r = length(UV);
	float n = a * 7.0;
	float sag = 0.12 * (0.25 - (fract(n) - 0.5) * (fract(n) - 0.5)) * 4.0; // between two threads it hangs through
	float round_ = abs(fract((r + sag * r) * 6.0) - 0.5);
	float w = clamp(length(vec2(dFdx(r), dFdy(r))) * 6.0, 0.0, 0.4);
	float s = length(vec2(dFdx(r), dFdy(r)));
	float thread = max(smoothstep((0.016 + s) * 4.5 / max(r, 0.1), 0.0, 0.5 - abs(fract(n) - 0.5)), smoothstep(0.05 + w, 0.0, round_) * 0.8);
	float hole = sin(UV.x * 9.0 + seed * 3.0) * sin(UV.y * 11.0 + seed) ;
	ALBEDO = vec3(0.62, 0.70, 0.80);
	EMISSION = vec3(0.10, 0.13, 0.18);
	ALPHA = thread * 0.26 * smoothstep(1.0, 0.8, r) * smoothstep(0.92, 0.7, hole);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * 0.8;
}
