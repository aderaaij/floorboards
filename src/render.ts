// Draws the world. Knows nothing about rules: it is handed a View and paints it.
import { W, H, SURFACE, WELL_X, type Frame, type GameState, type Giveaway, type Pos, type Tile } from "./types";

type Ctx = CanvasRenderingContext2D;
export type Phase = "brief" | "build" | "arriving" | "search" | "found" | "survived" | "end";

export interface View {
  state: GameState;
  phase: Phase;
  hover: { pos: Pos; ok: boolean } | null;
  approach: number;            // 0 far away .. 1 at the yard
  ghost: number | null;        // where the hovered job would put him on the road
  frames: Frame[];
  playhead: number;            // in frames, fractional
  giveaway: Giveaway | null;
  since: number;               // ms since the giveaway appeared
  still: boolean;              // prefers-reduced-motion
}

const C = {
  skyTop: "#111a27", skyLow: "#33475a",
  hillFar: "#273849", hillMid: "#202e3c", hillNear: "#1a2530",
  road: "#6b7f8d",
  dirtTop: "#46414a", dirtLow: "#292833",
  stone: "#5b6a77", stoneLight: "#93a5b0", stoneDark: "#3c4853",
  open: "#0b1018", floor: "#6a6973",
  wood: "#a39a88", woodDark: "#5d574f",
  clay: "#7f625f", clayLight: "#a08480",
  pipe: "#a9c0c5", pipeDark: "#50646c",
  leaf: "#2d4745", leafLight: "#48695f",
  coat: "#86b4c9", face: "#e4ecea", hair: "#17202c",
  soldier: "#1c222d", moon: "#d5e1e6", lantern: "#ffb858",
};
const idx = (x: number, y: number) => y * W + x;
const clamp = (v: number, a = 0, b = 1) => Math.max(a, Math.min(b, v));
const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
function rnd(a: number, b = 0, c = 0) {
  let n = Math.imul(a + 71, 374761393) ^ Math.imul(b + 13, 668265263) ^ Math.imul(c + 5, 1274126177);
  n = Math.imul(n ^ (n >>> 13), 1274126177);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
}
const layer = (w: number, h: number) => {
  const c = document.createElement("canvas"); c.width = Math.max(1, Math.round(w)); c.height = Math.max(1, Math.round(h));
  return c;
};

// ---------------------------------------------------------------- the road over the hills: the clock
const ROAD: [number, number][] = [[38.6, 2.75], [33.5, 2.95], [29.5, 3.3], [33, 3.75], [30, 4.15], [21, 4.05], [13.5, 4.2], [10.5, 4.6], [14.5, 5.05], [9, 5.45], [3, 5.6], [-0.6, 6.55]];
const ROAD_PTS: Pos[] = (() => {
  const out: Pos[] = [];
  for (let i = 0; i < ROAD.length - 1; i++) {
    const p = [ROAD[Math.max(0, i - 1)], ROAD[i], ROAD[i + 1], ROAD[Math.min(ROAD.length - 1, i + 2)]] as [number, number][];
    for (let k = 0; k < 16; k++) {
      const t = k / 16, f = (n: 0 | 1) => 0.5 * (2 * p[1]![n] + (p[2]![n] - p[0]![n]) * t + (2 * p[0]![n] - 5 * p[1]![n] + 4 * p[2]![n] - p[3]![n]) * t * t + (3 * p[1]![n] - p[0]![n] - 3 * p[2]![n] + p[3]![n]) * t * t * t);
      out.push({ x: f(0), y: f(1) });
    }
  }
  out.push({ x: ROAD.at(-1)![0], y: ROAD.at(-1)![1] });
  return out;
})();
const ROAD_LEN = ROAD_PTS.reduce<number[]>((a, p, i) => (a.push(i ? a[i - 1]! + Math.hypot(p.x - ROAD_PTS[i - 1]!.x, p.y - ROAD_PTS[i - 1]!.y) : 0), a), []);
function roadAt(p: number): Pos {
  const d = clamp(p) * ROAD_LEN.at(-1)!;
  let i = 1; while (i < ROAD_LEN.length - 1 && ROAD_LEN[i]! < d) i++;
  const t = (d - ROAD_LEN[i - 1]!) / (ROAD_LEN[i]! - ROAD_LEN[i - 1]! || 1), a = ROAD_PTS[i - 1]!, b = ROAD_PTS[i]!;
  return { x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t) };
}

// ---------------------------------------------------------------- single tiles, also used for the toolbar
type Near = (dx: number, dy: number) => Tile | undefined;

export function drawBoards(g: Ctx, x: number, y: number, t: number, upright: boolean, seed = 0) {
  g.save(); g.translate(x + t / 2, y + t / 2); if (!upright) g.rotate(Math.PI / 2);
  const n = 4, w = t / n;
  for (let i = 0; i < n; i++) {
    const px = -t / 2 + i * w, short = rnd(seed, i) * t * 0.05;
    g.fillStyle = C.wood; g.globalAlpha = 0.8 + rnd(seed, i, 4) * 0.2;
    g.fillRect(px + t * 0.02, -t / 2 + short, w - t * 0.04, t - short * 1.6);
    g.globalAlpha = 0.45; g.strokeStyle = C.woodDark; g.lineWidth = Math.max(0.7, t * 0.022);
    g.beginPath(); g.moveTo(px + w * 0.5, -t * 0.46); g.quadraticCurveTo(px + w * (0.3 + rnd(seed, i, 2) * 0.5), 0, px + w * 0.5, t * 0.44); g.stroke();
  }
  g.globalAlpha = 1; g.fillStyle = C.woodDark;
  for (const by of [-0.27, 0.19]) g.fillRect(-t / 2, by * t, t, t * 0.1);
  g.fillStyle = C.stoneLight;
  for (const by of [-0.22, 0.24]) for (let i = 0; i < n; i++) { g.beginPath(); g.arc(-t / 2 + (i + 0.5) * w, by * t, t * 0.025, 0, 7); g.fill(); }
  g.restore();
}

export function drawClay(g: Ctx, x: number, y: number, t: number, near: Near, seed = 0) {
  const same = (dx: number, dy: number) => near(dx, dy) === "clay";
  const r = t * 0.24, rr = [!same(0, -1) && !same(-1, 0) ? r : 0, !same(0, -1) && !same(1, 0) ? r : 0, !same(0, 1) && !same(1, 0) ? r : 0, !same(0, 1) && !same(-1, 0) ? r : 0];
  g.fillStyle = C.clay; g.beginPath(); g.roundRect(x, y, t, t, rr); g.fill();
  // thumb marks: pressed in by hand
  g.lineCap = "round"; g.lineWidth = t * 0.055;
  for (let i = 0; i < 5; i++) {
    const cx = x + t * (0.24 + (i % 2) * 0.42 + rnd(seed, i) * 0.12), cy = y + t * (0.2 + Math.floor(i / 2) * 0.29 + rnd(seed, i, 1) * 0.06);
    g.strokeStyle = C.clayLight; g.globalAlpha = 0.75; g.beginPath(); g.arc(cx, cy, t * 0.1, 0.25, 2.5); g.stroke();
    g.strokeStyle = "#543f3f"; g.beginPath(); g.arc(cx, cy, t * 0.1, 3.5, 5.7); g.stroke();
  }
  g.globalAlpha = 1;
}

const pipeLinks = (near: Near): [number, number][] => ([[0, -1], [0, 1], [-1, 0], [1, 0]] as [number, number][]).filter(([dx, dy]) => {
  const n = near(dx, dy); return n === "pipe" || n === "open" || n === "boards" || (n === "sky" && dy === -1);
});

export function drawPipe(g: Ctx, x: number, y: number, t: number, near: Near) {
  let links = pipeLinks(near); if (!links.length) links = [[-1, 0], [1, 0]];
  if (links.length === 1) links.push([-links[0]![0], -links[0]![1]]); // a loose end runs on into the dirt
  const cx = x + t / 2, cy = y + t / 2;
  const run = (w: number, style: string) => {
    g.strokeStyle = style; g.lineWidth = w; g.lineCap = "butt"; g.lineJoin = "round";
    for (const [dx, dy] of links) { g.beginPath(); g.moveTo(cx, cy); g.lineTo(cx + dx * t * 0.52, cy + dy * t * 0.52); g.stroke(); }
    g.fillStyle = style; g.beginPath(); g.arc(cx, cy, w / 2, 0, 7); g.fill();
  };
  run(t * 0.46, C.pipeDark); run(t * 0.34, C.pipe); run(t * 0.13, "#1b2830");
  // collars where it meets something
  for (const [dx, dy] of links) {
    const kx = cx + dx * t * 0.41, ky = cy + dy * t * 0.41, a = t * 0.29, b = t * 0.075;
    g.fillStyle = C.pipe; g.beginPath(); g.roundRect(kx - (dx ? b : a), ky - (dy ? b : a), dx ? b * 2 : a * 2, dy ? b * 2 : a * 2, b * 0.6); g.fill();
    g.strokeStyle = C.pipeDark; g.lineWidth = Math.max(0.8, t * 0.03); g.stroke();
  }
}

export function drawPlayer(g: Ctx, x: number, y: number, t: number, o: { wide?: boolean; blink?: boolean; breath?: number; look?: number } = {}) {
  // sitting, knees up, x,y is the bottom centre of the tile
  const b = (o.breath ?? 0) * t * 0.012, look = o.look ?? 0;
  g.save(); g.translate(x, y); g.lineJoin = g.lineCap = "round";
  g.fillStyle = "#22303d"; g.beginPath(); g.ellipse(t * 0.12, -t * 0.06, t * 0.27, t * 0.065, 0, 0, 7); g.fill();
  g.fillStyle = C.coat; g.beginPath(); g.moveTo(-t * 0.28, -t * 0.03); g.quadraticCurveTo(-t * 0.33, -t * 0.47 - b, -t * 0.02, -t * 0.5 - b);
  g.quadraticCurveTo(t * 0.16, -t * 0.46 - b, t * 0.13, -t * 0.03); g.closePath(); g.fill();
  g.strokeStyle = "#4c7488"; g.lineWidth = t * 0.14; g.beginPath(); g.moveTo(-t * 0.02, -t * 0.09); g.lineTo(t * 0.21, -t * 0.31); g.lineTo(t * 0.27, -t * 0.08); g.stroke();
  g.strokeStyle = C.coat; g.lineWidth = t * 0.1; g.beginPath(); g.moveTo(-t * 0.08, -t * 0.36 - b); g.lineTo(t * 0.2, -t * 0.27); g.stroke();
  g.fillStyle = C.face; g.beginPath(); g.arc(t * 0.0, -t * 0.65 - b, t * 0.18, 0, 7); g.fill();
  g.fillStyle = C.hair; g.beginPath(); g.arc(-t * 0.02, -t * 0.69 - b, t * 0.19, Math.PI * 0.86, Math.PI * 2.02); g.quadraticCurveTo(t * 0.05, -t * 0.72 - b, -t * 0.2, -t * 0.6 - b); g.fill();
  g.fillStyle = C.hair;
  for (const ex of [-0.01, 0.11]) {
    g.beginPath();
    if (o.blink) g.rect(ex * t - t * 0.03, -t * 0.63 - b, t * 0.06, t * 0.015);
    else g.arc(ex * t + look * t * 0.025, -t * 0.63 - b, t * (o.wide ? 0.037 : 0.026), 0, 7);
    g.fill();
  }
  if (o.wide) { g.beginPath(); g.arc(t * 0.06, -t * 0.54 - b, t * 0.03, 0, 7); g.fill(); }
  g.restore();
}

function heapSize(n: number, t: number) { const a = Math.sqrt(Math.max(0, n)); return { w: t * (0.55 + a * 0.34), h: t * Math.min(3.2, a * 0.3) }; }
export function drawHeap(g: Ctx, cx: number, base: number, t: number, n: number) {
  if (n <= 0) return;
  const { w, h } = heapSize(n, t);
  g.fillStyle = "#5b5460"; g.beginPath(); g.moveTo(cx - w, base);
  g.bezierCurveTo(cx - w * 0.55, base - h * 0.35, cx - w * 0.4, base - h, cx - w * 0.02, base - h);
  g.bezierCurveTo(cx + w * 0.42, base - h * 0.96, cx + w * 0.5, base - h * 0.3, cx + w, base); g.closePath(); g.fill();
  g.save(); g.clip();
  g.fillStyle = "#77707b"; g.beginPath(); g.moveTo(cx - w, base); g.bezierCurveTo(cx - w * 0.55, base - h * 0.35, cx - w * 0.4, base - h, cx - w * 0.02, base - h); g.lineTo(cx - w * 0.25, base - h * 0.4); g.closePath(); g.fill();
  for (let i = 0; i < 8 + n * 2; i++) { g.fillStyle = i % 3 ? "#3f3a45" : "#8b8690"; g.beginPath(); g.arc(cx + (rnd(i, 3) * 2 - 1) * w, base - rnd(i, 8) * h, t * (0.02 + rnd(i, 5) * 0.045), 0, 7); g.fill(); }
  g.restore();
}

export function drawSwatch(c: HTMLCanvasElement, job: string, spoil = 6) {
  const d = Math.min(3, devicePixelRatio || 1), s = 36; c.width = c.height = s * d;
  const g = c.getContext("2d")!; g.scale(d, d); g.lineCap = g.lineJoin = "round";
  if (job === "boards") drawBoards(g, 3, 3, 30, true, 2);
  else if (job === "clay") drawClay(g, 3, 3, 30, () => undefined, 3);
  else if (job === "pipe") { g.translate(18, 18); g.scale(1.1, 1.1); g.translate(-18, -18); drawPipe(g, 3, 3, 30, (x, y) => (x === -1 || y === 1 ? "pipe" : undefined)); }
  else if (job === "move") drawPlayer(g, 17, 35, 41);
  else if (job === "scatter") { drawHeap(g, 18, 32, 20, Math.max(4, Math.min(14, spoil))); }
  else if (job === "dig") {
    g.translate(18, 18); g.rotate(0.62);
    g.strokeStyle = C.wood; g.lineWidth = 3; g.beginPath(); g.moveTo(0, -14); g.lineTo(0, 3); g.moveTo(-4, -15); g.lineTo(4, -15); g.stroke();
    g.fillStyle = C.stoneLight; g.beginPath(); g.moveTo(-6, 2); g.lineTo(6, 2); g.lineTo(6, 10); g.quadraticCurveTo(4, 15, 0, 18); g.quadraticCurveTo(-4, 15, -6, 10); g.closePath(); g.fill();
    g.strokeStyle = C.stoneDark; g.lineWidth = 1.2; g.beginPath(); g.moveTo(0, 4); g.lineTo(0, 12); g.stroke();
  } else if (job === "remove") {
    g.translate(18, 18); g.rotate(-0.75);
    g.strokeStyle = C.stoneLight; g.lineWidth = 3.6; g.beginPath(); g.moveTo(0, 15); g.lineTo(0, -8); g.quadraticCurveTo(0, -15, 7, -14); g.moveTo(0, 15); g.lineTo(2.5, 17); g.stroke();
  }
}

// ---------------------------------------------------------------- the world
export class Renderer {
  t = 30; ox = 0; oy = 0; w = 0; h = 0; dpr = 1;
  private g: Ctx;
  private base = layer(1, 1); private world = layer(1, 1);
  private built: GameState | null = null;
  private lit = new Float32Array(W * H); private smoke = new Float32Array(W * H);
  private mapA = layer(W, H); private mapB = layer(1, 1);
  private lightBuf = layer(1, 1);
  private ambient = 1; private last = 0;
  private puff = layer(64, 64);
  private bits: { x: number; y: number; vx: number; vy: number; life: number; c: string }[] = [];

  constructor(private canvas: HTMLCanvasElement) {
    this.g = canvas.getContext("2d")!;
    const p = this.puff.getContext("2d")!, r = p.createRadialGradient(32, 32, 0, 32, 32, 32);
    r.addColorStop(0, "rgba(190,200,208,.62)"); r.addColorStop(0.55, "rgba(180,190,200,.26)"); r.addColorStop(1, "rgba(180,190,200,0)");
    p.fillStyle = r; p.fillRect(0, 0, 64, 64);
  }

  resize(dock: number) {
    this.w = innerWidth; this.h = innerHeight; this.dpr = Math.min(2, devicePixelRatio || 1);
    this.t = Math.max(8, Math.floor(Math.min(this.w / W, (this.h - dock) / H)));
    this.ox = Math.round((this.w - W * this.t) / 2);
    this.oy = Math.round(((e) => Math.min(e, Math.max(150, e * 0.45)))(this.h - dock - H * this.t));
    for (const c of [this.canvas, this.base, this.world]) { c.width = this.w * this.dpr; c.height = this.h * this.dpr; }
    const k = 4 / this.t; this.lightBuf = layer(this.w * k, this.h * k); this.mapB = layer(W * 4, H * 4);
    this.paintBase(); this.built = null;
  }
  tileAt(px: number, py: number): Pos | null {
    const x = Math.floor((px - this.ox) / this.t), y = Math.floor((py - this.oy) / this.t);
    return x >= 0 && y >= 0 && x < W && y < H ? { x, y } : null;
  }
  px(x: number) { return this.ox + x * this.t; }
  py(y: number) { return this.oy + y * this.t; }

  burst(p: Pos, kind: string) {
    const c = kind === "stone" ? C.stoneLight : kind === "clay" ? C.clayLight : kind === "boards" ? C.wood : "#77707b";
    for (let i = 0; i < 7; i++) this.bits.push({ x: p.x + 0.5 + (Math.random() - 0.5) * 0.7, y: p.y + 0.6, vx: (Math.random() - 0.5) * 3, vy: -1 - Math.random() * 2.5, life: 1, c });
  }
  resetLight() { this.lit.fill(0); this.smoke.fill(0); }

  private paintBase() {
    const g = this.base.getContext("2d")!, { t, w, h } = this, top = this.py(SURFACE);
    g.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
    let f = g.createLinearGradient(0, 0, 0, top); f.addColorStop(0, C.skyTop); f.addColorStop(1, C.skyLow);
    g.fillStyle = f; g.fillRect(0, 0, w, top);
    for (let i = 0; i < 90; i++) { g.globalAlpha = 0.15 + rnd(i, 2) * 0.5; g.fillStyle = C.moon; g.beginPath(); g.arc(rnd(i, 1) * w, rnd(i, 7) * this.py(2.6), 0.5 + rnd(i, 4) * 0.8, 0, 7); g.fill(); }
    g.globalAlpha = 1;
    const hill = (y: number, a: number, s: number, c: string) => {
      g.fillStyle = c; g.beginPath(); g.moveTo(0, top);
      for (let x = 0; x <= w + 8; x += 8) { const u = (x - this.ox) / t; g.lineTo(x, this.py(y + Math.sin(u * 0.21 + s) * a + Math.sin(u * 0.53 + s * 3) * a * 0.35)); }
      g.lineTo(w, top); g.fill();
    };
    hill(2.75, 0.42, 1.1, C.hillFar); hill(3.9, 0.3, 4.2, C.hillMid); hill(5.2, 0.25, 2.2, C.hillNear);
    // a wood on the far ridges, so the hills have a scale
    for (let i = 0; i < 70; i++) {
      const u = 1 + rnd(i, 21) * 38, row = i % 2, y = row ? 5.05 + rnd(i, 22) * 0.2 : 3.75 + rnd(i, 22) * 0.2, s = t * (row ? 0.42 : 0.26) * (0.7 + rnd(i, 23) * 0.6);
      if (Math.sin(u * 0.8 + row * 2) < 0.15) continue;
      g.fillStyle = row ? "#16202a" : "#1b2834"; g.beginPath(); g.moveTo(this.px(u) - s * 0.36, this.py(y) + s); g.lineTo(this.px(u), this.py(y) - s * 0.5); g.lineTo(this.px(u) + s * 0.36, this.py(y) + s); g.fill();
    }
    g.lineCap = g.lineJoin = "round";
    for (let i = 1; i < ROAD_PTS.length; i++) {
      const k = i / ROAD_PTS.length, a = ROAD_PTS[i - 1]!, b = ROAD_PTS[i]!;
      g.strokeStyle = "rgb(" + [lerp(58, 74, k), lerp(76, 92, k), lerp(92, 106, k)].map(Math.round) + ")"; g.lineWidth = t * (0.045 + k * k * 0.17); g.beginPath(); g.moveTo(this.px(a.x), this.py(a.y)); g.lineTo(this.px(b.x), this.py(b.y)); g.stroke();
    }
    g.globalAlpha = 1;

    // the ground
    f = g.createLinearGradient(0, top, 0, this.py(H)); f.addColorStop(0, C.dirtTop); f.addColorStop(1, C.dirtLow);
    g.fillStyle = f; g.fillRect(0, top, w, h - top);
    for (let k = 0; k < 7; k++) { // strata
      const y = SURFACE + 1.6 + k * 2.1; g.strokeStyle = k % 2 ? "rgba(12,14,22,.2)" : "rgba(190,195,215,.05)"; g.lineWidth = t * (0.3 + rnd(k, 9) * 0.6); g.beginPath();
      for (let x = -10; x <= w + 10; x += 14) { const u = (x - this.ox) / t, yy = this.py(y + Math.sin(u * 0.17 + k * 2.1) * 0.5 + Math.sin(u * 0.6 + k) * 0.12); x < 0 ? g.moveTo(x, yy) : g.lineTo(x, yy); } g.stroke();
    }
    const cols = Math.ceil(w / t), rows = Math.ceil((h - top) / t);
    for (let i = 0; i < cols * rows * 3; i++) {
      const x = rnd(i, 31) * w, y = top + t * 0.3 + rnd(i, 32) * (h - top), s = rnd(i, 33);
      g.fillStyle = s > 0.75 ? "rgba(170,175,190,.17)" : "rgba(10,12,20,.26)"; g.beginPath(); g.ellipse(x, y, t * (0.025 + s * 0.05), t * (0.02 + s * 0.03), s * 3, 0, 7); g.fill();
    }
    g.strokeStyle = "rgba(12,14,22,.4)"; g.lineWidth = Math.max(1, t * 0.035); // roots
    for (let x = 0; x < w; x += t * 0.7) { const r = rnd(Math.round(x)), l = t * (0.2 + r * 0.55); g.beginPath(); g.moveTo(x, top); g.quadraticCurveTo(x + (r - 0.5) * t, top + l * 0.5, x + (r - 0.5) * t * 0.5, top + l); g.stroke(); }
    // where the map stops and the bedrock begins
    f = g.createLinearGradient(0, this.py(H) - t * 0.4, 0, this.py(H) + t * 0.5); f.addColorStop(0, "rgba(25,26,35,0)"); f.addColorStop(1, "#1b1c25");
    g.fillStyle = f; g.fillRect(0, this.py(H) - t * 0.4, w, h);
    if (this.ox > 4) { g.fillStyle = "rgba(18,20,28,.45)"; g.fillRect(0, top, this.ox, h); g.fillRect(this.px(W), top, w, h); }
    // turf
    g.fillStyle = "#33494a"; g.fillRect(0, top - 1, w, t * 0.16);
    g.strokeStyle = "#4b6863"; g.lineWidth = Math.max(1, t * 0.04);
    for (let x = 0; x < w; x += t * 0.17) { const r = rnd(Math.round(x * 3), 4); g.beginPath(); g.moveTo(x, top + 1); g.lineTo(x + (r - 0.5) * t * 0.16, top - t * (0.05 + r * 0.13)); g.stroke(); }
  }

  private paintWorld(s: GameState) {
    const g = this.world.getContext("2d")!, { t } = this;
    g.setTransform(1, 0, 0, 1, 0, 0); g.globalCompositeOperation = "copy"; g.drawImage(this.base, 0, 0); g.globalCompositeOperation = "source-over";
    g.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
    const at = (x: number, y: number): Tile | undefined => (x < 0 || y < 0 || x >= W || y >= H ? undefined : s.grid[idx(x, y)]);
    const cave = (x: number, y: number) => { const v = at(x, y); return y >= SURFACE && (v === "open" || v === "boards" || v === "clay"); };
    const each = (fn: (x: number, y: number, v: Tile) => void) => { for (let y = SURFACE; y < H; y++) for (let x = 0; x < W; x++) fn(x, y, at(x, y)!); };

    each((x, y, v) => { // stone: cut blocks with facets
      if (v !== "stone") return;
      const X = this.px(x), Y = this.py(y), n = at(x, y - 1) === "stone", so = at(x, y + 1) === "stone", w = at(x - 1, y) === "stone", e = at(x + 1, y) === "stone";
      const c = (a: boolean, b: boolean, i: number) => (a || b ? 0.02 : 0.16 + rnd(x, y, i) * 0.14) * t;
      const p = [c(n, w, 1), c(n, e, 2), c(so, e, 3), c(so, w, 4)], m = (b: boolean) => (b ? -0.5 : t * 0.03);
      g.beginPath(); g.moveTo(X + p[0]!, Y + m(n)); g.lineTo(X + t - p[1]!, Y + m(n)); g.lineTo(X + t - m(e), Y + p[1]!); g.lineTo(X + t - m(e), Y + t - p[2]!);
      g.lineTo(X + t - p[2]!, Y + t - m(so)); g.lineTo(X + p[3]!, Y + t - m(so)); g.lineTo(X + m(w), Y + t - p[3]!); g.lineTo(X + m(w), Y + p[0]!); g.closePath();
      g.fillStyle = C.stone; g.fill(); g.fillStyle = "rgba(20,28,38," + (0.06 + rnd(x, y, 6) * 0.2) + ")"; g.fill();
      const kx = X + t * (0.35 + rnd(x, y, 7) * 0.3), ky = Y + t * (0.35 + rnd(x, y, 8) * 0.3);
      g.fillStyle = "rgba(190,208,218," + (0.06 + rnd(x, y, 12) * 0.12) + ")"; g.beginPath(); g.moveTo(X + p[0]!, Y + m(n)); g.lineTo(X + t - p[1]!, Y + m(n)); g.lineTo(kx, ky); g.closePath(); g.fill();
      g.fillStyle = "rgba(20,28,38,.28)"; g.beginPath(); g.moveTo(X + t - m(e), Y + t - p[2]!); g.lineTo(X + p[3]!, Y + t - m(so)); g.lineTo(kx, ky); g.closePath(); g.fill();
      g.strokeStyle = C.stoneDark; g.lineWidth = Math.max(1, t * 0.045); g.beginPath(); g.moveTo(kx, ky); g.lineTo(X + t * 0.95, Y + t * (0.1 + rnd(x, y, 9) * 0.5)); g.moveTo(kx, ky); g.lineTo(X + t * (0.1 + rnd(x, y, 10) * 0.4), Y + t * 0.97); g.stroke();
    });

    each((x, y, v) => { if (v === "pipe") drawPipe(g, this.px(x), this.py(y), t, (dx, dy) => at(x + dx, y + dy)); });

    // what is dug out: one shape, soft at the outer corners
    const hole = (grow: number) => { g.beginPath(); each((x, y) => {
      if (!cave(x, y)) return;
      const n = cave(x, y - 1) || y === SURFACE, so = cave(x, y + 1), w = cave(x - 1, y), e = cave(x + 1, y), r = t * 0.24;
      g.roundRect(this.px(x) - (w ? 0.5 : grow), this.py(y) - (n ? 0.5 : grow), t + (w ? 0.5 : grow) + (e ? 0.5 : grow), t + (n ? 0.5 : grow) + (so ? 0.5 : grow), [n || w ? 0 : r, n || e ? 0 : r, so || e ? 0 : r, so || w ? 0 : r]);
    }); };
    hole(t * 0.07); g.fillStyle = "rgba(10,12,20,.45)"; g.fill();
    hole(0); g.fillStyle = C.open; g.fill();
    each((x, y) => {
      if (!cave(x, y)) return;
      const X = this.px(x), Y = this.py(y);
      if (!cave(x, y + 1)) { g.strokeStyle = C.floor; g.lineWidth = Math.max(1, t * 0.05); g.beginPath(); g.moveTo(X + (cave(x - 1, y) ? 0 : t * 0.2), Y + t - 0.5); g.lineTo(X + t - (cave(x + 1, y) ? 0 : t * 0.2), Y + t - 0.5); g.stroke(); }
      g.strokeStyle = "rgba(190,195,215,.2)"; g.lineWidth = Math.max(1, t * 0.035); // spade marks in the walls
      for (const d of [-1, 1]) if (!cave(x + d, y) && !(x === WELL_X && y < SURFACE + 5)) for (let i = 0; i < 2; i++) { const yy = Y + t * (0.25 + i * 0.35 + rnd(x, y, i + d) * 0.15), xx = d < 0 ? X - t * 0.05 : X + t * 1.05; g.beginPath(); g.moveTo(xx, yy); g.lineTo(xx + d * t * 0.13, yy - t * 0.1); g.stroke(); }
    });
    // the well: lined shaft, rungs, ring and windlass
    for (let y = SURFACE; y < SURFACE + 5; y++) for (const d of [-1, 1]) {
      const v = at(WELL_X + d, y); if (v !== "dirt" && v !== "stone") continue;
      for (let i = 0; i < 2; i++) { const bw = t * (0.2 + ((y * 2 + i) % 2) * 0.08), X = d < 0 ? this.px(WELL_X) - bw : this.px(WELL_X + 1); g.fillStyle = (y + i) % 2 ? "#74838e" : "#5d6b76"; g.beginPath(); g.roundRect(X, this.py(y + i / 2) + 1, bw, t / 2 - 2, 2); g.fill(); }
    }
    g.strokeStyle = "rgba(150,165,178,.34)"; g.lineWidth = Math.max(1, t * 0.05);
    for (let y = SURFACE; y < SURFACE + 5; y++) for (const k of [0.3, 0.8]) { g.beginPath(); g.moveTo(this.px(WELL_X + 0.02), this.py(y + k)); g.lineTo(this.px(WELL_X + 0.2), this.py(y + k)); g.stroke(); }

    each((x, y, v) => {
      const near: Near = (dx, dy) => at(x + dx, y + dy);
      if (v === "boards") { const side = near(-1, 0), other = near(1, 0), air = (q?: Tile) => q === "open" || q === "boards" || q === "clay"; drawBoards(g, this.px(x), this.py(y), t, air(side) || air(other), x * 31 + y); }
      if (v === "clay") drawClay(g, this.px(x), this.py(y), t, near, x * 31 + y);
    });

    // things on the lawn
    const base = this.py(SURFACE);
    const { w: hw } = heapSize(s.spoil, t); drawHeap(g, this.px(WELL_X + 1.7) + hw, base + 1, t, s.spoil);
    for (let x = 0; x < W; x++) if (at(x, SURFACE) === "pipe") {
      const X = this.px(x + 0.5); g.fillStyle = C.pipeDark; g.fillRect(X - t * 0.23, base - t * 0.3, t * 0.46, t * 0.34); g.fillStyle = C.pipe; g.fillRect(X - t * 0.17, base - t * 0.3, t * 0.34, t * 0.34);
      g.beginPath(); g.ellipse(X, base - t * 0.31, t * 0.27, t * 0.09, 0, 0, 7); g.fill(); g.fillStyle = "#101820"; g.beginPath(); g.ellipse(X, base - t * 0.31, t * 0.16, t * 0.045, 0, 0, 7); g.fill();
    }
    for (const b of s.bushes) {
      const X = this.px(b + 0.5);
      for (let i = 0; i < 46; i++) {
        const a = rnd(b, i) * Math.PI, r = Math.sqrt(rnd(b, i, 2)) * 0.95, lx = X + Math.cos(a) * r * t * 0.98, ly = base - Math.sin(a) * r * t * 0.92 - t * 0.02, k = 0.13 + rnd(b, i, 3) * 0.1;
        g.fillStyle = i < 22 ? "#223634" : i % 3 ? C.leaf : C.leafLight; g.beginPath(); g.ellipse(lx, ly, t * k * 1.35, t * k * 0.75, rnd(b, i, 4) * 3, 0, 7); g.fill();
      }
    }
    this.built = s;
  }

  private wellHead(g: Ctx) {
    const { t } = this, b = this.py(SURFACE), l = this.px(WELL_X), r = this.px(WELL_X + 1);
    g.fillStyle = "#4a4640"; g.fillRect(l - t * 0.2, b - t * 1.72, t * 0.12, t * 1.6); g.fillRect(r + t * 0.08, b - t * 1.72, t * 0.12, t * 1.6);
    g.fillStyle = "#6f695f"; g.beginPath(); g.moveTo(l - t * 0.55, b - t * 1.6); g.lineTo((l + r) / 2, b - t * 2.2); g.lineTo(r + t * 0.55, b - t * 1.6); g.closePath(); g.fill();
    g.strokeStyle = "#4a4640"; g.lineWidth = 1; for (let i = 1; i < 6; i++) { const x = lerp(l - t * 0.55, r + t * 0.55, i / 6); g.beginPath(); g.moveTo((l + r) / 2 + (x - (l + r) / 2) * 0.1, b - t * 2.12); g.lineTo(x, b - t * 1.6); g.stroke(); }
    g.fillStyle = "#857d70"; g.fillRect(l - t * 0.12, b - t * 1.28, t * 1.24, t * 0.13);
    g.strokeStyle = "#8f8a7e"; g.lineWidth = Math.max(1, t * 0.05); g.beginPath(); g.moveTo(r - t * 0.14, b - t * 1.2); g.lineTo(r - t * 0.14, b + t * 3.4); g.stroke();
    for (const d of [-1, 1]) for (let i = 0; i < 3; i++) { g.fillStyle = i % 2 ? "#7c8c97" : "#64737e"; const bw = t * (0.34 + (i % 2) * 0.06); g.beginPath(); g.roundRect(d < 0 ? l - bw : r, b - t * 0.5 + i * t * 0.175, bw, t * 0.165, 2); g.fill(); }
  }

  private soldier(g: Ctx, x: number, y: number, pose: string, facing: number, step: number): Pos {
    // drawn as a silhouette: the lantern shows more of the room than of him. Returns the lantern.
    const { t } = this, s = t * 1.42; g.save(); g.translate(x, y); g.scale(facing, 1); g.lineCap = g.lineJoin = "round";
    const sw = pose === "walk" ? Math.sin(step) : 0, bow = pose === "look" ? 0.3 : pose === "smoke" ? 0.42 : 0, low = pose === "smoke" ? s * 0.16 : 0;
    g.strokeStyle = C.soldier; g.lineWidth = s * 0.115;
    const leg = (k: number) => { g.beginPath(); g.moveTo(0, -s * 0.42 + low); g.lineTo(k * s * 0.09 + (low ? s * 0.12 : 0), -s * 0.2 + low * 0.4); g.lineTo(k * s * 0.17, -s * 0.03); g.stroke(); };
    if (pose === "climb") { const c = Math.sin(step) * 0.07; g.beginPath(); g.moveTo(-s * 0.05, -s * 0.42); g.lineTo(-s * 0.08, -s * (0.1 + c)); g.moveTo(s * 0.05, -s * 0.42); g.lineTo(s * 0.08, -s * (0.1 - c)); g.stroke(); } else { leg(sw || 0.55); leg(-(sw || 0.55)); }
    g.translate(0, -s * 0.4 + low); g.rotate(bow);
    g.fillStyle = C.soldier; g.beginPath(); g.moveTo(-s * 0.15, s * 0.15); g.lineTo(-s * 0.12, -s * 0.32); g.quadraticCurveTo(0, -s * 0.4, s * 0.12, -s * 0.32); g.lineTo(s * 0.14, s * 0.15); g.closePath(); g.fill();
    g.strokeStyle = "#a5763f"; g.lineWidth = Math.max(1, s * 0.025); g.beginPath(); g.moveTo(s * 0.14, s * 0.13); g.lineTo(s * 0.12, -s * 0.31); g.stroke(); // the lantern catches his front
    g.fillStyle = "#c68f58"; g.beginPath(); g.arc(s * 0.025, -s * 0.44, s * 0.085, 0, 7); g.fill();
    g.fillStyle = C.soldier; g.beginPath(); g.ellipse(0, -s * 0.485, s * 0.135, s * 0.09, 0, Math.PI, 0); g.fill(); g.fillRect(-s * 0.14, -s * 0.49, s * 0.32, s * 0.03);
    const arm = pose === "found" ? [0.34, -0.42] : pose === "climb" ? [0.17, -0.1] : pose === "look" ? [0.33, -0.1] : [0.29, -0.1];
    g.strokeStyle = C.soldier; g.lineWidth = s * 0.085; g.beginPath(); g.moveTo(s * 0.04, -s * 0.27); g.lineTo(arm[0]! * s, arm[1]! * s); g.stroke();
    if (pose === "climb") { g.beginPath(); g.moveTo(-s * 0.05, -s * 0.27); g.lineTo(-s * 0.15, -s * (0.5 + Math.sin(step) * 0.05)); g.stroke(); }
    const c = Math.cos(bow), n = Math.sin(bow), lx = arm[0]! * s, ly = arm[1]! * s; g.rotate(-bow);
    const L = { x: lx * c - ly * n, y: lx * n + ly * c + s * 0.09 };
    this.lantern(g, L.x, L.y, s * 0.075);
    g.restore();
    return { x: x + facing * L.x, y: y - s * 0.4 + low + L.y };
  }
  private lantern(g: Ctx, x: number, y: number, r: number) {
    g.strokeStyle = "#5c4527"; g.lineWidth = Math.max(1, r * 0.3); g.beginPath(); g.arc(x, y - r * 1.1, r * 0.8, Math.PI, 0); g.stroke();
    g.fillStyle = "#ffe2a6"; g.beginPath(); g.roundRect(x - r * 0.8, y - r, r * 1.6, r * 2.1, r * 0.4); g.fill();
    g.fillStyle = "#5c4527"; g.fillRect(x - r, y - r * 1.25, r * 2, r * 0.4); g.fillRect(x - r, y + r, r * 2, r * 0.4);
  }
  private glow(g: Ctx, x: number, y: number, r: number, a: number) {
    const f = g.createRadialGradient(x, y, 0, x, y, r); f.addColorStop(0, "rgba(255,196,110," + a + ")"); f.addColorStop(0.35, "rgba(255,170,80," + a * 0.32 + ")"); f.addColorStop(1, "rgba(255,150,60,0)");
    g.globalCompositeOperation = "lighter"; g.fillStyle = f; g.fillRect(x - r, y - r, r * 2, r * 2); g.globalCompositeOperation = "source-over";
  }

  draw(v: View, now: number) {
    const g = this.g, { t } = this, s = v.state, dt = Math.min(0.1, (now - this.last) / 1000); this.last = now;
    if (this.built !== s) this.paintWorld(s);
    g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = "copy"; g.drawImage(this.world, 0, 0); g.globalCompositeOperation = "source-over";
    g.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);

    const onRoad = v.phase === "build" || v.phase === "brief" || v.phase === "arriving", watching = v.phase === "search" || v.phase === "found";
    const flick = v.still ? 1 : 0.94 + Math.sin(now / 90) * 0.03 + Math.sin(now / 41) * 0.03;

    // milestones: one post for every four minutes left on the road, about one dug tile
    for (let m = 4; m < s.minutesTotal; m += 4) {
      const k = 1 - m / s.minutesTotal, p = roadAt(k), hh = t * (0.14 + k * 0.26), past = k < v.approach || !onRoad;
      g.globalAlpha = past ? 0.22 : 0.85; g.fillStyle = C.moon; g.fillRect(this.px(p.x) - t * (0.02 + k * 0.025), this.py(p.y) - hh, t * (0.04 + k * 0.05), hh);
    }
    g.globalAlpha = 1;
    if (onRoad) {
      if (v.ghost !== null && v.ghost > v.approach) {
        const a = Math.floor(v.approach * 120), b = Math.ceil(v.ghost * 120); g.strokeStyle = C.lantern; g.globalAlpha = 0.75; g.lineWidth = Math.max(1.5, t * 0.07); g.lineCap = "round"; g.beginPath();
        for (let i = a; i <= b; i++) { const p = roadAt(clamp(i / 120, v.approach, v.ghost)); i === a ? g.moveTo(this.px(p.x), this.py(p.y)) : g.lineTo(this.px(p.x), this.py(p.y)); } g.stroke();
        const q = roadAt(v.ghost); g.beginPath(); g.arc(this.px(q.x), this.py(q.y) - t * 0.1, t * 0.14, 0, 7); g.lineWidth = 1.5; g.stroke(); g.globalAlpha = 1;
      }
      const p = roadAt(v.approach), k = v.approach, X = this.px(p.x), Y = this.py(p.y) - t * (0.1 + k * 0.42);
      g.fillStyle = C.soldier; g.beginPath(); g.ellipse(X + t * 0.16 * (0.5 + k), Y - t * 0.05 * k, t * (0.05 + k * 0.1), t * (0.13 + k * 0.4), 0, 0, 7); g.fill();
      this.glow(g, X, Y, t * (1 + k * 2.1), 0.9 * flick); g.fillStyle = "#ffe8bd"; g.beginPath(); g.arc(X, Y, t * (0.065 + k * 0.06), 0, 7); g.fill();
    }

    // the figures
    let f0: Frame | undefined, f1: Frame | undefined, k = 0;
    if (v.frames.length && watching) { const i = Math.min(v.frames.length - 1, Math.floor(v.playhead)); f0 = v.frames[i]!; f1 = v.frames[Math.min(v.frames.length - 1, i + 1)]!; k = v.playhead - i; if (k > 1 || k < 0) k = 1; }
    const player = s.player, pX = this.px(player.x + 0.5), pY = this.py(player.y + 1);
    const breath = v.still ? 0 : Math.sin(now / (watching ? 420 : 900));
    drawPlayer(g, pX, pY, t, { breath, blink: !v.still && now % 4200 < 130, wide: watching, look: f0 ? Math.sign(f0.soldier.x - player.x) : 0 });

    // ease the light and smoke towards the frame
    const ease = v.still ? 1 : 1 - Math.exp(-dt * 14);
    const L0 = new Uint8Array(W * H), L1 = new Uint8Array(W * H); // underground only: in the open yard the lantern is drawn as a round glow
    if (f0) for (const i of f0.lit) if (i >= SURFACE * W) L0[i] = 1; if (f1) for (const i of f1.lit) if (i >= SURFACE * W) L1[i] = 1;
    let anyLit = false, anySmoke = false;
    for (let i = 0; i < W * H; i++) {
      this.lit[i]! += (lerp(L0[i]!, L1[i]!, k) - this.lit[i]!) * ease; if (this.lit[i]! > 0.01) anyLit = true; else this.lit[i] = 0;
      this.smoke[i] = f0 ? lerp(f0.smoke[i] ?? 0, f1!.smoke[i] ?? 0, k) : this.smoke[i]! * (1 - ease); if (this.smoke[i]! > 0.01) anySmoke = true;
    }
    let sp: Pos | null = null, sx = 0, sy = 0, him = () => {};
    if (f0) {
      const a = f0.soldier, b = f1!.soldier, far = Math.hypot(a.x - b.x, a.y - b.y) > 2, q = far ? 0 : k;
      sx = lerp(a.x, b.x, q); sy = lerp(a.y, b.y, q);
      if (sy < SURFACE) sx -= Math.max(0, sx - (WELL_X - 0.95)) * clamp(SURFACE - sy); // he stands beside the ring, not on it
      if (sx > -2 && sx < W + 2) { const above = sy <= SURFACE - 1; if (above) this.wellHead(g); const at = [this.px(sx + 0.5), this.py(sy + 1), a.pose, a.facing, v.still ? 1 : (sx + sy) * 3.4] as const; sp = this.soldier(g, ...at); him = () => void this.soldier(g, ...at); if (!above) this.wellHead(g); } else this.wellHead(g);
    } else this.wellHead(g);

    // darkness, and the light in it
    const want = v.phase === "search" ? 0 : v.phase === "found" ? 0.5 : 1; this.ambient += (want - this.ambient) * (v.still ? 1 : 1 - Math.exp(-dt * 4));
    if (this.ambient < 0.995 || anyLit) {
      const m = this.mapA.getContext("2d")!, im = m.createImageData(W, H), cx = sp ? (sp.x - this.ox) / t - 0.5 : 0, cy = sp ? (sp.y - this.oy) / t - 0.5 : 0;
      for (let i = 0; i < W * H; i++) {
        const x = i % W, y = (i - x) / W, d = Math.hypot(x - cx, y - cy), o = i * 4;
        im.data[o] = 255; im.data[o + 1] = 205; im.data[o + 2] = 138; im.data[o + 3] = 255 * this.lit[i]! * (0.62 + 0.38 * Math.exp(-d / 4.5));
      }
      m.putImageData(im, 0, 0);
      const mb = this.mapB.getContext("2d")!; mb.clearRect(0, 0, W * 4, H * 4); mb.imageSmoothingEnabled = true; mb.imageSmoothingQuality = "high"; mb.drawImage(this.mapA, 0, 0, W * 4, H * 4);
      const lb = this.lightBuf.getContext("2d")!, a = this.ambient, q = 4 / t;
      lb.globalCompositeOperation = "source-over"; lb.fillStyle = "rgb(" + [lerp(104, 255, a), lerp(124, 255, a), lerp(158, 255, a)].map(Math.round) + ")"; lb.fillRect(0, 0, this.lightBuf.width, this.lightBuf.height);
      lb.drawImage(this.mapB, this.ox * q, this.oy * q, W * 4, H * 4);
      if (sp && sy < SURFACE) { // the lantern in the open yard
        const X = sp.x * q, Y = sp.y * q, R = 20, r = lb.createRadialGradient(X, Y, 0, X, Y, R); r.addColorStop(0, "rgba(255,214,150,.95)"); r.addColorStop(1, "rgba(255,190,110,0)");
        lb.save(); lb.beginPath(); lb.rect(0, 0, 9999, this.py(SURFACE) * q + 0.8); lb.clip(); lb.fillStyle = r; lb.fillRect(X - R, Y - R, R * 2, R * 2); lb.restore();
      }
      g.imageSmoothingEnabled = true; g.globalCompositeOperation = "multiply"; g.drawImage(this.lightBuf, 0, 0, this.w, this.h);
      g.globalCompositeOperation = "lighter"; g.globalAlpha = 0.46 * flick; g.drawImage(this.mapB, this.ox, this.oy, W * t, H * t); g.globalAlpha = 1; g.globalCompositeOperation = "source-over";
    }
    // you can always make out where you are
    if (watching) { g.globalAlpha = 0.55; drawPlayer(g, pX, pY, t, { breath, wide: true, look: f0 ? Math.sign(f0.soldier.x - player.x) : 0 }); g.globalAlpha = 1; }

    // the lantern glows, and he stands dark against his own light
    if (sp) { this.glow(g, sp.x, sp.y, t * 2.4, 0.8 * flick); him(); this.glow(g, sp.x, sp.y, t * 0.8, 0.5 * flick); }

    if (anySmoke) {
      for (let i = 2 * W; i < SURFACE * W; i++) { // over the yard it loses its shape
        const d = this.smoke[i]!; if (d < 0.01) continue; const x = i % W, y = (i - x) / W, up = SURFACE - y;
        for (let j = 0; j < 3; j++) {
          const a = (v.still ? 0 : now / 1000) * (0.3 + rnd(i, j) * 0.3) + rnd(i, j, 3) * 7, r = t * (0.7 + up * 0.22);
          g.globalAlpha = clamp(d * 0.9 * (1 - (up - 1) / 5)); g.drawImage(this.puff, this.px(x + 0.5 + up * 0.12 + Math.sin(a) * 0.16 * up) - r, this.py(y + 0.5 + Math.cos(a) * 0.3) - r, r * 2, r * 2);
        }
      }
      g.globalAlpha = 1; g.save(); g.beginPath();
      for (let y = SURFACE; y < H; y++) for (let x = 0; x < W; x++) { const q = s.grid[idx(x, y)]!; if (q === "dirt" || q === "stone" || q === "clay" || q === "boards" || this.smoke[idx(x, y)]! < 0.01) continue; const X = this.px(x), Y = this.py(y), c = t / 2, b = t * 0.16;
        if (q === "open") g.rect(X - 0.5, Y - 0.5, t + 1, t + 1);
        else for (const [dx, dy] of pipeLinks((ax, ay) => s.grid[idx(x + ax, y + ay)])) g.rect(X + c + (dx < 0 ? -c : -b), Y + c + (dy < 0 ? -c : -b), dx ? c + b : b * 2, dy ? c + b : b * 2); }
      g.clip();
      for (let i = SURFACE * W; i < W * H; i++) {
        const d = this.smoke[i]!; if (d < 0.01) continue; const x = i % W, y = (i - x) / W;
        g.fillStyle = "rgba(168,180,190," + clamp(d * 0.42) + ")"; g.fillRect(this.px(x), this.py(y), t, t);
        for (let j = 0; j < 3; j++) {
          const a = (v.still ? 0 : now / 1000) * (0.35 + rnd(i, j) * 0.4) + rnd(i, j, 3) * 7, r = t * (0.75 + rnd(i, j, 5) * 0.55);
          g.globalAlpha = clamp(d * 1.15 + 0.06); g.drawImage(this.puff, this.px(x + 0.5 + Math.cos(a) * 0.38) - r, this.py(y + 0.5 + Math.sin(a * 1.3) * 0.32) - r, r * 2, r * 2);
        }
        g.globalAlpha = 1;
      }
      g.restore();
      for (let i = SURFACE * W; i < W * H; i++) if (s.grid[i] === "boards" && this.smoke[i]! > 0.01) { // it seeps between the planks
        g.fillStyle = "rgba(176,188,197," + clamp(this.smoke[i]!) + ")"; for (let j = 0; j < 4; j++) g.fillRect(this.px(i % W) + (j + 0.93) * t / 4, this.py(Math.floor(i / W)), t * 0.05, t);
      }
    }

    // breath held in a sealed hole
    const air = f0?.air ?? null;
    if (air !== null && v.phase !== "survived") {
      const r = t * 0.78, X = pX, Y = pY - t * 0.45; g.lineWidth = Math.max(2, t * 0.09); g.lineCap = "round";
      g.strokeStyle = "rgba(213,225,230,.22)"; g.beginPath(); g.arc(X, Y, r, 0, 7); g.stroke();
      g.strokeStyle = C.moon; g.beginPath(); g.arc(X, Y, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * clamp(air)); g.stroke();
    }

    if (v.giveaway && v.phase === "found") this.giveaway(g, v);
    if (v.phase === "build" && v.hover) {
      const X = this.px(v.hover.pos.x), Y = this.py(v.hover.pos.y);
      if (v.hover.ok) { g.fillStyle = "rgba(213,225,230,.16)"; g.fillRect(X, Y, t, t); g.strokeStyle = C.moon; g.lineWidth = 2; g.strokeRect(X + 1, Y + 1, t - 2, t - 2); }
      else { g.strokeStyle = "rgba(213,225,230,.5)"; g.lineWidth = 1.5; g.setLineDash([3, 4]); g.strokeRect(X + 1, Y + 1, t - 2, t - 2); g.setLineDash([]); }
    }
    this.bits = this.bits.filter((b) => (b.life -= dt * 2.4) > 0);
    for (const b of this.bits) { b.vy += 12 * dt; b.x += b.vx * dt; b.y += b.vy * dt; g.globalAlpha = clamp(b.life * 1.5); g.fillStyle = b.c; g.beginPath(); g.arc(this.px(b.x), this.py(b.y), t * 0.06, 0, 7); g.fill(); }
    g.globalAlpha = 1;
  }

  private giveaway(g: Ctx, v: View) {
    const { t } = this, w = v.giveaway!, smoky = w.kind === "smoke" || w.kind === "air", ink = smoky ? "#f1f6f8" : "#ffd28a";
    const grow = v.still ? 1 : clamp(v.since / 900), e = 1 - (1 - grow) ** 3;
    const pts = w.path.map((p) => ({ x: this.px(p.x + 0.5), y: this.py(p.y + 0.5) }));
    // stop at the ring, so the line does not cover what it points at
    const end = pts.at(-1), tail = w.path.at(-1);
    if (end && tail && pts.length > 1) {
      let cut = t * (tail.x === w.at.x && tail.y === w.at.y ? 0.92 : 0.6);
      while (pts.length > 1) { const a = pts[pts.length - 2]!, b = pts[pts.length - 1]!, d = Math.hypot(b.x - a.x, b.y - a.y); if (d > cut) { pts[pts.length - 1] = { x: lerp(b.x, a.x, cut / d), y: lerp(b.y, a.y, cut / d) }; break; } cut -= d; pts.pop(); }
    }
    if (pts.length > 1) {
      let len = 0; for (let i = 1; i < pts.length; i++) len += Math.hypot(pts[i]!.x - pts[i - 1]!.x, pts[i]!.y - pts[i - 1]!.y);
      const line = () => { let left = len * e; g.beginPath(); g.moveTo(pts[0]!.x, pts[0]!.y); for (let i = 1; i < pts.length && left > 0; i++) { const a = pts[i - 1]!, b = pts[i]!, d = Math.hypot(b.x - a.x, b.y - a.y) || 1, q = Math.min(1, left / d); g.lineTo(lerp(a.x, b.x, q), lerp(a.y, b.y, q)); left -= d; } g.stroke(); };
      g.lineJoin = g.lineCap = "round"; g.strokeStyle = "rgba(9,13,20,.75)"; g.lineWidth = t * 0.26; line();
      g.strokeStyle = ink; g.lineWidth = t * 0.1; if (smoky) { g.setLineDash([t * 0.02, t * 0.3]); g.lineWidth = t * 0.16; if (!v.still) g.lineDashOffset = -v.since / 1000 * t * 0.8; } line(); g.setLineDash([]); g.lineDashOffset = 0;
    }
    const q = v.still ? 1 : clamp((v.since - (pts.length > 1 ? 700 : 0)) / 350); if (q <= 0) return;
    const X = this.px(w.at.x + 0.5), Y = this.py(w.at.y + 0.5), r = t * lerp(2.4, 0.92, 1 - (1 - q) ** 3); g.globalAlpha = q;
    g.strokeStyle = "rgba(9,13,20,.75)"; g.lineWidth = t * 0.24; g.beginPath(); g.arc(X, Y, r, 0, 7); g.stroke();
    g.strokeStyle = ink; g.lineWidth = t * 0.1; g.beginPath(); g.arc(X, Y, r, 0, 7); g.stroke();
    g.globalAlpha = 1;
  }
}
