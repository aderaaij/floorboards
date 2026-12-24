// What the soldier can see, as a volume. The lantern only warms what is in it, so light and rules always agree.
uniform sampler3D lit_a : filter_linear, repeat_disable;
uniform sampler3D lit_b : filter_linear, repeat_disable;
uniform float lit_mix = 1.0;
uniform vec3 lit_size = vec3(40.0, 22.0, 5.0); // the tiles of the place

vec3 tile_uv(vec3 world) {
	return vec3(world.x, 7.0 - world.y, -world.z) / lit_size;
}
float lit_at(vec3 world) {
	vec3 uv = tile_uv(world);
	return smoothstep(0.12, 0.6, mix(texture(lit_a, uv).r, texture(lit_b, uv).r, lit_mix));
}
