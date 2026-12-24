// The barred windows of the cellar, worked out instead of traced: what light gets through them to a point, from the moon
// and from a lantern in the street. The numbers are those of Cellar.
uniform vec3 moon_way = vec3(0.5, -1.0, 0.35);
uniform vec3 rider = vec3(0.0, 17.0, -12.6); // where the light of the lantern in the street seems to come from
uniform float rider_power = 0.0;

const float W_FIRST = -5.6;
const float W_GAP = 4.0;
const float W_SILL = 9.7;
const float W_HEAD = 11.0;
const float W_WALL = -9.0;
uniform vec3 MOONBEAM = vec3(0.52, 0.74, 1.0); // what comes in at the windows: the moon, and one morning the day
const vec3 LAMPBEAM = vec3(1.0, 0.50, 0.16);

// 1 in an opening, 0 on the wall and on the bars, with an edge as soft as asked.
float window_at(vec2 p, float soft) {
	float i = clamp(round((p.x - W_FIRST) / W_GAP), 0.0, 6.0);
	float dx = p.x - W_FIRST - i * W_GAP;
	float open = smoothstep(1.25 + soft * 0.5, 1.25 - soft * 0.5, abs(dx)) * smoothstep(W_SILL - soft * 0.5, W_SILL + soft * 0.5, p.y) * smoothstep(W_HEAD + soft * 0.5, W_HEAD - soft * 0.5, p.y);
	float bar = abs(fract(dx / 0.42 + 0.5) - 0.5) * 0.42;
	return open * mix(smoothstep(0.0, 0.05 + soft, bar + soft * 0.4), 1.0, step(1.05, abs(dx)));
}

// Does the big barrel stand between a point and a light behind it?
float past_barrel(vec3 p, vec3 way) {
	if (p.z < -1.6 || way.z > -0.001) return 1.0;
	vec3 q = p + way * ((-1.6 - p.z) / way.z);
	float r = 5.75 - 1.15 * pow(abs(q.y - 1.0) / 7.2, 3.0);
	return max(smoothstep(r - 0.15, r + 0.25, abs(q.x - 4.5)), smoothstep(7.4, 7.9, q.y));
}

float moon_through(vec3 p) {
	vec3 back = -moon_way;
	vec3 q = p + back * ((W_WALL - p.z) / back.z);
	return window_at(q.xy, 0.55) * past_barrel(p, back);
}

float lamp_through(vec3 p) {
	if (rider_power <= 0.001 || p.z < W_WALL) return 0.0;
	vec3 way = rider - p;
	vec3 q = p + way * ((W_WALL - p.z) / way.z);
	float near = 1.0 / (1.0 + 0.10 * (q.x - rider.x) * (q.x - rider.x));
	return window_at(q.xy, 0.07) * past_barrel(p, way) * near * rider_power;
}
