// The contract between the rules (sim.ts) and the game (main.ts, render.ts).
export const W = 40;
export const H = 22;
export const SURFACE = 7; // first ground row
export const WELL_X = 20;

export type Tile = "sky" | "open" | "dirt" | "stone" | "boards" | "clay" | "pipe";
export interface Pos { x: number; y: number }

/** Immutable: applyAction returns a new state, so undo is a stack of states. */
export interface GameState {
  night: number;        // 1-based
  minutesLeft: number;
  minutesTotal: number;
  grid: Tile[];         // row-major, index = y * W + x
  player: Pos;
  spoil: number;        // heap beside the well
  bushes: number[];     // x positions on the surface
}

export type Action =
  | { type: "dig" | "boards" | "clay" | "pipe" | "remove" | "move"; x: number; y: number }
  | { type: "scatter" };

export interface Check { ok: boolean; cost: number; reason?: string } // reason: short, shown to the player

export interface NightInfo { night: number; title: string; briefing: string; minutes: number }

export type GiveawayKind = "seen" | "pipe" | "smoke" | "air";
export interface Giveaway {
  kind: GiveawayKind;
  at: Pos;              // the tile to point at
  path: Pos[];          // how it reached the player: sight line, smoke route; [] when none
  title: string;        // "The smoke got through your boards"
  hint: string;         // a nudge, not the answer
}

export interface Frame {
  minute: number;                 // of the search
  soldier: Pos & { pose: "walk" | "look" | "climb" | "smoke" | "found"; facing: -1 | 1 };
  lit: number[];                  // grid indices his lantern sees this frame
  smoke: number[];                // length W*H, 0..1; [] when there is none
  air: number | null;             // 1..0 left in a sealed hideout, null when air gets in
  caption?: string;               // only when it changes
}

export interface SearchResult {
  found: boolean;
  giveaway: Giveaway | null;
  frames: Frame[];                // plays at about 10 per second, 8-25 s in all
  closest: string | null;         // on survival: the nearest thing to a giveaway, for tension
}

/** What sim.ts exports. */
export interface Sim {
  NIGHTS: NightInfo[];
  newGame(): GameState;
  check(s: GameState, a: Action): Check;
  applyAction(s: GameState, a: Action): GameState; // throws if check fails
  spendMinutes(s: GameState, minutes: number): GameState; // pressure mode; floors at 0
  runSearch(s: GameState): SearchResult;           // deterministic
  nextNight(s: GameState): GameState | null;       // hideout kept, minutes reset; null after the last
}
