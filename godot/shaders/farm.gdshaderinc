// The light of the farmhouse. One lamp hangs over the table. In the kitchen it is an ordinary light with shadows. Under the
// floor only what falls through the cracks between the boards arrives, and that is worked out for every point: where the
// line to the lamp goes through the floor, whether there is a crack, how wide it is now, and whether somebody stands on it.
uniform vec3 lamp = vec3(7.5, 4.2, -2.6);
uniform float lamp_power = 1.0;
uniform float gaps[15]; // how wide each crack is, in boards. Number n lies left of board n
uniform vec4 shades[12]; // what lies or stands on the floor: x from, x to, z from, z to
uniform float mood = 0.0; // 1: he has stopped being friendly, and the colour goes out of the room

const vec3 LAMP_WARM = vec3(1.0, 0.70, 0.36);
const vec3 LAMP_COLD = vec3(0.80, 0.78, 0.74);
const float DEEP = -5.2; // the back wall
const float UNDER = -0.16; // the underside of the floor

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

// How much lamplight reaches a point under the floor.
float through(vec3 p) {
	if (p.y > -0.05 || p.y < -1.75 || p.x < 1.98 || p.x > 13.02 || p.z > 0.03) return 0.0;
	vec2 f = on_floor(p);
	float n = floor(f.x + 0.5);
	if (n < 0.0 || n > 14.0) return 0.0;
	float half_ = gaps[int(n)] * 0.5;
	float soft = 0.012 + 0.018 * -p.y;
	float there = smoothstep(half_ + soft, max(0.0, half_ - soft), abs(f.x - n)) * smoothstep(0.0, 0.02, half_);
	return there > 0.001 ? there * open_at(f) * strength(p) : 0.0;
}

// The light that everything gets from everything else: warm above, and blue below.
vec3 around(vec3 p, vec3 n) {
	if (p.y < -0.17 && p.y > -1.66 && p.x > 1.95 && p.x < 13.05 && p.z < -0.012) {
		float up = 0.55 + 0.45 * n.y;
		float front = smoothstep(-5.0, 0.0, p.z);
		return vec3(0.045, 0.085, 0.165) * (0.45 + 0.85 * up) * (0.45 + 0.75 * front);
	}
	vec3 d = p - lamp;
	float inside = step(-0.03, p.y) * step(p.y, 5.4) * step(-0.05, p.x) * step(p.x, 14.05) * step(DEEP - 0.05, p.z);
	vec3 w = p - vec3(12.6, 2.6, DEEP);
	vec3 warm = lamp_colour() * 0.20 * lamp_power / (1.0 + dot(d, d) * 0.03);
	vec3 pane = vec3(0.10, 0.17, 0.28) / (1.0 + dot(w, w) * 0.5);
	return inside * (warm + pane) + (1.0 - inside) * (p.y > 5.3 ? vec3(0.10, 0.14, 0.21) : p.y < -0.1 && p.z > -0.1 ? vec3(0.16, 0.19, 0.27) : vec3(0.045, 0.066, 0.10));
}
