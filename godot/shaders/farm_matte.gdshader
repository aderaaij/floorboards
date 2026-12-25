shader_type spatial;
render_mode cull_disabled, specular_disabled;
// matte.gdshader in the light of the farmhouse: for whoever is in the kitchen, and for those under it. The names of what it
// is given are the same, so that a figure can change from the one to the other.
#include "farm.gdshaderinc"
uniform sampler2D palette : source_color, filter_nearest, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float recolour = 0.0;
uniform vec4 rim : source_color = vec4(0.55, 0.78, 0.95, 0.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 head = vec4(0.0); // the middle of a head, in the world, and 1: it is lit as one ball, and gets no small shadows
varying vec3 world;
varying vec3 world_normal;
varying vec3 ball;
varying vec3 own;

void vertex() {
	own = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = texture(palette, UV).rgb;
	if (recolour > 0.5) c = vec3(0.35 + dot(c, vec3(0.333)) * 0.9);
	c = ink_colour(c * pow(COLOR.rgb, vec3(2.2)) * tint.rgb);
	c *= 0.90 + 0.20 * wash((own.xy + own.zz) * vec2(16.0, 11.0));
	ALBEDO = c;
	vec3 n = FRONT_FACING ? normalize(world_normal) : -normalize(world_normal);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ball = head.w > 0.5 ? normalize(mix(n, normalize(world - head.xyz), 0.85)) : n;
	bool below = world.y < -0.03;
	ROUGHNESS = below ? 0.6 : 0.3; // farm_ink knows people by it
	vec3 e = around(world, vec3(0.0, 0.35, 0.8)) * (below ? 2.3 : 1.35);
	e += lamp_colour() * 1.5 * smoothstep(0.06, 0.08, through(world + n * 0.01));
	if (below) e += vec3(0.05, 0.10, 0.19) * smoothstep(0.30, 0.34, n.y);
	EMISSION = c * e + glow.rgb * glow.a;
}

void light() {
	bool warm = LIGHT_COLOR.r > LIGHT_COLOR.b;
	float mask = warm && world.y < -0.03 ? 0.0 : 1.0; // it comes through the cracks, or not at all
	float falls = ATTENUATION;
	vec3 n = NORMAL;
	if (head.w > 0.5) {
		n = normalize((VIEW_MATRIX * vec4(ball, 0.0)).xyz);
		if (warm) { // the lamp as it is, but without what a brow or a lock of hair would throw
			float far = length(lamp - world);
			falls = pow(max(1.0 - pow(far / 15.0, 4.0), 0.0), 2.0) * pow(max(far, 0.0001), -0.75);
		}
	}
	float d = lit_step(clamp((dot(n, LIGHT) + 0.2) / 1.2, 0.0, 1.0));
	DIFFUSE_LIGHT += d * falls * LIGHT_COLOR / PI * mask;
}
