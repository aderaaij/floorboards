// The sounds that are not music. Breath, cloth, boots, a bell. No voices: a made-up voice sounds like a toy, breath does not.
import { Dice, Mono, SR, Stereo, TAU, band, clamp, db, fade, high, hz, limit, loudest, low, mono, noise, pink, put, read, room, scale, shape, smooth, sum, sweep, wander } from "./dsp";
import { BASS, bowed, box, clarinet, drum, harmonium, pluck, wood } from "./instruments";
import { TUNE_A, pitch } from "./score";

export const d = new Dice(77);
export type Sound = Mono | Stereo;
export const S = (m: Sound) => (m instanceof Stereo ? m : Stereo.of(m));
/** Up in `a`, down again until `b`; a softer top the higher p is. */
export const hump = (a: number, b: number, p = 1) => (t: number) => (t < 0 || t > b ? 0 : t < a ? smooth(t / a) ** p : smooth((b - t) / (b - a)) ** p);
export const line = (a: number, b: number, len: number) => (t: number) => a + (b - a) * smooth(t / len);
export const inside = (m: Sound, wet: number, o: Parameters<typeof room>[1]) => { const s = S(m), r = room(s, o); return r.gain(wet).mix(s); };
export const spread = (parts: [Mono, number, number?, number?][], sec: number) => { const s = new Stereo(Math.ceil(sec * SR)); for (const [m, at, g = 1, pan = 0] of parts) s.add(m, at, g, pan); return s; };

// --- Breath, cloth and leather ----------------------------------------------------------------------------------------

/** Air through a throat: noise with the three humps of a mouth that opens or closes. */
export function air(len: number, open: (t: number) => number, env: (t: number) => number, nose = 0) {
	const n = pink(len, d), out = mono(len);
	for (const [f, q, g] of [[520, 2.6, 1], [1180, 4, 0.8 - 0.4 * nose], [2450, 5, 0.42 - 0.3 * nose]]) put(out, sweep(n, t => f * open(t), q), 0, g);
	const rough = wander(out.length, 22, d); for (let i = 0; i < out.length; i++) out[i] *= 1 + 0.18 * rough[i];
	return low(shape(out, env), 3800);
}
export function cloth(len = 0.34, bright = 1500) {
	const f = wander(Math.ceil(len * SR) + 1, 26, d), n = noise(len, d), y = sweep(n, t => bright * (0.8 + 0.45 * f[Math.min(f.length - 1, Math.round(t * SR))]), 0.8);
	for (let i = 0; i < y.length; i++) y[i] *= Math.max(0, 0.45 + 0.75 * f[i]) ** 1.6; return low(shape(y, hump(len * 0.3, len)), 3200);
}
/** Leather and wood give way in tiny jerks. */
export function creak(len: number, from: number, to: number, body: number[]) {
	const y = mono(len + 0.1); let t = 0;
	while (t < len) { const v = 0.4 + 0.6 * Math.sin(Math.PI * t / len); put(y, shape(noise(0.006, d), x => Math.exp(-x / 0.0012)), t, v * d.range(0.6, 1)); t += 1 / (from + (to - from) * t / len) * d.range(0.82, 1.2); }
	const out = mono(len + 0.1); for (const f of body) put(out, band(y.slice(), f * d.range(0.96, 1.04), 7), 0, 1);
	return fade(low(out, 2600), 0.01, 0.06);
}
export function metal(f: number, len: number, tick = 0.3) {
	const y = mono(len * 4); for (const [r, g, t] of [[1, 1, 1], [1.52, 0.5, 0.7], [2.31, 0.35, 0.5], [2.93, 0.2, 0.3]]) { const w = TAU * f * r * d.range(0.99, 1.01) / SR, p = d.next(); if (f * r < 6000) for (let i = 0; i < y.length; i++) y[i] += g * Math.sin(w * i + p) * Math.exp(-i / SR / (len * t)); }
	put(y, band(shape(noise(0.012, d), t => Math.exp(-t / 0.002)), Math.min(4200, f * 2), 1), 0, tick); return fade(y, 0.0008, len);
}

// --- Feet ------------------------------------------------------------------------------------------------------------

export function thud(f: number, long: number, v: number, dull: number) {
	const y = mono(0.5); let ph = 0; for (let i = 0; i < y.length; i++) { const t = i / SR; ph += f * (1 + 0.6 * Math.exp(-t / 0.012)) / SR; const s = Math.sin(TAU * ph) * Math.exp(-t / long); y[i] = Math.tanh(2.2 * s) * 0.5; }
	put(y, low(shape(noise(0.14, d), t => Math.exp(-t / 0.022)), dull), 0, 0.7); return scale(fade(y, 0.002, 0.2), v);
}
/** Over his head, through a metre of earth: weight more than sound. */
const underEarth = () => { const y = mono(0.75), f = d.range(58, 70); put(y, thud(f, 0.075, 1, 260), 0); put(y, thud(f * 1.22, 0.05, 0.42, 340), d.range(0.085, 0.12)); return y; };
/** Boots on flagstones, heard from inside a cask. */
const onStone = () => { const y = mono(0.6); put(y, thud(d.range(96, 116), 0.03, 0.8, 700), 0); for (const [f, q, g] of [[310, 9, 2.4], [560, 10, 1.7], [1130, 8, 0.8]]) put(y, band(shape(noise(0.25, d), t => Math.exp(-t / 0.004)), f * d.range(0.94, 1.06), q), 0, g);
	put(y, band(shape(noise(0.13, d), hump(0.03, 0.13)), 1700, 0.8), 0.07, 0.12); return inside(y, 0.35, { t60: 1.3, dark: 1700, size: 0.7, tail: 1 }); };
/** Boots in straw. */
const inStraw = () => { const y = mono(0.7); put(y, thud(d.range(64, 80), 0.05, 0.7, 320), 0.03); for (let i = 0; i < 16; i++) put(y, band(shape(noise(0.03, d), t => Math.exp(-t / 0.006)), d.range(900, 2600), 2), 0.01 + 0.3 * d.next() ** 1.5, d.range(0.15, 0.6)); return y; };
/** A foot on a rung or a plank. */
const onWood = () => { const y = mono(0.7); put(y, thud(d.range(88, 104), 0.05, 0.8, 420), 0); for (const [f, q, g] of [[178, 11, 2.6], [342, 12, 1.6], [610, 10, 0.7]]) put(y, band(shape(noise(0.3, d), t => Math.exp(-t / 0.005)), f * d.range(0.95, 1.05), q), 0, g); put(y, creak(0.22, 38, 60, [480, 830]), 0.12, 0.6); return y; };
export const crumbs = () => { const y = mono(0.9); for (let i = 0; i < 13; i++) { const t = 0.7 * d.next() ** 1.7; put(y, band(shape(noise(0.02, d), x => Math.exp(-x / 0.0025)), d.range(700, 2400), 2.5), t, d.range(0.2, 0.9) * (1 - t)); } return y; };

/** Lub, and then dub. The upper partials are there so that a small loudspeaker knows it too. */
export function heart() {
	const y = mono(0.62), hit = (f: number, v: number, long: number) => { const m = mono(0.3); let ph = 0; for (let i = 0; i < m.length; i++) { const t = i / SR; ph += f * (0.75 + 0.6 * Math.exp(-t / 0.03)) / SR; m[i] = Math.tanh(2.6 * Math.sin(TAU * ph) * Math.exp(-t / long)) * v; } return fade(m, 0.006, 0.12); };
	put(y, hit(62, 1, 0.062), 0); put(y, hit(78, 0.66, 0.042), 0.235); put(y, shape(low(noise(0.3, d), 170), hump(0.08, 0.3)), 0.03, 0.5); return low(y, 420, 0.6);
}

// --- Night animals and weather ----------------------------------------------------------------------------------------

function call(len: number, f: (t: number) => number, env: (t: number) => number, parts: number[], breath: number) {
	const y = mono(len), h = band(noise(len, d), f(len / 2) * 1.3, 2); let ph = 0; const j = wander(y.length, 9, d);
	for (let i = 0; i < y.length; i++) { const t = i / SR; ph += f(t) * (1 + 0.004 * j[i]) / SR; let s = 0; parts.forEach((g, k) => (s += g * Math.sin(TAU * ph * (k + 1)))); y[i] = env(t) * (s + breath * h[i]); } return y;
}
function owl(second = false) {
	const f = second ? 432 : 455, hoo = (len: number, v: number, w = 0) => scale(call(len, t => f * (1 + 0.05 * Math.sin(Math.PI * clamp(t / len)) - 0.05 * t), t => hump(0.07, len)(t) * (1 - w * (0.5 + 0.5 * Math.sin(TAU * 8.5 * t)) * Math.exp(-t * 1.6)), [1, 0.1, 0.05], 0.12), v), y = mono(4);
	put(y, hoo(0.62, 1), 0); if (!second) { put(y, hoo(0.16, 0.5), 1.75); put(y, hoo(1.35, 0.95, 0.75), 2.05); } else put(y, hoo(0.5, 0.7), 1.0);
	return inside(low(y, 1500), 1.1, { t60: 2.6, dark: 1500, size: 1.4, before: 0.06 });
}
function fox() {
	const y = mono(2.2); for (let i = 0; i < 3; i++) { const m = call(0.2, t => 610 - 1100 * t - 25 * i, hump(0.025, 0.19), [0.5, 1, 0.8, 0.55, 0.35, 0.2], 1.2), r = wander(m.length, 95, d); for (let k = 0; k < m.length; k++) m[k] *= 1 + 0.7 * r[k]; put(y, m, i * 0.56 + d.bell(0.02), 1 - 0.17 * i); }
	return inside(low(band(y, 900, 0.7), 1500), 1.4, { t60: 2.2, dark: 1300, size: 1.5, before: 0.08 });
}
/** Hum, prime, third, fifth and octave of a bell in D: a D minor chord, so it never quarrels with the music. */
function bell() {
	const y = mono(9), f = hz(62); for (const [r, g, t] of [[0.5, 0.65, 3.4], [1, 0.8, 2.3], [1.0025, 0.35, 2.0], [1.189, 0.7, 1.7], [1.498, 0.28, 1.2], [2, 0.75, 1.1], [2.51, 0.2, 0.7], [3.01, 0.28, 0.6], [4.1, 0.16, 0.35], [5.4, 0.07, 0.2]]) { const w = TAU * f * r / SR, p = d.next() * 6; for (let i = 0; i < y.length; i++) y[i] += g * Math.sin(w * i + p) * Math.exp(-i / SR / t); }
	put(y, band(shape(noise(0.06, d), t => Math.exp(-t / 0.012)), 1200, 1.2), 0, 0.6); return inside(low(fade(y, 0.004, 2), 1500), 0.7, { t60: 3.2, dark: 1300, size: 1.6, before: 0.09, tail: 2 }).fade(0, 1.5);
}
function thunder() {
	const len = 9, s = new Stereo(len * SR), rolls = [[0, 1.8, 0.7], [1.1, 2.6, 1], [2.9, 2.2, 0.6], [4.3, 3.6, 0.45]];
	for (const ear of [0, 1]) { const n = noise(len, d), y = low(low(n, 130), 190), w = wander(y.length, 5, d); shape(y, t => rolls.reduce((a, [at, l, g]) => a + g * hump(l * 0.25, l)(t - at), 0)); for (let i = 0; i < y.length; i++) y[i] *= 1 + 0.5 * w[i]; high(y, 34); (ear ? s.r : s.l).set(y.subarray(0, s.n)); }
	const c = s.l.map((x, i) => (x + s.r[i]) / 2); for (let i = 0; i < s.n; i++) { s.l[i] = 0.6 * c[i] + 0.4 * s.l[i]; s.r[i] = 0.6 * c[i] + 0.4 * s.r[i]; } return s.fade(0.3, 2);
}
function drip(f: number) {
	const y = mono(0.5); let ph = 0; for (let i = 0; i < y.length; i++) { const t = i / SR; ph += f * (1 + 0.55 * (1 - Math.exp(-t / 0.016))) / SR; y[i] = Math.sin(TAU * ph) * Math.exp(-t / 0.028); } put(y, y.slice(), 0.031, 0.25); fade(y, 0.0015, 0.2);
	const o = mono(1.2); put(o, y, 0); put(o, low(y.slice(), 1800), 0.21, 0.3); put(o, low(y.slice(), 1200), 0.43, 0.12); return inside(o, 0.7, { t60: 2.4, dark: 2200, size: 1.1 });
}
function gust(len: number, f: number) {
	const s = new Stereo(Math.ceil(len * SR)), lean = d.range(-0.5, 0.5); // it crosses from one side to the other
	for (const k of [0, 1, 2]) { const w = wander(s.n + 1, 1.6, d), y = sweep(pink(len, d), t => f * (0.7 + 0.9 * hump(len * 0.4, len)(t)) * (1 + 0.16 * w[Math.min(s.n, Math.round(t * SR))]), 1.1 + k * 0.5); s.add(shape(y, hump(len * 0.42, len, 1.4)), 0, 0.7, lean + (k - 1) * 0.6); } return s;
}
const rustle = (len = 1.1) => { const y = mono(len); for (let i = 0; i < 46 * len; i++) put(y, band(shape(noise(0.03, d), t => Math.exp(-t / 0.005)), d.range(1000, 2900), 1.8), len * 0.93 * d.next(), d.range(0.1, 0.6)); return shape(y, hump(len * 0.4, len)); };
/** Noise that goes round: the end is folded over the beginning. */
export function around(s: Stereo, over: number) { const n = s.n - Math.round(over * SR), y = s.cut(0, n), o = s.n - n; for (const [a, b] of [[y.l, s.l], [y.r, s.r]]) for (let i = 0; i < o; i++) { const k = i / o; a[i] = b[i] * Math.sin(k * Math.PI / 2) + b[n + i] * Math.cos(k * Math.PI / 2); } return y; }
function wind() { const s = new Stereo(27 * SR); for (const m of [s.l, s.r]) { const w = wander(m.length + 1, 0.23, d), y = sweep(pink(27, d), t => 330 * (1 + 0.35 * w[Math.min(m.length, Math.round(t * SR))]), 0.8); for (let i = 0; i < m.length; i++) m[i] = y[i] * (1 + 0.4 * w[i]); } return around(s, 3); }
/** A vault: air, stone, and very low the wood of the casks. */
function vault() { const s = new Stereo(23 * SR); for (const m of [s.l, s.r]) { const y = low(pink(23, d), 210), w = wander(m.length, 0.2, d), z = band(pink(23, d), 480, 1.6); for (let i = 0; i < m.length; i++) m[i] = y[i] * (1 + 0.25 * w[i]) + z[i] * 0.12; } return around(s, 3); }

// --- Things in the hand ------------------------------------------------------------------------------------------------

function whistle(flat: number, notes: [number, number][], stop = false) {
	const spb = 0.62, len = notes.reduce((a, n) => a + n[1], 0) * spb + 0.6, y = mono(len), h = band(noise(len, d), 1500, 1.5); let t0 = 0, ph = 0, p = notes[0][0] - 1, a = 0; const roam = wander(y.length, 2, d);
	const times = notes.map(([m, l], i) => { const r = { m: m + (i === flat ? -0.42 : d.bell(0.07)), a: t0 + d.bell(0.025), l: l * spb }; t0 += l * spb; return r; });
	for (let i = 0; i < y.length; i++) { const t = i / SR, n = times.filter(x => t >= x.a).pop() ?? times[0], into = t - n.a, on = m0(into, n.l - 0.05); p += (n.m + (n.m === times[flat]?.m ? 0.3 * smooth((into - 0.25) / 0.2) : 0) - p) * 0.0009; a += (on - a) * 0.0011;
		ph += hz(p + 0.12 * roam[i] + 0.16 * smooth((into - 0.3) / 0.4) * Math.sin(TAU * 5.6 * t)) / SR; y[i] = a * (Math.sin(TAU * ph) + 0.03 * Math.sin(2 * TAU * ph)) * 0.6 + a * h[i] * 0.35; }
	if (stop) put(y, air(0.5, line(1.1, 0.7, 0.5), hump(0.08, 0.5), 1), len - 0.62, 0.5);
	return low(y, 2600);
}
const m0 = (t: number, l: number) => (t >= 0 && t < l ? 1 : 0);
const NOTES = TUNE_A.map(n => [n[1] + 24, n[2]] as [number, number]);
const flame = (len: number) => { const y = shape(low(noise(len, d), 1100), hump(0.06, len)), c = mono(len); for (let i = 0; i < 14; i++) put(c, shape(noise(0.01, d), t => Math.exp(-t / 0.0012)), len * d.next(), d.range(0.1, 0.5)); return sum(y, low(c, 3500)); };
const match = () => { const y = mono(1.25), scratch = noise(0.2, d), g = wander(scratch.length, 180, d); for (let i = 0; i < scratch.length; i++) scratch[i] *= Math.max(0, g[i]) ** 0.7; put(y, low(band(shape(scratch, hump(0.13, 0.2)), 2000, 0.8), 3300), 0, 1.2); put(y, sweep(shape(noise(0.5, d), hump(0.05, 0.5)), t => 2100 * Math.exp(-t * 3) + 350, 0.8), 0.17, 1); put(y, flame(0.9), 0.3, 0.3); return fade(y, 0.002, 0.3); };
const page = () => { const y = mono(0.5); put(y, sweep(shape(noise(0.3, d), hump(0.19, 0.3)), line(900, 2700, 0.3), 0.8), 0, 0.8); put(y, band(shape(noise(0.1, d), t => Math.exp(-t / 0.018)), 1500, 0.8), 0.27, 0.9); const w = wander(y.length, 70, d); for (let i = 0; i < y.length; i++) y[i] *= 0.6 + 0.5 * w[i]; return low(y, 4200); };
const coin = () => { const y = mono(1.5); let t = 0, gap = 0.17; for (let i = 0; i < 9; i++) { put(y, metal(2150 * d.range(0.985, 1.015), 0.09), t, 0.95 ** i * (i ? 0.7 : 1)); t += gap; gap *= 0.72; } return low(y, 5000); };
export const whoosh = (len = 0.7) => shape(sweep(pink(len, d), t => 260 + 620 * hump(len * 0.45, len)(t), 0.9), hump(len * 0.45, len));
const box_ = (list: [number, string, number][], sec = 2.6) => inside(spread(list.map(([t, p, v]) => [box(pitch(p), v, d), t]), sec), 0.35, { t60: 2, dark: 3000 });
const strings = (list: [number, string, number, number?][], sec: number, o = {}) => list.map(([t, p, v, pan = 0]) => [pluck(pitch(p), v, d, { soft: 0.65, ...o }), t, 1, pan] as [Mono, number, number, number]);
const hall = { t60: 2.4, dark: 2600 };
const swell = (notes: [string, number, number, number][], sec: number, slow = 0.3) => notes.map(([p, at, len, v]) => [bowed([{ at: 0, midi: pitch(p), len, vel: v }], len + 1.2, d, slow), at, 0.5, 0] as [Mono, number, number, number]).filter(x => x[1] < sec);

// --- The wooden horse -------------------------------------------------------------------------------------------------

/** A knock on planks. Hollow: the belly answers. Full: somebody sits behind it. */
export function planks(full: boolean) {
	const y = mono(1.1), hit = () => shape(noise(1, d), t => Math.exp(-t / 0.003)); put(y, thud(full ? 118 : 96, full ? 0.024 : 0.06, 0.7, 700), 0);
	for (const [f, q, g] of full ? [[190, 4, 1.4], [340, 5, 0.9], [600, 5, 0.4]] : [[124, 24, 5], [218, 26, 4], [371, 26, 2.4], [655, 20, 1.2]]) put(y, band(hit(), f * d.range(0.97, 1.03), q), 0, g);
	if (full) put(y, cloth(0.16), 0.03, 0.12); return full ? y : inside(y, 0.3, { t60: 0.7, dark: 1300, size: 0.45, before: 0.004 });
}
/** Wheels that were sawn by somebody in a hurry: every turn has the same bump in it. */
function wheels(len: number, turn: number) {
	const y = mono(len), n = low(pink(len + 0.1, d), 420), w = wander(y.length, 14, d); for (let i = 0; i < y.length; i++) y[i] = n[i] * (0.8 + 0.6 * Math.abs(w[i]));
	for (let t = 0.2; t < len - 0.4; t += turn) { put(y, thud(74, 0.06, 0.9, 380), t); put(y, thud(92, 0.045, 0.45, 420), t + turn * 0.46); put(y, creak(0.24, 24, 34, [330, 590]), t + 0.12, 0.28); } return y;
}
const jingle = (n: number, len: number) => { const y = mono(len + 0.5); for (let i = 0; i < n; i++) put(y, metal(d.range(1000, 2100), 0.045, 0.2), len * d.next() ** 1.4, d.range(0.2, 0.8)); return low(y, 4000); };
/** A hall full of people two walls away: no words, only that they are pleased. */
function cheer() {
	const len = 5.5, s = new Stereo(len * SR), swell_ = (t: number) => hump(1.1, 5.3)(t);
	for (let v = 0; v < 34; v++) {
		const at = d.range(0, 1.2), l = d.range(1.4, 3.6), f = d.range(120, 290), top = d.range(1.1, 1.5), j = d.range(0.2, 0.6), m = call(l, t => f * (1 + (top - 1) * Math.sin(Math.PI * clamp(t / l) ** j)), hump(l * 0.25, l), [1, 0.8, 0.7, 0.55, 0.45, 0.3, 0.2, 0.15], 0.5);
		const y = sum(band(m.slice(), d.range(430, 620), 2), scale(band(m.slice(), d.range(900, 1200), 4), 0.5)); s.add(y, at, 0.2, d.range(-0.8, 0.8));
	}
	for (const m of [s.l, s.r]) { put(m, low(pink(len, d), 700), 0, 0.25); shape(m, swell_); low(m, 760); } for (const t of [1.6, 2.1, 3.3]) s.add(metal(1500, 0.07, 0.1), t, 0.02, d.range(-0.5, 0.5));
	return inside(s, 0.9, { t60: 1.5, dark: 900 });
}
/** In: a loose palate that flaps. Out: a small puff between the lips. */
function snore(i: number) {
	const y = mono(3.1), n = noise(1.3, d), p = mono(1.3); let t = 0; const rate = [31, 26][i];
	while (t < 1.2) { put(p, shape(n.subarray(0, 1200).slice().map(() => d.noise()) as Mono, x => Math.exp(-x / 0.007)), t, 1); t += 1 / (rate * (1 + 0.2 * t) * d.range(0.9, 1.12)); }
	const r = sum(scale(band(p.slice(), 260, 3), 1), scale(band(p.slice(), 620, 4), 0.7), scale(band(p.slice(), 1350, 4), 0.2)); put(y, shape(r, hump(0.75, 1.25)), 0, 1.3);
	put(y, air(1.1, line(0.8, 0.6, 1.1), hump(0.12, 1.1), 0.8), 1.7, 0.45); return low(y, 2400);
}
const saw = () => { const y = mono(2.9); for (let i = 0; i < 5; i++) { const l = i % 2 ? 0.4 : 0.46, n = noise(l, d), out = sum(band(n.slice(), i % 2 ? 1150 : 950, 1.6), scale(band(n.slice(), 2100, 2), 0.35)); for (let k = 0; k < out.length; k++) { const s = k / SR; out[k] *= 0.35 + 0.65 * Math.max(0, Math.sin(TAU * (62 * s + 10 * Math.sin(Math.PI * s / l) / Math.PI))); } put(y, shape(out, hump(0.1, l)), i * 0.53 + d.bell(0.015), i % 2 ? 0.75 : 1); } return low(y, 3200); };

// --- The list: how to make it, how many, how it is kept -------------------------------------------------------------------

export type Entry = { make: (i: number) => Sound; count?: number; wide?: boolean; quality?: number };
export const one = (make: (i: number) => Sound, count = 1): Entry => ({ make, count });
export const wide = (make: (i: number) => Sound, count = 1): Entry => ({ make, count, wide: true });

export const SOUNDS: Record<string, Entry> = {
	step_earth: one(underEarth, 6), step_stone: one(onStone, 6), step_straw: one(inStraw, 6), step_wood: one(onWood, 4), crumbs: one(crumbs, 3), heart: one(heart),
	hider_gasp: one(i => air(0.42, line(0.9, 1.35 + 0.1 * i, 0.3), hump(0.2, 0.33 + 0.05 * i)), 2),
	hider_breath: one(() => { const y = mono(2.9); put(y, air(1.05, line(0.85, 1.1, 1), hump(0.6, 1.05), 1), 0, 0.8); put(y, air(1.4, line(0.95, 0.7, 1.4), hump(0.3, 1.4), 0.6), 1.25, 1); return y; }, 3),
	hider_sigh: one(() => { const shake = (t: number) => 1 - 0.45 * (0.5 + 0.5 * Math.sin(TAU * 6.5 * t)) * Math.exp(-t * 2.2); return air(1.9, line(1.05, 0.62, 1.9), t => hump(0.22, 1.85)(t) * shake(t), 0.2); }, 2),
	soldier_grumble: one(() => { const y = mono(1.1); put(y, air(0.34, line(0.7, 0.5, 0.3), hump(0.05, 0.32), 1), 0, 1); put(y, creak(0.3, 30, 48, [420, 760]), 0.34, 0.5); put(y, metal(1350, 0.05, 0.2), 0.62, 0.05); return y; }, 3),
	soldier_yawn: one(() => { const y = mono(3.4); put(y, air(1.5, line(0.6, 1.25, 1.5), hump(1.0, 1.5)), 0, 0.7); put(y, air(1.7, line(1.3, 0.55, 1.7), hump(0.25, 1.65)), 1.55, 1); put(y, creak(0.35, 26, 40, [380, 700]), 2.7, 0.3); return y; }, 2),
	soldier_hum: one(i => (i ? whistle(3, NOTES.slice(6, 11), true) : whistle(5, NOTES.slice(0, 6))), 2),
	soldier_laugh: one(() => { const y = mono(1.3); for (let i = 0; i < 4; i++) put(y, air(0.15, line(0.95, 0.7, 0.15), hump(0.025, 0.14), 0.5), i * 0.19 + d.bell(0.012), [1, 0.85, 0.6, 0.35][i]); put(y, air(0.4, line(0.7, 0.9, 0.4), hump(0.25, 0.4), 1), 0.82, 0.3); return y; }, 2),
	soldier_startle: one(() => { const y = mono(1); put(y, air(0.26, line(0.8, 1.4, 0.2), hump(0.16, 0.24)), 0, 1); put(y, cloth(0.28), 0.1, 0.8); for (const t of [0.14, 0.21, 0.33]) put(y, metal(d.range(1100, 1700), 0.045), t, 0.1); put(y, thud(90, 0.04, 0.5, 400), 0.24); return y; }, 2),
	dog_whine: one(i => low(call(0.75, t => (i ? 760 : 690) * (1 + 0.32 * Math.sin(Math.PI * clamp(t / 0.7) ** 0.8)) - 130 * t, hump(0.16, 0.7), [1, 0.22, 0.1, 0.04], 0.3), 2800), 2),
	dog_pant: one(() => { const y = mono(2); for (let i = 0; i < 6; i++) { const t = i * 0.29 + d.bell(0.01); put(y, air(0.15, line(1.25, 1, 0.15), hump(0.04, 0.15)), t, 1); put(y, air(0.12, line(1.4, 1.6, 0.12), hump(0.05, 0.12)), t + 0.155, 0.45); } return y; }, 2),
	owl: wide(i => owl(i === 1), 2), fox: wide(fox), bell: wide(bell), thunder_far: wide(thunder), drip: wide(i => drip([920, 760, 1130, 610][i]), 4), gust: wide(i => gust([7, 9.5, 6][i], [380, 300, 460][i]), 3), rustle: wide(() => { const y = rustle(); return inside(y, 0.2, { t60: 0.8, dark: 2000, size: 0.6 }); }, 3),
	crickets: { ...wide(() => around(read(import.meta.dir + "/source/crickets.mp3").s, 1)), quality: 0.3 }, // the recording, with its ends folded together
	timber: wide(() => inside(creak(0.8, 14, 22, [310, 560, 940]), 0.6, { t60: 1.6, dark: 1500 }), 2), wind: { ...wide(wind), quality: 0.1 }, vault: { ...wide(vault), quality: 0 },
	whistle: one(() => whistle(-1, [[84, 0.75], [89, 0.75]])), soldier_sneeze: one(() => { const y = mono(1.5); put(y, air(0.3, line(0.8, 1.3, 0.3), hump(0.24, 0.3)), 0, 0.35); put(y, air(0.26, line(0.9, 1.45, 0.26), hump(0.21, 0.26)), 0.42, 0.5); put(y, air(0.3, line(1.5, 0.8, 0.2), hump(0.012, 0.28)), 0.78, 1.5); put(y, thud(110, 0.03, 0.4, 500), 0.79); put(y, cloth(0.3), 0.8, 0.5); return y; }),
	soldier_hiccup: one(() => { const y = mono(0.5); put(y, air(0.09, line(1, 1.7, 0.08), hump(0.05, 0.08)), 0, 1); put(y, call(0.07, t => 210 + 2600 * t, hump(0.03, 0.065), [1, 0.4, 0.15], 0.2), 0.03, 0.35); put(y, thud(120, 0.02, 0.5, 300), 0.09); return y; }),
	horse_creak: one(i => sum(creak(0.9 + 0.2 * i, 12, 19, [165, 300, 540]), scale(creak(0.6, 22, 30, [420, 800]), 0.4)), 3), horse_wheels: one(() => fade(wheels(2.5, 0.78), 0.15, 0.5), 2), wheels_loop: { make: () => { return around(Stereo.of(wheels(9 * 0.78, 0.78)), 0.78); }, quality: 0.4 },
	horse_rope: one(() => { const y = mono(1.1); put(y, creak(0.85, 60, 34, [520, 950, 1500]), 0, 1); put(y, cloth(0.6, 1100), 0.1, 0.25); return y; }, 2), horse_knock_hollow: one(() => planks(false), 2), horse_knock_full: one(() => planks(true), 2),
	horse_spear: one(() => { const y = mono(0.9); put(y, thud(130, 0.03, 0.8, 900), 0); put(y, band(shape(noise(0.1, d), t => Math.exp(-t / 0.007)), 1300, 1.2), 0, 1); put(y, creak(0.1, 90, 60, [700, 1200]), 0.012, 0.8); for (let i = 0; i < 9; i++) put(y, metal(310, 0.03, 0), 0.03 + i * 0.041, 0.1 * 0.75 ** i); return y; }, 2),
	horse_gate: wide(() => { const y = mono(3.6); put(y, creak(1.7, 11, 24, [190, 340, 610]), 0, 0.9); put(y, thud(62, 0.12, 1.2, 420), 1.95); put(y, thud(70, 0.09, 0.9, 420), 2.2); put(y, metal(520, 0.09, 0.6), 2.55, 0.22); put(y, metal(690, 0.06, 0.6), 2.68, 0.16); return inside(y, 0.5, { t60: 1.8, dark: 1500, size: 1.2, before: 0.035 }); }),
	horse_saw: one(saw), horse_hatch: one(() => { const y = mono(1.2); put(y, metal(980, 0.02, 0.6), 0, 0.2); put(y, creak(0.5, 26, 44, [390, 720]), 0.12, 0.7); put(y, wood(0.5, d, 210), 0.72, 0.8); return y; }), horse_cheer_far: wide(cheer), horse_snore: one(snore, 2), horse_rattle: one(() => jingle(11, 0.7), 2),
	cloth: one(() => cloth(), 3), coin: one(coin), page: one(page, 2), whoosh_soft: one(() => whoosh()), match_strike: one(match),
	stamp: one(() => { const y = mono(0.6); put(y, thud(105, 0.045, 1, 900), 0.09); put(y, wood(0.5, d, 260), 0.09, 0.6); put(y, cloth(0.12), 0, 0.4); return y; }),
	lantern_near: one(() => { const y = mono(1.6); put(y, flame(1.2), 0, 0.5); put(y, metal(940, 0.13, 0.15), 0.12, 0.16); put(y, metal(1090, 0.1, 0.1), 0.52, 0.1); put(y, creak(0.2, 55, 80, [900, 1400]), 0.2, 0.25); return y; }),
	near_miss: wide(() => inside(spread([...swell([["A3", 0, 0.75, 0.5], ["Bb3", 0.1, 0.65, 0.42], ["D3", 0, 0.8, 0.4]], 3, 0.35), [heart(), 0.95, 0.5]], 2.4), 0.4, hall)),
	title_open: wide(() => inside(spread([[whoosh(1.4), 0, 0.5], ...strings([[0.25, "D3", 0.35, -0.2], [0.33, "A3", 0.3, 0], [0.42, "D4", 0.3, 0.2]], 3)], 3), 0.4, hall)),
	menu_move: one(() => scale(wood(0.3, d, 520), 1)), menu_open: one(() => { const y = mono(0.4); put(y, wood(0.4, d, 330), 0); put(y, cloth(0.24), 0.02, 0.5); put(y, wood(0.3, d, 440), 0.09); return y; }),
	menu_close: one(() => { const y = mono(0.4); put(y, cloth(0.2), 0, 0.4); put(y, wood(0.4, d, 440), 0.03); put(y, wood(0.45, d, 290), 0.12); return y; }),
	card_open: one(() => { const y = mono(0.9); put(y, page(), 0, 0.5); put(y, drum(0.35, d, 82), 0.2, 0.7); return y; }),
	night_begins: wide(() => inside(spread([[drum(0.5, d, 58), 0, 0.7], ...swell([["D3", 0, 2.2, 0.4], ["A2", 0.1, 2.1, 0.3]], 4, 0.6), ...strings([[0.6, "A3", 0.4], [1.2, "F4", 0.45, 0.15]], 4)], 4.5), 0.45, hall)),
	medal: wide(() => inside(spread([...strings([[0, "D3", 0.5, -0.3], [0.1, "A3", 0.45, -0.1], [0.2, "D4", 0.45, 0.1], [0.32, "F#4", 0.55, 0.2]], 3), [box(pitch("A5"), 0.4, d), 0.5, 0.5, 0.3], [box(pitch("D6"), 0.35, d), 0.68, 0.5, 0.35]], 3), 0.4, hall)),
	unlock: wide(() => inside(spread([[metal(870, 0.03, 0.8), 0, 0.3], [metal(640, 0.05, 1), 0.16, 0.4], [wood(0.5, d, 240), 0.17, 0.7], ...strings([[0.42, "A3", 0.42], [0.66, "F4", 0.5, 0.15]], 3)], 2.8), 0.35, hall)),
	hint: wide(() => box_([[0, "A4", 0.34], [0.2, "F5", 0.36]])),
	reveal_step: wide(() => inside(spread([[pluck(38, 0.5, d, { body: BASS, soft: 0.85, stop: 0.3 }), 0], [wood(0.3, d, 390), 0, 0.5, 0.2]], 1.4), 0.25, hall)),
	reveal_found: wide(() => inside(spread([[drum(0.6, d, 62), 0, 0.8], [pluck(38, 0.6, d, { body: BASS, soft: 0.8 }), 0], ...swell([["F3", 0, 0.9, 0.4], ["Ab3", 0, 0.9, 0.34], ["B3", 0.02, 0.9, 0.3]], 3, 0.12)], 3), 0.4, hall)),
	win: wide(() => inside(spread([...strings([[0, "A3", 0.45, -0.2], [0.3, "F#4", 0.6], [0.6, "E4", 0.5, 0.1], [0.75, "D4", 0.5], [0.9, "A4", 0.6, 0.1], [0, "D3", 0.4, -0.3], [0.9, "D3", 0.45, -0.3], [0.94, "F#3", 0.35, -0.2]], 4), [box(pitch("D6"), 0.4, d), 1.2, 0.5, 0.3]], 4), 0.35, hall)),
	lose: wide(() => inside(spread([...strings([[0, "A3", 0.4, -0.2], [0.34, "F4", 0.5], [0.72, "E4", 0.44, 0.1], [1.12, "D4", 0.38], [1.6, "A3", 0.34], [0, "D3", 0.38, -0.3], [1.12, "Bb2", 0.36, -0.3], [1.6, "D2", 0.4, 0]], 4)], 4.4), 0.45, hall)),
	duel_ready: wide(() => inside(spread([[wood(0.6, d, 300), 0, 0.8], [wood(0.7, d, 300), 0.2, 0.9], [pluck(38, 0.55, d, { body: BASS, soft: 0.85, stop: 0.25 }), 0.5], [pluck(45, 0.55, d, { body: BASS, soft: 0.85, stop: 0.3 }), 0.74]], 1.8), 0.25, hall)),
};

/** The morning after the last night. Added at the end, so that chance gives every other sound the same as before. */
function birds(n: number) {
	const y = mono(4.2), sing = (at: number, notes: [number, number, number][], v: number, low_ = 1) => { for (const [f, to, len] of notes) { put(y, call(len, t => low_ * (f + (to - f) * smooth(t / len)), hump(len * 0.3, len), [1, 0.08], 0.02), at, v); at += len + 0.045 + d.range(0, 0.03); } };
	const phrase: [number, number, number][][] = [[[2900, 3500, 0.09], [3600, 3000, 0.12], [2700, 3300, 0.08], [3300, 2500, 0.2]], [[2300, 2350, 0.22], [2750, 2700, 0.2], [2300, 2100, 0.3]], [[3800, 3100, 0.05], [3800, 3100, 0.05], [3800, 3100, 0.05], [3850, 3000, 0.05], [3300, 3900, 0.14]]];
	sing(0.05, phrase[n], 1); sing(1.35 + 0.2 * n, phrase[(n + 1) % 3], 0.45, 0.92); sing(2.45, phrase[n], 0.7, 1.04); sing(3.2, phrase[(n + 2) % 3], 0.25, 0.86);
	return inside(low(y, 5200), 0.5, { t60: 1.6, dark: 3200, size: 1.3, before: 0.04 });
}
/** Far off, on somebody else's dunghill. */
function rooster() {
	const y = mono(2.6), crow = (at: number, len: number, f: (t: number) => number, v: number) => put(y, call(len, f, hump(0.04, len), [0.7, 1, 0.8, 0.5, 0.3, 0.15], 0.25), at, v);
	crow(0, 0.16, () => 560, 0.6); crow(0.24, 0.14, () => 640, 0.7); crow(0.44, 0.3, line(700, 880, 0.12), 1); crow(0.8, 1.05, t => 820 + 90 * smooth(t / 0.2) - 330 * smooth((t - 0.45) / 0.6), 0.9);
	return inside(low(band(y, 1300, 0.6), 2600), 1.3, { t60: 2.0, dark: 1700, size: 1.5, before: 0.09 });
}
Object.assign(SOUNDS, { birds: wide(birds, 3), rooster: wide(rooster) });

/** Every sound as loud as every other over its loudest tenth of a second; how loud it is in the game stands in game_audio.gd. */
export function finish(m: Sound, wideOne: boolean) {
	const s = S(m); if (!wideOne) for (let i = 0; i < s.n; i++) s.l[i] = s.r[i] = (s.l[i] + s.r[i]) / 2;
	s.each(x => high(x, 28)); s.gain(db(-18 - loudest(s, s.n > 4 * SR ? 0.4 : 0.1))); limit(s, db(-3)); let end = s.n; // no silence at the end
	while (end > 2000 && Math.max(Math.abs(s.l[end - 1]), Math.abs(s.r[end - 1])) < 0.0006) end--; return end < s.n ? s.cut(0, end).fade(0, 0.02) : s;
}
