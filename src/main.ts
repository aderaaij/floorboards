import { W, H, SURFACE, type Action, type GameState, type Pos, type SearchResult } from "./types";
import { NIGHTS, applyAction, check, newGame, nextNight, runSearch, spendMinutes } from "./sim";
import { Renderer, drawSwatch, type Phase, type View } from "./render";
import { play, setSound, soundOn, wake } from "./ui-sound";

type Job = Exclude<Action["type"], "scatter">;
const JOBS: { type: Action["type"]; name: string }[] = [
  { type: "dig", name: "Dig" }, { type: "boards", name: "Boards" }, { type: "clay", name: "Clay" }, { type: "pipe", name: "Pipe" },
  { type: "remove", name: "Remove" }, { type: "move", name: "Move" }, { type: "scatter", name: "Scatter dirt" },
];
const PRESSURE_MS = 4000; // real time per minute, in pressure mode
const FPS = 10, FAST = 4;

const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const canvas = $<HTMLCanvasElement>("world"), card = $<HTMLDialogElement>("card"), tip = $("tip");
const still = matchMedia("(prefers-reduced-motion: reduce)");
const R = new Renderer(canvas);

let state: GameState = newGame(), nightStart = state;
let phase: Phase = "brief";
let job: Job = "dig";
let history: { state: GameState; spent: number }[] = [];
let pressure = false, spent = 0, tick = 0, zeroSince = 0; // spent: minutes that pressure has taken, ever
let hover: Pos | null = null, scatterHover = false;
let result: SearchResult | null = null, playhead = 0, saidUpTo = -1, fast = false, over = 0;
let approach = 0, arriveFrom = 0, arriveAt = 0, heartAt = 0, stepAt = 0;

// ---------------------------------------------------------------- toolbar
const tools = JOBS.map(({ type, name }, i) => {
  const b = document.createElement("button"); b.className = "tool"; b.dataset.job = type;
  b.innerHTML = '<span class="key" aria-hidden="true">' + (i + 1) + '</span><canvas aria-hidden="true"></canvas><span class="name">' + name + '</span><span class="cost"></span>';
  if (type !== "scatter") b.setAttribute("aria-pressed", "false");
  b.setAttribute("aria-keyshortcuts", String(i + 1));
  b.addEventListener("click", () => choose(type));
  if (type === "scatter") { b.addEventListener("pointerenter", () => { scatterHover = true; }); b.addEventListener("pointerleave", () => { scatterHover = false; }); }
  $("tools").append(b); return b;
});
/** What a job costs, asked of the rules: the cost comes back even when the job is refused. */
function price(type: Action["type"], tile: "dirt" | "stone" = "dirt") {
  if (type === "scatter") return check(state, { type }).cost;
  const i = state.grid.findIndex((t, n) => t === tile && n >= (SURFACE + 1) * W);
  return check(state, { type, x: i % W, y: Math.floor(i / W) }).cost;
}
function choose(type: Action["type"]) {
  if (phase !== "build") return;
  if (type === "scatter") { const c = check(state, { type }); if (!c.ok) { say(c.reason!); play.no(); } else { remember(); perform({ type }); } }
  else { job = type; refresh(); }
}

// ---------------------------------------------------------------- building
function remember() { history.push({ state, spent }); }
function perform(a: Action) {
  const was = a.type === "scatter" ? null : state.grid[a.y * W + a.x]!;
  state = applyAction(state, a);
  if (a.type !== "scatter" && a.type !== "move" && !still.matches) R.burst(a, a.type === "remove" || a.type === "dig" ? was! : a.type);
  if (a.type === "dig" && was === "stone") play.stone(); else play[a.type]();
  if (state.minutesLeft === 0 && !pressure) say("No minutes left. You can still move, undo, or let him come.");
  refresh();
}
function undo() {
  if (phase !== "build") return;
  const h = history.pop(); if (!h) return;
  state = spendMinutes(h.state, spent - h.spent); play.undo(); refresh();
}
function restart() {
  if (phase !== "build" || (state.grid === nightStart.grid && state.player === nightStart.player && state.minutesLeft === nightStart.minutesLeft)) return;
  remember(); state = nightStart; tick = 0; play.undo(); say("The night starts over. Undo brings your work back."); refresh();
}
function beginNight(s: GameState) {
  state = nightStart = s; history = []; tick = 0; zeroSince = 0; approach = 0; result = null; hover = null; R.resetLight();
}
function brief() {
  const n = NIGHTS[state.night - 1]!; phase = "brief";
  $("card-title").textContent = n.title; $("card-text").textContent = n.briefing; $("card-go").textContent = state.night === 1 ? "Start digging" : "Get to work";
  refresh(); card.showModal();
}
function ending() {
  phase = "end"; $("card-title").textContent = "He stops coming"; $("card-text").textContent = "Four nights, one hole in the ground, and he never found you. In the morning there is only an old well and some trodden grass.";
  $("card-go").textContent = "Start over from the first night"; refresh(); card.showModal();
}
$("card-go").addEventListener("click", () => {
  wake(); card.close();
  if (phase === "end") { beginNight(newGame()); brief(); } else { phase = "build"; refresh(); canvas.focus({ preventScroll: true }); }
});
card.addEventListener("cancel", (e) => { e.preventDefault(); $("card-go").click(); });

// ---------------------------------------------------------------- the search
function letHimCome() {
  if (phase !== "build") return;
  wake(); result = runSearch(state); phase = "arriving"; arriveFrom = approach; arriveAt = performance.now(); hover = null; endStroke(); refresh();
}
function watch() { phase = "search"; playhead = 0; saidUpTo = -1; over = 0; heartAt = stepAt = 0; R.resetLight(); setFast(false); $("caption").textContent = ""; refresh(); $("fast").focus({ preventScroll: true }); }
function setFast(on: boolean) { fast = on; $("fast").setAttribute("aria-pressed", String(on)); $("fast").textContent = on ? "Normal speed" : "Fast-forward"; }
function finish(now: number) {
  const r = result!; over = now; phase = r.found ? "found" : "survived";
  $("result-title").textContent = r.found ? r.giveaway?.title ?? "He found you" : "He did not find you";
  $("result-hint").textContent = r.found ? r.giveaway?.hint ?? "" : r.closest ?? "";
  $("onward").textContent = r.found ? "Try this night again" : nextNight(state) ? "On to the next night" : "Wait for morning";
  (r.found ? play.found : play.safe)(); refresh(); $("onward").focus({ preventScroll: true });
}
$("replay").addEventListener("click", watch);
$("onward").addEventListener("click", () => {
  if (phase === "found") { beginNight(nightStart); phase = "build"; refresh(); canvas.focus({ preventScroll: true }); }
  else if (phase === "survived") { const n = nextNight(state); if (n) { beginNight(n); brief(); } else ending(); }
});
$("fast").addEventListener("click", () => setFast(!fast));
$("come").addEventListener("click", letHimCome);
$("undo").addEventListener("click", undo);
$("restart").addEventListener("click", restart);
$("pressure").addEventListener("click", () => {
  pressure = !pressure; tick = 0; zeroSince = 0; $("pressure").setAttribute("aria-checked", String(pressure));
  if (phase === "build") say(pressure ? "The clock runs while you think. A minute every four seconds." : "The clock waits for you again.");
});
$("sound").addEventListener("click", () => { wake(); setSound(!soundOn); $("sound").setAttribute("aria-checked", String(soundOn)); });

// ---------------------------------------------------------------- pointing at tiles
let done: Pos | null = null; // the tile just worked on: do not greet it with "Nothing to dig here"
let stroke = false, struck = false, lastTile: Pos | null = null, fadeTip = 0;
const actionAt = (p: Pos): Action => ({ type: job, x: p.x, y: p.y });
function tryTile(p: Pos, first: boolean) {
  const a = actionAt(p), c = check(state, a);
  if (!c.ok) { if (first) play.no(); return; }
  if (!struck) { remember(); struck = true; } // one stroke is one undo
  perform(a); done = p;
}
function endStroke() { stroke = struck = false; lastTile = null; }
canvas.addEventListener("pointerdown", (e) => {
  if (phase !== "build" || e.button !== 0) return;
  wake(); clearTimeout(fadeTip); const p = R.tileAt(e.clientX, e.clientY); if (!p) return;
  canvas.setPointerCapture(e.pointerId); stroke = true; struck = false; lastTile = hover = p; tryTile(p, true); showTip();
});
canvas.addEventListener("pointermove", (e) => {
  if (phase !== "build") return;
  const p = R.tileAt(e.clientX, e.clientY); hover = p;
  if (stroke && p && lastTile && (p.x !== lastTile.x || p.y !== lastTile.y)) {
    // fill in the tiles a fast drag skipped, one side step at a time so that a tunnel stays connected
    let { x, y } = lastTile;
    while (x !== p.x || y !== p.y) { if (Math.abs(p.x - x) >= Math.abs(p.y - y)) x += Math.sign(p.x - x); else y += Math.sign(p.y - y); tryTile({ x, y }, false); }
    lastTile = p;
  }
  showTip();
});
const lift = (e: PointerEvent) => { endStroke(); if (e.pointerType !== "mouse") fadeTip = window.setTimeout(() => { hover = null; showTip(); }, 1400); };
canvas.addEventListener("pointerup", lift); canvas.addEventListener("pointercancel", lift);
canvas.addEventListener("pointerleave", (e) => { if (e.pointerType === "mouse" && !stroke) { hover = null; showTip(); } });

function showTip() {
  const p = hover;
  if (done && (!p || p.x !== done.x || p.y !== done.y)) done = null;
  if (!p || phase !== "build" || p.y < SURFACE || (done && !check(state, actionAt(p)).ok)) { tip.hidden = true; return; }
  const c = check(state, actionAt(p)), stone = state.grid[p.y * W + p.x] === "stone";
  const name = job === "move" ? "Move here" : job === "dig" ? (stone ? "Dig stone" : "Dig") : job === "pipe" && stone ? "Pipe through stone" : JOBS.find((j) => j.type === job)!.name;
  tip.textContent = c.ok ? name + (c.cost ? ", " + c.cost + " min" : ", free") : c.reason!; tip.className = c.ok ? "" : "no"; tip.hidden = false;
  const w = tip.offsetWidth, h = tip.offsetHeight, x = R.px(p.x) + R.t + 8;
  tip.style.transform = "translate(" + Math.round(x + w > innerWidth - 8 ? R.px(p.x) - w - 8 : x) + "px," + Math.round(R.py(p.y) + R.t / 2 - h / 2) + "px)";
}

addEventListener("keydown", (e) => {
  if (card.open) return;
  if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "z" && !e.shiftKey) { e.preventDefault(); undo(); return; }
  if (e.metaKey || e.ctrlKey || e.altKey || phase !== "build") return;
  const n = Number(e.key); if (n >= 1 && n <= JOBS.length) { choose(JOBS[n - 1]!.type); return; }
  if (document.activeElement !== canvas) return;
  const d = ({ ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] } as Record<string, [number, number]>)[e.key];
  if (d) { e.preventDefault(); const o = hover ?? state.player; hover = { x: Math.max(0, Math.min(W - 1, o.x + d[0])), y: Math.max(SURFACE, Math.min(H - 1, o.y + d[1])) }; showTip(); }
  else if ((e.key === "Enter" || e.key === " ") && hover) { e.preventDefault(); struck = false; tryTile(hover, true); struck = false; showTip(); }
});

// ---------------------------------------------------------------- words
let noteTimer = 0;
function say(text: string) { const n = $("note"), s = document.createElement("span"); s.textContent = text; n.replaceChildren(s); n.classList.add("on"); clearTimeout(noteTimer); noteTimer = window.setTimeout(() => n.classList.remove("on"), 3400); }

function refresh() {
  const n = NIGHTS[state.night - 1]!, building = phase === "build" || phase === "brief" || phase === "end";
  $("minutes").textContent = String(Math.ceil(state.minutesLeft));
  $("minutes-label").innerHTML = (state.minutesLeft === 1 ? "minute" : "minutes") + " until<br>the patrol";
  $("clock").hidden = !building;
  const heat = Math.max(0, 1 - state.minutesLeft / (state.minutesTotal * 0.4));
  $("clock").style.setProperty("--spill", "color-mix(in srgb, var(--lantern) " + Math.round(heat * 100) + "%, var(--moon))");
  $("night-title").textContent = "Night " + state.night + ": " + n.title; $("night-brief").textContent = n.briefing;
  $("night-brief").style.visibility = building ? "" : "hidden"; $("pressure").hidden = !building;
  $("dock-build").hidden = !building; $("dock-search").hidden = phase !== "search" && phase !== "arriving"; $("dock-result").hidden = phase !== "found" && phase !== "survived";
  $<HTMLButtonElement>("undo").disabled = !history.length;
  $<HTMLButtonElement>("restart").disabled = state === nightStart;
  if (!building) $("note").classList.remove("on");
  tools.forEach((b, i) => {
    const { type } = JOBS[i]!, c = price(type), st = type === "dig" || type === "pipe" ? price(type, "stone") : c;
    if (type !== "scatter") b.setAttribute("aria-pressed", String(type === job));
    b.querySelector(".cost")!.textContent = !c ? "free" : c + (st !== c ? " or " + st : "") + " min";
    b.classList.toggle("short", c > state.minutesLeft);
    b.title = type === "scatter" ? "Spread the heap over the yard. It holds " + state.spoil + " now." : st !== c ? c + " min in dirt, " + st + " in stone" : "";
    if (type === "scatter") drawSwatch(b.querySelector("canvas")!, type, state.spoil);
  });
  showTip();
}

// ---------------------------------------------------------------- the loop
let last = performance.now();
function loop(now: number) {
  const dt = Math.min(250, now - last); last = now;
  if (phase === "build" && pressure) {
    tick += dt;
    while (tick >= PRESSURE_MS && state.minutesLeft > 0) { tick -= PRESSURE_MS; const b = state.minutesLeft; state = spendMinutes(state, 1); spent += b - state.minutesLeft; refresh(); }
    if (state.minutesLeft > 0) zeroSince = 0; else { tick = 0; zeroSince ||= now; if (now - zeroSince > 1200) letHimCome(); }
  }
  if (phase === "build") {
    const left = Math.max(0, state.minutesLeft - (pressure ? tick / PRESSURE_MS : 0)), want = 1 - left / state.minutesTotal;
    approach += (want - approach) * (still.matches ? 1 : 1 - Math.exp(-dt / 160));
  } else if (phase === "arriving") {
    const k = still.matches ? 1 : Math.min(1, (now - arriveAt) / (500 + 1100 * (1 - arriveFrom))); approach = arriveFrom + (1 - arriveFrom) * k * k * (3 - 2 * k); if (k >= 1) watch();
  } else if (phase === "search") {
    const fr = result!.frames; playhead = Math.min(fr.length - 1, playhead + (dt / 1000) * FPS * (fast ? FAST : 1));
    const at = Math.floor(playhead), f = fr[at]!;
    for (let i = saidUpTo + 1; i <= at; i++) if (fr[i]!.caption) { $("caption").textContent = fr[i]!.caption!; if (/rope/i.test(fr[i]!.caption!)) play.creak(); }
    saidUpTo = at;
    $("air").hidden = f.air === null;
    if (f.air !== null) { $("air-bar").firstElementChild!.setAttribute("style", "transform:scaleX(" + Math.max(0, f.air).toFixed(3) + ")"); $("air-bar").setAttribute("aria-valuenow", String(Math.round(f.air * 100))); }
    const near = Math.max(0, 1 - Math.hypot(f.soldier.x - state.player.x, f.soldier.y - state.player.y) / 16);
    if (now > heartAt) { play.heart(near); heartAt = now + 1150 - near * 550; }
    if ((f.soldier.pose === "walk" || f.soldier.pose === "climb") && now > stepAt) { f.soldier.pose === "climb" ? play.creak() : play.step(near); stepAt = now + (f.soldier.pose === "climb" ? 650 : 430); }
    if (playhead >= fr.length - 1) finish(now);
  }
  const target = phase !== "build" ? null : scatterHover ? ({ type: "scatter" } as const) : hover && hover.y >= SURFACE ? actionAt(hover) : null;
  const c = target ? check(state, target) : null;
  const v: View = {
    state, phase, approach, playhead, frames: result?.frames ?? [], giveaway: result?.giveaway ?? null, since: now - over, still: still.matches,
    hover: hover && hover.y >= SURFACE && c && !scatterHover && !(done && !c.ok) ? { pos: hover, ok: c.ok } : null,
    ghost: c?.ok && c.cost ? 1 - (state.minutesLeft - c.cost) / state.minutesTotal : null,
  };
  R.draw(v, now); requestAnimationFrame(loop);
}
function resize() { R.resize($("dock").offsetHeight); showTip(); }
addEventListener("resize", resize);

for (const b of tools) if (b.dataset.job !== "scatter") drawSwatch(b.querySelector("canvas")!, b.dataset.job!);
resize(); brief(); requestAnimationFrame(loop);

// for testing from the console
Object.defineProperty(window, "__game", { value: {
  get state() { return state; }, get phase() { return phase; }, get result() { return result; }, get playhead() { return playhead; },
  /** Applies an Action by the rules, with undo. Throws when the rules refuse it. */
  apply(a: Action) { if (card.open) $("card-go").click(); if (phase !== "build") throw new Error("Not building"); const c = check(state, a); if (!c.ok) throw new Error(c.reason); remember(); perform(a); return state; },
  search() { if (card.open) $("card-go").click(); letHimCome(); return result; },
} });
