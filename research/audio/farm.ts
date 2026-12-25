// The kitchen, and what lies under it. Most things are heard twice: up in the room, and down in the hollow through the boards.
import { Mono, SR, Stereo, TAU, band, clamp, fade, high, hz, low, mono, noise, pink, put, read, scale, shape, smooth, sum, sweep, wander } from "./dsp";
import { Entry, S, air, around, cloth, crumbs, creak, d, heart, hump, inside, line, metal, one, thud } from "./effects";
import { box, pluck, wood } from "./instruments";
import { pitch } from "./score";

const back = (m: Mono, wet: number, o: Parameters<typeof inside>[2]) => { const s = inside(m, wet, o), y = new Float64Array(s.n); for (let i = 0; i < s.n; i++) y[i] = (s.l[i] + s.r[i]) / 2; return y; };
/** A low room with a stove, a dresser and wet coats in it. */
const kitchen = (m: Mono, wet = 0.32) => back(m, wet, { t60: 0.5, dark: 2600, size: 0.42, before: 0.007, tail: 0.6 });
/** Through the boards, into a space as high as a hand: the top is gone, and the wood itself is close. */
function under(m: Mono, near = 1) {
	const y = low(low(m.slice(), 760), 1100), o = y.slice();
	for (const [f, q, g] of [[104, 6, 0.9], [188, 7, 0.7], [310, 6, 0.35]]) put(o, band(y.slice(), f, q), 0, g * near);
	return back(o, 0.4, { t60: 0.22, dark: 800, size: 0.2, before: 0.002, tail: 0.3 });
}
const hit = (long = 0.004, len = 0.3) => shape(noise(len, d), t => Math.exp(-t / long));
const body = (list: number[][], y: Mono, at: number, g = 1, long = 0.004) => { for (const [f, q, v] of list) put(y, band(hit(long), f * d.range(0.97, 1.03), q), at, g * v); return y; };

// --- On the boards ---------------------------------------------------------------------------------------------------

/** His boots: a heel with iron under it, then the sole, without hurry. */
function bootUp() {
	const y = mono(0.6), roll = d.range(0.1, 0.135); put(y, thud(d.range(88, 98), 0.045, 0.8, 520), 0); body([[152, 9, 2.2], [268, 10, 1.6], [447, 9, 0.8]], y, 0);
	put(y, metal(d.range(1500, 1750), 0.012, 0.5), 0.001, 0.07); put(y, thud(112, 0.03, 0.4, 700), roll); body([[205, 8, 0.8], [390, 8, 0.4]], y, roll); put(y, creak(0.1, 60, 80, [900, 1500]), roll + 0.02, 0.06); return kitchen(y);
}
/** The same boot from below. It is not a sound any more, it is weight. */
function bootDown() {
	const y = mono(0.95), roll = d.range(0.1, 0.135); put(y, thud(d.range(56, 63), 0.11, 1.1, 300), 0); body([[96, 14, 5], [171, 15, 3.4], [243, 12, 1.8], [410, 9, 0.6]], y, 0, 1, 0.007);
	put(y, thud(70, 0.06, 0.55, 360), roll); body([[128, 12, 2], [216, 12, 1.2]], y, roll, 1, 0.006); low(y, 900); put(y, creak(0.2, 26, 34, [240, 420]), 0.05, 0.12); return y;
}
const slipperUp = () => { const y = mono(0.4); put(y, thud(d.range(98, 112), 0.03, 0.5, 380), 0); put(y, low(shape(noise(0.12, d), hump(0.04, 0.12)), 1300), 0.03, 0.22); body([[170, 8, 0.7]], y, 0); return kitchen(y, 0.2); };
const slipperDown = () => { const y = mono(0.6); put(y, thud(d.range(68, 76), 0.07, 0.7, 260), 0); body([[110, 12, 2], [185, 12, 1.1]], y, 0, 1, 0.006); put(y, low(shape(noise(0.16, d), hump(0.06, 0.16)), 500), 0.02, 0.4); return low(y, 700); };

/** Stick and slip with a pitch that moves: rate(t) jerks a second. */
function groan(len: number, rate: (t: number) => number, parts: number[], loud: (t: number) => number, top = 2400, loose = 0.12) {
	const y = mono(len + 0.12); let t = 0; while (t < len) { put(y, shape(noise(0.005, d), x => Math.exp(-x / 0.0011)), t, loud(t) * d.range(0.7, 1)); t += 1 / Math.max(3, rate(t) * d.range(1 - loose, 1 + loose)); }
	const o = mono(len + 0.12); parts.forEach((f, i) => put(o, band(y.slice(), f, 8), 0, 1 / (1 + i * 0.35))); return fade(low(o, top), 0.004, 0.08);
}
/** The three boards that talk. One learns to know them: an old man, a question, and knuckles. */
const VOICES = [
	(i: number) => groan(1.15 + 0.15 * i, t => 19 - 9 * t + 3 * Math.sin(5 * t + i), [138, 262, 455], hump(0.35, 1.25)),
	(i: number) => sum(groan(0.34, t => 74 + 60 * t, [430, 870, 1460], hump(0.12, 0.34), 2600, 0.03), put(mono(1), groan(0.42, t => 96 + (150 + 30 * i) * t, [520, 1040, 1700], hump(0.14, 0.42), 2800, 0.03), 0.4 + 0.03 * i, 0.9)),
	(i: number) => { const y = mono(0.8); [0, 0.085, 0.13, 0.31 + 0.05 * i].forEach((t, k) => { body([[330, 14, 3], [615, 16, 2.4], [1120, 14, 1.2]], y, t, [0.6, 1, 0.75, 0.45][k], 0.0025); }); put(y, groan(0.2, () => 34, [290, 520], hump(0.05, 0.2)), 0.12, 0.5); return y; },
];
const trio = (f: (m: Mono) => Mono) => one(i => f(VOICES[i / 2 | 0](i % 2)), 6);

// --- At the table ----------------------------------------------------------------------------------------------------

const chair = (len: number, f: number) => { const y = groan(len, t => f * (1 + 0.35 * Math.sin(Math.PI * t / len)), [215, 392, 745, 1220], hump(0.06, len), 2600, 0.07); put(y, low(shape(noise(len, d), hump(0.08, len)), 260), 0, 0.5); return y; };
/** Milk into a glass: the note climbs as the glass fills. */
function milk() {
	const len = 3.6, flow = (t: number) => hump(0.3, 3.1)(t) * (1 - 0.15 * Math.sin(9 * t)), rise = (t: number) => 420 + 620 * smooth(t / 3.1), n = noise(len, d), w = wander(Math.ceil(len * SR) + 1, 24, d);
	const y = sum(shape(sweep(n, rise, 7), flow), scale(shape(sweep(pink(len, d), t => rise(t) * 2.3, 2.5), flow), 0.5), scale(shape(low(noise(len, d), 500), flow), 0.12)); for (let i = 0; i < y.length; i++) y[i] *= 1 + 0.45 * w[i];
	for (let t = 0.25; t < 3.35; t += d.range(0.012, 0.06)) { const f = rise(t) * d.range(0.8, 1.9), m = mono(0.05); let ph = 0; for (let i = 0; i < m.length; i++) { const s = i / SR; ph += f * (1 + 6 * s) / SR; m[i] = Math.sin(TAU * ph) * Math.exp(-s / 0.009); } put(y, fade(m, 0.001, 0.01), t, d.range(0.05, 0.25) * (t > 3 ? 0.5 : 1)); }
	return kitchen(low(y, 3800), 0.2);
}
const clink = (f: number, long: number, g = 1) => { const y = mono(0.6); for (const [r, v, t] of [[1, 1, 1], [1.71, 0.45, 0.6], [2.4, 0.25, 0.4]]) for (let i = 0; i < y.length; i++) y[i] += v * g * Math.sin(TAU * f * r * i / SR) * Math.exp(-i / SR / (long * t)); return fade(low(y, 5200), 0.0006, 0.1); };
const glassDown = (full: number) => { const y = mono(0.7); put(y, clink(1650 - 420 * full, 0.035), 0, 0.35); put(y, thud(150, 0.022, 0.6, 1100), 0); body([[240, 9, 1.4], [520, 9, 0.8]], y, 0); put(y, clink(1690 - 420 * full, 0.02), 0.052, 0.09); return y; };
/** A nib on rough paper, in short strokes that are letters, and at the end the full stop. */
function pen(words: number) {
	const y = mono(4); let t = 0.05;
	for (let w = 0; w < words; w++) { const strokes = 4 + Math.floor(d.next() * 5);
		for (let k = 0; k < strokes; k++) { const len = d.range(0.045, 0.13), n = noise(len, d), grain = wander(n.length + 1, 330, d), up = k % 2; for (let i = 0; i < n.length; i++) n[i] *= Math.max(0.08, 0.35 + 0.8 * grain[i]);
			const m = sweep(n, line(up ? 3300 : 2100, up ? 2700 : 2900, len), 1.3); shape(m, hump(len * 0.3, len, 0.7)); put(y, m, t, up ? 0.55 : 1); put(y, band(m.slice(), 480, 2), t, 0.9); t += len + d.range(0.004, 0.03); }
		t += d.range(0.09, 0.2); }
	t += 0.22; put(y, thud(260, 0.01, 0.5, 1800), t); put(y, clink(2300, 0.006), t, 0.12); return kitchen(low(y.slice(0, Math.ceil((t + 0.3) * SR)), 4800), 0.12);
}
// His watch, and the little key that winds it.
const snap = (f: number, v: number) => { const y = mono(0.4); put(y, metal(f, 0.007, 0.8), 0, 0.5 * v); put(y, metal(f * 1.37, 0.012, 0.6), 0.016, 0.8 * v); body([[900, 6, 0.6]], y, 0.016, v, 0.001); return y; };
/** Turn, and take hold again. The last turn is short, for then it slips. */
function winding() { const y = mono(4.4); let t = 0.1; [9, 10, 9, 4].forEach((n, k) => { for (let i = 0; i < n; i++) { body([[2700, 7, 1], [4100, 7, 0.7], [1250, 6, 0.5]], y, t, d.range(0.7, 1), 0.0009); t += 0.055 + 0.03 * (i / n) + d.range(0, 0.006); } put(y, cloth(0.12, 1500), t + 0.05, 0.12); t += k < 2 ? 0.36 : 0.25; }); return kitchen(y.slice(0, Math.ceil((t + 0.1) * SR)), 0.12); }
/** A small steel key falls on oak, and jumps. */
function ring(v: number) { const y = mono(1); let t = 0, g = 1, gap = 0.2; while (gap > 0.012) { for (const [r, a] of [[1, 1], [1.52, 0.7], [2.31, 0.35]]) put(y, metal(3150 * r * d.range(0.99, 1.01), 0.05 * g + 0.015, 0.6), t, 0.5 * a * g * v); body([[420, 9, 1.2], [780, 9, 0.7]], y, t, g, 0.002); t += gap; gap *= 0.62; g *= 0.62; } return y; }
/** And rolls: round and round over its own bit, slower and slower, until there is no floor under it any more. */
function rolling(tone: number[], top: number) { const len = 2.05, y = mono(len + 0.1); let t = 0, k = 0; const speed = (x: number) => 0.1 + 0.9 * (1 - x / len) ** 1.3, w = wander(Math.ceil(len * SR) + 1, 9, d), n = noise(len, d);
	for (let i = 0; i < n.length; i++) n[i] *= speed(i / SR) * (0.6 + 0.5 * w[i]); tone.forEach((f, i) => put(y, band(n.slice(), f, 4), 0, 0.5 / (i + 1))); put(y, band(n.slice(), 340, 2), 0, 0.5);
	while (t < len) { const v = speed(t); body([[tone[0], 9, 0.8], [tone[1], 9, 0.5], [520, 8, 0.8]], y, t, (k++ % 5 ? 0.35 : 1) * (0.35 + 0.65 * v), 0.0013); t += 0.052 / v; } return low(y, top); }
/** Five seconds of a bent wire in a crack, that feels about, and now and then touches the key. */
function wire(bright: number) { const y = mono(5); let t = 0.15; while (t < 4.5) { const l = d.range(0.15, 0.45), up = d.next() < 0.5; put(y, sweep(shape(noise(l, d), hump(l * 0.4, l)), line(up ? 900 : 1500, up ? 1700 : 800, l), 3), t, d.range(0.4, 0.9)); body([[640, 9, 1], [1150, 9, 0.7]], y, t + l, d.range(0.3, 0.9), 0.002); if (d.next() < 0.45) put(y, metal(3150, 0.03, 0.5), t + l, 0.25 * bright); t += l + d.range(0.08, 0.3); } put(y, metal(3150, 0.09, 0.4), 4.6, 0.5 * bright); return y; }
/** Down where they lie, on a stone beside somebody's ear. */
const ping = () => { const y = mono(1.6); for (const [f, a, l] of [[2960, 1, 0.16], [4490, 0.4, 0.09], [6820, 0.14, 0.05]]) for (const [at, g] of [[0, 1], [0.13, 0.22], [0.19, 0.1]]) put(y, metal(f, l, 0), at, a * g); return back(low(y, 7000), 0.4, { t60: 0.4, dark: 3000, size: 0.15, before: 0.002, tail: 0.3 }); };
/** 126 ticks in 25 seconds: begun together with the clock on the wall it goes slowly ahead of it, and after 25 seconds they meet again. */
function watch() { const s = mono(25.3); for (let i = 0; i < 126; i++) { const m = mono(0.06); body(i % 2 ? [[3300, 9, 1], [5200, 8, 0.6]] : [[2800, 9, 1], [4700, 8, 0.7]], m, 0, d.range(0.9, 1), 0.0008); body([[1100, 6, 0.4]], m, 0.009, 0.6, 0.0008); put(s, m, i * 25 / 126 + 0.002, 1); } return Stereo.of(s).wrap(25 * SR); }
const gloves = () => { const y = mono(1.7); for (const t of [0, 0.34, 0.65, 0.95]) { put(y, groan(0.17, x => 85 + 190 * x, [640, 1180, 1900], hump(0.1, 0.17), 3000), t, 0.8); put(y, cloth(0.18, 1100), t, 0.5); } put(y, shape(noise(0.05, d), hump(0.003, 0.03)), 1.27, 0.14); put(y, cloth(0.3, 900), 1.25, 0.6); return kitchen(low(y, 3400), 0.15); };

// --- Below: three people who may not be there -----------------------------------------------------------------------------

const WHO = [1.04, 0.82, 1.42]; // the one with the scarf, the old one, the small one: how small the throat is
const calm = (k: number) => { const y = mono(3.4), w = WHO[k], s = 1 - 0.12 * k; put(y, air(1.15 * s, line(0.85 * w, 1.08 * w, 1.1), hump(0.6 * s, 1.15 * s), 1), 0, 0.7); put(y, air(1.5 * s, line(0.98 * w, 0.72 * w, 1.4), hump(0.35 * s, 1.5 * s), 0.8), 1.35 * s, 1); return low(y, 2900); };
const short = (k: number) => { const y = mono(1.2), w = WHO[k], shake = (t: number) => 1 - 0.4 * (0.5 + 0.5 * Math.sin(TAU * 11 * t)); put(y, shape(air(0.36, line(0.95 * w, 1.3 * w, 0.3), hump(0.2, 0.36), 0.3), shake), 0, 1); put(y, shape(air(0.44, line(1.15 * w, 0.85 * w, 0.4), hump(0.1, 0.44), 0.3), shake), 0.44, 0.9); return low(y, 3300); };
/** A real cough (the old man of the well), into a sleeve; smaller people have a higher one. */
function cough(k: number, stop = 0) {
	const { s, rate } = read(import.meta.dir + "/../../godot/assets/audio/cough.wav"), fast = rate / SR * [1.26, 1, 1.62][k], n = Math.floor((stop ? stop * fast : Math.min(0.85, s.n / SR / fast)) * SR), y = new Float64Array(stop ? Math.floor(stop * SR) : n);
	for (let i = 0; i < y.length; i++) { const p = i * fast, a = Math.floor(p), u = p - a; y[i] = (s.l[a] ?? 0) * (1 - u) + (s.l[a + 1] ?? 0) * u; } return fade(low(low(y, 1000 + 250 * k), 1500), 0.003, stop ? 0.03 : 0.2);
}
const gulp = () => { const y = mono(0.5), m = mono(0.16); let ph = 0; for (let i = 0; i < m.length; i++) { const t = i / SR; ph += (190 - 620 * t) / SR; m[i] = Math.sin(TAU * ph) * hump(0.03, 0.15)(t); } put(y, m, 0.05, 0.8); put(y, band(hit(0.003), 820, 5), 0.02, 0.5); put(y, band(hit(0.003), 560, 6), 0.19, 0.6); return low(y, 1500); };
const hands = () => { const y = mono(0.4); put(y, cloth(0.2, 850), 0, 0.7); put(y, low(shape(noise(0.08, d), t => Math.exp(-t / 0.012)), 800), 0.09, 1.1); put(y, low(shape(noise(0.08, d), t => Math.exp(-t / 0.01)), 700), 0.13, 0.6); return y; };
const sob = (k: number) => { const y = mono(1.5), w = WHO[k]; [0, 0.17, 0.31].forEach((t, i) => put(y, air(0.13, line(1.0 * w, 1.35 * w, 0.12), hump(0.08, 0.13), 0.5), t, [0.7, 1, 0.8][i])); put(y, shape(air(0.7, line(1.1 * w, 0.75 * w, 0.7), hump(0.15, 0.7), 0.4), t => 1 - 0.5 * (0.5 + 0.5 * Math.sin(TAU * 7 * t))), 0.55, 0.7); return low(y, 2400); };
const letGo = (loud: boolean) => { const y = mono(3); if (loud) { put(y, air(0.3, line(1.35, 0.8, 0.25), hump(0.012, 0.3)), 0, 1.4); put(y, air(0.42, line(0.9, 1.5, 0.35), hump(0.28, 0.42)), 0.36, 1); put(y, air(0.6, line(1.2, 0.8, 0.5), hump(0.1, 0.6)), 0.86, 0.8); put(y, air(0.4, line(0.9, 1.3, 0.35), hump(0.24, 0.4)), 1.55, 0.6); put(y, air(0.7, line(1.1, 0.7, 0.7), hump(0.15, 0.7)), 2.02, 0.5); }
	else put(y, shape(air(1.9, line(1.02, 0.6, 1.8), hump(0.28, 1.9), 0.7), t => 1 - 0.3 * (0.5 + 0.5 * Math.sin(TAU * 6 * t)) * Math.exp(-t)), 0, 1); return low(y, 3200); };
const dust = () => { const y = mono(1.9); for (let i = 0; i < 44; i++) { const t = 1.7 * d.next() ** 1.6; put(y, band(shape(noise(0.012, d), x => Math.exp(-x / 0.0016)), d.range(1300, 3400), 2.5), t, d.range(0.1, 0.8) * (1 - t / 1.9)); } return y; };
const body_ = () => { const y = cloth(0.9, 620); put(y, groan(0.25, () => 24, [260, 430], hump(0.1, 0.25), 1200), 0.35, 0.25); return low(y, 1500); };

// --- What he hums -----------------------------------------------------------------------------------------------------------

/** Something small and pleased. The last note is a file of its own: the second time, slower, he does not sing it. */
const HUM: [string, number][] = [["F#3", 1], ["A3", 1], ["B3", 0.5], ["A3", 0.5], ["F#3", 2], ["D3", 1], ["E3", 1], ["G3", 1], ["A3", 0.5], ["G3", 0.5], ["E3", 1.5], ["C#3", 1]];
/** A closed mouth: a soft voice of which only the nose is heard, a little unsteady, with a breath between the lines. */
function hum(notes: [string, number][], spb: number) {
	const len = notes.reduce((a, n) => a + n[1], 0) * spb + 0.8, y = mono(len), roam = wander(y.length, 3, d), shake = wander(y.length, 11, d); let at = 0.1, ph = 0, p = pitch(notes[0][0]) - 0.7, a = 0;
	const list = notes.map(([n, l], i) => { const r = { p: pitch(n) + d.bell(0.09), a: at + d.bell(0.02), l: l * spb - (i === 5 ? 0.28 : 0.035) }; at += l * spb; return r; });
	const formant = (f: number) => 1 / (1 + ((f - 255) / 120) ** 2) + 0.16 / (1 + ((f - 1020) / 170) ** 2) + 0.05 / (1 + ((f - 2150) / 260) ** 2) + 0.015;
	for (let i = 0; i < y.length; i++) { const t = i / SR; let n = list[0]; for (const x of list) if (t >= x.a) n = x; const into = t - n.a, on = into >= 0 && into < n.l ? 0.8 + 0.2 * Math.sin(Math.PI * clamp(into / n.l)) : 0;
		p += (n.p - p) * 0.0008; a += (on - a) * (on > a ? 0.0009 : 0.0006); const f = hz(p + 0.12 * roam[i] + 0.05 * shake[i] + 0.2 * smooth((into - 0.35) / 0.4) * Math.sin(TAU * 5.1 * t)); ph += f / SR;
		if (a > 0.0005) { let s = 0; for (let k = 1; k < 17; k++) s += Math.sin(TAU * ph * k) * formant(f * k) / k ** 0.75; y[i] = s * a * (1 + 0.1 * shake[i]); } }
	const nose = band(noise(len, d), 1000, 1), env = low(y.map(Math.abs) as Mono, 12); for (let i = 0; i < y.length; i++) y[i] += nose[i] * env[i] * 0.12;
	put(y, air(0.26, line(0.8, 1.05, 0.26), hump(0.18, 0.26), 1), (list[6]?.a ?? 99) - 0.27, 0.05); return kitchen(low(y, 2400), 0.25);
}

// --- Always there --------------------------------------------------------------------------------------------------------------

function rain() {
	const s = new Stereo(27 * SR); for (const m of [s.l, s.r]) { const roof = low(high(pink(27, d), 260), 1500), pane = band(noise(27, d), 2600, 0.7), w = wander(m.length, 0.3, d); for (let i = 0; i < m.length; i++) m[i] = roof[i] * (1 + 0.3 * w[i]) + pane[i] * 0.05 * (1 + 0.5 * w[i]); }
	for (let i = 0; i < 1100; i++) s.add(band(shape(noise(0.014, d), t => Math.exp(-t / 0.002)), d.range(900, 3200), 3), 26.9 * d.next(), d.range(0.05, 0.4) ** 1.5, d.range(-0.9, 0.9)); // on the sill, one by one
	return around(s, 3);
}
function stove() { const s = new Stereo(23 * SR); const n = low(pink(23, d), 240), w = wander(n.length, 2.4, d); for (let i = 0; i < n.length; i++) n[i] *= 1 + 0.6 * w[i]; s.add(n, 0, 0.6); let t = 0.4; while (t < 22.8) { const k = d.next() < 0.3 ? 3 : 1; for (let j = 0; j < k; j++) s.add(low(shape(noise(0.012, d), x => Math.exp(-x / d.range(0.0008, 0.003))), 3200), Math.min(22.9, t + j * d.range(0.02, 0.07)), d.range(0.1, 0.7), d.range(-0.2, 0.2)); t += d.range(0.15, 1.4); } return around(s, 3); }
/** Eight seconds of the clock, to the sample. Its two sides are not quite alike, as in every old clock. */
function clock() {
	const n = 8 * SR, s = mono(8.6); for (let i = 0; i < 8; i++) { const tock = i % 2, m = mono(0.5), g = d.range(0.9, 1); body(tock ? [[232, 12, 2.6], [395, 14, 2], [810, 12, 1.1]] : [[262, 12, 2], [470, 14, 1.8], [1020, 12, 1.3], [1900, 8, 0.5]], m, 0, g, 0.0022); body([[1500, 9, 0.5]], m, 0.021, 0.5, 0.0012); put(s, kitchen(m, 0.25), i + 0.25 + tock * 0.012, 1); }
	const y = Stereo.of(s).wrap(n); return y;
}
const warn = () => { const y = mono(1.7); put(y, groan(1.0, t => 52 + 30 * t, [620, 1240, 1900], hump(0.2, 1), 2800, 0.04), 0, 0.5); put(y, thud(120, 0.03, 0.7, 700), 1.02); body([[240, 10, 2], [520, 10, 1.4]], y, 1.02); return kitchen(y); };
/** The note that is there for a while before anybody hears it. */
function note() { const s = new Stereo(27 * SR); for (const [m, o] of [[s.l, 0], [s.r, 1]] as const) { const f = hz(38); for (let k = 1; k <= 9; k++) { const w = wander(m.length, 0.15 + 0.03 * k, d), g = [1, 0.7, 0.5, 0.26, 0.2, 0.1, 0.07, 0.04, 0.03][k - 1], c = f * k * (1 + (o ? 1 : -1) * 0.0007), p = d.next(); for (let i = 0; i < m.length; i++) m[i] += g * (1 + 0.45 * w[i]) * Math.sin(TAU * (c * i / SR + p)); } } const o = around(s, 3); o.each(m => { for (let i = 0; i < m.length; i++) m[i] *= Math.sin(Math.PI / 2 * clamp(Math.min(i, m.length - i) / SR / 2.5)); }); return o; } // it takes a breath where it begins again
function simmer(sing: boolean) {
	const len = 15, s = new Stereo(len * SR); if (sing) { const w = wander(s.n, 5, d), y = mono(len); let a = 0, b = 0; for (let i = 0; i < y.length; i++) { a += 1480 * (1 + 0.006 * w[i]) / SR; b += 1493 * (1 + 0.005 * w[i]) / SR; y[i] = (Math.sin(TAU * a) + 0.5 * Math.sin(TAU * b)) * (1 + 0.3 * w[i]) + 0.06 * Math.sin(2 * TAU * a); } const h = band(noise(len, d), 1700, 1.2); for (let i = 0; i < y.length; i++) y[i] = y[i] * 0.5 + h[i] * 0.8; s.add(y, 0); }
	else { s.add(low(pink(len, d), 700), 0, 0.7); for (let i = 0; i < 520; i++) { const f = d.range(240, 760), m = mono(0.06); let ph = 0; for (let k = 0; k < m.length; k++) { const t = k / SR; ph += f * (1 + 7 * t) / SR; m[k] = Math.sin(TAU * ph) * Math.exp(-t / 0.013); } s.add(fade(m, 0.001, 0.01), (len - 0.1) * d.next(), d.range(0.05, 0.3), d.range(-0.3, 0.3)); } } return around(s, 2);
}
const ears = () => { const s = new Stereo(14 * SR); for (const m of [s.l, s.r]) { const y = band(low(noise(14, d), 420), 170, 0.8), w = wander(m.length, 0.7, d); for (let i = 0; i < m.length; i++) m[i] = y[i] * (1 + 0.25 * w[i]); } return around(s, 2); };

const loop = (make: () => Stereo, quality = 0.2): Entry => ({ make, wide: true, quality });
export const LOOPS = ["rain", "stove", "clock", "note", "kettle", "kettle_sings", "ears", "watch"];
export const FARM: Record<string, Entry> = {
	rain: loop(rain, 0.1), stove: loop(stove, 0.6), clock: loop(clock, 0.4), note: loop(note, 0.9), kettle: loop(() => simmer(false), 0.6), kettle_sings: loop(() => simmer(true), 0.3), ears: loop(ears, 0.8), watch: loop(watch, 0.4),
	boot_up: one(bootUp, 6), boot_down: one(bootDown, 6), slipper_up: one(slipperUp, 4), slipper_down: one(slipperDown, 4), creak_up: trio(m => kitchen(m)), creak_down: trio(m => under(m)),
	chair_up: one(i => kitchen(chair(i ? 0.62 : 0.8, i ? 58 : 44)), 2), chair_down: one(i => under(chair(i ? 0.62 : 0.8, i ? 58 : 44)), 2), milk: one(milk), glass_up: one(i => kitchen(glassDown(1 - i)), 2), glass_down: one(i => under(glassDown(1 - i)), 2),
	pen: one(i => pen([3, 4, 2][i]), 3), pen_down: one(() => { const y = mono(0.7); put(y, clink(1250, 0.014), 0, 0.3); body([[380, 9, 1.4], [760, 9, 0.8]], y, 0); body([[380, 9, 1], [760, 9, 0.6]], y, 0.07, 0.5); put(y, low(shape(noise(0.3, d), hump(0.02, 0.28)), 900), 0.08, 0.1); return kitchen(y); }),
	book_open: one(() => { const y = mono(0.9); put(y, groan(0.25, () => 60, [420, 800], hump(0.1, 0.25)), 0, 0.4); put(y, cloth(0.25, 1700), 0.15, 0.6); put(y, thud(140, 0.02, 0.5, 900), 0.42); return kitchen(y, 0.2); }), book_shut: one(() => { const y = mono(0.5); put(y, thud(125, 0.03, 0.9, 1300), 0.02); put(y, cloth(0.12, 1500), 0, 0.4); return kitchen(y); }),
	watch_open: one(() => kitchen(snap(3100, 0.8), 0.12)), watch_shut: one(() => { const y = mono(0.5); put(y, snap(2300, 1), 0.02); put(y, thud(330, 0.008, 0.4, 1600), 0.022); return kitchen(y, 0.35); }), wind: one(winding),
	pump: one(i => { const y = mono(1.05); put(y, groan(0.3, t => 40 + 50 * t, [380, 760, 1300], hump(0.1, 0.3), 2400), 0, 0.6); put(y, metal(620, 0.03, 0.5), 0.3, 0.3); put(y, sweep(shape(noise(0.5, d), hump(0.08, 0.5)), line(500, 1100 + 150 * i, 0.45), 2), 0.33, 1); put(y, thud(130, 0.03, 0.6, 700), 0.86); return kitchen(y, 0.25); }, 2),
	poke: one(() => { const y = mono(2.9); put(y, groan(0.3, () => 55, [700, 1300], hump(0.1, 0.3)), 0, 0.4); for (const t of [0.35, 0.62, 0.8, 1.15, 1.35, 1.7, 2.1, 2.25]) { put(y, metal(d.range(520, 900), 0.05, 0.7), t, d.range(0.3, 0.6)); put(y, thud(140, 0.02, 0.6, 1200), t, d.range(0.4, 0.9)); put(y, low(shape(noise(0.25, d), hump(0.03, 0.25)), 1500), t, 0.4); } return kitchen(y, 0.35); }),
	key_soft: one(() => { const y = mono(0.5); put(y, low(shape(noise(0.1, d), t => Math.exp(-t / 0.012)), 700), 0, 1); put(y, metal(3150, 0.02, 0.6), 0.004, 0.08); put(y, low(shape(noise(0.06, d), t => Math.exp(-t / 0.01)), 600), 0.13, 0.35); return kitchen(y, 0.15); }),
	key_up: one(() => { const y = mono(1.5); for (const t of [0, 0.22, 0.38, 0.7]) { body([[900, 8, 0.8], [1700, 8, 0.6]], y, t, 0.5, 0.002); put(y, metal(3150, 0.012, 0.6), t, 0.12); } put(y, metal(3150, 0.07, 0.4), 0.95, 0.5); put(y, thud(300, 0.01, 0.4, 1200), 0.95); return kitchen(y, 0.2); }),
	wire_up: one(() => kitchen(wire(1), 0.15)), wire_down: one(() => under(wire(0.4), 1.4)),
	key_ring_up: one(() => kitchen(ring(1), 0.3)), key_ring_down: one(() => under(ring(0.6))), key_roll_up: one(() => kitchen(rolling([2900, 4600], 5000), 0.25)), key_roll_down: one(() => under(rolling([430, 760], 1300))), key_ping: one(ping),
	knee_up: one(() => { const y = mono(1.6); put(y, cloth(0.8, 800), 0, 0.8); put(y, creak(0.3, 45, 60, [500, 900]), 0.3, 0.2); put(y, thud(84, 0.05, 0.8, 420), 0.82); body([[160, 9, 1.6]], y, 0.82); return kitchen(y, 0.2); }), knee_down: one(() => { const y = under((() => { const c = mono(1.6); put(c, cloth(0.8, 700), 0, 0.5); put(c, thud(62, 0.1, 1, 320), 0.82); body([[104, 13, 4], [182, 13, 2.4]], c, 0.82, 1, 0.007); return c; })()); put(y, dust(), 0.85, 0.06); return y; }),
	crack: one(i => { const y = mono(3); put(y, air(1.1, line(0.7, 0.86, 1), hump(0.7, 1.1), 1), 0, 0.6); put(y, air(1.5, line(0.82, 0.62, 1.3), hump(0.4, 1.5), 0.9), 1.25 + 0.1 * i, 1); return low(band(y.slice(), 900, 0.6).map((v, k) => v + 0.35 * y[k]) as Mono, 3600); }, 2),
	gloves: one(gloves), swallow: one(() => kitchen(gulp(), 0.1), 2), laugh: one(() => { const y = mono(1.2); for (let i = 0; i < 3; i++) put(y, air(0.14, line(0.85, 0.65, 0.14), hump(0.03, 0.14), 0.8), i * 0.21 + d.bell(0.012), [0.9, 1, 0.55][i]); put(y, air(0.4, line(0.7, 0.85, 0.4), hump(0.25, 0.4), 1), 0.75, 0.35); return kitchen(y, 0.2); }, 2),
	coat: one(() => { const y = mono(1); put(y, cloth(0.7, 780), 0, 1); put(y, creak(0.3, 50, 70, [500, 900]), 0.2, 0.3); return kitchen(y, 0.2); }), mat: one(() => { const y = mono(1.9); [0, 0.42, 0.95, 1.33].forEach((t, i) => put(y, sweep(shape(noise(0.3, d), hump(0.1, 0.3)), line(700, 1500, 0.3), 1), t, i % 2 ? 0.8 : 1)); return kitchen(low(y, 2600), 0.2); }),
	door_knock: one(() => { const y = mono(1.6); [0, 0.36, 0.72].forEach((t, i) => { put(y, thud(122, 0.03, 0.8, 800), t, [1, 0.85, 0.95][i]); body([[205, 12, 3.5], [360, 13, 2.2], [640, 10, 0.9]], y, t, [1, 0.85, 0.95][i], 0.003); }); return kitchen(y, 0.45); }), door_open: one(() => { const y = mono(1.9); put(y, metal(760, 0.025, 0.7), 0, 0.25); body([[420, 9, 1.2]], y, 0.02); put(y, groan(1.1, t => 30 + 26 * Math.sin(2.4 * t), [240, 470, 830], hump(0.3, 1.1)), 0.18, 0.55); return kitchen(y); }), door_shut: one(() => { const y = mono(1); put(y, groan(0.3, () => 34, [260, 480], hump(0.1, 0.3)), 0, 0.3); put(y, thud(84, 0.07, 1, 600), 0.32); put(y, metal(700, 0.025, 0.7), 0.36, 0.2); return kitchen(y, 0.4); }),
	table_up: one(() => kitchen(sum(groan(2.3, t => 27 + 13 * Math.sin(3 * t), [96, 182, 325, 610], hump(0.25, 2.3), 1800), scale(low(shape(noise(2.3, d), hump(0.3, 2.3)), 200), 0.7)))), table_down: one(() => { const y = under(sum(groan(2.3, t => 27 + 13 * Math.sin(3 * t), [96, 182, 325, 610], hump(0.25, 2.3), 1800), scale(low(shape(noise(2.3, d), hump(0.3, 2.3)), 200), 0.9))); put(y, dust(), 0.7, 0.05); return y; }),
	board_lift: one(() => { const y = mono(2); put(y, groan(0.45, t => 150 + 160 * t, [720, 1350, 2100], hump(0.3, 0.45), 3000, 0.03), 0, 0.5); put(y, groan(0.7, t => 16 + 10 * t, [170, 330, 610], hump(0.3, 0.7)), 0.4, 1); put(y, thud(90, 0.05, 0.6, 500), 1.25); return kitchen(y); }),
	nail: one(() => { const y = mono(1.5); [0, 0.38, 0.74].forEach((t, i) => { put(y, metal(980 + 160 * i, 0.03, 0.6), t, 0.35); put(y, thud(118 + 12 * i, 0.035, 0.9, 900), t); body([[260, 9, 2], [540, 9, 1]], y, t); }); return kitchen(y); }), rug: one(() => { const y = mono(1.2); put(y, cloth(0.6, 700), 0, 1); put(y, low(shape(noise(0.3, d), t => Math.exp(-t / 0.05)), 420), 0.5, 1); put(y, thud(66, 0.06, 0.5, 240), 0.5); return kitchen(y, 0.2); }), cup: one(() => { const y = mono(0.6); put(y, clink(1180, 0.03), 0, 0.5); put(y, thud(170, 0.015, 0.4, 900), 0.01); put(y, clink(1240, 0.02), 0.11, 0.2); return kitchen(y); }, 2), blanket: one(() => low(sum(cloth(0.8, 640), put(mono(1.4), cloth(0.6, 560), 0.55, 0.8)), 1900)), sweep: one(() => { const y = mono(1.5); [0, 0.5, 0.95].forEach(t => put(y, sweep(shape(noise(0.42, d), hump(0.2, 0.42)), line(1300, 2400, 0.4), 0.8), t, 0.8)); return kitchen(low(y, 3600), 0.15); }),
	folk1_calm: one(() => calm(0), 2), folk2_calm: one(() => calm(1), 2), folk3_calm: one(() => calm(2), 2), folk1_short: one(() => short(0), 2), folk2_short: one(() => short(1), 2), folk3_short: one(() => short(2), 2),
	folk1_cough: one(() => cough(0)), folk2_cough: one(() => cough(1)), folk3_cough: one(() => cough(2)), folk1_tickle: one(() => sum(gulp(), put(mono(0.9), short(0), 0.25, 0.5))), folk2_tickle: one(() => sum(gulp(), put(mono(0.9), short(1), 0.25, 0.5))), folk3_tickle: one(() => sob(2)),
	cough_swallowed: one(k => { const y = mono(0.8); put(y, cough(k, 0.11), 0, 0.9); put(y, hands(), 0.03, 0.8); put(y, gulp(), 0.3, 0.6); return low(y, 1100); }, 3), sob: one(k => sob(k + 1), 2), hands: one(hands, 2), breath_in: one(() => low(air(0.62, line(0.82, 1.35, 0.5), hump(0.42, 0.62)), 3300), 2), breath_out: one(() => letGo(false), 2), breath_burst: one(() => letGo(true)), dust: one(dust, 3), shift: one(body_, 3),
	hum: one(() => hum(HUM, 0.6)), hum_slow: one(() => hum(HUM, 1.05)), hum_last: one(() => hum([["D3", 2.6]], 1)), clock_warns: one(warn),
	light: { make: () => { const y = new Stereo(5 * SR); const n = sweep(pink(3, d), t => 300 + 900 * hump(1.2, 3)(t), 0.8); y.add(shape(n, hump(1.4, 3)), 0, 0.5); y.add(pluck(38, 0.35, d, { soft: 0.9 }), 0.2, 0.7); return y; }, wide: true },
	morning_after: { make: () => inside((() => { const y = new Stereo(9 * SR); [["A4", 0, 0.34], ["F5", 0.9, 0.4], ["E5", 2.6, 0.32], ["D5", 3.5, 0.34], ["A4", 5.2, 0.28]].forEach(([p, t, v]) => y.add(box(pitch(p as string), v as number, d), t as number, 0.6, 0.1)); return y; })(), 0.4, { t60: 2.4, dark: 2600 }), wide: true },
};
