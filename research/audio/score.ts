// The tune, its harmony, and the small rules by which the band plays it.
//
// The tune opens a door a little wider each time: a sixth, a seventh, an octave, always from the same low A. Then it comes
// home. D minor with a bright sixth now and then (the B natural under bar 14). Three beats to a bar, slow.
import { Dice } from "./dsp";

/** beat, pitch, length in beats, strength. */
export type N = [number, number, number, number?];

const names: Record<string, number> = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
export function pitch(s: string) { const m = /^([A-G])([b#]?)(-?\d)$/.exec(s)!; return names[m[1]] + (m[2] === "#" ? 1 : m[2] === "b" ? -1 : 0) + 12 * (+m[3] + 1); }
/** "A3:1 F4:2 -:1" becomes notes from `at`. ! is louder, ? is softer. */
export function read(s: string, at = 0, vel = 0.6): N[] {
	const out: N[] = [];
	for (const w of s.trim().split(/\s+/)) {
		if (w === "|") continue;
		const m = /^(\S+?):([\d.]+)([!?]?)$/.exec(w); if (!m) throw new Error("cannot read " + w);
		if (m[1] !== "-") out.push([at, pitch(m[1]), +m[2], vel * (m[3] === "!" ? 1.22 : m[3] === "?" ? 0.74 : 1)]);
		at += +m[2];
	}
	return out;
}
export const move = (n: N[], beats: number, steps = 0, vel = 1): N[] => n.map(([a, p, l, v]) => [a + beats, p + steps, l, (v ?? 0.6) * vel]);

/** Eight bars, with the upbeat one beat before zero. */
export const TUNE_A = read("A3:1? | F4:2! E4:1 | D4:2 A3:1? | G4:2! F4:1 | E4:2 A3:1? | A4:2! G4:1 | F4:1 E4:1 D4:1? | E4:2 C4:1? | D4:3", -1);
/** The other eight: down from the top by steps, and the door once more. */
export const TUNE_B = read("D5:2! C5:1 | A4:2 F4:1? | Bb4:2! A4:1 | G4:2 A3:1? | F4:2! E4:1 | D4:1 E4:1 F4:1 | E4:2 C#4:1? | D4:3", 0);

/** A chord for every bar: the bass, and the voices above it. */
export type Chord = { bass: number; up: number[] };
const chord = (s: string): Chord => { const [b, ...u] = s.split(" ").map(pitch); return { bass: b, up: u }; };
export const HARMONY_A = ["D2 F3 A3 D4", "Bb1 F3 A3 D4", "G1 G3 Bb3 D4", "A1 E3 A3 C4", "F2 F3 A3 C4", "Bb1 F3 Bb3 D4", "C2 E3 G3 C4", "D2 F3 A3 D4"].map(chord);
export const HARMONY_B = ["Bb1 F3 Bb3 D4", "A1 F3 A3 C4", "G1 G3 Bb3 D4", "E2 E3 G3 C4", "D2 F3 A3 D4", "B1 G3 B3 D4", "A1 E3 A3 C#4", "D2 F3 A3 D4"].map(chord);

/** Hands are never exactly together, nor equally strong, and a phrase breathes: it leans forward and settles again. */
export class Time {
	constructor(public bpm: number, private d: Dice, public phrase = 24, public breath = 0.09) {}
	get spb() { return 60 / this.bpm; }
	at(beat: number) { return beat * this.spb - this.breath * Math.sin(2 * Math.PI * beat / this.phrase); }
	late(sd = 0.011) { return this.d.bell(sd) + 0.012; }
	vel(v: number) { return Math.max(0.05, v * (1 + this.d.bell(0.075))); }
}

// --- Checking what is written ----------------------------------------------------------------------------------------

/** Notes that clash: a minor second or its octave between two that sound together for more than `beats`. */
export function clashes(lists: Record<string, N[]>, beats = 0.6) {
	const all = Object.entries(lists).flatMap(([k, l]) => l.map(n => ({ k, n }))), out: string[] = [];
	for (let i = 0; i < all.length; i++) for (let j = i + 1; j < all.length; j++) {
		const [a, b] = [all[i].n, all[j].n], both = Math.min(a[0] + a[2], b[0] + b[2]) - Math.max(a[0], b[0]), d = Math.abs(a[1] - b[1]);
		if (both > beats && [1, 13].includes(d)) out.push(`bar ${Math.floor(Math.max(a[0], b[0]) / 3) + 1}: ${all[i].k} ${a[1]} against ${all[j].k} ${b[1]}`);
	}
	return out;
}
