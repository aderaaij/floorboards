shader_type spatial;
render_mode cull_disabled;
// The hoops of a barrel: hammered iron, rust where it is old, and a soft bright line where the light runs round.
uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 iron : source_color = vec3(0.27, 0.31, 0.36);
uniform vec3 rust : source_color = vec3(0.30, 0.20, 0.165);
uniform float dim = 1.0;
varying vec3 world;

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float g = texture(grain_tex, world.xy * vec2(0.16, 0.5)).g;
	float old = smoothstep(0.30, 0.50, texture(grain_tex, world.xy * vec2(0.07, 0.11) + 0.3).g + g * 0.3 - 0.1);
	float tone = dot(COLOR.rgb, vec3(0.333)) / 0.30;
	ALBEDO = mix(iron, rust, old * 0.55) * (0.5 + g * 1.4) * tone * tone;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(NORMAL + vec3((g - 0.35) * 0.35, (g - 0.35) * 0.2, 0.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.45, 0.62, 0.82) * f * 0.12 * dim + ALBEDO * vec3(0.05, 0.07, 0.10);
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.1) / 1.1, 0.0, 1.0);
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 14.0) * 1.1 + pow(clamp(dot(NORMAL, h), 0.0, 1.0), 70.0) * 2.0;
	DIFFUSE_LIGHT += (d + s) * ATTENUATION * LIGHT_COLOR / PI;
}
