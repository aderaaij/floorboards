shader_type canvas_item;
// What the finger hides, a little larger: the picture round one tile, in a ring.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5); // of what is shown, as a part of the screen
uniform vec2 reach = vec2(0.05); // how much of the screen fits in the glass
uniform vec4 ring : source_color = vec4(0.84, 0.88, 0.9, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float soft = fwidth(r);
	vec3 c = textureLod(screen, clamp(centre + p * reach, vec2(0.0), vec2(1.0)), 0.0).rgb;
	c = mix(c, ring.rgb, smoothstep(0.945 - soft, 0.945 + soft, r));
	COLOR = vec4(c, 1.0 - smoothstep(1.0 - soft, 1.0, r));
}
