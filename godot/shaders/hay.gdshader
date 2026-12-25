shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The hay itself. COLOR.r: 0 the cut, 1 the walls of a hollow, 2 the outside, 3 the back of a hollow. UV is the place in the
// picture plane before the stack was rounded off.
#include "lit.gdshaderinc"
#include "stack.gdshaderinc"
#include "paint.gdshaderinc"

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
	float air = 0.0; // how near the outside is
	vec2 outward = vec2(0.0);
	float tuck = 0.0; // the edge between loose and packed
	float lip = 0.0; // the mouth of a hollow
	float bowl = 0.0;
	if (kind == 0) {
		air = rim_at(at + stray * 0.7);
		outward = vec2(rim_at(at + vec2(0.3, 0.0)) - rim_at(at - vec2(0.3, 0.0)), rim_at(at + vec2(0.0, 0.3)) - rim_at(at - vec2(0.0, 0.3)));
		at += stray;
		vec4 a = around(at);
		if (a.r < 0.5) discard;
		t = tile_of(at);
		tuck = 1.0 - abs(2.0 * a.g - 1.0);
		lip = smoothstep(0.80, 0.52, a.r + (l.b - 0.5) * 0.5) * (1.0 - smoothstep(0.02, 0.2, a.a));
	} else if (kind == 3) {
		vec4 a = around(at + stray * 0.6);
		if (a.a > 0.5) discard;
		bowl = smoothstep(0.0, 0.6, a.r); // the back is round, like the bottom of a nest
		vec2 r = vec2(around(at + vec2(0.2, 0.0)).r - around(at - vec2(0.2, 0.0)).r, around(at + vec2(0.0, 0.2)).r - around(at - vec2(0.0, 0.2)).r);
		n = normalize(n - vec3(r * 1.6, 0.0));
		t = vec4(1.0, 0.45, 0.0, 0.0);
	} else {
		t = tile_of(at - n.xy * 0.3 + stray * 0.5);
	}
	// from here on it is painted: washes instead of straw by the thousand
	p = vec4(0.5, 0.5, wash(uv * 0.9), 0.42 + 0.12 * step(0.5, wash(uv * vec2(0.9, 2.6) + 5.0)));
	l = vec4(0.5, 0.5, wash(uv * 1.7 + 3.0), 0.60 + 0.22 * step(0.5, wash(uv * vec2(1.6, 2.4) + 8.0)));
	float loose = kind == 1 ? max(t.g, 0.4) : t.g; // the lining
	float upset = min(t.b * 1.8, 1.0); // combed hay is loose inside, and shows nothing outside
	float w = kind == 2 ? clamp((upset * 1.5 - (1.0 - l.b) * 0.6) * 2.4, 0.0, 1.0) : loose;
	vec4 h = mix(p, l, w);
	float light = mix(0.30 + p.a * 0.95, 0.10 + l.a * 1.25, w);
	// packed hay has a few long strokes along its layers; loose hay has short ones every way, so that it is seen at once
	float pen = strokes(vec2(uv.y * 0.36 + (wash(uv * 0.6) - 0.5) * 0.35, uv.x * 0.8)) * 0.6 * (1.0 - w);
	pen = max(pen, max(strokes(vec2(uv.x + uv.y, uv.y - uv.x) * 0.75), strokes(vec2(uv.x - uv.y * 0.8, uv.x * 0.8 + uv.y) * 0.8 + 4.0)) * w);
	vec3 c = mix(packed_c, loose_c, w);
	float swell = 0.0; // of a layer: 1 on top, -1 underneath
	if (kind != 2) {
		// It was brought in load by load. Every load settled into a layer of its own, and sagged under the ones above it.
		float mid = (world.x - middle.x) / (tiles_size.x * 0.5);
		float high = clamp((world.y - middle.y) / 9.0, 0.0, 1.0);
		float sag = (sin(world.x * 0.55 + 1.0) * 0.20 + sin(world.x * 1.7 + world.y * 0.6) * 0.07) + mid * mid * mix(0.25, 1.5, high);
		float y = (world.y + sag + (p.b - 0.5) * 0.16) * 1.12;
		float id = floor(y);
		float in_it = fract(y);
		float load_ = fract(sin(id * 91.7) * 4375.5);
		float crack = smoothstep(0.20, 0.0, in_it) * (0.55 + 0.45 * fract(load_ * 7.7)); // the shadow under the load above
		float lid = smoothstep(0.10, 0.0, 1.0 - in_it);
		swell = (in_it - 0.45) * 1.5 * (1.0 - w);
		vec3 tint = mix(vec3(0.80, 0.84, 0.86), vec3(1.22, 1.13, 0.94), load_);
		tint *= 0.86 + 0.28 * in_it;
		tint *= (1.0 - 0.50 * max(crack, lid * 0.7));
		// the heart of it is brown and damp, and so is the foot, where it draws water
		float deep = 1.0 - smoothstep(0.10, 0.95, length(vec2(mid * 1.15, (world.y - middle.y - 2.0) / 6.2)) + (l.b - 0.5) * 0.10);
		float foot = smoothstep(1.2, 0.0, world.y - middle.y + (p.b - 0.5) * 0.9);
		tint *= mix(vec3(1.0), vec3(0.50, 0.44, 0.40), clamp(deep * 0.85 + foot * 0.75, 0.0, 1.0));
		c *= mix(tint, vec3(1.06), w);
	}
	if (kind == 0) {
		// loose hay is stuffed into a hole, and the hole has an edge
		c *= 1.0 - 0.42 * smoothstep(0.35, 1.0, tuck);
		// straw ends stand round a hollow
		c = mix(c, mix(packed_c, loose_c, 0.45) * (0.40 + 0.85 * l.a), lip * 0.9 * (1.0 - w));
		// the edge: a thin grey skin, the lit ends of the straw behind it, and the shade under the brow
		float rough = (p.b - 0.5) * 0.34 + (l.b - 0.5) * 0.22;
		float whole = 1.0 - smoothstep(0.12, 0.42, upset); // nobody has touched it
		float up = smoothstep(0.0, 0.35, outward.y);
		c *= 1.0 - 0.45 * smoothstep(0.03, 0.17, air + rough * 0.4) * (1.0 - smoothstep(0.22, 0.38, air + rough)) * (0.35 + 0.65 * up) * (1.0 - w);
		float ends = smoothstep(0.30, 0.44, air + rough);
		c = mix(c, mix(packed_c, loose_c, 0.20) * (0.35 + 1.0 * p.a), ends * (0.7 - 0.4 * w));
		c = mix(c, mix(crust_c, packed_c, 0.35) * (0.7 + 0.6 * p.b), smoothstep(0.46, 0.60, air + rough) * whole * 0.8);
		c = mix(c, loose_c * (0.4 + 0.8 * l.a), smoothstep(0.20, 0.42, air + rough) * (1.0 - whole) * 0.8);
	} else if (kind == 2) {
		c = mix(c, crust_c * (0.8 + 0.4 * p.b), (1.0 - smoothstep(0.12, 0.42, upset)) * 0.92);
	}
	float broad = sin(world.x * 1.3 + world.y * 0.7) * sin(world.y * 1.9 - world.x * 0.4 + world.z);
	c *= light * (1.0 + (kind == 2 ? 0.16 : 0.09) * broad);
	if (kind == 2) c *= mix(0.62, 1.08, smoothstep(0.0, 6.0, world.y - middle.y + (p.b - 0.5) * 1.5)); // rain washes the top pale
	if (kind == 3) c *= 0.30 + 0.55 * bowl;
	c = ink_colour(c) * 1.1;
	c = mix(c, c * vec3(0.42, 0.32, 0.26), pen * 0.70);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec2 bump = (h.rg * 2.0 - 1.0) * 0.12;
	if (kind == 0) n = normalize(n + vec3(outward * 2.6 * smoothstep(0.04, 0.45, air), 0.0) + vec3(0.0, swell * 0.55, 0.0)); // it rounds over
	vec3 wn = normalize(n + u_dir * bump.x + v_dir * bump.y);
	if (!FRONT_FACING && flat_on) wn = -wn;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float back = clamp(-world.z / HOLLOW, 0.0, 1.0);
	if (kind == 0) {
		EMISSION = c * room_light * 0.24;
	} else if (kind == 1 || kind == 3) {
		AO = mix(0.85, 0.42, back);
		AO_LIGHT_AFFECT = 0.7;
		// a nest: light on the straw at the mouth and on the bed, dark at the bottom
		EMISSION = c * room_light * (0.24 + 0.42 * max(n.y, 0.0)) * mix(1.15, 0.45, back) * (kind == 3 ? 0.18 + 0.75 * bowl : 1.0);
	} else {
		EMISSION = c * room_light * 0.06;
	}
	lit_here = kind == 2 ? 1.0 : lit_at(world + n * 0.42);
}

void light() {
	float mask = 1.0;
	if (!LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b) mask = lit_here;
	float d = clamp((dot(NORMAL, LIGHT) + 0.2) / 1.2, 0.0, 1.0);
	d = lit_step(d);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mask;
}
