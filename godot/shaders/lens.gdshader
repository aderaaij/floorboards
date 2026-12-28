shader_type canvas_item;
// Darkness that closes in on one spot, breathes with the heart, and a rim of lantern light. It only lies over the picture and
// never reads it back, so it costs next to nothing.
uniform vec2 centre = vec2(0.5);
uniform float aspect = 1.6;
uniform float open = 1.4; // how far from the middle it is still clear, in window heights
uniform float soft = 0.7;
uniform float dark = 0.0;
uniform vec3 ink = vec3(0.012, 0.018, 0.032);
uniform vec3 warm_ink = vec3(0.95, 0.5, 0.16);
uniform float warm = 0.0;
uniform float strike = 0.0; // the moment he finds something: strokes of ink from all sides, towards it

void fragment() {
	vec2 to = (UV - centre) * vec2(aspect, 1.0);
	float d = length(to * vec2(0.86, 1.0));
	float shade = smoothstep(open, open + soft, d) * dark;
	float rim = smoothstep(0.45, 1.05, length((UV - 0.5) * vec2(1.5, 1.7))) * warm;
	if (strike > 0.0) {
		float turn = atan(to.y, to.x) * 46.0 / TAU;
		float nth = floor(turn);
		float r = fract(sin(nth * 91.7) * 4371.3);
		float from_ = mix(0.75, 0.26 + 0.24 * r, strike);
		float wide = (0.10 + 0.34 * fract(r * 7.0)) * smoothstep(from_, from_ + 0.5, d);
		float off = abs(fract(turn) - 0.5);
		shade = max(shade, 1.0 - smoothstep(wide, wide + fwidth(off) * 1.0, off) - step(wide, 0.001));
	}
	float a = 1.0 - (1.0 - shade) * (1.0 - rim);
	// a grain of noise keeps the slope from showing its steps
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = vec4(mix(ink, warm_ink, a > 0.0 ? rim / max(a, 0.001) : 0.0), clamp(a + n / 160.0 * step(0.002, a), 0.0, 1.0));
}
