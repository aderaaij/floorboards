shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The hay itself. COLOR.r: 0 the cut, 1 the walls of a hollow, 2 the outside, 3 the back of a hollow. UV is the place in the
// picture plane before the stack was rounded off.
#include "lit.gdshaderinc"
#include "stack.gdshaderinc"

uniform sampler2D packed_tex : filter_linear_mipmap_anisotropic, repeat_enable; // rg normal, b height, a how light
uniform sampler2D loose_tex : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;
varying vec3 world_normal;
varying float lit_here;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	int kind = int(COLOR.r * 4.0 + 0.5);
	vec3 n = normalize(world_normal);
	bool flat_on = kind == 0 || kind == 3;
	bool front_on = kind == 2 && n.z > 0.62;
	vec2 at = flat_on ? world.xy : UV;
	// how the straw runs: along the layers inside, down the slope outside
	vec2 uv = flat_on ? world.xy : abs(n.y) > 0.62 ? world.xz : kind == 2 ? world.yz : world.zy;
	vec3 u_dir = flat_on || abs(n.y) > 0.62 ? vec3(1, 0, 0) : kind == 2 ? vec3(0, 1, 0) : vec3(0, 0, 1);
	vec3 v_dir = flat_on ? vec3(0, 1, 0) : abs(n.y) > 0.62 || kind == 2 ? vec3(0, 0, 1) : vec3(0, 1, 0);
	if (front_on) { // the rim of the back, hanging down
		uv = world.yx;
		u_dir = vec3(0, 1, 0);
		v_dir = vec3(1, 0, 0);
	}
	vec4 p = texture(packed_tex, uv / 4.3);
	vec4 l = texture(loose_tex, uv / 3.6);
	vec2 stray = (l.rg - 0.5) * 0.34 + (p.rg - 0.5) * vec2(0.2, 0.08);
	vec4 t;
	float out_here = 0.0;
	if (kind == 0) {
		at += stray;
		vec4 a = around(at);
		if (a.r < 0.5) discard;
		out_here = a.a;
		t = tile_of(at);
	} else if (kind == 3) {
		if (around(at + stray * 0.6).a > 0.5) discard;
		t = vec4(1.0, 0.0, 0.0, 0.0);
	} else {
		t = tile_of(at - n.xy * 0.3 + stray * 0.5);
		out_here = kind == 2 ? 1.0 : 0.0;
	}
	float loose = t.g;
	float upset = min(t.b * 1.8, 1.0); // combed hay is loose inside, and shows nothing outside
	float w = kind == 2 ? clamp((upset * 1.5 - (1.0 - l.b) * 0.6) * 2.4, 0.0, 1.0) : loose;
	vec4 h = mix(p, l, w);
	float light = mix(0.30 + p.a * 0.95, 0.10 + l.a * 1.25, w);
	vec3 c = mix(packed_c, loose_c, w);
	if (kind != 2) {
		// It was brought in load by load, and every load settled into a layer of its own.
		float warp = sin(world.x * 0.55 + 1.0) * 0.16 + sin(world.x * 1.7) * 0.05 - pow((world.x - middle.x) * 0.11, 2.0) + (p.b - 0.5) * 0.20;
		float y = (world.y + warp) * 1.35;
		float id = floor(y);
		float load_ = fract(sin(id * 91.7) * 4375.5);
		float seam = smoothstep(0.16, 0.0, abs(fract(y) - 0.5) - 0.36) ;
		vec3 tint = mix(vec3(0.86, 0.90, 0.92), vec3(1.09, 1.04, 0.92), load_);
		// the heart of it is brown and damp, and so is the foot, where it draws water
		float deep = 1.0 - smoothstep(0.15, 1.0, length(vec2((world.x - middle.x) / (tiles_size.x * 0.42), (world.y - middle.y - 1.5) / 7.0)));
		float foot = smoothstep(1.1, 0.0, world.y - middle.y + (p.b - 0.5) * 0.8);
		tint *= mix(vec3(1.0), vec3(0.70, 0.66, 0.62), clamp(deep * 0.75 + foot * 0.7, 0.0, 1.0));
		tint *= 0.80 + 0.20 * seam;
		c *= mix(tint, vec3(1.06), w);
	}
	// the grey skin, wherever nobody has touched it
	float skin = kind == 2 ? 1.0 : smoothstep(0.17, 0.33, out_here + (p.b - 0.5) * 0.16 + (l.b - 0.5) * 0.14 + (p.a - 0.4) * 0.12);
	skin *= 1.0 - smoothstep(0.12, 0.42, upset);
	c = mix(c, crust_c * (0.8 + 0.4 * p.b), skin * 0.92);
	float broad = sin(world.x * 1.3 + world.y * 0.7) * sin(world.y * 1.9 - world.x * 0.4 + world.z);
	c *= light * (1.0 + (kind == 2 ? 0.16 : 0.09) * broad);
	if (kind == 2) c *= mix(0.62, 1.08, smoothstep(0.0, 6.0, world.y - middle.y + (p.b - 0.5) * 1.5)); // rain washes the top pale
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec2 bump = (h.rg * 2.0 - 1.0) * mix(0.75, 1.25, w);
	vec3 wn = normalize(n + u_dir * bump.x + v_dir * bump.y);
	if (!FRONT_FACING && flat_on) wn = -wn;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float back = clamp(-world.z / HOLLOW, 0.0, 1.0);
	if (kind == 0) {
		EMISSION = c * room_light * 0.24;
	} else if (kind == 1 || kind == 3) {
		AO = mix(0.7, 0.3, back);
		AO_LIGHT_AFFECT = 0.7;
		EMISSION = c * room_light * (0.20 + 0.34 * max(n.y, 0.0)) * mix(1.0, 0.42, back);
	} else {
		EMISSION = c * room_light * 0.06;
	}
	lit_here = kind == 2 ? 1.0 : lit_at(world + n * 0.42);
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
