// The light of the farmhouse. One lamp hangs over the table. In the kitchen it is an ordinary light with shadows. Under the
// floor only what falls through the cracks between the boards arrives, and that is worked out for every point: where the
// line to the lamp goes through the floor, whether there is a crack, how wide it is now, and whether somebody stands on it.
uniform vec3 lamp = vec3(7.5, 4.2, -2.6);
uniform float lamp_power = 1.0;
uniform float gaps[15]; // how wide each crack is, in boards. Number n lies left of board n
uniform vec4 shades[12]; // what lies or stands on the floor: x from, x to, z from, z to
uniform vec4 hole = vec4(-9.0, 0.0, 0.0, 0.0); // one crack is wide enough for a key: which, z from, z to, how wide there
uniform vec3 faces[3]; // of the three below: at rest no light falls on them
uniform float day = 0.0; // 1: the morning, grey and wet
uniform float door = 0.0; // how far it is open
uniform float bare = 0.0; // 1: the table is gone, and nothing spares the three below any more
uniform vec2 lifted = vec2(-9.0, 0.0); // the board that is up in the morning: its middle, and how much light falls through
uniform float mood = 0.0; // 1: he has stopped being friendly, and the colour goes out of the room

// Drawn like a film: a colour is either in the light or not.
vec3 ink_colour(vec3 c) { return max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.18), vec3(0.0)); }
float lit_step(float d) { return mix(0.22, 1.0, smoothstep(0.44, 0.47, d)); }

float dab(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float wash(vec2 p) { // a wash of paint: slow and uneven
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dab(i), dab(i + vec2(1.0, 0.0)), f.x), mix(dab(i + vec2(0.0, 1.0)), dab(i + vec2(1.0, 1.0)), f.x), f.y);
}
// The grain as somebody would put it down with a pen: a few long strokes that begin and end thin. x across the wood, y along it.
float strokes(vec2 p) {
	float all = 0.0;
	for (int k = 0; k < 2; k++) {
		float dense = k == 0 ? 5.5 : 9.0;
		float x = p.x * dense + (wash(vec2(p.x * 1.3, p.y * 1.1) + 7.0 * float(k)) - 0.5) * 0.9;
		float n = floor(x);
		float long_ = 1.3 + 1.6 * dab(vec2(n, 3.0 + float(k)));
		float y = p.y / long_ + dab(vec2(n, 11.0)) * 9.0;
		float there = step(k == 0 ? 0.30 : 0.62, dab(vec2(n, floor(y) + 40.0 * float(k))));
		float ends = fract(y);
		float wide = 0.075 * there * smoothstep(0.02, 0.35, ends) * smoothstep(0.98, 0.55, ends);
		float away = abs(fract(x) - 0.5);
		float soft = clamp(fwidth(x), 0.004, 0.5);
		all = max(all, (1.0 - smoothstep(wide, wide + soft, away)) * min(1.0, wide / soft * 1.6) * smoothstep(0.7, 0.25, soft));
	}
	return all;
}

const vec3 LAMP_WARM = vec3(1.0, 0.70, 0.36);
const vec3 LAMP_COLD = vec3(0.80, 0.78, 0.74);
const float DEEP = -5.2; // the back wall
const float UNDER = -0.09; // the underside of the floor

vec3 lamp_colour() { return mix(LAMP_WARM, LAMP_COLD, mood * 0.6); }

vec2 on_floor(vec3 p) { return lamp.xz + (p.xz - lamp.xz) * lamp.y / (lamp.y - p.y); }

// 1 where nothing stands between the lamp and this place on the floor.
float open_at(vec2 f) {
	float free = step(f.y, 0.02) * step(DEEP, f.y);
	for (int i = 0; i < 12; i++) {
		vec4 s = shades[i];
		if (s.y <= s.x) continue;
		vec2 a = smoothstep(vec2(s.x - 0.10, s.z - 0.10), vec2(s.x + 0.04, s.z + 0.04), f);
		vec2 b = smoothstep(vec2(s.y + 0.10, s.w + 0.10), vec2(s.y - 0.04, s.w - 0.04), f);
		free *= 1.0 - a.x * a.y * b.x * b.y;
	}
	return free;
}

float strength(vec3 p) {
	vec3 d = p - lamp;
	return lamp_power * 1.6 / (1.0 + dot(d, d) * 0.018);
}

// 1 where a crack is as wide as it gets when somebody steps beside it.
float parted(float gap) { return max(bare, smoothstep(0.058, 0.105, gap)); }

// Old boards do not lie straight: at rest the light comes through here and there, and thin. A step opens the whole crack.
float gap_at(float n, float z) {
	float there = step(abs(n - hole.x), 0.1) * smoothstep(hole.y, hole.y + 0.12, z) * smoothstep(hole.z, hole.z - 0.12, z);
	return max(gaps[int(clamp(n, 0.0, 14.0))], hole.w * there);
}

float width_at(float n, float z) {
	float gap = gap_at(n, z);
	float a = sin(n * 12.99 + z * 1.9) + 0.7 * sin(n * 7.3 + z * 4.3 + 1.0) + 0.4 * sin(n * 3.1 + z * 9.7);
	return gap * mix(0.62 * smoothstep(-0.25, 1.5, a), 1.0, parted(gap));
}

// 0 at the faces, as long as nobody steps there. Then a stripe across an eye is something that happens.
float spare(vec3 p, float gap) {
	float free = 1.0;
	for (int i = 0; i < 3; i++) free *= smoothstep(0.42, 0.80, length(p.xy - faces[i].xy));
	return mix(mix(0.08, 1.0, free), 1.0, parted(gap));
}

// How much lamplight reaches a point under the floor.
float through(vec3 p) {
	if (p.y > -0.05 || p.y < -1.40 || p.x < 1.98 || p.x > 13.02 || p.z > 0.03) return 0.0;
	vec2 f = on_floor(p);
	float n = floor(f.x + 0.5);
	if (n < 0.0 || n > 14.0) return 0.0;
	float half_ = width_at(n, f.y) * 0.5;
	float soft = 0.012 + 0.018 * -p.y;
	float there = smoothstep(half_ + soft, max(0.0, half_ - soft), abs(f.x - n)) * smoothstep(0.0, 0.02, half_);
	return there > 0.001 ? there * open_at(f) * strength(p) * spare(p, gap_at(n, f.y)) : 0.0;
}

// The light that everything gets from everything else: warm above, and blue below.
vec3 around(vec3 p, vec3 n) {
	if (p.y < -0.095 && p.y > -1.30 && p.x > 1.95 && p.x < 13.05 && p.z < -0.012) {
		float up = 0.55 + 0.45 * n.y;
		float front = smoothstep(-5.0, 0.0, p.z);
		float wide = 0.62 + 0.55 * -p.y;
		float falls = lifted.y * smoothstep(wide, wide * 0.35, abs(p.x - lifted.x)) * smoothstep(-3.2, -1.2, p.z);
		return vec3(0.031, 0.060, 0.122) * (0.45 + 0.85 * up) * (0.45 + 0.75 * front) + vec3(0.50, 0.57, 0.62) * falls * (0.35 + 0.65 * up);
	}
	vec3 d = p - lamp;
	float inside = step(-0.03, p.y) * step(p.y, 5.4) * step(-0.05, p.x) * step(p.x, 14.05) * step(DEEP - 0.05, p.z);
	vec3 w = p - vec3(12.6, 2.6, DEEP);
	vec3 warm = lamp_colour() * 0.20 * lamp_power / (1.0 + dot(d, d) * 0.03);
	vec3 pane = vec3(0.10, 0.17, 0.28) / (1.0 + dot(w, w) * 0.5);
	warm *= 1.0 + 0.9 * clamp(n.z, 0.0, 1.0); // from where we sit
	vec3 o = p - vec3(1.03, 1.8, DEEP);
	pane += vec3(0.09, 0.15, 0.24) * door * (1.0 - day) / (1.0 + dot(o, o) * 0.6);
	float faces_us = 0.75 + 0.35 * n.y + 0.2 * n.z;
	pane += day * faces_us * (vec3(0.085, 0.098, 0.110) + vec3(0.36, 0.41, 0.45) / (1.0 + dot(w, w) * 0.16) + vec3(0.40, 0.45, 0.48) * door / (1.0 + dot(o, o) * 0.16));
	return inside * (warm + pane) + (1.0 - inside) * (p.y > 5.3 ? mix(vec3(0.10, 0.14, 0.21), vec3(0.30, 0.34, 0.38), day) : p.y < -0.1 && p.z > -0.1 ? mix(vec3(0.16, 0.19, 0.27), vec3(0.36, 0.38, 0.42), day) : mix(vec3(0.045, 0.066, 0.10), vec3(0.62, 0.70, 0.75), day));
}
