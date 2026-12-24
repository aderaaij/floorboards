// Small synthesised noises. Silent until the first gesture, as browsers require.
let ac: AudioContext | null = null, out: GainNode | null = null, noise: AudioBuffer | null = null;
export let soundOn = true;

export function wake() {
  if (navigator.userActivation && !navigator.userActivation.hasBeenActive) return;
  if (ac) { if (ac.state === "suspended") void ac.resume(); return; }
  try {
    ac = new AudioContext(); out = ac.createGain(); out.gain.value = soundOn ? 0.5 : 0; out.connect(ac.destination);
    noise = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  } catch { ac = null; }
}
export function setSound(on: boolean) { soundOn = on; if (out && ac) out.gain.setTargetAtTime(on ? 0.5 : 0, ac.currentTime, 0.02); }

function thud(freq: number, len: number, vol: number, at = 0) {
  if (!ac || !out || ac.state !== "running") return; const t = ac.currentTime + at, o = ac.createOscillator(), g = ac.createGain();
  o.frequency.setValueAtTime(freq, t); o.frequency.exponentialRampToValueAtTime(freq * 0.45, t + len);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + 0.008); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
  o.connect(g).connect(out); o.start(t); o.stop(t + len + 0.02);
}
function hiss(freq: number, q: number, len: number, vol: number, at = 0) {
  if (!ac || !out || !noise || ac.state !== "running") return; const t = ac.currentTime + at, s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
  s.buffer = noise; s.loop = true; f.type = "bandpass"; f.frequency.value = freq; f.Q.value = q;
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + Math.min(0.02, len / 4)); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
  s.connect(f).connect(g).connect(out); s.start(t, Math.random()); s.stop(t + len + 0.02);
}
export const play = {
  dig: () => { hiss(520, 0.8, 0.16, 0.5); thud(95, 0.12, 0.4); },
  stone: () => { hiss(2400, 5, 0.07, 0.6); thud(210, 0.08, 0.35); hiss(900, 1, 0.14, 0.25, 0.05); },
  boards: () => { thud(230, 0.07, 0.5); thud(205, 0.08, 0.5, 0.11); },
  clay: () => { hiss(300, 1.2, 0.2, 0.6); thud(75, 0.16, 0.35); },
  pipe: () => { hiss(1500, 14, 0.24, 0.9); thud(330, 0.1, 0.25); },
  remove: () => { hiss(1100, 3, 0.09, 0.4); thud(170, 0.09, 0.3); },
  scatter: () => { hiss(700, 0.6, 0.4, 0.35); },
  move: () => { thud(70, 0.07, 0.25); },
  undo: () => { hiss(420, 1, 0.09, 0.22); },
  no: () => { thud(120, 0.06, 0.3); },
  step: (near: number) => { thud(62, 0.13, 0.15 + near * 0.5); hiss(340, 1, 0.08, 0.05 + near * 0.16); },
  creak: () => { hiss(480, 18, 0.22, 0.55); },
  heart: (near: number) => { const v = 0.12 + near * 0.6; thud(52, 0.14, v); thud(44, 0.16, v * 0.7, 0.19); },
  found: () => { thud(96, 1.4, 0.8); thud(101, 1.4, 0.6); hiss(200, 0.7, 0.9, 0.4); },
  safe: () => { thud(196, 0.9, 0.14); thud(262, 1.3, 0.12, 0.22); },
};
