// The sound workshop: buffers, filters, a room, loudness, and writing files. No packages; only libsndfile (through Bun)
// for writing ogg. 44100 Hz everywhere.
import { dlopen, FFIType, ptr } from "bun:ffi";

export const SR = 44100;
export const TAU = Math.PI * 2;
export const hz = (midi: number) => 440 * 2 ** ((midi - 69) / 12);
export const db = (x: number) => 10 ** (x / 20);
export const todb = (x: number) => 20 * Math.log10(Math.max(x, 1e-9));
export const clamp = (x: number, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const smooth = (x: number) => { x = clamp(x); return x * x * (3 - 2 * x); };

/** Chance that comes out the same every time. */
export class Dice {
	constructor(private s: number) { this.s = (s * 2654435761) >>> 0 || 1; }
	/** Begins again, for a sound that has to come out the same whatever was made before it. */
	again(name: string) { let h = 2166136261; for (const c of name) h = Math.imul(h ^ c.charCodeAt(0), 16777619); this.s = h >>> 0 || 1; }
	next() {
		this.s = (this.s + 0x6d2b79f5) >>> 0;
		let t = this.s;
		t = Math.imul(t ^ (t >>> 15), t | 1);
		t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	}
	range(a: number, b: number) { return a + (b - a) * this.next(); }
	noise() { return this.next() * 2 - 1; }
	/** Around zero, about `sd` wide, never more than three times that. */
	bell(sd: number) { return clamp(Math.sqrt(-2 * Math.log(this.next() + 1e-12)) * Math.cos(TAU * this.next()), -3, 3) * sd; }
	pick<T>(list: T[]) { return list[Math.floor(this.next() * list.length)]; }
}

export type Mono = Float64Array;
export const mono = (seconds: number) => new Float64Array(Math.ceil(seconds * SR));

export class Stereo {
	l: Mono; r: Mono;
	constructor(public n: number) { this.l = new Float64Array(n); this.r = new Float64Array(n); }
	static of(m: Mono) { const s = new Stereo(m.length); s.l.set(m); s.r.set(m); return s; }
	/** pan -1 left to 1 right, equal power. */
	add(m: Mono, at: number, gain = 1, pan = 0) {
		const i0 = Math.round(at * SR), a = (pan + 1) * Math.PI / 4;
		const gl = Math.cos(a) * Math.SQRT2 * gain, gr = Math.sin(a) * Math.SQRT2 * gain;
		for (let i = Math.max(0, -i0), e = Math.min(m.length, this.n - i0); i < e; i++) { this.l[i0 + i] += m[i] * gl; this.r[i0 + i] += m[i] * gr; }
		return this;
	}
	mix(o: Stereo, gain = 1, at = 0) {
		const i0 = Math.round(at * SR);
		for (let i = Math.max(0, -i0), e = Math.min(o.n, this.n - i0); i < e; i++) { this.l[i0 + i] += o.l[i] * gain; this.r[i0 + i] += o.r[i] * gain; }
		return this;
	}
	gain(g: number) { for (let i = 0; i < this.n; i++) { this.l[i] *= g; this.r[i] *= g; } return this; }
	each(f: (m: Mono) => void) { f(this.l); f(this.r); return this; }
	cut(from: number, to: number) { const s = new Stereo(to - from); s.l.set(this.l.subarray(from, to)); s.r.set(this.r.subarray(from, to)); return s; }
	/** What rings on after the end comes back at the beginning, so that the loop has no seam at all. */
	wrap(n: number) {
		const s = new Stereo(n);
		for (let i = 0; i < this.n; i++) { s.l[i % n] += this.l[i]; s.r[i % n] += this.r[i]; }
		return s;
	}
	fade(inS: number, outS: number) { this.each(m => fade(m, inS, outS)); return this; }
	peak() { let p = 0; for (let i = 0; i < this.n; i++) p = Math.max(p, Math.abs(this.l[i]), Math.abs(this.r[i])); return p; }
}

export function fade(m: Mono, inS: number, outS: number) {
	const a = Math.floor(inS * SR), b = Math.floor(outS * SR), n = m.length;
	for (let i = 0; i < a && i < n; i++) m[i] *= 0.5 - 0.5 * Math.cos(Math.PI * i / a);
	for (let i = 0; i < b && i < n; i++) m[n - 1 - i] *= 0.5 - 0.5 * Math.cos(Math.PI * i / b);
	return m;
}

// --- Filters ---------------------------------------------------------------------------------------------------------

type Coef = [number, number, number, number, number];
export function coef(kind: "low" | "high" | "band" | "peak" | "shelf", f: number, q = 0.707, g = 0): Coef {
	const w = TAU * Math.min(f, SR * 0.49) / SR, c = Math.cos(w), al = Math.sin(w) / (2 * q), A = 10 ** (g / 40);
	let b: number[], a: number[];
	if (kind === "low") { b = [(1 - c) / 2, 1 - c, (1 - c) / 2]; a = [1 + al, -2 * c, 1 - al]; }
	else if (kind === "high") { b = [(1 + c) / 2, -1 - c, (1 + c) / 2]; a = [1 + al, -2 * c, 1 - al]; }
	else if (kind === "band") { b = [al, 0, -al]; a = [1 + al, -2 * c, 1 - al]; }
	else if (kind === "peak") { b = [1 + al * A, -2 * c, 1 - al * A]; a = [1 + al / A, -2 * c, 1 - al / A]; }
	else { // a high shelf
		const s = 2 * Math.sqrt(A) * al;
		b = [A * (A + 1 + (A - 1) * c + s), -2 * A * (A - 1 + (A + 1) * c), A * (A + 1 + (A - 1) * c - s)];
		a = [A + 1 - (A - 1) * c + s, 2 * (A - 1 - (A + 1) * c), A + 1 - (A - 1) * c - s];
	}
	return [b[0] / a[0], b[1] / a[0], b[2] / a[0], a[1] / a[0], a[2] / a[0]];
}
export function run(m: Mono, [b0, b1, b2, a1, a2]: Coef) {
	let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	for (let i = 0; i < m.length; i++) {
		const x = m[i], y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
		x2 = x1; x1 = x; y2 = y1; y1 = y; m[i] = y;
	}
	return m;
}
export const low = (m: Mono, f: number, q?: number) => run(m, coef("low", f, q));
export const high = (m: Mono, f: number, q?: number) => run(m, coef("high", f, q));
export const band = (m: Mono, f: number, q?: number) => run(m, coef("band", f, q));

/** A band that moves: state variable filter, with its middle and its width given for every moment. */
export function sweep(m: Mono, f: (t: number) => number, q: number | ((t: number) => number), out: "band" | "low" = "band") {
	let a = 0, b = 0, g = 0, k = 1;
	const y = new Float64Array(m.length);
	for (let i = 0; i < m.length; i++) {
		if (i % 16 === 0) { g = Math.tan(Math.PI * clamp(f(i / SR), 20, 18000) / SR); k = 1 / (typeof q === "number" ? q : q(i / SR)); }
		const v3 = m[i] - b, a1 = 1 / (1 + g * (g + k)), v1 = a1 * a + g * a1 * v3, v2 = b + g * v1;
		a = 2 * v1 - a; b = 2 * v2 - b;
		y[i] = out === "band" ? v1 * k : v2;
	}
	return y;
}

export function noise(seconds: number, d: Dice) { const m = mono(seconds); for (let i = 0; i < m.length; i++) m[i] = d.noise(); return m; }
/** Softer noise, falling 3 dB an octave. */
export function pink(seconds: number, d: Dice) {
	const m = mono(seconds); let a = 0, b = 0, c = 0;
	for (let i = 0; i < m.length; i++) {
		const w = d.noise();
		a = 0.99765 * a + w * 0.099046; b = 0.963 * b + w * 0.2965164; c = 0.57 * c + w * 1.0526913;
		m[i] = (a + b + c + w * 0.1848) * 0.2;
	}
	return m;
}
/** A slow wandering line between about -1 and 1, `rate` turns a second. */
export function wander(n: number, rate: number, d: Dice, step = 1) {
	const y = new Float64Array(n), len = SR / rate / step; let a = d.noise(), b = d.noise(), k = 0;
	for (let i = 0; i < n; i++) { if (k >= len) { k -= len; a = b; b = d.noise(); } y[i] = a + (b - a) * smooth(k / len); k++; }
	return y;
}
export function shape(m: Mono, env: (t: number) => number) { for (let i = 0; i < m.length; i++) m[i] *= env(i / SR); return m; }
export function scale(m: Mono, g: number) { for (let i = 0; i < m.length; i++) m[i] *= g; return m; }
export function sum(...list: Mono[]) { const y = new Float64Array(Math.max(...list.map(m => m.length))); for (const m of list) for (let i = 0; i < m.length; i++) y[i] += m[i]; return y; }
export function put(into: Mono, m: Mono, at: number, g = 1) { const o = Math.round(at * SR); for (let i = Math.max(0, -o); i < m.length && o + i < into.length; i++) into[o + i] += m[i] * g; return into; }

// --- A room ----------------------------------------------------------------------------------------------------------

/** Eight delays that feed each other through a Hadamard matrix. Dark, dense, and it dies away evenly. */
export function room(dry: Stereo, o: { t60?: number; dark?: number; size?: number; before?: number; tail?: number } = {}) {
	const { t60 = 2.6, dark = 3200, size = 1, before = 0.022 } = o;
	const n = dry.n + Math.ceil((o.tail ?? t60 * 1.3) * SR), out = new Stereo(n);
	const len = [1427, 1663, 1933, 2251, 2543, 2843, 3121, 3463].map(x => Math.round(x * size));
	const line = len.map(x => new Float64Array(x + 64)), lp = new Float64Array(8), hp = new Float64Array(8);
	const g = len.map(x => 10 ** (-3 * x / SR / t60)), a = Math.exp(-TAU * dark / SR), h = 1 - Math.exp(-TAU * 90 / SR);
	const pre = Math.round(before * SR), v = new Float64Array(8);
	// a few short all-passes first, so that a pluck does not come back as separate knocks
	const ap = [[142, 0.7], [379, 0.65], [557, 0.6], [887, 0.55]].map(([d, k], j) => ({ k, d, b: [new Float64Array(d), new Float64Array(d + 23)], p: [0, 0] }));
	for (let i = 0; i < n; i++) {
		const j = i - pre;
		let xl = j >= 0 && j < dry.n ? dry.l[j] : 0, xr = j >= 0 && j < dry.n ? dry.r[j] : 0;
		for (const q of ap) for (let c = 0; c < 2; c++) {
			const b = q.b[c], p = q.p[c], x = c ? xr : xl, w = b[p], y = w - q.k * x;
			b[p] = x + q.k * y; q.p[c] = p + 1 === b.length ? 0 : p + 1;
			if (c) xr = y; else xl = y;
		}
		for (let k = 0; k < 8; k++) {
			const x = line[k][i % len[k]];
			lp[k] = x * (1 - a) + lp[k] * a; hp[k] += (lp[k] - hp[k]) * h;
			v[k] = (lp[k] - hp[k]) * g[k];
		}
		out.l[i] = (v[0] - v[2] + v[4] - v[6]) * 0.5; out.r[i] = (v[1] - v[3] + v[5] - v[7]) * 0.5;
		for (let s = 1; s < 8; s <<= 1) for (let k = 0; k < 8; k++) if (!(k & s)) { const p = v[k], q = v[k | s]; v[k] = p + q; v[k | s] = p - q; }
		for (let k = 0; k < 8; k++) line[k][i % len[k]] = v[k] * 0.35355339 + (k & 1 ? xr : xl) * 0.5;
	}
	return out;
}
/** Dry and room together. */
export function inRoom(dry: Stereo, wet: number, o: Parameters<typeof room>[1] = {}) { const r = room(dry, o); r.gain(wet); return r.mix(dry); }

// --- Measuring -------------------------------------------------------------------------------------------------------

function weighted(m: Mono) { // K-weighting of BS.1770
	const y = m.slice();
	run(y, [1.5308412300503478, -2.6509799951547297, 1.1690790799215869, -1.6636551132560204, 0.7125954280732254]);
	return run(y, [1, -2, 1, -1.9891696736297957, 0.9891990357870394]);
}
/** The loudest `window` seconds, in LUFS. Short sounds are measured over a tenth of a second, music over 0.4 or 3. */
export function loudest(s: Stereo, window = 0.4) {
	const l = weighted(s.l), r = weighted(s.r), n = Math.min(s.n, Math.round(window * SR)); let e = 0, top = 0;
	for (let i = 0; i < s.n; i++) { e += l[i] * l[i] + r[i] * r[i]; if (i >= n) e -= l[i - n] * l[i - n] + r[i - n] * r[i - n]; top = Math.max(top, e); }
	return -0.691 + 10 * Math.log10(top / Math.round(window * SR) + 1e-12);
}
/** Loudness of the whole, with the usual two gates. */
export function loudness(s: Stereo) {
	const l = weighted(s.l), r = weighted(s.r), n = Math.round(0.4 * SR), hop = n / 4 | 0, b: number[] = [];
	for (let i = 0; i + n <= s.n; i += hop) { let e = 0; for (let k = i; k < i + n; k++) e += l[k] * l[k] + r[k] * r[k]; b.push(e / n); }
	const lufs = (x: number) => -0.691 + 10 * Math.log10(x + 1e-12), mean = (x: number[]) => x.reduce((p, c) => p + c, 0) / Math.max(1, x.length);
	const one = b.filter(x => lufs(x) > -70), two = one.filter(x => lufs(x) > lufs(mean(one)) - 10);
	return lufs(mean(two));
}

/** Magnitudes of a power of two of samples, Hann window. */
export function spectrum(m: Mono, at: number, n: number) {
	const re = new Float64Array(n), im = new Float64Array(n);
	for (let i = 0; i < n; i++) re[i] = (m[at + i] ?? 0) * (0.5 - 0.5 * Math.cos(TAU * i / n));
	for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; } }
	for (let len = 2; len <= n; len <<= 1) for (let i = 0; i < n; i += len) for (let k = 0; k < len / 2; k++) {
		const c = Math.cos(-TAU * k / len), s = Math.sin(-TAU * k / len), a = i + k, b = a + len / 2;
		const xr = re[b] * c - im[b] * s, xi = re[b] * s + im[b] * c;
		re[b] = re[a] - xr; im[b] = im[a] - xi; re[a] += xr; im[a] += xi;
	}
	const y = new Float64Array(n / 2); for (let i = 0; i < n / 2; i++) y[i] = Math.hypot(re[i], im[i]); return y;
}
/** Share of the energy above f, in dB. */
export function above(s: Stereo, f: number) {
	const e = (h: boolean) => { let t = 0; for (const c of [s.l, s.r]) { const m = c.slice(); if (h) { high(m, f); high(m, f); } for (const x of m) t += x * x; } return t; };
	return 10 * Math.log10(e(true) / e(false) + 1e-12);
}

// --- Files -----------------------------------------------------------------------------------------------------------

/** Nothing over the ceiling: turns down smoothly where it would be. */
export function limit(s: Stereo, ceiling = db(-2)) {
	const look = 220, n = s.n, need = new Float64Array(n).fill(1);
	for (let i = 0; i < n; i++) { const p = Math.max(Math.abs(s.l[i]), Math.abs(s.r[i])); if (p > ceiling) need[i] = ceiling / p; }
	const low_ = new Float64Array(n).fill(1); let any = false;
	for (let i = 0; i < n; i++) if (need[i] < 1) { any = true; for (let k = Math.max(0, i - look); k <= Math.min(n - 1, i + look); k++) low_[k] = Math.min(low_[k], need[i]); }
	if (!any) return s;
	const y = new Float64Array(n), at = (k: number) => low_[Math.max(0, Math.min(n - 1, k))]; let sum_ = 0; // the mean over the same stretch, so that it moves smoothly
	for (let k = -look; k <= look; k++) sum_ += at(k);
	for (let i = 0; i < n; i++) { y[i] = sum_ / (2 * look + 1); sum_ += at(i + look + 1) - at(i - look); }
	for (let i = 0; i < n; i++) { const g = Math.min(y[i], need[i]); s.l[i] *= g; s.r[i] *= g; }
	return s;
}

export async function wav(path: string, s: Stereo) {
	const b = new DataView(new ArrayBuffer(44 + s.n * 4)), t = (o: number, x: string) => [...x].forEach((c, i) => b.setUint8(o + i, c.charCodeAt(0)));
	t(0, "RIFF"); b.setUint32(4, 36 + s.n * 4, true); t(8, "WAVEfmt "); b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 2, true);
	b.setUint32(24, SR, true); b.setUint32(28, SR * 4, true); b.setUint16(32, 4, true); b.setUint16(34, 16, true); t(36, "data"); b.setUint32(40, s.n * 4, true);
	const d = new Dice(7), q = (x: number) => Math.round(clamp(x * 32767 + d.next() - d.next(), -32768, 32767));
	for (let i = 0; i < s.n; i++) { b.setInt16(44 + i * 4, q(s.l[i]), true); b.setInt16(46 + i * 4, q(s.r[i]), true); }
	await Bun.write(path, b.buffer as ArrayBuffer);
}

let lib: any;
const sf = () => (lib ??= dlopen(process.env.SNDFILE ?? "/opt/homebrew/lib/libsndfile.dylib", {
	sf_open: { args: [FFIType.cstring, FFIType.i32, FFIType.ptr], returns: FFIType.ptr }, sf_close: { args: [FFIType.ptr], returns: FFIType.i32 },
	sf_writef_float: { args: [FFIType.ptr, FFIType.ptr, FFIType.i64], returns: FFIType.i64 }, sf_readf_float: { args: [FFIType.ptr, FFIType.ptr, FFIType.i64], returns: FFIType.i64 },
	sf_command: { args: [FFIType.ptr, FFIType.i32, FFIType.ptr, FFIType.i32], returns: FFIType.i32 },
}).symbols);
/** quality 0 to 1. one: a single channel, for sounds that the game places itself. */
export function ogg(path: string, s: Stereo, quality = 0.4, one = false) {
	const info = new DataView(new ArrayBuffer(32)), ch = one ? 1 : 2;
	info.setInt32(8, SR, true); info.setInt32(12, ch, true); info.setInt32(16, 0x200060, true);
	const f = sf().sf_open(Buffer.from(path + "\0"), 0x20, ptr(info.buffer)); if (!f) throw new Error("cannot write " + path);
	sf().sf_command(f, 0x1300, ptr(new Float64Array([quality])), 8);
	const b = new Float32Array(4096 * ch);
	for (let i = 0; i < s.n; i += 4096) {
		const n = Math.min(4096, s.n - i);
		for (let k = 0; k < n; k++) if (one) b[k] = (s.l[i + k] + s.r[i + k]) / 2; else { b[2 * k] = s.l[i + k]; b[2 * k + 1] = s.r[i + k]; }
		sf().sf_writef_float(f, ptr(b), n);
	}
	sf().sf_close(f);
}
/** Reads wav or ogg, any rate comes back as it is. */
export function read(path: string): { s: Stereo; rate: number } {
	const info = new DataView(new ArrayBuffer(32)), f = sf().sf_open(Buffer.from(path + "\0"), 0x10, ptr(info.buffer)); if (!f) throw new Error("cannot read " + path);
	const ch = info.getInt32(12, true), b = new Float32Array(4096 * ch), l: number[] = [], r: number[] = [];
	for (;;) { const n = Number(sf().sf_readf_float(f, ptr(b), 4096)); if (n <= 0) break; for (let k = 0; k < n; k++) { l.push(b[k * ch]); r.push(b[k * ch + ch - 1]); } }
	sf().sf_close(f);
	const s = new Stereo(l.length); s.l.set(l); s.r.set(r); return { s, rate: info.getInt32(8, true) };
}
