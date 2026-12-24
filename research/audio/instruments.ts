// The village band: a gut-string lute, a plucked bass, a low clarinet, a harmonium, a bowed string, wine glasses, a music
// box, and hands on a drum. Every note is a little different. Written for warmth: little is left above 4000 Hz.
import { Dice, Mono, SR, TAU, band, clamp, coef, fade, hz, low, mono, noise, run, scale, shape, smooth, wander } from "./dsp";

// --- Plucked strings -------------------------------------------------------------------------------------------------

export type Pluck = { ring?: number; soft?: number; place?: number; body?: [number, number, number][]; stop?: number; hand?: number };
const LUTE: [number, number, number][] = [[104, 6, 0.5], [212, 8, 0.6], [287, 9, 0.35], [418, 9, 0.3], [640, 8, 0.2], [980, 6, 0.12]];
export const BASS: [number, number, number][] = [[62, 5, 0.5], [108, 7, 0.6], [178, 8, 0.4], [340, 8, 0.2]];

/** Karplus and Strong's string with the corrections of Jaffe and Smith: exact tuning, the place of the finger, damping by
 *  pitch and loudness. Two strings a hair apart make the note bloom and fade in two stages, as the two planes of a real one do. */
export function pluck(midi: number, vel: number, d: Dice, o: Pluck = {}): Mono {
	const f = hz(midi), ring = (o.ring ?? 4.5) * (220 / f) ** 0.45, soft = o.soft ?? 0.5, period = SR / f;
	const y = mono(Math.min(ring * 1.15, 9));
	const cut = (900 + 3300 * vel * (1.3 - soft)) * (f / 220) ** 0.25, place = (o.place ?? 0.21) + d.bell(0.012);
	// the finger: a soft push, and a little skin
	const push = mono(period * 3 / SR + 0.01), skin = noise(0.012, d);
	push[8] = 1; low(push, cut, 0.6);
	const tilt = 1 - Math.exp(-TAU * f * 2.2 / SR); for (let i = 1; i < push.length; i++) push[i] = push[i - 1] + (push[i] - push[i - 1]) * tilt; // a finger is wider than a point low(skin, Math.min(cut, 2400) * 0.7);
	let hard = 0; for (const v of push) hard = Math.max(hard, v);
	for (let i = 0; i < skin.length; i++) push[i + 4] += skin[i] * hard * 0.22 * (1 - i / skin.length);
	const hop = Math.round(period * place), x = push.slice();
	for (let i = hop; i < x.length; i++) x[i] -= push[i - hop];
	for (const [cents, share, long] of [[-0.7, 0.62, 1], [0.8, 0.38, 0.42]]) {
		const fr = f * 2 ** (cents / 1200), P = SR / fr, s = clamp(0.1 + 0.16 * soft + 0.05 * (f / 440), 0.05, 0.45), w = TAU * fr / SR;
		const g = 10 ** (-3 / (fr * ring * long)), lag = Math.atan2(s * Math.sin(w), 1 - s + s * Math.cos(w)) / w;
		let N = Math.floor(P - lag), D = P - lag - N; if (D < 0.4) { D += 1; N -= 1; }
		const a = Math.sin((1 - D) * w / 2) / Math.sin((1 + D) * w / 2), line = new Float64Array(N); let p = 0, l1 = 0, a1 = 0, b1 = 0;
		for (let i = 0; i < y.length; i++) {
			const back = line[p], lp = (1 - s) * back + s * l1; l1 = back;
			const ap = a * lp + a1 - a * b1; a1 = lp; b1 = ap; // the last bit of a sample
			line[p] = (i < x.length ? x[i] : 0) + ap * g; p = p + 1 === N ? 0 : p + 1;
			y[i] += back * share;
		}
	}
	const out = scale(y.slice(), 0.75);
	for (const [bf, q, bg] of o.body ?? LUTE) { const r = run(y.slice(), coef("band", bf, q)); for (let i = 0; i < out.length; i++) out[i] += r[i] * bg; }
	if (o.stop) { const n = Math.floor(o.stop * SR), t = (o.hand ?? 0.045) * SR; for (let i = n; i < out.length; i++) out[i] *= Math.exp(-(i - n) / t); } // the hand is laid on the strings
	low(out, 4600, 0.6);
	let top = 1e-9; for (const v of out) top = Math.max(top, Math.abs(v));
	return scale(fade(out, 0, 0.25), vel ** 1.3 * 0.9 / top);
}

// --- Things that are blown and bowed ---------------------------------------------------------------------------------

export type Note = { at: number; midi: number; len: number; vel: number }; // seconds
type Voice = { rise: number; fall: number; parts: (k: number, loud: number) => number; count: number; sway: number; swayRate: number; air: number; airAt: number; drift: number; live: number; glide: number };

/** One player who plays one line. Pitch and strength move without steps, and notes that touch are slurred. */
function line(notes: Note[], seconds: number, v: Voice, d: Dice): Mono {
	const n = Math.ceil(seconds * SR), y = new Float64Array(n), list = [...notes].sort((a, b) => a.at - b.at), B = 32;
	const M = Math.ceil(n / B) + 1, pitch = new Float64Array(M), amp = new Float64Array(M), t = (i: number) => i * B / SR;
	let p = list.length ? list[0].midi : 60, a = 0, j = 0;
	const roam = wander(M, 0.7, d, B), shake = wander(M, 5, d, B);
	for (let i = 0; i < M; i++) {
		while (j + 1 < list.length && t(i) >= list[j + 1].at) j++;
		const q = list[j], into = q ? t(i) - q.at : -1, on = q && into >= 0 && into < q.len;
		if (q && into >= 0) p += (q.midi - p) * (a < 0.02 ? 1 : 1 - Math.exp(-B / SR / v.glide));
		// a note swells a little and leans back before it ends
		const want = on ? q.vel * (0.78 + 0.22 * Math.sin(Math.PI * clamp(into / q.len) ** 0.7)) : 0;
		a += (want - a) * (1 - Math.exp(-B / SR / (want > a ? v.rise : v.fall)));
		const sway = v.sway * smooth((into - 0.5) / 1.1) * Math.sin(TAU * v.swayRate * t(i) + roam[i]);
		pitch[i] = hz(p + (sway + v.drift * roam[i] + v.drift * 0.25 * shake[i]) / 100); amp[i] = a * (1 + 0.05 * shake[i] * v.live);
	}
	const lives = Array.from({ length: v.count }, (_, k) => wander(M, 0.8 + 0.25 * k, d, B)), ph = new Float64Array(n);
	let acc = d.next();
	for (let i = 0; i < n; i++) { const c = i / B | 0, u = i / B - c; acc += (pitch[c] * (1 - u) + pitch[c + 1 < M ? c + 1 : c] * u) / SR; ph[i] = acc; }
	for (let k = 1; k <= v.count; k++) {
		const off = d.next(); let g0 = 0;
		for (let c = 0; c < M; c++) {
			const f = pitch[c] * k, top = f > 3600 ? Math.exp(-(f - 3600) / 900) : 1;
			const g1 = amp[c] < 1e-5 ? 0 : amp[c] * v.parts(k, amp[c]) * top * (1 + 0.3 * v.live * lives[k - 1][c]);
			if (g0 || g1) for (let i = c * B, e = Math.min(n, i + B), s = 0; i < e; i++, s++) y[i] += Math.sin(TAU * (ph[i] * k + off)) * (g0 + (g1 - g0) * s / B);
			g0 = g1;
		}
	}
	const hiss = band(noise(seconds + 0.01, d), v.airAt, 0.8);
	for (let i = 0; i < n; i++) y[i] += hiss[i] * amp[i / B | 0] * v.air;
	return y;
}

/** A clarinet in its lowest register: the odd partials lead, and it darkens when it is soft. */
export const clarinet = (notes: Note[], seconds: number, d: Dice) => scale(line(notes, seconds, {
	rise: 0.055, fall: 0.09, count: 15, sway: 5, swayRate: 4.6, air: 0.035, airAt: 1500, drift: 3, live: 0.5, glide: 0.022,
	parts: (k, a) => (k % 2 ? 1 / k ** 0.85 : 0.07 / k ** 0.3) * Math.exp(-(k - 1) * (0.34 - 0.24 * clamp(a))) }, d), 0.5);

/** One bowed string, low and close to the wood. */
export const bowed = (notes: Note[], seconds: number, d: Dice, slow = 0.5) => {
	const v: Voice = { rise: slow, fall: slow * 1.1, count: 18, sway: 4, swayRate: 4.9, air: 0.05, airAt: 900, drift: 4, live: 1, glide: 0.05,
		parts: (k, a) => 1 / k ** 1.15 * Math.exp(-(k - 1) * (0.2 - 0.12 * clamp(a))) };
	const a = line(notes, seconds, v, d), b = line(notes.map(n => ({ ...n, midi: n.midi + 0.045 })), seconds, v, d);
	for (let i = 0; i < a.length; i++) a[i] = (a[i] + b[i] * 0.45) * 0.42;
	for (const [f, q, g] of [[118, 3, 2.5], [230, 3, 3], [410, 2.5, 2], [1100, 1.2, -4]] as const) run(a, coef("peak", f, q, g));
	return a;
};

/** Harmonium: two reeds to a key, three cents apart, and somebody treading the bellows. */
export const harmonium = (notes: Note[], seconds: number, d: Dice) => {
	const out = mono(seconds), voices: Note[][] = [];
	for (const n of [...notes].sort((a, b) => a.at - b.at)) { // every key its own reed
		const v = voices.find(l => l[0].midi === n.midi); if (v) v.push(n); else voices.push([n]);
	}
	for (const v of voices) for (const [c, share] of [[-0.01, 0.26], [0.023, 0.12]]) {
		const m = line(v.map(n => ({ ...n, midi: n.midi + c })), seconds, { rise: 0.14, fall: 0.16, count: 14, sway: 0, swayRate: 1, air: 0.02, airAt: 1200, drift: 1.2, live: 0.25, glide: 0.001,
			parts: k => 1 / k ** 0.95 * Math.exp(-(k - 1) * 0.17) }, d);
		for (let i = 0; i < out.length; i++) out[i] += m[i] * share;
	}
	const tread = wander(out.length, 0.45, d); for (let i = 0; i < out.length; i++) out[i] *= 1 + 0.13 * tread[i];
	return low(out, 2300, 0.6);
};

/** A wet finger on the rim of a wine glass. */
export function glass(midi: number, len: number, vel: number, d: Dice): Mono {
	const f = hz(midi), y = mono(len + 3.2), turn = d.range(0.8, 1.2), off = d.next() * TAU, beat = d.range(0.25, 0.7); let env = 0;
	const rub = band(noise(len + 3.2, d), f * 2, 6);
	for (let i = 0; i < y.length; i++) {
		const t = i / SR; env += ((t < len ? 1 : 0) - env) / (SR * (t < len ? 0.55 : 0.75));
		const a = env * (1 + 0.14 * Math.sin(TAU * turn * t + off)), w = TAU * f * t;
		y[i] = a * (Math.sin(w) + 0.3 * Math.sin(w + TAU * beat * t) + 0.09 * Math.sin(2 * w + off) + 0.03 * Math.sin(3 * w) + rub[i] * 0.03);
	}
	return scale(fade(y, 0.02, 0.6), vel * 0.35);
}

/** The comb of a music box: steel teeth, nearly pure, with a tick when the pin lets go. */
export function box(midi: number, vel: number, d: Dice): Mono {
	const f = hz(midi + d.bell(0.02)), y = mono(3.2), long = 0.62 * (880 / f) ** 0.5;
	for (const [r, g, t] of [[1, 1, 1], [2.002, 0.09, 0.6], [2.756, 0.06, 0.25], [5.41, 0.05, 0.08]] as const) {
		if (f * r > 6500) continue;
		const w = TAU * f * r / SR, p = d.next() * 0.4; for (let i = 0; i < y.length; i++) y[i] += Math.sin(w * i + p) * g * Math.exp(-i / SR / (long * t));
	}
	const tick = band(noise(0.02, d), 2600, 1.5); for (let i = 0; i < tick.length; i++) y[i] += tick[i] * 0.1 * Math.exp(-i / 160);
	return scale(fade(y, 0.0015, 0.5), vel * 0.42);
}

/** A hand on a frame drum, and knuckles on wood. */
export function drum(vel: number, d: Dice, f = 68): Mono {
	const y = mono(1.1); let ph = 0;
	for (let i = 0; i < y.length; i++) {
		const t = i / SR; ph += f * (1 + 0.35 * Math.exp(-t / 0.018)) / SR;
		y[i] = Math.sin(TAU * ph) * Math.exp(-t / 0.17) + 0.3 * Math.sin(TAU * ph * 1.593) * Math.exp(-t / 0.08) + 0.16 * Math.sin(TAU * ph * 2.136) * Math.exp(-t / 0.05);
	}
	const skin = low(noise(0.09, d), 700 + 500 * vel); for (let i = 0; i < skin.length; i++) y[i] += skin[i] * 0.5 * Math.exp(-i / SR / 0.014);
	return scale(fade(y, 0.002, 0.3), vel * 0.8);
}
export function wood(vel: number, d: Dice, f = 430): Mono {
	const y = shape(noise(0.3, d), t => Math.exp(-t / 0.004)), o = mono(0.3);
	for (const [r, q, g] of [[1, 14, 1], [1.72, 16, 0.6], [2.66, 14, 0.3]]) { const m = band(y.slice(), f * r * (1 + d.bell(0.01)), q); for (let i = 0; i < o.length; i++) o[i] += m[i] * g; }
	return scale(fade(o, 0.001, 0.1), vel * 40);
}
