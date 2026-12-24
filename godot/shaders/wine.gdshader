shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Red wine by moonlight: nearly black in the deep, ruby where it is thin, with a bright edge where it meets the air.
// COLOR.r: 1 on the surface, 0 on the cut through it. COLOR.g: 1 where the point moves with the surface.
#include "lit.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.185, 0.03, 0.07);
uniform vec3 ruby : source_color = vec3(0.47, 0.06, 0.115);
uniform vec3 rim : source_color = vec3(0.98, 0.56, 0.56);
uniform vec3 sheen : source_color = vec3(0.60, 0.70, 0.84);
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform float unrest = 0.0; // 0 at rest, 1 when it has just been disturbed

varying vec3 world;

float wave(vec2 p) {
	return sin(p.x * 1.7 + TIME * 1.1) * 0.5 + sin(p.x * 3.1 - TIME * 1.6 + p.y * 1.3) * 0.3 + sin(p.y * 2.3 + TIME * 0.8) * 0.2;
}

void vertex() {
	VERTEX.y += wave(VERTEX.xz) * (0.014 + 0.02 * unrest) * COLOR.g;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c;
	if (COLOR.r > 0.5) {
		vec2 p = world.xz;
		vec2 slope = (texture(ripple, p * 0.13 + vec2(TIME * 0.011, TIME * 0.007)).rg + texture(ripple, p * 0.31 - vec2(TIME * 0.016, TIME * 0.02)).rg - 1.0);
		vec3 n = normalize(vec3(slope.x * 0.5, 1.0, slope.y * 0.5));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float glint = smoothstep(0.30, 0.52, slope.x + slope.y * 0.6);
		c = mix(ruby, deep, 0.30);
		EMISSION = c * 0.42 + sheen * (0.03 + f * 0.05 + glint * 0.13) * smoothstep(-4.4, -0.3, world.z);
		ROUGHNESS = 0.22;
		SPECULAR = 0.5;
	} else {
		float d = UV.y;
		float t = 1.0 - exp(-d * 0.42);
		float cloud = texture(ripple, vec2(world.x * 0.05 + TIME * 0.004, world.y * 0.07)).r;
		c = mix(ruby, deep, clamp(t + (cloud - 0.5) * 0.1 * t, 0.0, 1.0));
		float edge = smoothstep(0.075, 0.045, d);
		c = mix(c, rim, edge * 0.75);
		EMISSION = c * mix(0.5, 0.42, t);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
	ALBEDO = c;
}

void light() {
	float mask = 1.0;
	bool lamp = !LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b;
	if (lamp) mask = lit_at(world + vec3(0.0, 0.35, 0.0));
	float d = clamp((dot(NORMAL, LIGHT) + 0.15) / 1.15, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 90.0) * ATTENUATION * LIGHT_COLOR * mask * SPECULAR_AMOUNT * (lamp ? 1.2 : 0.4);
}
