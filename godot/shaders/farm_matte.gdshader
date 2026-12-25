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
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = texture(palette, UV).rgb;
	if (recolour > 0.5) c = vec3(0.35 + dot(c, vec3(0.333)) * 0.9);
	c *= pow(COLOR.rgb, vec3(2.2)) * tint.rgb;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec3 n = FRONT_FACING ? world_normal : -world_normal;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	bool below = world.y < -0.03;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 e = around(world, n) * (below ? 1.45 : 1.25);
	float t = through(world + n * 0.01);
	if (t > 0.0) e += lamp_colour() * t * 1.7 * clamp(dot(n, normalize(lamp - world)) * 0.7 + 0.5, 0.0, 1.0);
	EMISSION = c * e + rim.rgb * rim.a * f * (below ? 0.45 : 0.7) + glow.rgb * glow.a;
}

void light() {
	bool warm = LIGHT_COLOR.r > LIGHT_COLOR.b;
	float mask = warm && world.y < -0.03 ? 0.0 : 1.0; // it comes through the cracks, or not at all
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
