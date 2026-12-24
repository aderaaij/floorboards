// The pieces. Every one is made of the tune in score.ts, or of the way it opens.
import { Dice, Mono, SR, Stereo, db, fade, limit, loudness, loudest, mono, room, todb } from "./dsp";
import { BASS, Note, Pluck, bowed, box, clarinet, drum, glass, harmonium, pluck, wood } from "./instruments";
import { Chord, HARMONY_A, HARMONY_B, N, TUNE_A, TUNE_B, Time, move, pitch, read } from "./score";

type Seat = { pan?: number; gain?: number; send?: number };
/** Players in a room. Writes down everything that is played, for checking. */
export class Band {
	dry: Stereo; send: Stereo; score: Record<string, N[]> = {};
	constructor(public time: Time, public beats: number, public d: Dice, public tail = 7) {
		this.dry = new Stereo(Math.round((beats * time.spb + tail) * SR)); this.send = new Stereo(this.dry.n);
	}
	get length() { return Math.round(this.beats * this.time.spb * SR); }
	note(name: string, n: N[]) { (this.score[name] ??= []).push(...n); }
	place(m: Mono, at: number, s: Seat) {
		const { pan = 0, gain = 1, send = 0.3 } = s;
		this.dry.add(m, at, gain, pan); this.send.add(m, at, gain * send, pan * 0.5);
	}
	private each(name: string, n: N[], s: Seat, late: number, f: (p: number, v: number, len: number) => Mono) {
		this.note(name, n);
		for (const [at, p, len, v] of n) this.place(f(p, this.time.vel(v ?? 0.6), len * this.time.spb), Math.max(0, this.time.at(at) + this.time.late(late)), s);
	}
	lute(n: N[], s: Seat = {}, o: Pluck = {}, name = "lute") { this.each(name, n, { pan: -0.18, gain: 0.8, send: 0.28, ...s }, 0.011, (p, v, l) => pluck(p, v, this.d, { stop: l + 0.1, hand: 0.13, ...o })); }
	short(n: N[], s: Seat = {}, name = "lute short") { this.each(name, n, { pan: 0.25, gain: 0.7, send: 0.25, ...s }, 0.008, (p, v, l) => pluck(p, v, this.d, { soft: 0.65, stop: Math.min(l, 0.16) })); }
	bass(n: N[], s: Seat = {}, stop = 0) { this.each("bass", n, { pan: 0.08, gain: 1, send: 0.16, ...s }, 0.008, (p, v, l) => pluck(p, v, this.d, { body: BASS, soft: 0.9, ring: 3.4, stop: stop || l + 0.1, hand: stop ? 0.045 : 0.2 })); }
	box(n: N[], s: Seat = {}) { this.each("box", n, { pan: 0.35, gain: 0.5, send: 0.5, ...s }, 0.006, (p, v) => box(p, v, this.d)); }
	glass(n: N[], s: Seat = {}) { this.each("glass", n, { pan: 0, gain: 0.5, send: 0.5, ...s }, 0.06, (p, v, l) => glass(p, l, v, this.d)); }
	drum(n: N[], s: Seat = {}, f = 68) { this.each("drum", n, { pan: -0.05, gain: 0.7, send: 0.25, ...s }, 0.009, (_p, v) => drum(v, this.d, f)); }
	wood(n: N[], s: Seat = {}, f = 430) { this.each("wood", n, { pan: 0.3, gain: 0.5, send: 0.35, ...s }, 0.007, (_p, v) => wood(v, this.d, f)); }
	private held(name: string, n: N[], s: Seat, late: number, over: number, f: (n: Note[], sec: number) => Mono) {
		this.note(name, n); if (!n.length) return;
		const list = n.map(([at, midi, len, v]) => { const t = Math.max(0, this.time.at(at) + this.time.late(late)); return { at: t, midi, len: this.time.at(at + len) - this.time.at(at) + over, vel: this.time.vel(v ?? 0.6) }; });
		const from = Math.min(...list.map(x => x.at)); // no need to work through silence
		const to = Math.max(...list.map(x => x.at + x.len)) + 3.5;
		this.place(fade(f(list.map(x => ({ ...x, at: x.at - from })), Math.min(to - from, this.dry.n / SR - from)), 0.002, 0.4), from, s);
	}
	clarinet(n: N[], s: Seat = {}) { this.held("clarinet", n, { pan: 0.12, gain: 0.5, send: 0.42, ...s }, 0.016, -0.04, (l, t) => clarinet(l, t, this.d)); }
	tongue(n: N[], s: Seat = {}) { this.held("clarinet", n, { pan: 0.12, gain: 0.5, send: 0.25, ...s }, 0.008, -0.07, (l, t) => clarinet(l, t, this.d)); }
	bowed(n: N[], s: Seat = {}, slow = 0.5) { this.held("bowed", n, { pan: -0.1, gain: 0.4, send: 0.35, ...s }, 0.03, slow * 0.3, (l, t) => bowed(l, t, this.d, slow)); }
	harmonium(n: N[], s: Seat = {}) { this.held("harmonium", n, { pan: 0.22, gain: 0.5, send: 0.3, ...s }, 0.02, 0.05, (l, t) => harmonium(l, t, this.d)); }
	done(loop: boolean, t60 = 2.8, dark = 2800) {
		const r = room(this.send, { t60, dark, size: 1.15, tail: 0.1 }); this.dry.mix(r, 0.9);
		return loop ? this.dry.wrap(this.length) : this.dry.fade(0, 1.5);
	}
}

const bars = (list: Chord[], from: number, f: (c: Chord, beat: number, i: number) => N[]) => list.flatMap((c, i) => f(c, (from + i) * 3, i));
/** The lowest pitch the tune touches while this bar lasts, so that nothing gets in its way. */
const under = (tune: N[], beat: number) => Math.min(99, ...tune.filter(n => n[0] < beat + 3 && n[0] + n[2] > beat).map(n => n[1]));

/** The highest note of the chord that stays clear below the tune. */
const beneath = (c: Chord, tune: N[], beat: number) => c.up.filter(p => p <= under(tune, beat) - 3).pop() ?? c.bass + 12;
/** Does this note rub against the tune while it lasts? */
const rubs = (p: number, tune: N[], from: number, len: number) => tune.some(n => n[0] < from + len && n[0] + n[2] > from && [1, 11, 13].includes(Math.abs(n[1] - p)));

export type Piece = { stems: Record<string, Stereo>; score: Record<string, N[]>; loop: boolean; bpm: number; target: number };
const piece = (bands: Record<string, Band>, loop: boolean, target: number, t60?: number, dark?: number): Piece => {
	const stems: Record<string, Stereo> = {}, score: Record<string, N[]> = {}; let bpm = 0;
	for (const [k, b] of Object.entries(bands)) { stems[k] = b.done(loop, t60, dark); for (const [i, n] of Object.entries(b.score)) score[k + " " + i] = n; bpm = b.time.bpm; }
	return { stems, score, loop, bpm, target };
};

// --- The title: 48 bars, a little over two minutes, and it goes round --------------------------------------------------

export function title(): Piece {
	const d = new Dice(11), b = new Band(new Time(63, d), 48 * 3, d, 9), at = (bar: number) => bar * 3;
	// nobody there yet: a string, and the music box that tries to remember how it went
	b.bowed([[0, pitch("D2") + 12, 11, 0.32], [0.5, pitch("A2"), 10.5, 0.26]], {}, 1.6);
	b.box(read("A4:1? F5:2 -:2 A4:1? G5:2?", at(1) + 2, 0.42));
	// once by the lute alone
	const one = [...move(TUNE_A, at(4)), ...move(TUNE_B, at(12))], chords = [...HARMONY_A, ...HARMONY_B];
	b.lute(one, { pan: -0.12 });
	b.lute(bars(chords, 4, (c, t, i) => {
		const top = under(one, t) - 3, u = c.up.filter(p => p <= top), n: N[] = [[t, c.bass + (c.bass < 36 ? 12 : 0), 3, 0.4]];
		if (u.length) n.push([t + 1, u[u.length - 1], 2, 0.27]);
		if (u.length > 1 && i % 4 !== 3) n.push([t + 2, u[u.length - 2], 1, 0.22]);
		return n;
	}), { pan: -0.2 }, { soft: 0.8 }, "lute under");
	b.bass(bars(chords, 4, (c, t, i) => (i % 2 ? [] : [[t, c.bass, 3, 0.36]])));
	// it dies away; one bar with nothing at all
	b.bowed([[at(19) + 1, pitch("D3"), 8, 0.28]], {}, 1.4);
	b.box(read("D5:1 A5:2?", at(21), 0.34));
	// once more, blown, with everybody
	const two = [...move(TUNE_A, at(24)), ...move(TUNE_B, at(32))];
	b.clarinet(two, { gain: 0.33 });
	b.lute(bars(chords, 24, (c, t, i) => {
		const u = c.up; const n: N[] = [[t, c.bass + 12, 3, 0.4], [t + 1, u[0], 2, 0.26], [t + 1.5, u[1], 1.5, 0.24], [t + 2, u[2], 1, 0.26]];
		if (i % 2 === 0) n.push([t + 2.5, u[1], 0.5, 0.17]);
		return i % 8 === 7 ? n.slice(0, 3) : n;
	}), { pan: -0.3, gain: 0.6 }, { soft: 0.75 }, "lute under");
	b.bowed(bars(chords, 24, (c, t) => [[t, c.bass + (c.bass < 36 ? 12 : 0), 3, 0.3]]), { gain: 0.22 }, 0.35);
	b.harmonium(bars(chords.slice(8), 32, (c, t) => c.up.map(p => [t, p, 3, 0.2] as N)), { gain: 0.32 });
	b.bass(bars(chords, 24, (c, t, i) => (i % 2 ? [] : [[t, c.bass, 3, 0.38]])));
	b.box([...read("-:1 C6:1 A5:1?", at(33), 0.34), ...read("-:1 E6:1? C6:1?", at(35), 0.34), ...read("-:1 B5:1 D6:1?", at(37), 0.34), ...read("-:1 A5:1? F5:1?", at(39), 0.34)]);
	// and the box has it now, all by itself
	b.box([...read("A4:1? F5:2 E5:1 D5:1 E5:1 F5:1 E5:2 C#5:1? D5:3", at(40) + 2, 0.4)]);
	b.bowed([[at(41), pitch("D3"), 3, 0.2], [at(42), pitch("B2"), 3, 0.2], [at(43), pitch("A2"), 3, 0.22], [at(44), pitch("D3"), 7, 0.24]], {}, 0.9);
	return piece({ title: b }, true, -20);
}

// --- Building: 32 bars at 60, two layers for each place ----------------------------------------------------------------

const V = ["D2 F3 A3 D4", "D2 E3 A3 D4", "D2 G3 Bb3 D4", "D2 F3 A3 D4"], OUT = ["Bb1 F3 A3 D4", "G1 G3 Bb3 D4", "A1 E3 G3 D4", "A1 E3 A3 C4"];
const ch = (s: string): Chord => { const [b, ...u] = s.split(" ").map(pitch); return { bass: b, up: u }; };
const NIGHT = [...V.map(ch), ...HARMONY_A, ...V.map(ch), ...HARMONY_B, ...V.map(ch), ...OUT.map(ch)];

function pair(seed: number): [Band, Band] { const d = new Dice(seed), e = new Dice(seed + 100); return [new Band(new Time(60, d), 96, d, 9), new Band(new Time(60, e), 96, e, 9)]; }

/** Under the ground: a bow, a deep string now and then, and a clarinet that keeps its voice down. */
export function well(): Piece {
	const [g, t] = pair(21);
	g.bowed(bars(NIGHT, 0, (c, b) => [[b, c.bass + (c.bass < 34 ? 12 : 0), 3, 0.3]]), { gain: 0.4 }, 0.8);
	g.bowed(bars(NIGHT, 0, (c, b, i) => (i % 4 === 1 ? [[b, c.up[1], i === 29 ? 3 : 6, 0.13]] : [])), { gain: 0.3, pan: 0.3 }, 1.5);
	g.bass(bars(NIGHT, 0, (c, b, i) => (i % 2 === 0 ? [[b, c.bass, 3, 0.4]] : i % 8 === 3 ? [[b + 2, c.bass + 12, 1, 0.26]] : [])), { send: 0.3 });
	t.clarinet([...move(TUNE_A, 12, -12, 0.9), ...move(TUNE_B, 48, -12, 0.85).filter(n => n[0] >= 58)], { gain: 0.5 });
	t.lute(bars(NIGHT, 0, (c, b, i) => ([13, 15, 25, 27, 30].includes(i) ? [[b, c.up[0], 2, 0.3], [b + 1, c.up[1], 2, 0.27], [b + 2, c.up[2] + (i === 27 ? 0 : 12), 2, 0.26]] : [])), { gain: 0.7, send: 0.5 }, { soft: 0.85, ring: 6 });
	return piece({ well_ground: g, well_tune: t }, true, -24, 3.2, 1900);
}

/** In the cellar: wine glasses for the harmony, and a cello that is plucked and then bowed. */
export function cellar(): Piece {
	const [g, t] = pair(22), tune = [...move(TUNE_A, 12, -12, 0.78).filter(n => n[0] < 24.5), ...move(TUNE_B, 48, -12, 0.72)];
	g.glass(bars(NIGHT, 0, (c, b, i) => {
		const free_ = c.up.map(p => p + 12).filter(p => !rubs(p, tune, b, 3)), u = [0, 1, 2].map(k => free_[k % free_.length]); // two at a time, and one of the two moves
		return i % 2 === 0 ? [[b, u[0], 2.7, 0.34], [b + 0.7, u[2], 4.4, 0.27]] : [[b, u[1], 2.6, 0.3]];
	}), { gain: 0.4 });
	g.bass(bars(NIGHT, 0, (c, b, i) => (i % 4 === 0 ? [[b, c.bass + 12, 3, 0.36]] : i % 4 === 2 ? [[b + 1, c.bass + 12, 2, 0.28]] : [])), { send: 0.5 });
	t.lute(tune.filter(n => n[0] < 40), { gain: 0.8, send: 0.6, pan: -0.05 }, { body: BASS, soft: 0.8, ring: 5 });
	t.lute([[25, 57, 2, 0.3], [27, 62, 2, 0.3]], { gain: 0.7, send: 0.6 }, { soft: 0.8 });
	t.bowed(tune.filter(n => n[0] > 40), { gain: 0.46, pan: 0.05, send: 0.5 }, 0.22);
	t.lute(bars(NIGHT, 0, (c, b, i) => ([25, 28].includes(i) ? [[b + 1, c.up[1], 2, 0.24], [b + 2, c.up[2], 2, 0.26]] : [])), { send: 0.6 }, { soft: 0.85 });
	return piece({ cellar_ground: g, cellar_tune: t }, true, -24, 3.8, 2300);
}

/** In the farmyard: a harmonium that somebody left there, the lute, and the music box answering from the house. */
export function farmyard(): Piece {
	const [g, t] = pair(23);
	g.harmonium(bars(NIGHT, 0, (c, b, i) => (i % 8 === 7 ? [[b, c.up[0], 2, 0.2]] : [[b, c.up[0], 3, 0.24], [b, c.up[1], 3, 0.2]])), { gain: 0.5 });
	g.bass(bars(NIGHT, 0, (c, b, i) => (i % 2 === 0 ? [[b, c.bass, 3, 0.38]] : [])), { gain: 0.9 });
	g.harmonium(bars(NIGHT, 0, (c, b) => [[b, c.bass + (c.bass < 36 ? 12 : 0), 3, 0.2]]), { gain: 0.45, pan: 0.1 });
	const tune = [...move(TUNE_A, 12, 0, 0.8), ...move(TUNE_B, 48, 0, 0.76)];
	t.lute(tune, { gain: 0.72, send: 0.36 }, { soft: 0.6 });
	t.lute(bars(NIGHT, 0, (c, b, i) => (i % 2 && (i < 4 || i > 11) ? [[b + 1, beneath(c, tune, b), 2, 0.2]] : [])), { pan: -0.3, gain: 0.6 }, { soft: 0.85 }, "lute under");
	t.box([...read("F5:1 E5:1? D5:1", 38, 0.28), ...read("A4:1? F5:2 A4:1? G5:2?", 77, 0.27), ...read("E5:1? D5:2?", 88, 0.24)], { send: 0.7, pan: 0.5 });
	return piece({ farmyard_ground: g, farmyard_tune: t }, true, -24, 2.4, 2600);
}

/** The horse: the tune puts on a hat. A procession in F major with dotted rhythms and a drum, played by a band that is one
 *  harmonium. In bar 6 of the second half it reaches for a grand note, gets the wrong one, and slides off it as if that was meant. */
export function horse(): Piece {
	const mk = (s: number) => { const d = new Dice(s), t = new Time(72, d, 24, 0.05); return new Band(t, 96, d, 8); }, g = mk(24), t = mk(124);
	const vamp = ["F2 F3 A3 C4", "C2 E3 G3 C4", "F2 F3 A3 C4", "C2 E3 G3 Bb3"].map(ch), end = ["Bb1 F3 Bb3 D4", "A1 F3 A3 C4", "G1 G3 Bb3 D4", "C2 E3 G3 C4"].map(ch);
	const one = ["F2 F3 A3 C4", "D2 F3 A3 D4", "G1 G3 Bb3 D4", "C2 E3 G3 C4", "F2 F3 A3 C4", "D2 F3 A3 D4", "C2 E3 G3 C4", "F2 F3 A3 C4"].map(ch);
	const two = ["Bb1 F3 Bb3 D4", "F2 F3 A3 C4", "G1 G3 Bb3 D4", "C2 E3 G3 C4", "D2 F3 A3 D4", "G1 G3 B3 D4", "C2 E3 G3 C4", "F2 F3 A3 C4"].map(ch);
	const road = [...vamp, ...one, ...vamp, ...two, ...vamp, ...end];
	g.bass(bars(road, 0, (c, b, i) => (i % 8 === 7 ? [[b, c.bass, 2, 0.44]] : [[b, c.bass, 0.9, 0.46], [b + 2, c.bass + (c.bass < 34 ? 12 : 7), 0.9, 0.3]])), { send: 0.25 }, 0.55);
	g.harmonium(bars(road, 0, (c, b, i) => (i % 8 === 7 ? [] : c.up.flatMap(p => [[b + 1, p, 0.45, 0.24], [b + 2, p, 0.45, 0.2]] as N[]))), { gain: 0.5 });
	g.drum(bars(road, 0, (_c, b, i) => (i % 4 === 3 ? [[b, 38, 1, 0.36], [b + 2.5, 38, 0.5, 0.2], [b + 2.75, 38, 0.5, 0.24]] : [[b, 38, 1, 0.36], [b + 0.5, 38, 0.5, 0.17], [b + 0.75, 38, 0.5, 0.17], [b + 1, 38, 1, 0.25], [b + 2, 38, 1, 0.22]])), { gain: 0.6 }, 84);
	const up = "C4:0.75? C4:0.25? ", a = read(up + "A4:1.5! A4:0.5 G4:1 | F4:2 " + up + "Bb4:1.5! Bb4:0.5 A4:1 | G4:2 " + up + "C5:1.5! C5:0.5 Bb4:1 | A4:0.75 G4:0.25 F4:1 D4:1 | G4:1.5 E4:0.5 C4:1 | F4:2.5", 11, 0.52);
	const b = read("D5:1.5! C5:0.5 Bb4:1 | A4:2 F4:1? | Bb4:1.5 A4:0.5 G4:1 | C5:2! " + up + "A4:1.5 G4:0.5 F4:1 | B4:3! | Bb4:1? G4:1 E4:1 | F4:1 -:1 C4:0.5? -:0.5", 48, 0.52);
	t.clarinet([...a, ...b], { gain: 0.46 });
	t.lute([...a, ...b].filter(n => n[2] >= 1.5).flatMap(n => [[n[0] + 0.04, n[1] - 12, 1.4, 0.3], [n[0] + 0.1, n[1], 1.4, 0.26]] as N[]), { gain: 0.6, pan: -0.3 }, { soft: 0.7 });
	t.box([...read("C6:0.75? C6:0.25? A5:1", 37, 0.3), ...read("F5:0.5 C5:0.5? F5:1?", 70, 0.28), ...read("C6:0.75? C6:0.25? A5:1? -:4 C6:0.75? C6:0.25? Bb5:1?", 73, 0.26)], { send: 0.6, pan: 0.45 });
	return piece({ horse_ground: g, horse_tune: t }, true, -24, 2, 2600);
}

// --- The search: 16 bars of four, four layers that come in as he comes nearer --------------------------------------------

export function search(): Piece {
	const band = (seed: number) => { const d = new Dice(seed), t = new Time(60, d, 32, 0.05); return new Band(t, 64, d, 9); };
	const far = band(31), steps = band(32), pulse = band(33), close = band(34);
	// far: one low string that never quite settles
	far.bowed([[0, 38, 14, 0.36], [16, 38, 11, 0.36], [27.5, 39, 4, 0.3], [32, 38, 14, 0.36], [48, 38, 9, 0.36], [57.5, 39, 5.5, 0.3]], { gain: 0.46 }, 1.5);
	far.bowed([[4, 45, 8, 0.2], [20, 44, 7, 0.18], [36, 45, 8, 0.2], [52, 46, 7, 0.18]], { gain: 0.36, pan: 0.35 }, 1.8);
	// nearer: the tune's three doors, plucked low, and every one is left open
	steps.lute(read("A2:1? F3:2! -:5 A2:1? G3:2! -:5 A2:1? A3:1.5! G3:1.5? -:4 D3:1 -:2 Eb3:1? D3:3 -:1 A2:1? F3:2! -:5 A2:1? G3:2! Eb3:2? -:3 A2:1? A3:1.5! Bb3:1.5? A3:3? -:5", 3, 0.5), { gain: 0.8, send: 0.4 }, { soft: 0.75, body: BASS });
	steps.bass([0, 8, 16, 24, 32, 40, 48, 56].map((b, i) => [b, i % 4 === 3 ? 27 : 26, 4, 0.42] as N), { send: 0.25 });
	// here: hands on wood and skin, walking, with a halt now and then
	const walk: N[] = [], tick: N[] = [];
	for (let b = 0; b < 64; b++) {
		const bar = b >> 2, k = b % 4; if (bar % 4 === 3 && k > 1) continue; // he stands still and listens
		walk.push([b, 38, 1, k === 0 ? 0.5 : k === 2 ? 0.4 : 0.26]);
		if (k === 1 || k === 3) tick.push([b + (bar % 2 && k === 3 ? 0.5 : 0), 60, 0.5, 0.26]);
	}
	pulse.drum(walk, { gain: 0.8 }); pulse.wood(tick, { gain: 0.42 }, 380);
	// very near: two high strings a half step apart, and one note that will not stop
	close.bowed([[0, 69, 7, 0.16], [2, 70, 5, 0.12], [8, 69, 7, 0.17], [11, 68, 4, 0.12], [16, 69, 7, 0.17], [18, 70, 6, 0.14], [25, 69, 5, 0.17], [32, 69, 7, 0.17], [34, 70, 5, 0.13],
		[40, 69, 7, 0.18], [43, 68, 4, 0.13], [48, 69, 7, 0.18], [50, 70, 6, 0.15], [57, 69, 5, 0.17]].filter((_, i) => i >= 0) as N[], { gain: 0.42, pan: 0.2, send: 0.5 }, 0.8);
	const murmur: N[] = [];
	for (let b = 0; b < 64; b += 0.5) if (!((b >> 2) % 4 === 3 && b % 4 >= 2)) murmur.push([b, (b * 2) % 8 === 5 ? 58 : 57, 0.4, b % 1 ? 0.17 : 0.27]);
	close.short(murmur, { pan: -0.35, gain: 0.6, send: 0.3 });
	return piece({ search_far: far, search_steps: steps, search_pulse: pulse, search_close: close }, true, -21, 2.6, 2000);
}

// --- The duel: tiptoe, 32 bars at 100 -----------------------------------------------------------------------------------

export function duel(): Piece {
	const mk = (s: number) => { const d = new Dice(s), t = new Time(100, d, 32, 0.02); return new Band(t, 128, d, 6); };
	const g = mk(41), t = mk(42), at = (bar: number) => (bar - 1) * 4;
	const roots: Record<string, [string, string, string, string]> = { // bass on one, bass on three, and two notes for in between
		Dm: ["D2", "A1", "F3", "A3"], A7: ["A1", "E2", "G3", "C#4"], Gm: ["G1", "D2", "Bb3", "D4"], "E7": ["E2", "B1", "G#3", "D4"], EA: ["E2", "A1", "G3", "C#4"],
		Bb: ["Bb1", "F2", "F3", "D4"], F: ["F2", "C2", "A3", "C4"], "D7": ["F#2", "D2", "F#3", "C4"], "-": ["A1", "", "", ""] };
	const A = "Dm Dm A7 Dm Gm Dm EA Dm", B = "Bb F Gm D7 Gm Dm E7 -", plan = [A, A, B, A].join(" ").split(" ");
	plan.forEach((c, i) => {
		const [one, three, u, v] = roots[c], b = i * 4; g.bass([[b, pitch(one), 1, 0.5]], {}, 0.34);
		if (three && i !== 31) { g.bass([[b + 2, pitch(three), 1, 0.4]], {}, 0.3); g.short([[b + 1, pitch(u), 0.5, 0.3], [b + 1, pitch(v), 0.5, 0.26], [b + 3, pitch(u), 0.5, 0.26], [b + 3, pitch(v), 0.5, 0.22]]); }
		if (i % 4 === 3 && i !== 31 && i !== 23) g.bass([[b + 3.5, pitch(plan[i + 1] === "Gm" ? "F#1" : "C#2"), 0.5, 0.34]], {}, 0.2);
	});
	g.wood([[at(24) + 2, 60, 0.5, 0.34], [at(24) + 2.5, 60, 0.5, 0.3], [at(32) + 2, 60, 0.5, 0.36], [at(32) + 3, 60, 0.5, 0.42]]); // who is there
	const tuneA = "-:0.5 A3:0.5 F4:1! E4:0.5 D4:0.5 -:1 | -:0.5 A3:0.5 G4:1! F4:0.5 E4:0.5 -:1 | -:0.5 A3:0.5 A4:1! G4:0.5 F4:0.5 E4:0.5 C#4:0.5 | D4:1 -:1 A3:0.5? -:0.5 D3:1 |"
		+ " -:0.5 G3:0.5 Bb3:0.5 D4:0.5 G4:1! F4:0.5 E4:0.5 | F4:1 D4:1 -:2 | G#3:0.5 B3:0.5 D4:0.5 E4:0.5 C#4:0.5 E4:0.5 G4:1! | F4:0.5 E4:0.5 D4:1 -:2";
	const tuneB = "D4:1.5 F4:0.5 D4:1 Bb3:1? | C4:1.5 F4:0.5 C4:1 A3:1? | Bb3:0.5 -:0.5 D4:0.5 -:0.5 G4:1! F4:0.5 E4:0.5 | F#4:1! -:1 A3:0.5 -:0.5 F#3:1 |"
		+ " G3:0.5 A3:0.5 Bb3:0.5 B3:0.5 C4:0.5 C#4:0.5 D4:1 | F4:1 D4:1 A3:1? -:1 | E4:0.5 F4:0.5 E4:0.5 D#4:0.5 E4:1 G#3:1? | A3:1 -:3";
	const swing = (n: N[]): N[] => n.map(([a, p, l, v]) => [a % 1 === 0.5 ? a + 0.09 : a, p, l * 0.72, v]);
	t.tongue(swing(read(tuneA, at(1), 0.55)), { gain: 0.5 });
	t.box(swing(move(read(tuneA, at(9), 0.4), 0, 12)), { gain: 0.5 });
	t.tongue(swing([...read("D3:0.5 C#3:0.5 C3:0.5 B2:0.5", at(10) + 2, 0.5), ...read("A2:0.5 -:0.5 D3:1", at(12) + 2, 0.5), ...read("A3:0.5 G#3:0.5 G3:0.5 F#3:0.5", at(14) + 2, 0.46), ...read("A2:0.5 C#3:0.5 D3:1", at(16) + 2, 0.5)]), { gain: 0.5, pan: 0.1 });
	t.tongue(swing(read(tuneB, at(17), 0.55)), { gain: 0.5 });
	t.lute(swing(move(read(tuneB, at(17), 0.3), 0, 0)).filter(n => n[0] < at(19)), { gain: 0.6 }, { stop: 0.3 });
	t.tongue(swing(read(tuneA, at(25), 0.52)), { gain: 0.45 }); t.lute(swing(move(read(tuneA, at(25), 0.34), 0, 12)), { gain: 0.6, pan: -0.3 }, { stop: 0.25 });
	return piece({ duel_ground: g, duel_tune: t }, true, -21, 1.6, 2800);
}

// --- Short phrases --------------------------------------------------------------------------------------------------------

const free = (seed: number, bpm: number, beats: number, tail = 5) => { const d = new Dice(seed); return new Band(new Time(bpm, d, 1000, 0), beats, d, tail); };

/** He went by. The first door, and this time it leads home, in major. */
export function survived(): Piece {
	const b = free(51, 66, 9);
	b.lute(read("A3:1? F4:1.5! E4:0.5 D4:1 E4:1 F#4:3", 0, 0.62), { pan: -0.1 });
	b.lute([[1, 46, 2, 0.4], [1.5, 53, 1.5, 0.28], [3, 43, 1, 0.38], [4, 45, 1, 0.38], [5, 38, 4, 0.42], [5.25, 45, 3, 0.3], [5.5, 50, 3, 0.3], [5.75, 57, 3, 0.28]], { pan: -0.2 }, { soft: 0.75 }, "lute under");
	b.clarinet([[4.8, 54, 3.4, 0.3], [4.9, 57, 0.01, 0]].slice(0, 1) as N[], { gain: 0.42 });
	b.bowed([[4.9, 50, 3.6, 0.28]], {}, 0.5); b.box([[6.5, 81, 1, 0.3], [7, 86, 2, 0.24]]);
	return piece({ survived: b }, false, -19, 2.8);
}
/** The light falls in. The door opens and there is nothing behind it. */
export function found(): Piece {
	const b = free(52, 66, 7);
	b.drum([[0, 38, 1, 0.8], [0.45, 38, 1, 0.45]], {}, 58);
	b.bass([[0, 26, 5, 0.75], [0.02, 27, 4, 0.4]], { send: 0.3 });
	b.bowed([[0, 38, 4.6, 0.55], [0, 45, 1.6, 0.36], [1.6, 44, 3, 0.34], [0.1, 53, 1.5, 0.26], [1.6, 52, 1.2, 0.24], [2.8, 50, 1.8, 0.2]], { gain: 0.44 }, 0.18);
	b.clarinet(read("F4:1.6 E4:1.2 D4:0.6? C#4:2?", 0, 0.42), { gain: 0.42 });
	return piece({ found: b }, false, -18, 3.2, 1700);
}
/** A night is over and there is another. */
export function morning(): Piece {
	const b = free(53, 60, 12);
	b.harmonium([[0, 53, 3, 0.3], [0, 57, 3, 0.26], [3, 55, 3, 0.3], [3, 58, 3, 0.26], [6, 57, 5, 0.3], [6, 60, 5, 0.26]], { gain: 0.6 });
	b.bass([[0, 38, 3, 0.4], [3, 43, 3, 0.4], [6, 41, 4, 0.44]]);
	b.box(read("A4:1? F5:2 A4:1? G5:2 A4:1? A5:3", 0, 0.42), { pan: 0.15 });
	return piece({ morning: b }, false, -21, 3);
}
/** All nights done: the whole second half, and at the end the F is an F sharp. */
export function dawn(): Piece {
	const b = free(54, 58, 54, 7), up = (p: number) => (p === 65 ? 66 : p === 53 ? 54 : p);
	const first = move(TUNE_A, 3), second = move(TUNE_B, 27);
	b.lute(first, { pan: -0.12 });
	b.lute(bars(HARMONY_A, 1, (c, t) => { const u = c.up.filter(p => p <= under(first, t) - 3); return [[t, c.bass + 12, 3, 0.36], ...u.slice(-2).map((p, k) => [t + 1 + k, p, 2 - k, 0.25] as N)]; }), {}, { soft: 0.8 }, "lute under");
	b.clarinet(second, { gain: 0.3 }); b.lute(move(second, 0, 0, 0.55), { gain: 0.6 });
	const c2 = HARMONY_B.map((c, i) => (i === 7 ? { bass: c.bass, up: c.up.map(up) } : c));
	b.harmonium(bars(c2, 9, (c, t) => c.up.map(p => [t, p, 3, 0.24] as N)), { gain: 0.38 }); b.bowed(bars(c2, 9, (c, t) => [[t, c.bass + 12, 3, 0.36]]), { gain: 0.24 }, 0.35);
	b.bass(bars(c2, 9, (c, t) => [[t, c.bass, 3, 0.42]]));
	b.lute(bars(c2, 9, (c, t) => c.up.map((p, k) => [t + 0.5 + k * 0.75, p, 2.5 - k * 0.75, 0.25] as N)), { pan: -0.35 }, { soft: 0.75 }, "lute under");
	b.box(read("A4:1? F#5:2 A4:1? G5:2 A4:1? A5:1 G5:1? F#5:4", 50, 0.36)); // it remembers after all
	b.bowed([[51, 50, 3, 0.3], [51, 57, 3, 0.2], [54, 43, 3, 0.26], [57, 50, 5, 0.3], [57, 54, 5, 0.18]], {}, 0.8);
	return piece({ dawn: b }, false, -20, 3);
}

export const PIECES = { title, well, cellar, farmyard, horse, search, duel, survived, found, morning, dawn };

/** All stems of a piece get the same gain, so that together they are as loud as the piece should be. */
export function level(p: Piece) {
	const all = Object.values(p.stems), sum = new Stereo(all[0].n); for (const s of all) sum.mix(s);
	const g = db(p.target - (p.loop || sum.n > 30 * SR ? loudness(sum) : loudest(sum, 0.4) - 1)); for (const s of all) s.gain(g);
	sum.gain(g); const top = todb(sum.peak()); if (top > -3) for (const s of all) limit(s, db(-3.5));
	return { gain: todb(g), peak: top };
}
