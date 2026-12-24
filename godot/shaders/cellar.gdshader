shader_type spatial;
render_mode cull_back, specular_disabled;
// The cellar: courses of stone on the walls, flags on the floor. COLOR.r: 0 wall, 1 floor, 2 (0.5) single dressed stones.
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone : source_color = vec3(0.295, 0.335, 0.39);
uniform vec3 stone_dark : source_color = vec3(0.19, 0.22, 0.27);

varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 a = abs(world_normal);
	vec2 p = a.y > 0.6 ? world.xz : a.x > a.z ? world.zy : world.xy;
	float r = dot(texture(rock_color, p * 0.17).rgb, vec3(0.333)) * 0.6 + dot(texture(rock_color, p * 0.45).rgb, vec3(0.333)) * 0.4;
	float shade = COLOR.g, mortar = 0.0;
	if (COLOR.r < 0.25 || COLOR.r > 0.75) {
		vec2 size = COLOR.r > 0.75 ? vec2(2.3, 1.7) : vec2(2.7, 1.25);
		float row = floor(p.y / size.y);
		float x = p.x / size.x + hash(vec2(row, 3.0)) * 3.0;
		vec2 f = vec2(fract(x), fract(p.y / size.y));
		shade = hash(vec2(floor(x), row));
		vec2 e = min(f, 1.0 - f) * size + (r - 0.3) * 0.05;
		mortar = 1.0 - smoothstep(0.02, 0.10, min(e.x, e.y));
	}
	vec3 c = mix(stone_dark, stone, 0.25 + shade * 0.5) * (0.45 + r * 1.9);
	c = mix(c, c * 0.55, mortar);
	// damp creeps up from the floor
	if (COLOR.r < 0.25) c *= mix(0.62, 1.0, smoothstep(-6.2, -2.5, world.y + sin(world.x * 0.8) * 0.6));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * vec3(0.07, 0.10, 0.16) * (0.6 + 0.4 * world_normal.y);
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
