// Makes the music and the sounds of the game again, from nothing:  bun research/audio/make.ts [music|sounds|farm] [name ...]
// Writes ogg files into godot/assets/audio. With OUT=folder it also leaves wav files there, to look at or listen to.
import { mkdirSync } from "fs";
import { Stereo, above, db, loudness, loudest, ogg, todb, wav } from "./dsp";
import { SOUNDS, d, finish } from "./effects";
import { FARM, LOOPS } from "./farm";
import { PIECES, level } from "./music";
import { clashes } from "./score";

const [what = "all", ...only] = process.argv.slice(2), TO = import.meta.dir + "/../../godot/assets/audio/", OUT = process.env.OUT;
mkdirSync(TO + "music", { recursive: true }); if (OUT) mkdirSync(OUT, { recursive: true });
if (what === "all" || what === "music") for (const [name, make] of Object.entries(PIECES)) {
	if (only.length && !only.includes(name)) continue;
	const p = make(), { gain, peak } = level(p), notes = Object.values(p.score).flat().length;
	console.log(`${name}: gain ${gain.toFixed(1)} peak ${peak.toFixed(1)} notes ${notes} clashes ${clashes(p.score).join("; ") || "none"}`);
	for (const [k, s] of Object.entries(p.stems)) {
		console.log(`  ${k.padEnd(18)} ${(s.n / 44100).toFixed(2)} s  ${loudness(s).toFixed(1)} LUFS  loudest ${loudest(s).toFixed(1)}  peak ${todb(s.peak()).toFixed(1)}  above 5 kHz ${above(s, 5000).toFixed(0)} dB`);
		ogg(`${TO}music/${k}.ogg`, s, k === "search_far" ? 0.6 : name === "title" ? 0.3 : 0.2) /* a drone over the seam wants the finer grain */; if (OUT) await wav(`${OUT}/${k}.wav`, s);
	}
}
if (what === "all" || what === "sounds") for (const [name, e] of Object.entries(SOUNDS)) {
	for (let i = 0; i < (e.count ?? 1); i++) { // made even when it is not wanted, so that chance gives every sound the same as last time
		const loop = ["wind", "vault", "crickets", "wheels_loop"].includes(name), made = e.make(i); if (only.length && !only.includes(name)) continue;
		const s = loop ? (made as Stereo).gain(db(-24 - loudness(made as Stereo))) : finish(made, !!e.wide), k = name + ((e.count ?? 1) > 1 ? "_" + (i + 1) : "");
		console.log(`${k.padEnd(20)} ${(s.n / 44100).toFixed(2)} s  loudest ${loudest(s, 0.1).toFixed(1)}  peak ${todb(s.peak()).toFixed(1)}  above 5 kHz ${above(s, 5000).toFixed(0)} dB  ends ${todb(Math.abs(s.l[s.n - 1])).toFixed(0)}`);
		ogg(`${TO}${k}.ogg`, s, e.quality ?? 0.3, !e.wide); if (OUT) await wav(`${OUT}/${k}.wav`, s);
	}
}
mkdirSync(TO + "farm", { recursive: true });
if (what === "all" || what === "farm") for (const [name, e] of Object.entries(FARM)) for (let i = 0; i < (e.count ?? 1); i++) {
	if (only.length && !only.includes(name)) continue;
	const loop = LOOPS.includes(name), k = name + ((e.count ?? 1) > 1 ? "_" + (i + 1) : ""); d.again(k); const made = e.make(i);
	const s = loop ? (made as Stereo).gain(db(-24 - loudness(made as Stereo))) : finish(made, !!e.wide);
	if (s.peak() > db(-3)) s.gain(db(-3) / s.peak()); // a clock is nearly all peak
	console.log(`${k.padEnd(20)} ${(s.n / 44100).toFixed(2)} s  loudest ${loudest(s, 0.1).toFixed(1)}  peak ${todb(s.peak()).toFixed(1)}  above 5 kHz ${above(s, 5000).toFixed(0)} dB`);
	ogg(`${TO}farm/${k}.ogg`, s, e.quality ?? 0.3, !e.wide); if (OUT) await wav(`${OUT}/${k}.wav`, s);
}
