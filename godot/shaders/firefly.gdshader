shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Fireflies: each has its own loop, its own rhythm and its own idea of when somebody is too near.
uniform vec3 colour : source_color = vec3(0.66, 0.92, 0.50);
uniform float awake = 1.0;
varying float light_now;
void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME * (0.25 + own.x * 0.3) + own.y * 40.0;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(t) + 0.5 * sin(t * 2.3 + own.z * 6.0), 0.35 * sin(t * 1.7 + own.x * 9.0), 0.6 * cos(t * 0.8));
	float blink = smoothstep(0.15, 0.75, sin(TIME * (0.9 + own.z * 0.9) + own.y * 60.0));
	light_now = blink * smoothstep(own.w, own.w + 0.12, awake * 1.12);
	VERTEX = (INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz + at;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = colour * light_now * (smoothstep(0.20, 0.05, d) * 1.1 + 0.28 * pow(max(1.0 - d, 0.0), 2.2));
}
