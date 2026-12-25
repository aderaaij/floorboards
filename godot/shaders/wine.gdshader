shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Red wine by moonlight: nearly black in the deep, ruby where it is thin, with a bright skin where it meets the air. Light
// wavers in the upper part, and bubbles rise where somebody has been at it.
// COLOR.r: 1 on the surface, 0 on the cut through it. COLOR.g: 1 where the point moves with the surface.
#include "lit.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.155, 0.022, 0.065);
uniform vec3 ruby : source_color = vec3(0.56, 0.055, 0.115);
uniform vec3 glow : source_color = vec3(0.86, 0.17, 0.20);
uniform vec3 rim : source_color = vec3(1.0, 0.62, 0.60);
uniform vec3 sheen : source_color = vec3(0.60, 0.70, 0.84);
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform float unrest = 0.0; // 0 at rest, 1 when it has just been disturbed
uniform float fizz = 0.0; // bubbles, 0 to 1
uniform float fizz_x = 4.5; // where they come from
uniform float room = 1.0; // how light it is

varying vec3 world;

float wave(vec2 p) {
	return sin(p.x * 1.7 + TIME * 1.1) * 0.5 + sin(p.x * 3.1 - TIME * 1.6 + p.y * 1.3) * 0.3 + sin(p.y * 2.3 + TIME * 0.8) * 0.2;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// The net of light that a moving surface throws into the depth.
float net(vec2 p, float t) {
	vec2 a = texture(ripple, p * 0.085 + vec2(t * 0.010, t * 0.006)).rg;
	vec2 b = texture(ripple, p * 0.105 - vec2(t * 0.008, t * 0.011) + 0.4).rg;
	float d = abs(a.x - b.x) + abs(a.y - b.y) * 0.6;
	return pow(clamp(1.0 - d * 3.4, 0.0, 1.0), 5.0);
}

// Rising rings, one layer of them: x how bright, y how dark.
float bubbles(vec2 p, float size, float speed, float many) {
	vec2 q = vec2(p.x + sin(p.y * 2.3 + TIME) * 0.05, p.y - TIME * speed) / size;
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float r = hash(id + size * 31.0);
	if (r > many) return 0.0;
	f -= (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.5;
	float wide = 0.10 + 0.16 * hash(id + 1.3);
	float d = length(f) / wide;
	return smoothstep(1.0, 0.86, d) * (0.22 + 0.7 * smoothstep(0.55, 0.95, d)) + smoothstep(0.38, 0.12, length(f / wide - vec2(-0.34, 0.36)));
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
		float open = smoothstep(2.9, 1.1, abs(p.x - 4.5)); // the hatch lies in it upside down
		c = mix(ruby, deep, 0.42 - 0.2 * open);
		EMISSION = (c * 0.40 + sheen * (0.02 + f * 0.05 + glint * 0.16 + open * (0.05 + 0.10 * f)) * smoothstep(-4.4, -0.3, world.z)) * room;
		ROUGHNESS = 0.22;
		SPECULAR = 0.5;
	} else {
		float d = UV.y;
		float t = 1.0 - exp(-d * 0.36);
		float cloud = texture(ripple, vec2(world.x * 0.05 + TIME * 0.004, world.y * 0.07)).r;
		// the light comes in from the upper left, and loses itself on the way
		float side = smoothstep(10.0, -2.0, world.x + d * 0.55);
		c = mix(ruby, deep, clamp(t + (cloud - 0.5) * 0.16 * t - side * 0.16, 0.0, 1.0));
		c = mix(c, glow, exp(-d * 1.5) * 0.38);
		vec2 slant = vec2(world.x - (6.0 - world.y) * 0.42, world.y * 0.10);
		float shafts = smoothstep(0.50, 0.72, texture(ripple, slant * vec2(0.055, 0.05) + vec2(TIME * 0.003, 0.0)).r);
		float light = net(world.xy * vec2(0.8, 1.5), TIME) * exp(-d * 0.62) * smoothstep(0.05, 0.35, d);
		light = smoothstep(0.10, 0.16, light) * 0.42; // drawn, with an edge
		c += glow * (light * 0.24 + shafts * exp(-d * 0.33) * 0.13 * smoothstep(0.0, 0.8, d));
		if (fizz > 0.003) {
			float near = exp(-pow((world.x - fizz_x) / 1.5, 2.0));
			float many = fizz * near * 0.45;
			float b = bubbles(world.xy, 0.34, 1.25, many * 0.7) + bubbles(world.xy + 5.3, 0.19, 0.85, many * 0.8) * 0.8 + bubbles(world.xy + 2.7, 0.11, 0.6, many) * 0.6;
			c = mix(c, rim, clamp(b, 0.0, 1.0) * 0.55 * smoothstep(0.02, 0.15, d));
		}
		// the skin: a bright line that swells a little, and the shadow under it
		float w = max(fwidth(d), 0.012);
		c = mix(c, deep * 0.8, smoothstep(0.17, 0.10, d) * 0.5);
		c = mix(c, rim, smoothstep(0.075 + w, 0.045, d) * 0.85);
		EMISSION = c * mix(0.56, 0.44, t) * room;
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
