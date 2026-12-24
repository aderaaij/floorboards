// A minute of what the game sounds like, for somebody to listen to:  OUT=folder bun research/audio/demo.ts file.wav
// Title, building in the well, a search that draws together and holds its breath, and he goes by. Needs the wav files of make.ts in OUT.
import { SR, Stereo, clamp, db, high, limit, loudness, low, read, smooth, todb, wav } from "./dsp";

const IN = process.env.OUT!, get = (k: string) => read(`${IN}/${k}.wav`).s, out = new Stereo(60 * SR);
/** Lays a piece of a file into the minute, with its loudness for every moment. */
function lay(s: Stereo, from: number, at: number, len: number, env: (t: number) => number) {
	for (let i = 0; i < len * SR; i++) { const a = Math.round(from * SR) + i, b = Math.round(at * SR) + i; if (a >= s.n || b >= out.n) break; const g = env(at + i / SR); out.l[b] += s.l[a] * g; out.r[b] += s.r[a] * g; }
}
const between = (a: number, b: number, inS: number, outS: number, g = 1) => (t: number) => g * smooth((t - a) / inS) * smooth((b - t) / outS);
lay(get("title"), 9.2, 0, 22, between(0, 21.5, 0.6, 2.5));
lay(get("well_ground"), 9, 20, 17, between(20, 36.5, 2, 2)); lay(get("well_tune"), 9, 20, 17, between(20, 36.5, 2, 2.5, 0.9));
const cr = get("crickets"); for (let k = 0; k < 6; k++) lay(cr, 0, k * 10.45, 10.45, t => db(-10) * (1 - 0.97 * smooth((t - 34) / 2.5) * smooth((55 - t) / 2)));
lay(get("bell"), 0, 32.5, 6, between(32, 39, 0.01, 2, db(-12)));
// how near he is
const near = (t: number) => (t < 36 ? 0 : t < 49.4 ? smooth((t - 36) / 13.4) : smooth((54 - t) / 3)), over = (t: number) => 1 - 0.95 * smooth((t - 48.6) / 0.9);
const step = (a: number, b: number, x: number) => smooth((x - a) / (b - a));
lay(get("search_far"), 0, 35.5, 19, t => between(35.5, 54, 1.5, 2)(t) * Math.max(over(t), 0.3));
lay(get("search_steps"), 0, 35.5, 18, t => step(0.1, 0.35, near(t)) * over(t)); lay(get("search_pulse"), 0, 35.5, 18, t => step(0.35, 0.6, near(t)) * over(t)); lay(get("search_close"), 0, 35.5, 18, t => step(0.55, 0.85, near(t)) * over(t));
const heart = get("heart"); for (let t = 38; t < 53.5; t += 1.15 - 0.55 * near(t)) { const x = t; lay(heart, 0, x, 0.6, () => db(1 - 16 * (1 - near(x)))); }
let k = 0; for (let t = 38.5; t < 49.2; t += 0.47) { const s = get("step_earth_" + (1 + k++ % 6)); s.each(m => low(m, 520)); const pan = clamp(-0.8 * (1 - near(t)), -1, 0), x = t; s.r.forEach((v, i) => { s.l[i] *= 1; s.r[i] = v * (1 + pan); }); lay(s, 0, x, 0.6, () => db(2 - 14 * (1 - near(x)))); }
lay(get("crumbs_1"), 0, 48.9, 0.8, () => db(-12)); lay(get("hider_breath_1"), 0, 50.3, 2.7, () => db(-12));
lay(get("survived"), 0, 52.4, 7.6, between(50, 60, 0.01, 1.4));
out.each(m => high(m, 25)); limit(out.fade(0.02, 0.3), db(-2));
console.log(`${loudness(out).toFixed(1)} LUFS, peak ${todb(out.peak()).toFixed(1)}`); await wav(process.argv[2], out);
