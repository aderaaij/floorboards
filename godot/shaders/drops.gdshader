shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Things that the weather carries through a box above the yard: rain, or leaves in a gale. Nothing moves them but the time.
uniform vec3 low = vec3(-10.0, 0.0, -24.0);
uniform vec3 size = vec3(60.0, 9.0, 24.0);
uniform vec3 speed = vec3(1.6, -15.0, 0.0);
uniform vec4 colour : source_color = vec4(0.62, 0.74, 0.86, 0.30);
uniform float tumble = 0.0;
varying float fade;
void vertex() {
	vec3 own = INSTANCE_CUSTOM.xyz;
	float pace = 0.8 + 0.4 * INSTANCE_CUSTOM.w;
	vec3 at = mod(own * size + speed * TIME * pace, size);
	if (tumble > 0.0) at.y += sin(TIME * 2.0 + own.x * 30.0) * 0.4;
	float turn = TIME * tumble * (0.5 + own.y) + own.z * 6.3;
	vec3 side = normalize(cross(speed, vec3(0.0, 0.0, 1.0)));
	vec3 v;
	if (tumble > 0.0) v = vec3(cos(turn) * VERTEX.x - sin(turn) * VERTEX.y, sin(turn) * VERTEX.x + cos(turn) * VERTEX.y * cos(turn * 0.7), 0.0);
	else v = side * VERTEX.x + normalize(speed) * VERTEX.y;
	fade = smoothstep(0.0, 0.12, at.y / size.y) * smoothstep(1.0, 0.8, at.y / size.y);
	VERTEX = low + at + v;
}
void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = colour.a * fade;
}
