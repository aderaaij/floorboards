// The haystack as the rules see it, one texel for each tile and a border of one all round.
// r: hay 1, board 0.9, open 0. g: loose. b: how disturbed it looks. a: open and outside the stack.
uniform sampler2D tiles : filter_linear, repeat_disable;
uniform sampler2D rim : filter_linear, repeat_disable; // how much of what lies about a place is open air: half at the edge, and no steps in it
uniform vec2 tiles_size = vec2(17.0, 11.0);
uniform vec2 middle = vec2(7.5, -2.0); // where the stack stands: its middle, and the ground
uniform vec3 packed_c : source_color = vec3(0.45, 0.405, 0.30);
uniform vec3 loose_c : source_color = vec3(0.87, 0.785, 0.53);
uniform vec3 crust_c : source_color = vec3(0.375, 0.392, 0.385); // what a summer of rain does to the outside
uniform vec3 room_light = vec3(0.42, 0.55, 0.74);

const float HOLLOW = 2.0; // how far the hollows go back
const float DEEP = 5.4; // how far the stack does

vec4 around(vec2 p) {
	return texture(tiles, (vec2(p.x, 7.0 - p.y) + 1.0) / tiles_size);
}
float rim_at(vec2 p) {
	return texture(rim, (vec2(p.x, 7.0 - p.y) + 1.0) / tiles_size).r;
}
vec4 tile_of(vec2 p) {
	ivec2 t = clamp(ivec2(floor(vec2(p.x, 7.0 - p.y))) + 1, ivec2(0), ivec2(tiles_size) - 1);
	return texelFetch(tiles, t, 0);
}
// The stack is rounded off towards the back. HayStack.shrink is the same.
float shrink(float z) {
	float t = clamp((-z - HOLLOW) / (DEEP - HOLLOW), 0.0, 1.0);
	return sqrt(max(0.0, 1.0 - pow(t, 2.4)));
}
