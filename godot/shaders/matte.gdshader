shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Everything built or alive: flat colour per vertex or a palette texture, with an optional cool rim.
#include "lit.gdshaderinc"
#include "paint.gdshaderinc"

uniform sampler2D palette : source_color, filter_nearest, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float recolour = 0.0; // 1: keep only how light the palette is, and take the colour from tint
uniform int mask_mode = 1; // 0: any light, 1: only where the soldier looks, 2: by "exposed"
uniform float exposed = 0.0;
uniform vec4 rim : source_color = vec4(0.55, 0.78, 0.95, 0.0);
uniform float beam = 0.0; // 1 while he searches in the well, see earth.gdshader
uniform vec4 glow : source_color = vec4(0.0);
uniform float front = 10.0; // the cut: what lies behind it, below ground, sits in the dark of a room
uniform float sky_y = 0.0; // above this everything is in the open, and any light reaches it
uniform float cut_z = 10.0; // hides what stands in front of the cut

uniform float sway = 0.0; // trees and bushes: how far the top moves in the wind
uniform float tall = 1.0; // the height of the model, for the sway

uniform vec4 head = vec4(0.0); // the middle of a head, in the world, and 1: it is lit as one ball
varying vec3 ball;
varying vec3 own;
varying vec3 world;
varying vec3 world_normal;
varying float lit_here;

void vertex() {
	own = VERTEX;
	if (sway > 0.0) {
		vec3 root = MODEL_MATRIX[3].xyz;
		float high = max(VERTEX.y / tall, 0.0);
		float blow = sin(TIME * 1.1 + root.x * 0.35 + root.z * 0.2) * 0.6 + sin(TIME * 2.7 + root.x * 1.3) * 0.25 + 0.4;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(blow * sway * high * high, 0.0, 0.0);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	if (world.z > cut_z) discard;
	vec3 c = texture(palette, UV).rgb;
	if (recolour > 0.5) c = vec3(0.35 + dot(c, vec3(0.333)) * 0.9);
	c *= pow(COLOR.rgb, vec3(2.2)) * tint.rgb; // vertex colours arrive as they were written, not linear
	c = ink_colour(c) * (0.88 + 0.24 * wash((own.xy + own.zz) * vec2(3.2, 2.3)));
	ALBEDO = c;
	ROUGHNESS = rim.a > 0.0 ? 0.3 : 1.0;
	if (front < 5.0 && world.y < 0.0) {
		AO = mix(1.0, 0.28, clamp((front - world.z) * 1.1, 0.0, 1.0));
		AO_LIGHT_AFFECT = 0.5;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ball = head.w > 0.5 ? normalize(mix(world_normal, normalize(world - head.xyz), 0.85)) : world_normal;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim.rgb * rim.a * 0.25 * step(0.35, f) + glow.rgb * glow.a;
	if (front < 5.0 && world.y < 0.0) // the same light off the walls as the rooms get
		EMISSION += c * vec3(0.17, 0.22, 0.30) * clamp((front - world.z) * 0.8, 0.0, 1.0) * (0.6 + 0.4 * world_normal.y);
	lit_here = mask_mode == 0 ? 1.0 : mask_mode == 2 ? exposed : max(lit_at(world + world_normal * 0.35), smoothstep(-0.35, 0.0, world.y - sky_y));
	if (beam > 0.0 && world.y < 0.0) EMISSION += c * vec3(1.35, 0.78, 0.30) * beam * smoothstep(0.42, 0.50, mask_mode == 1 ? lit_at(world + world_normal * 0.35) : lit_here) * (world_normal.y > 0.1 ? 1.1 : 0.55);
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	vec3 n = head.w > 0.5 ? normalize((VIEW_MATRIX * vec4(ball, 0.0)).xyz) : NORMAL;
	float d = clamp((dot(n, LIGHT) + 0.25) / 1.25, 0.0, 1.0);
	d = lit_step(d);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
