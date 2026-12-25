shader_type spatial;
render_mode cull_back;
// The cellar: rough courses of stone with old lime over them, flags on the floor, and the light of the windows on both.
// COLOR.r: 0 wall, 1 floor, 0.5 single dressed stones, 0.25 stones of a wall that lies in shade. COLOR.g a shade.
#include "windows.gdshaderinc"
#include "paint.gdshaderinc"
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone : source_color = vec3(0.37, 0.395, 0.42);
uniform vec3 stone_warm : source_color = vec3(0.40, 0.375, 0.36);
uniform vec3 stone_dark : source_color = vec3(0.17, 0.195, 0.235);
uniform vec3 lime : source_color = vec3(0.46, 0.475, 0.485);
uniform vec3 moss : source_color = vec3(0.16, 0.225, 0.19);
uniform vec3 puddle = vec3(11.3, 1.5, 1.0); // x, z and how large the wet place under the tap is
uniform vec3 lantern = vec3(0.0, -100.0, 0.0); // the one in the room, for its light on wet stone

varying vec3 world;
varying vec3 world_normal;
varying float wet;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 a = abs(world_normal);
	bool on_floor = COLOR.r > 0.75;
	bool wall = COLOR.r < 0.4;
	vec2 p = a.y > 0.6 ? world.xz : a.x > a.z ? world.zy : world.xy;
	float r = 0.24 + 0.16 * wash(p * 1.1) + 0.06 * wash(p * 3.7);
	float shade = COLOR.g, mortar = 0.0, bevel = 0.0;
	float broad = soft_noise(p * 0.16 + 3.7) * 0.65 + soft_noise(p * 0.5) * 0.35;
	if (wall || on_floor) {
		// courses of different heights: two low ones and a high one
		vec2 size = on_floor ? vec2(2.1, 1.6) : vec2(2.05, 1.05);
		float y = p.y / size.y;
		if (!on_floor) y += 0.22 * sin(y * 2.1);
		float row = floor(y);
		float x = p.x / size.x * (0.8 + 0.5 * hash(vec2(row, 9.0))) + hash(vec2(row, 3.0)) * 3.0;
		x += 0.13 * sin(x * 2.7 + row);
		vec2 f = vec2(fract(x), fract(y));
		shade = hash(vec2(floor(x), row));
		vec2 e = min(f, 1.0 - f) * size + (r - 0.3) * 0.10;
		float d = min(e.x, e.y);
		mortar = 1.0 - smoothstep(0.015, 0.09, d);
		bevel = (smoothstep(0.0, 0.16, (1.0 - f.y) * size.y) - 1.0) * 0.5 + (1.0 - smoothstep(0.0, 0.16, f.y * size.y)) * 0.5;
	}
	vec3 body = mix(stone, stone_warm, smoothstep(0.45, 0.9, hash(vec2(shade * 57.0, 4.0))));
	vec3 c = mix(stone_dark, body, 0.30 + shade * 0.62) * (0.42 + r * 1.75);
	c = mix(c, c * (on_floor ? 0.35 : 0.5), mortar * 0.9);
	c *= 1.0 - bevel * 0.35;
	if (wall) {
		// lime that has come off in places, and is dirty where it has not
		float coat = smoothstep(0.50, 0.60, broad + (r - 0.3) * 0.35 + 0.10 * smoothstep(-3.0, 6.0, world.y));
		vec3 plaster = lime * (0.55 + r * 0.95) * (0.72 + 0.4 * soft_noise(p * vec2(1.3, 0.3)));
		c = mix(c, plaster, coat * 0.75);
		float edge = coat * (1.0 - coat) * 4.0;
		c *= 1.0 - edge * 0.35;
		// damp creeps up from the floor
		float damp = 1.0 - smoothstep(-6.4, -2.2, world.y + sin(world.x * 0.8) * 0.6 + broad * 2.2);
		c = mix(c, moss * (0.4 + r * 1.6), damp * 0.6);
		c *= mix(1.0, 0.55, damp);
		c *= mix(1.0, 0.62, smoothstep(8.0, 14.0, world.y)); // the vault keeps its dark
		if (COLOR.r > 0.1) c *= 0.55;
	}
	// darker towards the ends of the room
	c *= mix(1.0, 0.55, smoothstep(13.0, 25.0, abs(world.x - 4.5)));
	c *= mix(1.0, 0.12, max(smoothstep(24.0, 52.0, abs(world.x - 4.5)), smoothstep(2.0, 15.0, world.z)));

	wet = 0.0;
	vec3 shine = vec3(0.0);
	vec3 n = NORMAL;
	if (on_floor) {
		vec2 q = (world.xz - puddle.xy) / (vec2(2.9, 1.5) * puddle.z);
		float pool = smoothstep(1.05, 0.72, length(q) + (broad - 0.5) * 0.9);
		wet = max(pool, smoothstep(0.52, 0.72, broad) * 0.42 * (1.0 - mortar * 0.5));
		c *= mix(1.0, 0.42, wet);
		c = mix(c, vec3(0.055, 0.008, 0.016), pool * 0.75);
		vec3 bend = vec3(soft_noise(world.xz * 3.0 + TIME * 0.05) - 0.5, 0.0, soft_noise(world.xz * 2.4 + 9.0) - 0.5) * mix(0.22, 0.03, pool);
		vec3 wn = normalize(vec3(0.0, 1.0, 0.0) + bend);
		vec3 eye = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz;
		vec3 back = reflect(normalize(eye), wn);
		if (back.z < 0.0) { // what stands on the far wall, upside down
			vec3 hit = world + back * ((W_WALL - world.z) / back.z);
			float free = past_barrel(world, back);
			float grey = 0.35 + 0.65 * smoothstep(0.0, 9.0, hit.y);
			shine = MOONBEAM * (window_at(hit.xy, 0.5) * 0.85 + 0.03 * grey) * free;
			float g = length(hit.xy - vec2(rider.x, 10.3)) ;
			shine += LAMPBEAM * rider_power * (1.6 * exp(-g * g * 0.35) + 0.25 * exp(-g * 0.4)) * free;
			vec3 to = lantern - world;
			float off = length(cross(normalize(to), back));
			shine += LAMPBEAM * exp(-off * off * 90.0) * step(0.0, dot(to, back)) * 2.2;
		}
		float f = 0.10 + 0.9 * pow(1.0 - clamp(dot(-normalize(eye), wn), 0.0, 1.0), 3.0);
		shine *= f * wet;
		n = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + bend * 1.5 * wet), 0.0)).xyz);
	}
	vec3 beam = MOONBEAM * moon_through(world) * 0.95 + LAMPBEAM * lamp_through(world) * 2.6;
	float toward = on_floor ? 1.0 : clamp(world_normal.y + 0.35, 0.0, 1.0);
	c = ink_colour(c) * (1.0 - 0.55 * smoothstep(0.35, 0.9, mortar));
	NORMAL = n;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * vec3(0.075, 0.10, 0.145) * (0.6 + 0.4 * world_normal.y) + c * beam * toward + shine;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	d = lit_step(d);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	DIFFUSE_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 40.0) * ATTENUATION * LIGHT_COLOR * wet * 1.2;
}
