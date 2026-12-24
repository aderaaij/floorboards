// Writes golden.json: what the browser version's rules say about a broad set of hideouts, on every night.
// test_golden.gd holds the GDScript rules against it at depth 1. Run with: bun godot/tests/export_golden.ts
import * as sim from "../../src/sim";
import { idx, posOf } from "../../src/sim-search";
import { H, SURFACE, W } from "../../src/types";
import type { Action, GameState, Tile } from "../../src/types";

type Job = [type: string, x: number, y: number];
const JOBS = ["dig", "boards", "clay", "pipe", "remove", "move", "scatter"];
const TILES: Tile[] = ["sky", "open", "dirt", "stone", "boards", "clay", "pipe"];
const action = ([type, x, y]: Job) => (type === "scatter" ? { type } : { type, x, y }) as Action;
const md5 = (text: string) => new Bun.CryptoHasher("md5").update(text).digest("hex");
const fresh = (): GameState => ({ ...sim.newGame(), minutesLeft: 500, minutesTotal: 500 });
const run = (jobs: Job[]) => jobs.reduce((s, j) => sim.applyAction(s, action(j)), fresh());

const digs = (...p: [number, number][]): Job[] => p.map(([x, y]) => ["dig", x, y]);
const pipes = (...p: [number, number][]): Job[] => p.map(([x, y]) => ["pipe", x, y]);
const go = (x: number, y: number): Job => ["move", x, y];
const named: Record<string, Job[]> = {
  nothing: [],
  niche: [...digs([21, 11]), go(21, 11)],
  deepWell: [...digs([20, 12], [20, 13]), go(20, 13)],
  oneBoard: [...digs([21, 11], [22, 11]), go(22, 11), ["boards", 21, 11]],
  upBend: [...digs([21, 11], [22, 11], [22, 10]), go(22, 10)],
  falseFloor: [...digs([20, 12], [20, 13]), go(20, 13), ["boards", 20, 12]],
  twoBoards: [...digs([21, 11], [22, 11], [23, 11]), go(23, 11), ["boards", 21, 11], ["boards", 22, 11]],
  clayRoom: [...digs([21, 11], [22, 11], [23, 11]), go(23, 11), ["clay", 21, 11]],
  dip: [...digs([21, 11], [22, 11], [22, 10], [23, 10], [24, 10], [24, 11], [24, 12], [24, 13]), go(24, 13)],
};
named.vent = [...named.clayRoom!, ...pipes([24, 11], [25, 11], [26, 11], [27, 11], [28, 11], [28, 10], [28, 9], [28, 8], [28, 7])];
named.bareVent = [...named.vent, ...pipes([27, 8], [27, 7])];
named.bigRoom = [...named.clayRoom!, ...digs([22, 12], [23, 12], [24, 12], [22, 13], [23, 13])];
named.deepDip = [...named.dip!, ...digs([24, 14], [24, 15], [24, 16]), go(24, 16)];
named.bigHeap = [...named.dip!, ...digs([25, 13], [26, 13], [27, 13], [28, 13], [29, 13])];
named.scattered = [...named.bigHeap, ["scatter", 0, 0], ["scatter", 0, 0]];
named.pipeBesideClay = [...digs([21, 11], [22, 11]), go(22, 11), ["clay", 21, 11], ...pipes([21, 10], [22, 10])];

// Random hideouts, from a fixed seed: a tunnel that wanders, then rooms, doors and pipes.
let seed = 20261223;
const random = () => {
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const pick = <T>(list: T[]) => list[Math.floor(random() * list.length)]!;
const STEPS = [[1, 0], [-1, 0], [0, 1], [0, 1], [0, -1]];
function wander(): Job[] {
  const jobs: Job[] = [];
  let s = fresh();
  const attempt = (...j: Job) => {
    if (!sim.check(s, action(j)).ok) return false;
    s = sim.applyAction(s, action(j));
    jobs.push(j);
    return true;
  };
  const tiles = (t: Tile) => s.grid.flatMap((u, i) => (u === t ? [posOf(i)] : []));
  let at = { x: 20, y: 8 + Math.floor(random() * 4) };
  const tunnel: typeof at[] = [];
  let [dx, dy] = pick(STEPS);
  for (let n = 2 + Math.floor(random() * 11); n > 0; n--) {
    if (random() < 0.45) [dx, dy] = pick(STEPS);
    if (attempt("dig", at.x + dx!, at.y + dy!)) tunnel.push(at = { x: at.x + dx!, y: at.y + dy! });
  }
  for (let n = Math.floor(random() * 8); n > 0; n--) {
    const p = pick(tiles("open")), [ex, ey] = pick(STEPS);
    attempt("dig", p.x + ex!, p.y + ey!);
  }
  const home = random() < 0.8 ? at : pick(tiles("open"));
  attempt("move", home.x, home.y);
  for (let n = Math.floor(random() * 3); n > 0 && tunnel.length; n--) {
    const p = random() < 0.6 ? tunnel[0]! : pick(tunnel);
    attempt(random() < 0.6 ? "clay" : "boards", p.x, p.y);
  }
  if (random() < 0.4) {
    const goal = random() < 0.85 ? pick(s.bushes) : Math.floor(random() * W);
    let { x, y } = home;
    while (x !== goal) { x += Math.sign(goal - x); attempt("pipe", x, y); }
    while (y > SURFACE) { y--; attempt("pipe", x, y); }
  }
  for (let n = Math.floor(random() * 4); n > 0; n--) {
    const p = pick(tiles(random() < 0.5 ? "pipe" : "open")) ?? home, [ex, ey] = pick(STEPS);
    attempt("pipe", p.x + ex!, p.y + ey!);
  }
  const doors = [...tiles("clay"), ...tiles("boards")];
  if (doors.length && random() < 0.15) attempt("remove", pick(doors).x, pick(doors).y);
  while (random() < 0.3) if (!attempt("scatter", 0, 0)) break;
  return jobs;
}

const round = (v: number, digits: number) => Number(v.toFixed(digits));
function search(s: GameState) {
  const { found, giveaway: g, closest, frames } = sim.runSearch(s);
  const smoky = frames.flatMap((f, i) => (f.smoke.length ? [i] : []));
  const shown = new Set([0.05, 0.3, 0.6, 0.75, 1].map((f) => smoky[Math.floor(f * (smoky.length - 1))]!));
  return {
    found, kind: g?.kind ?? "", at: g ? idx(g.at.x, g.at.y) : -1, path: g?.path.map((p) => idx(p.x, p.y)) ?? [],
    text: [g?.title ?? "", g?.hint ?? "", closest ?? ""],
    count: frames.length,
    captions: frames.flatMap((f, i) => (f.caption ? [[i, f.caption]] : [])),
    // Every seventh frame, and the last.
    frames: frames.flatMap((f, i) => (i % 7 && i !== frames.length - 1 ? [] : [[
      i, round(f.minute, 6), f.air === null ? -1 : round(f.air, 6), round(f.soldier.x, 4), round(f.soldier.y, 4),
      f.soldier.pose, f.soldier.facing, f.lit.length, f.lit.reduce((a, b) => a + b, 0), f.smoke.length > 0,
    ]])),
    smoke: smoky.length ? [...shown].map((i) => [i, frames[i]!.smoke.flatMap((v, k) => (v ? [k, round(v, 5)] : []))]) : [],
  };
}

const hideouts = Object.entries(named);
for (let i = 1; i <= 250; i++) hideouts.push(["random " + i, wander()]);
const cases = hideouts.map(([name, jobs], n) => {
  const s = run(jobs);
  const c: Record<string, unknown> = {
    name, jobs: jobs.map(([t, x, y]) => [JOBS.indexOf(t), x, y]),
    grid: s.grid.map((t) => TILES.indexOf(t)).join(""), left: s.minutesLeft, spoil: s.spoil, player: idx(s.player.x, s.player.y),
    nights: [1, 2, 3, 4].map((night) => search({ ...s, night })),
  };
  if (n < 40) {
    const poor = { ...s, minutesLeft: 7 };
    c.checks = md5(JOBS.flatMap((type) => s.grid.map((_, i) => {
      const p = posOf(i), r = sim.check(poor, action([type, p.x, p.y]));
      return (r.reason ?? "") + r.cost;
    })).join("|"));
  }
  return c;
});
const outcomes: Record<string, number> = {};
for (const c of cases) for (const [i, r] of (c.nights as ReturnType<typeof search>[]).entries()) {
  const key = "night " + (i + 1) + " " + (r.kind || "safe");
  outcomes[key] = (outcomes[key] ?? 0) + 1;
}
await Bun.write(import.meta.dir + "/golden.json", JSON.stringify({ cases }));
console.log(cases.length + " hideouts", outcomes);
