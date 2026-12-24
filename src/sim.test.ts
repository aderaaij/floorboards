import { describe, expect, test } from "bun:test";
import * as sim from "./sim";
import { COST } from "./sim";
import { airSpace, idx, posOf, shaftBottom, sightLine } from "./sim-search";
import { H, SURFACE, W, WELL_X } from "./types";
import type { Action, GameState, GiveawayKind, SearchResult } from "./types";

// Hideouts are only ever built through applyAction.
const dig = (x: number, y: number): Action => ({ type: "dig", x, y });
const boards = (x: number, y: number): Action => ({ type: "boards", x, y });
const clay = (x: number, y: number): Action => ({ type: "clay", x, y });
const pipe = (x: number, y: number): Action => ({ type: "pipe", x, y });
const remove = (x: number, y: number): Action => ({ type: "remove", x, y });
const move = (x: number, y: number): Action => ({ type: "move", x, y });
const scatter: Action = { type: "scatter" };

const build = (s: GameState, ...jobs: Action[]) => jobs.reduce(sim.applyAction, s);
const spent = (s: GameState) => s.minutesTotal - s.minutesLeft;
/** The next night, but only if tonight was survived. */
const survive = (s: GameState): GameState => {
  const r = sim.runSearch(s);
  if (r.found) throw new Error("night " + s.night + ": " + r.giveaway?.title);
  return sim.nextNight(s)!;
};
const kind = (s: GameState): GiveawayKind | "safe" => sim.runSearch(s).giveaway?.kind ?? "safe";

const start = sim.newGame();
// Night 1
const niche = build(start, dig(21, 11), move(21, 11));
const deepWell = build(start, dig(20, 12), dig(20, 13), move(20, 13));
// Night 2
const oneBoard = build(survive(niche), dig(22, 11), move(22, 11), boards(21, 11));
const upBend = build(survive(niche), dig(22, 11), dig(22, 10), move(22, 10));
const falseFloor = build(survive(deepWell), boards(20, 12));
// Night 3
const twoBoards = build(survive(oneBoard), dig(23, 11), move(23, 11), boards(22, 11));
const clayRoom = build(survive(oneBoard), remove(21, 11), clay(21, 11), dig(23, 11), move(23, 11));
const dip = build(survive(upBend), dig(23, 10), dig(24, 10), dig(24, 11), dig(24, 12), dig(24, 13), move(24, 13));
// Night 4
const vent = build(survive(clayRoom),
  ...[24, 25, 26, 27, 28].map((x) => pipe(x, 11)), ...[10, 9, 8, 7].map((y) => pipe(28, y)));
const bigRoom = build(survive(clayRoom), dig(22, 12), dig(23, 12), dig(24, 12), dig(22, 13), dig(23, 13), move(23, 13));
const deepDip = build(survive(dip), dig(24, 14), dig(24, 15), dig(24, 16), move(24, 16));
const swapForClay = build(survive(twoBoards), remove(21, 11), clay(21, 11), remove(22, 11),
  dig(22, 12), dig(23, 12), dig(24, 12), dig(22, 13), dig(23, 13));

describe("each night has different answers, carried over from the night before", () => {
  const cases: [string, GameState, number, number][] = [
    ["1: step sideways", niche, 1, 4],
    ["1: dig the well deeper", deepWell, 1, 8],
    ["2: a side room behind boards", oneBoard, 2, 9],
    ["2: a bend upwards", upBend, 2, 8],
    ["2: a false floor in the deep well", falseFloor, 2, 5],
    ["3: a second set of boards", twoBoards, 3, 9],
    ["3: clay, and room to breathe", clayRoom, 3, 14],
    ["3: a dip, no door at all", dip, 3, 20],
    ["4: clay and a vent under the bush", vent, 4, 27],
    ["4: clay and a big room", bigRoom, 4, 20],
    ["4: a deeper dip", deepDip, 4, 18],
    ["4: boards swapped for clay, and a big room", swapForClay, 4, 32],
  ];
  for (const [name, s, night, cost] of cases) test(name, () => {
    expect(s.night).toBe(night);
    expect(sim.runSearch(s).giveaway).toBeNull();
    expect(spent(s)).toBe(cost);
  });
  test("after the last night there is no next one", () => expect(sim.nextNight(vent)).toBeNull());
  test("night 4 can be solved even from an untouched well", () => {
    const s = build({ ...start, night: 4, minutesLeft: 40, minutesTotal: 40 },
      dig(19, 11), dig(18, 11), move(18, 11), clay(19, 11),
      pipe(17, 11), pipe(16, 11), pipe(15, 11), pipe(15, 10), pipe(15, 9), pipe(15, 8), pipe(15, 7));
    expect(kind(s)).toBe("safe");
    expect(spent(s)).toBe(37);
  });
});

describe("a cheap answer fails the next night, for the intended reason", () => {
  const cases: [string, GameState, GiveawayKind, RegExp][] = [
    ["nothing on night 1", start, "seen", /rim/],
    ["the niche on night 2", survive(niche), "seen", /from the well/],
    ["the deep well on night 2", survive(deepWell), "seen", /climbed/],
    ["one set of boards on night 3", survive(oneBoard), "smoke", /boards/],
    ["the false floor on night 3", survive(falseFloor), "smoke", /boards/],
    ["the upward bend on night 3", survive(upBend), "smoke", /drifted/],
    ["two sets of boards on night 4", survive(twoBoards), "smoke", /boards/],
    ["the small clay room on night 4", survive(clayRoom), "air", /air/],
    ["the shallow dip on night 4", survive(dip), "smoke", /sank/],
  ];
  for (const [name, s, expected, title] of cases) test(name, () => {
    const g = sim.runSearch(s).giveaway;
    expect(g?.kind).toBe(expected);
    expect(g?.title).toMatch(title);
  });
});

describe("degenerate strategies", () => {
  test("every hideout that fits in night 1: none survives night 3 or 4", () => {
    // Exhaustive over dig, boards, clay and pipe, with the player in every tile they could stand in. Left out: bare
    // pipe mouths (always found), and remove and scatter (they only undo work; no heap here is big enough to matter).
    const key = (s: GameState) => s.grid.map((t, i) => (t === start.grid[i] ? "" : i + t)).join("");
    const seen = new Set([key(start)]);
    const builds = [start];
    let nightTwo = 0;
    const winners: string[] = [];
    for (const s of builds) {
      for (let i = 0; i < W * H; i++) {
        if (s.grid[i] !== "open" && s.grid[i] !== "pipe") continue;
        const p = posOf(i);
        for (const [x, y] of [[p.x, p.y], [p.x + 1, p.y], [p.x - 1, p.y], [p.x, p.y + 1], [p.x, p.y - 1]] as const)
          for (const a of [dig(x, y), boards(x, y), clay(x, y), pipe(x, y)]) {
            if (a.type === "pipe" && y === SURFACE && !s.bushes.includes(x)) continue;
            if (!sim.check(s, a).ok) continue;
            const n = sim.applyAction(s, a), k = key(n);
            if (!seen.has(k)) { seen.add(k); builds.push(n); }
          }
      }
      const eyes: number[] = [];
      for (let y = SURFACE; y <= shaftBottom(s.grid); y++) eyes.push(y);
      for (let i = 0; i < W * H; i++) {
        const player = posOf(i);
        if (s.grid[i] !== "open" || !sim.check(s, { type: "move", ...player }).ok) continue;
        if (eyes.some((y) => sightLine(s.grid, { x: WELL_X, y }, player))) continue;
        nightTwo++;
        for (const night of [3, 4]) if (!sim.runSearch({ ...s, player, night }).found) winners.push(night + key(s));
      }
    }
    expect(builds.length).toBeGreaterThan(10_000);
    expect(nightTwo).toBeGreaterThan(0);
    expect(winners).toEqual([]);
  }, 60_000);

  test("sealed in clay in a single tile: out of air on night 3", () => {
    const s = build(start, dig(21, 11), dig(22, 11), move(22, 11), clay(21, 11));
    expect(kind({ ...s, night: 3 })).toBe("air");
  });
  test("the well itself cannot be blocked", () => {
    const s = build(start, dig(20, 12), move(20, 12));
    for (const a of [boards(20, 8), clay(20, 11), boards(20, 7)])
      expect(sim.check(s, a).reason).toBe("He would notice a blocked well");
  });
  test("pipe is not a wall: it only goes into solid ground, and it carries smoke", () => {
    expect(sim.check(niche, pipe(20, 9)).ok).toBe(false);
    // A clay door with a pipe beside it, straight from the well into the room.
    const s = build({ ...start, night: 4, minutesLeft: 40, minutesTotal: 40 },
      dig(21, 11), dig(22, 11), move(22, 11), clay(21, 11), pipe(21, 10), pipe(22, 10));
    const g = sim.runSearch(s).giveaway!;
    expect(g.title).toBe("The smoke came through your pipe");
    expect(s.grid[idx(g.at.x, g.at.y)]).toBe("pipe");
  });
  test("a bare pipe mouth is always found, on any night, however good the rest is", () => {
    const s = build(vent, pipe(27, 8), pipe(27, 7));
    for (const night of [1, 2, 3, 4]) {
      const g = sim.runSearch({ ...s, night }).giveaway;
      expect(g?.kind).toBe("pipe");
      expect(g?.at).toEqual({ x: 27, y: SURFACE });
    }
  });
  test("nowhere to walk on the surface, and no hole in the lawn", () => {
    for (let x = 0; x < W; x++) {
      expect(sim.check(start, move(x, SURFACE - 1)).ok).toBe(false);
      expect(sim.check(start, dig(x, SURFACE)).ok).toBe(false);
    }
  });
  test("a big heap costs you: he burns the pot for longer, and scattering fixes it", () => {
    const rich = { ...survive(dip), night: 3, minutesLeft: 200, minutesTotal: 200 };
    const digs: Action[] = [];
    for (let y = 13; y <= 13; y++) for (let x = 25; x <= 29; x++) digs.push(dig(x, y));
    const s = build(rich, ...digs);
    expect(kind(rich)).toBe("safe");
    expect(s.spoil).toBe(13);
    expect(kind(s)).toBe("smoke");
    expect(kind(build(s, scatter, scatter))).toBe("safe");
  });
});

describe("the rules keep their promises", () => {
  const states = [start, niche, deepWell, oneBoard, upBend, falseFloor, twoBoards, clayRoom, dip, vent, bigRoom, deepDip,
    sim.spendMinutes(oneBoard, 5)];

  test("check and applyAction agree everywhere, the cost is what is charged, and no state is changed", () => {
    for (const s of states) {
      const before = JSON.stringify(s);
      const actions: Action[] = [scatter];
      for (let y = -1; y <= H; y++) for (let x = -1; x <= W; x++)
        for (const type of ["dig", "boards", "clay", "pipe", "remove", "move"] as const) actions.push({ type, x, y });
      for (const a of actions) {
        const c = sim.check(s, a);
        if (c.ok) {
          const n = sim.applyAction(s, a);
          expect(n).not.toBe(s);
          expect(s.minutesLeft - n.minutesLeft).toBe(c.cost);
        } else {
          expect(c.reason).toBeTruthy();
          expect(() => sim.applyAction(s, a)).toThrow(c.reason);
        }
      }
      sim.nextNight(s);
      sim.spendMinutes(s, 3);
      sim.runSearch(s);
      expect(JSON.stringify(s)).toBe(before);
    }
  });
  test("reasons and costs", () => {
    expect(sim.check(start, dig(25, 11))).toEqual({ ok: false, cost: COST.dig, reason: "Too far to reach" });
    expect(sim.check(start, scatter).ok).toBe(false);
    expect(sim.check(niche, boards(21, 11)).reason).toBe("You are standing there");
    expect(sim.check(sim.spendMinutes(start, 14), dig(21, 11)).reason).toBe("Not enough time left");
    expect(sim.spendMinutes(start, 99).minutesLeft).toBe(0);
  });
  test("walls you built never lock you in", () => {
    expect(sim.check(clayRoom, move(WELL_X, 11)).ok).toBe(true);
  });

  const all: [string, SearchResult, GameState][] = [];
  for (const [i, s] of states.entries()) for (const night of [1, 2, 3, 4]) {
    const at = { ...s, night };
    all.push([i + " on night " + night, sim.runSearch(at), at]);
  }
  test("the same hideout always gets the same search", () => {
    for (const [, r, s] of all) expect(sim.runSearch(s)).toEqual(r);
  });
  test("every search plays in 8 to 25 seconds, and found ones end on a found beat", () => {
    for (const [name, r] of all) {
      expect(r.frames.length, name).toBeGreaterThanOrEqual(80);
      expect(r.frames.length, name).toBeLessThanOrEqual(250);
      expect(r.frames.at(-1)!.soldier.pose === "found", name).toBe(r.found);
      expect(r.found, name).toBe(r.giveaway !== null);
      expect(r.closest === null, name).toBe(r.found);
      expect(r.frames[0]!.caption, name).toBeTruthy();
      let minute = 0;
      for (const f of r.frames) {
        expect(f.minute).toBeGreaterThanOrEqual(minute);
        minute = f.minute;
        expect([0, W * H]).toContain(f.smoke.length);
      }
    }
  });
  test("a giveaway's path is real: joined up, ending at the player, through nothing solid", () => {
    let smoke = 0, seen = 0;
    for (const [name, r, s] of all) {
      const g = r.giveaway;
      if (!g || (g.kind !== "smoke" && g.kind !== "seen")) continue;
      if (g.kind === "smoke") smoke++; else seen++;
      expect(g.path.at(-1), name).toEqual(s.player);
      expect(g.path[0]!.x, name).toBe(WELL_X);
      for (const [i, p] of g.path.entries()) {
        const t = s.grid[idx(p.x, p.y)]!;
        expect(g.kind === "smoke" ? ["open", "boards", "pipe"] : ["open", "sky"], name).toContain(t);
        if (!i) continue;
        const dx = Math.abs(p.x - g.path[i - 1]!.x), dy = Math.abs(p.y - g.path[i - 1]!.y);
        expect(g.kind === "smoke" ? dx + dy : Math.max(dx, dy), name).toBe(1);
      }
    }
    expect(smoke).toBeGreaterThan(3);
    expect(seen).toBeGreaterThan(3);
  });
  test("air is shown only when the hideout is sealed", () => {
    expect(airSpace(vent.grid, vent.player).vented).toBe(true);
    expect(sim.runSearch(vent).frames.every((f) => f.air === null)).toBe(true);
    expect(sim.runSearch(bigRoom).frames.every((f) => f.air !== null)).toBe(true);
  });
});
