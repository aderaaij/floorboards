// The soldier's senses: what he can see, and where the smoke goes. Pure functions over the grid.
import { W, H, SURFACE, WELL_X } from "./types";
import type { Pos, Tile } from "./types";

export const idx = (x: number, y: number) => y * W + x;
export const posOf = (i: number): Pos => ({ x: i % W, y: Math.floor(i / W) });
export const inside = (x: number, y: number) => x >= 0 && x < W && y >= 0 && y < H;
export const NEIGHBOURS = [[0, -1], [-1, 0], [1, 0], [0, 1]] as const;

export const LANTERN_RANGE = 6;
/** Smoke at this strength on the player's tile makes them cough. */
export const COUGH = 0.3;
/** Smoke keeps this share of its strength per tile it moves. */
const KEEP = { up: 1, side: 0.97, down: 0.8 };
/** How fast a tile fills, per minute. Boards only buy time. */
const FILL = { open: 8, boards: 0.5 };
export const SMOKE_STEP = 0.02; // minutes

const seeThrough = (t: Tile | undefined) => t === "open" || t === "sky";

/** The tiles on the straight line from a to b (both included), or null if something is in the way. */
export function sightLine(grid: Tile[], a: Pos, b: Pos, range = LANTERN_RANGE): Pos[] | null {
  const dx = b.x - a.x, dy = b.y - a.y;
  if (dx * dx + dy * dy > range * range) return null;
  const nx = Math.abs(dx), ny = Math.abs(dy), sx = Math.sign(dx), sy = Math.sign(dy);
  const clear = (x: number, y: number) => inside(x, y) && seeThrough(grid[idx(x, y)]);
  const line: Pos[] = [{ ...a }];
  let { x, y } = a;
  for (let ix = 0, iy = 0; ix < nx || iy < ny;) {
    const side = (1 + 2 * ix) * ny - (1 + 2 * iy) * nx;
    if (side === 0) {
      // Exactly through a corner: he can lean past it if either side is open.
      if (!clear(x + sx, y) && !clear(x, y + sy)) return null;
      x += sx; y += sy; ix++; iy++;
    } else if (side < 0) { x += sx; ix++; }
    else { y += sy; iy++; }
    if (!clear(x, y)) return null;
    line.push({ x, y });
  }
  return line;
}

/** Everything he can see from here, as grid indices. */
export function visibleFrom(grid: Tile[], eye: Pos, range = LANTERN_RANGE): number[] {
  const out: number[] = [];
  for (let y = Math.max(0, eye.y - range); y <= Math.min(H - 1, eye.y + range); y++)
    for (let x = Math.max(0, eye.x - range); x <= Math.min(W - 1, eye.x + range); x++)
      if (sightLine(grid, eye, { x, y }, range)) out.push(idx(x, y));
  return out;
}

/** From the rim he looks straight down the shaft and nowhere else. */
export function visibleFromRim(grid: Tile[]): number[] {
  const out: number[] = [];
  for (let y = SURFACE; y < SURFACE + LANTERN_RANGE; y++) {
    if (grid[idx(WELL_X, y)] !== "open") break;
    out.push(idx(WELL_X, y));
  }
  return out;
}

/** The lowest tile he can climb to: straight down until something stops him. */
export function shaftBottom(grid: Tile[]): number {
  let y = SURFACE;
  while (y + 1 < H && grid[idx(WELL_X, y + 1)] === "open") y++;
  return y;
}

export interface Smoke { level: Float64Array; from: Int32Array; pot: number; burned: number }

export function lightPot(at: Pos): Smoke {
  const level = new Float64Array(W * H);
  const pot = idx(at.x, at.y);
  level[pot] = potStrength(0);
  return { level, from: new Int32Array(W * H).fill(-1), pot, burned: 0 };
}

/** The longer the pot burns, the thicker the smoke. */
const potStrength = (minutes: number) => Math.min(1, 0.35 + 0.05 * minutes);

const carries = (t: Tile) => t === "open" || t === "pipe" || t === "boards";

/** One small step: each tile fills towards the strongest smoke next to it. Changes the smoke passed in. */
export function spreadSmoke(grid: Tile[], s: Smoke): void {
  s.burned += SMOKE_STEP;
  const before = s.level.slice();
  s.level[s.pot] = potStrength(s.burned);
  for (let y = 2; y < H; y++) for (let x = 0; x < W; x++) {
    const i = idx(x, y), t = grid[i]!;
    if (i === s.pot || (t !== "sky" && !carries(t))) continue;
    let best = 0, from = -1;
    for (const [dx, dy] of NEIGHBOURS) {
      if (!inside(x + dx, y + dy)) continue;
      const n = idx(x + dx, y + dy);
      // Above ground it only drifts up and thins out.
      if (t === "sky" ? dy !== 1 : !carries(grid[n]!)) continue;
      const keep = t === "sky" ? 0.65 : dy === 1 ? KEEP.up : dy === 0 ? KEEP.side : KEEP.down;
      const v = before[n]! * keep;
      if (v > best) { best = v; from = n; }
    }
    if (best > before[i]!) {
      s.level[i] = before[i]! + (best - before[i]!) * (t === "boards" ? FILL.boards : FILL.open) * SMOKE_STEP;
      s.from[i] = from;
    }
  }
}

/** The way the smoke really came, from the pot to this tile. */
export function smokeRoute(s: Smoke, to: Pos): Pos[] {
  const route: Pos[] = [];
  const seen = new Set<number>();
  for (let i = idx(to.x, to.y); i >= 0 && !seen.has(i); i = s.from[i]!) {
    seen.add(i);
    route.push(posOf(i));
  }
  return route.reverse();
}

/** The air the player shares: does it reach the surface, and if not, how many open tiles hold it? */
export function airSpace(grid: Tile[], player: Pos): { vented: boolean; tiles: number } {
  const start = idx(player.x, player.y);
  const seen = new Set([start]);
  const queue = [start];
  let tiles = 0;
  for (let i = queue.pop(); i !== undefined; i = queue.pop()) {
    if (grid[i] === "open") tiles++;
    const { x, y } = posOf(i);
    if (y === SURFACE) return { vented: true, tiles };
    for (const [dx, dy] of NEIGHBOURS) {
      const n = idx(x + dx, y + dy);
      if (!inside(x + dx, y + dy) || seen.has(n) || !carries(grid[n]!)) continue;
      seen.add(n);
      queue.push(n);
    }
  }
  return { vented: false, tiles };
}
