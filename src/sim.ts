// The rules. Pure: no DOM, no randomness, no clock. See DESIGN.md for why each rule exists.
import { W, H, SURFACE, WELL_X } from "./types";
import type { Action, Check, Frame, GameState, Giveaway, NightInfo, Pos, SearchResult, Sim, Tile } from "./types";
import {
  COUGH, NEIGHBOURS, SMOKE_STEP, airSpace, idx, inside, lightPot, shaftBottom, sightLine, smokeRoute, spreadSmoke,
  visibleFrom, visibleFromRim,
} from "./sim-search";

export const COST = {
  dig: 4, digStone: 10, boards: 5, clay: 8, pipe: 3, pipeStone: 6, remove: 2, scatter: 6,
} as const;
export const SCATTER_TILES = 4;
/** A heap up to this size looks normal. Every tile above it adds a minute to the search. */
export const NORMAL_HEAP = 8;
/** Minutes of air in each open tile of a sealed hideout. */
export const AIR_PER_TILE = 4;
const WELL_BOTTOM = SURFACE + 4;

interface NightRules { climbs: boolean; smoke: number }
const RULES: NightRules[] = [
  { climbs: false, smoke: 0 },
  { climbs: true, smoke: 0 },
  { climbs: true, smoke: 5 },
  { climbs: true, smoke: 25 },
];

export const NIGHTS: NightInfo[] = [
  { night: 1, title: "A glance", minutes: 16,
    briefing: "One soldier. He will stop at the well and look straight down it. Do not be there." },
  { night: 2, title: "He climbs down", minutes: 16,
    briefing: "Tonight he brings a rope. He looks into every opening on the way down." },
  { night: 3, title: "Smoke", minutes: 20,
    briefing: "He has a smoke pot. It burns at the bottom of the well for a few minutes. Smoke rises easily and sinks badly." },
  { night: 4, title: "He's in no hurry", minutes: 40,
    briefing: "The same pot, but it burns for nearly half an hour. Boards only buy time, and you still have to breathe." },
];

// Stone is placed by hand, as [x, y, width, height].
const STONE: [number, number, number, number][] = [
  [16, 8, 3, 3],   // guards the short way to the near bush: go under it
  [17, 14, 9, 1], [18, 15, 6, 1], // a shelf below the well: no easy deep dip
  [25, 8, 1, 3], [26, 9, 1, 1],   // a rib to the east: go under it too
  [10, 12, 3, 2], [11, 14, 1, 1],
  [30, 13, 3, 2], [31, 12, 1, 1],
  [5, 9, 2, 1], [5, 10, 1, 1],
  [36, 10, 1, 3],
  [12, 18, 4, 1], [26, 18, 4, 2], [20, 19, 3, 1], [2, 16, 3, 2], [35, 17, 2, 2],
];

export function newGame(): GameState {
  const grid: Tile[] = [];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) grid.push(y < SURFACE ? "sky" : "dirt");
  for (const [x0, y0, w, h] of STONE)
    for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) grid[idx(x, y)] = "stone";
  for (let y = SURFACE; y <= WELL_BOTTOM; y++) grid[idx(WELL_X, y)] = "open";
  const minutes = NIGHTS[0]!.minutes;
  return {
    night: 1, minutesLeft: minutes, minutesTotal: minutes, grid,
    player: { x: WELL_X, y: WELL_BOTTOM }, spoil: 0, bushes: [15, 28, 34],
  };
}

const passable = (t: Tile | undefined) => t === "open" || t === "boards" || t === "clay";

/** Every tile the player can get to, walking through their own boards and clay. */
function reachable(s: GameState): Set<number> {
  const start = idx(s.player.x, s.player.y);
  const seen = new Set([start]);
  const queue = [s.player];
  for (let p = queue.pop(); p; p = queue.pop())
    for (const [dx, dy] of NEIGHBOURS) {
      const x = p.x + dx, y = p.y + dy;
      if (!inside(x, y) || seen.has(idx(x, y)) || !passable(s.grid[idx(x, y)])) continue;
      seen.add(idx(x, y));
      queue.push({ x, y });
    }
  return seen;
}

function costOf(s: GameState, a: Action): number {
  if (a.type === "scatter") return COST.scatter;
  if (a.type === "move") return 0;
  const stone = inside(a.x, a.y) && s.grid[idx(a.x, a.y)] === "stone";
  if (a.type === "dig") return stone ? COST.digStone : COST.dig;
  if (a.type === "pipe") return stone ? COST.pipeStone : COST.pipe;
  return COST[a.type];
}

function problem(s: GameState, a: Action): string | undefined {
  if (a.type === "scatter") return s.spoil > 0 ? undefined : "There is no dirt to scatter";
  const { x, y } = a;
  if (!Number.isInteger(x) || !Number.isInteger(y) || !inside(x, y)) return "That is outside the yard";
  const t = s.grid[idx(x, y)]!;
  if (t === "sky") return "Not above ground";
  const reach = reachable(s);
  const here = s.player.x === x && s.player.y === y;
  const touches = (ok: (i: number) => boolean) =>
    NEIGHBOURS.some(([dx, dy]) => inside(x + dx, y + dy) && ok(idx(x + dx, y + dy)));
  const openInReach = (i: number) => s.grid[i] === "open" && reach.has(i);

  switch (a.type) {
    case "move":
      if (t !== "open") return "You need an open space";
      if (here) return "You are already there";
      return reach.has(idx(x, y)) ? undefined : "You cannot get there";
    case "dig":
      if (t !== "dirt" && t !== "stone") return "Nothing to dig here";
      if (y === SURFACE) return "That would open a hole in the lawn";
      return touches(openInReach) ? undefined : "Too far to reach";
    case "pipe":
      if (t !== "dirt" && t !== "stone") return "Pipe goes through dirt or stone";
      return touches((i) => openInReach(i) || s.grid[i] === "pipe") ? undefined : "Must connect to a space or a pipe";
    case "boards":
    case "clay":
      if (t !== "open") return "You need an open space";
      if (x === WELL_X && y <= WELL_BOTTOM) return "He would notice a blocked well";
      if (!reach.has(idx(x, y))) return "Too far to reach";
      return here ? "You are standing there" : undefined;
    case "remove":
      if (t !== "boards" && t !== "clay") return "No boards or clay here";
      return reach.has(idx(x, y)) ? undefined : "Too far to reach";
  }
}

export function check(s: GameState, a: Action): Check {
  const cost = costOf(s, a);
  const reason = problem(s, a) ?? (cost > s.minutesLeft ? "Not enough time left" : undefined);
  return reason ? { ok: false, cost, reason } : { ok: true, cost };
}

export function applyAction(s: GameState, a: Action): GameState {
  const c = check(s, a);
  if (!c.ok) throw new Error(c.reason);
  const next: GameState = {
    ...s, grid: s.grid.slice(), player: { ...s.player }, bushes: s.bushes.slice(), minutesLeft: s.minutesLeft - c.cost,
  };
  if (a.type === "scatter") next.spoil = Math.max(0, s.spoil - SCATTER_TILES);
  else if (a.type === "move") next.player = { x: a.x, y: a.y };
  else {
    next.grid[idx(a.x, a.y)] = a.type === "dig" || a.type === "remove" ? "open" : a.type;
    if (a.type === "dig") next.spoil++;
  }
  return next;
}

export function spendMinutes(s: GameState, minutes: number): GameState {
  return { ...s, minutesLeft: Math.max(0, s.minutesLeft - Math.max(0, minutes)) };
}

export function nextNight(s: GameState): GameState | null {
  const info = NIGHTS[s.night];
  if (!info) return null;
  return {
    ...s, grid: s.grid.slice(), player: { ...s.player }, bushes: s.bushes.slice(),
    night: info.night, minutesLeft: info.minutes, minutesTotal: info.minutes,
  };
}

// --- The search -------------------------------------------------------------------------------------------------

const RIM: Pos = { x: WELL_X, y: SURFACE - 1 };
const WALK_IN = 40, RIM_LOOK = 20, BOTTOM_LOOK = 12, WAIT = 100, WALK_OUT = 25, FOUND_BEAT = 20;

export function runSearch(s: GameState): SearchResult {
  const { grid, player } = s;
  const rules = RULES[s.night - 1] ?? RULES[RULES.length - 1]!;
  const extra = Math.max(0, s.spoil - NORMAL_HEAP);
  const space = airSpace(grid, player);
  const airMinutes = space.vented ? Infinity : space.tiles * AIR_PER_TILE;

  const frames: Frame[] = [];
  let minute = 0;
  let smokeNow: number[] = [];
  let caption: string | undefined;
  let giveaway: Giveaway | null = null;
  type Soldier = Frame["soldier"];
  let soldier: Soldier = { x: 0, y: RIM.y, pose: "walk", facing: 1 };
  let lit: number[] = [];

  const say = (text: string) => { caption = text; };
  /** Adds a frame. Returns false once the air is gone. */
  const show = (pose: Soldier["pose"], x: number, y: number, minutes = 0, facing: -1 | 1 = 1): boolean => {
    minute += minutes;
    soldier = { x, y, pose, facing };
    const air = space.vented ? null : Math.max(0, 1 - minute / airMinutes);
    const frame: Frame = { minute, soldier, lit, smoke: smokeNow, air };
    if (caption !== undefined) frame.caption = caption;
    caption = undefined;
    frames.push(frame);
    if (minute > airMinutes + 1e-6) {
      giveaway = {
        kind: "air", at: { ...player }, path: [], title: "You ran out of air",
        hint: space.tiles <= 2
          ? "Nothing gets in, not even air. A space this small does not last."
          : "He stayed longer than your air did. More room, or some way to breathe?",
      };
      return false;
    }
    return true;
  };
  const found = (text: string): SearchResult => {
    say(text);
    for (let i = 0; i < FOUND_BEAT; i++) hold();
    return { found: true, giveaway, frames, closest: null };
  };
  /** The closing beat holds the last picture still. */
  const hold = () => {
    const last = frames[frames.length - 1]!;
    const frame: Frame = { ...last, soldier: { ...soldier, pose: "found" } };
    delete frame.caption;
    if (caption !== undefined) frame.caption = caption;
    caption = undefined;
    frames.push(frame);
  };
  const gasp = () => found("You gasp. He hears it.");
  const spotted = (eye: Pos, line: Pos[]): SearchResult => {
    const down = eye.y === RIM.y;
    giveaway = {
      kind: "seen", at: { ...player }, path: line,
      title: down ? "He saw you from the rim" : eye.x === player.x ? "He climbed right down to you" : "He could see you from the well",
      hint: down
        ? "His lantern shines straight down the shaft."
        : "There was a clear straight line from the rope to you.",
    };
    return found("The light stops on you.");
  };

  // 1. Across the yard. A bare pipe mouth ends it at once.
  const bare: number[] = [];
  for (let x = 0; x < W; x++) if (grid[idx(x, SURFACE)] === "pipe" && !s.bushes.includes(x)) bare.push(x);
  say("Boots in the grass.");
  const target = bare[0] ?? WELL_X;
  for (let i = 1; i <= WALK_IN; i++) {
    const x = (target * i) / WALK_IN;
    lit = visibleFrom(grid, { x: Math.round(x), y: RIM.y }, 3);
    if (!show("walk", x, RIM.y, 0.5 / WALK_IN)) return gasp();
  }
  if (bare.length) {
    say("He has stopped walking.");
    for (let i = 0; i < 25; i++) if (!show("look", target, RIM.y)) return gasp();
    const mouth = { x: target, y: SURFACE };
    giveaway = {
      kind: "pipe", at: mouth, path: [mouth], title: "He found your pipe in the grass",
      hint: "A bare pipe sticks out on a lawn. What grows up there?",
    };
    return found("He bends down and looks into the pipe.");
  }

  // 2. The rim.
  if (extra > 0) say("That is a lot of fresh dirt. He will take his time.");
  else say("He leans over the well.");
  lit = visibleFromRim(grid);
  const rimSees = lit.includes(idx(player.x, player.y));
  const rimMinutes = 0.5 + (rules.climbs ? 0 : extra);
  for (let i = 0; i < RIM_LOOK; i++) {
    if (!show("look", RIM.x, RIM.y, rimMinutes / RIM_LOOK)) return gasp();
    if (rimSees && i === RIM_LOOK - 1) {
      const line: Pos[] = [{ ...RIM }];
      for (let y = SURFACE; y <= player.y; y++) line.push({ x: WELL_X, y });
      return spotted(RIM, line);
    }
  }

  let peak = 0;
  if (rules.climbs) {
    // 3. Down the rope, looking into every opening.
    const bottom = shaftBottom(grid);
    const rungs = bottom - SURFACE + 1;
    say("The rope creaks.");
    for (let y = SURFACE; y <= bottom; y++) {
      lit = visibleFrom(grid, { x: WELL_X, y });
      const line = sightLine(grid, { x: WELL_X, y }, player);
      for (let k = 0; k < 3; k++) if (!show("climb", WELL_X, y, 0.5 / rungs / 3, y % 2 ? 1 : -1)) return gasp();
      if (line) return spotted({ x: WELL_X, y }, line);
    }
    say("He holds up the lantern. You hold your breath.");
    const lookMinutes = 0.5 + (rules.smoke ? 0 : extra);
    for (let i = 0; i < BOTTOM_LOOK; i++)
      if (!show("look", WELL_X, bottom, lookMinutes / BOTTOM_LOOK, i < BOTTOM_LOOK / 2 ? -1 : 1)) return gasp();

    // 4. The pot.
    if (rules.smoke) {
      const burn = rules.smoke + extra;
      const smoke = lightPot({ x: WELL_X, y: bottom });
      const steps = Math.round(burn / SMOKE_STEP);
      let done = 0;
      say("He lights something. It is not a cigarette.");
      const upFrames = Math.min(20, rungs * 2);
      for (let i = 0; i < WAIT; i++) {
        const goal = Math.round((steps * (i + 1)) / WAIT);
        const p = idx(player.x, player.y);
        let cough = false;
        const from = done;
        while (done < goal && !cough) { spreadSmoke(grid, smoke); done++; cough = smoke.level[p]! >= COUGH; }
        smokeNow = Array.from(smoke.level, (v) => Math.round(v * 1000) / 1000);
        peak = Math.max(peak, smoke.level[p]!);
        if (i === 8 + upFrames) say("He waits at the top.");
        if (i === 65 && rules.smoke > 10) say("He is still there.");
        const up = Math.min(1, Math.max(0, (i - 7) / upFrames));
        const y = Math.round(bottom + (RIM.y - bottom) * up);
        lit = y === RIM.y ? visibleFromRim(grid) : visibleFrom(grid, { x: WELL_X, y });
        const pose = i < 8 ? "smoke" : up < 1 ? "climb" : "look";
        if (!show(pose, WELL_X, y, (done - from) * SMOKE_STEP)) return gasp();
        if (cough) {
          giveaway = smokeGiveaway(grid, smokeRoute(smoke, player));
          return found("You cough.");
        }
      }
    }
  }

  // 5. Gone. The smoke thins out behind him.
  say("Nothing. He leaves.");
  for (let i = 1; i <= WALK_OUT; i++) {
    const x = WELL_X * (1 - i / WALK_OUT);
    smokeNow = smokeNow.map((v) => (v < 0.01 ? 0 : v * 0.85));
    lit = visibleFrom(grid, { x: Math.round(x), y: RIM.y }, 3);
    if (i === 15) say("Quiet.");
    show("walk", x, RIM.y, 0, -1);
  }
  return { found: false, giveaway: null, frames, closest: closestCall(s, minute, airMinutes, peak, rules) };
}

function smokeGiveaway(grid: Tile[], path: Pos[]): Giveaway {
  const tile = (p: Pos) => grid[idx(p.x, p.y)];
  const boards = path.find((p) => tile(p) === "boards");
  if (boards) return {
    kind: "smoke", at: boards, path, title: "The smoke got through your boards",
    hint: "Boards slow smoke down. They do not stop it.",
  };
  const pipe = path.find((p) => tile(p) === "pipe");
  if (pipe) return {
    kind: "smoke", at: pipe, path, title: "The smoke came through your pipe",
    hint: "Whatever carries air carries smoke. Where does the other end open?",
  };
  const mouth = path.find((p) => p.x !== WELL_X) ?? path[path.length - 1]!;
  const sank = path.some((p, i) => i > 0 && p.y > path[i - 1]!.y);
  return sank
    ? { kind: "smoke", at: mouth, path, title: "The smoke sank down to you",
        hint: "Every step down thins it. There were not enough of them." }
    : { kind: "smoke", at: mouth, path, title: "The smoke drifted straight in",
        hint: "Nothing stood in its way, and it never had to sink." };
}

function closestCall(s: GameState, minutes: number, airMinutes: number, peak: number, rules: NightRules): string {
  if (airMinutes - minutes < 5) {
    const left = Math.round(airMinutes - minutes);
    return left < 1 ? "You were on your last breath when he left." :
      `You had about ${left} ${left === 1 ? "minute" : "minutes"} of air left.`;
  }
  if (peak >= COUGH * 0.6) return "The smoke reached you. A little thicker and you would have coughed.";
  const eyes: Pos[] = [];
  if (rules.climbs) for (let y = SURFACE; y <= shaftBottom(s.grid); y++) eyes.push({ x: WELL_X, y });
  const seen = new Set(eyes.length ? eyes.flatMap((e) => visibleFrom(s.grid, e)) : visibleFromRim(s.grid));
  if (NEIGHBOURS.some(([dx, dy]) => seen.has(idx(s.player.x + dx, s.player.y + dy))))
    return "His light stopped one step away from you.";
  if (peak > 0.02) return "You could smell the smoke, but only just.";
  return "He never came close.";
}

// The module itself has to match the contract.
({ NIGHTS, newGame, check, applyAction, spendMinutes, runSearch, nextNight }) satisfies Sim;
