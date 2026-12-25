// Looks at the finished files, as nobody listened:  bun research/audio/check.ts
// Seams of the loops, loudness and peaks as they come out of the ogg, equal length of layers, and how the tails end.
import { readdirSync, statSync } from "fs";
import { SR, Stereo, above, loudest, loudness, read, todb } from "./dsp";
import { LOOPS as FARM } from "./farm";
import { PIECES } from "./music";
import { clashes } from "./score";

const DIR = import.meta.dir + "/../../godot/assets/audio/", LOOPS = ["wind", "vault", "crickets", "wheels_loop"];
let bad = 0; const no = (s: string) => { bad++; console.log("  BAD " + s); };
/** The step over the seam, against the steps in the 0.2 s around it. 1 is an ordinary step. The second difference shows corners. */
const bends = [0, 0];
function seam(s: Stereo) {
	let worst = 0; for (const m of [s.l, s.r]) { // a corner under -66 dB is the file format rounding, and nothing one can hear
		const n = m.length, at = (i: number) => m[(i + n) % n], bend = (i: number) => Math.abs(at(i + 1) - 2 * at(i) + at(i - 1)); let usual = 1e-6;
		for (let i = -4410; i < 4410; i++) if (Math.abs(i) > 2) usual = Math.max(usual, bend(i)); const b = Math.max(bend(-1), bend(0)); if (b > 0.0005) worst = Math.max(worst, b / usual); bends[1] = Math.max(bends[1], b);
	} return worst;
}
const lengths: Record<string, number> = {}; let size = 0;
const list = [...readdirSync(DIR + "music").filter(f => f.endsWith(".ogg")).map(f => "music/" + f), ...LOOPS.map(l => l + ".ogg"), ...FARM.filter(l => l !== "ears" /* never played to its end */).map(l => `farm/${l}.ogg`)];
for (const f of list) {
	const { s } = read(DIR + f), once = /found|survived|morning|dawn/.test(f), name = f.replace(/^(music|farm)\/|\.ogg$/g, ""); lengths[name] = s.n; size += statSync(DIR + f).size;
	bends[1] = 0; const q = once ? NaN : seam(s), peak = todb(s.peak()), end = todb(Math.max(...s.l.subarray(s.n - 400).map(Math.abs)));
	console.log(`${name.padEnd(18)} ${(s.n / SR).toFixed(2).padStart(7)} s ${loudness(s).toFixed(1)} LUFS, loudest 3 s ${loudest(s, 3).toFixed(1)}, peak ${peak.toFixed(1)}, above 5 kHz ${above(s, 5000).toFixed(0)}${once ? ", ends at " + end.toFixed(0) : ", seam " + q.toFixed(2) + " (" + todb(bends[1]).toFixed(0) + " dB)"}`);
	if (peak > -1) no("too high"); if (!once && q > 1.2 && !(/stove|kettle/.test(f) && bends[1] < 0.004) /* less than their own crackle */) no("a corner at the seam"); if (once && end > -50) no("cut off");
}
for (const [name, make] of Object.entries(PIECES)) {
	const p = make(), n = Object.keys(p.stems).map(k => lengths[k]); if (new Set(n).size > 1) no(name + ": layers of different length");
	const notes = Object.values(p.score).flat(), c = clashes(p.score), sec = Object.values(p.stems)[0].n / SR;
	console.log(`${name.padEnd(10)} ${(notes.length / sec).toFixed(1)} notes a second, ${c.length} held half steps`); if (c.length && !["search", "found"].includes(name)) no(c.join("; "));
}
console.log((size / 1e6).toFixed(1) + " MB of loops and music. " + (bad ? bad + " bad" : "All good"));
