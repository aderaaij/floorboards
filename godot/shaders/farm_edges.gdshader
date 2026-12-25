shader_type canvas_item;
// The edges of the farmhouse: a soft frame of darkness around what matters now. It lies over the picture and never reads it back.
uniform vec2 centre = vec2(0.5); // in parts of the window
uniform vec2 half_size = vec2(0.5); // what stays clear, in parts of the window
uniform float aspect = 1.6;
uniform float soft = 0.4; // in window heights
uniform float dark = 0.0;
uniform float black = 0.0; // the whole window, evenly
uniform vec3 ink = vec3(0.010, 0.013, 0.020);

void fragment() {
	vec2 scale = vec2(aspect, 1.0);
	vec2 out_by = max(abs(UV - centre) * scale - half_size * scale, vec2(0.0));
	float shade = smoothstep(0.0, soft, length(out_by)) * dark;
	float a = 1.0 - (1.0 - shade) * (1.0 - black);
	// a grain of noise keeps the slope from showing its steps
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = vec4(ink * (1.0 - black), clamp(a + n / 160.0 * step(0.002, a) * (1.0 - black), 0.0, 1.0));
}
