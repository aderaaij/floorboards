// The rules of the wooden horse, once more and fast, to search for hideouts with. The game's own rules are in godot/rules/horse_*.gd;
// golden.ts writes cases that prove the two agree.
export const W = 15, H = 10
export const HULL = 0, OPEN = 1, STONE = 2, STRAW = 3, BRACE = 4
export const YOU = 5 // only while things move
export const SHAPE: [number, number][][] = [
  [[10, 11]], [[10, 13]], [[9, 13]], [[8, 11]], [[1, 10]], [[1, 10]], [[1, 10]], [[1, 10]], [[2, 2], [9, 9]], [],
]
export const HATCH = [5, 6], FLOOR = 7
export const COST = { stone: 2, straw: 1, brace: 3, remove: 1 }
export type Check =
  | { kind: 'hill', dir: number }
  | { kind: 'rut', limit: number }
  | { kind: 'load', limit: number }
  | { kind: 'knock', spots: [number, number][] }
  | { kind: 'light', from: number, to: number }
  | { kind: 'spear', x: number, y: number, dx: number, dy: number, reach: number }
  | { kind: 'gate', rows: number }
  | { kind: 'rider', x: number, limit: number }
  | { kind: 'tail', columns: number }
  | { kind: 'mouth' }
  | { kind: 'out' }
export const LOUD = 2 // tiles of sliding or falling that are heard, on something hard
export const HEAD = 3 // how much heavier the horse is in front, as long as it has its head
export type State = { g: Uint8Array, you: [number, number], head: boolean }

export function empty(): Uint8Array {
  const g = new Uint8Array(W * H)
  SHAPE.forEach((spans, y) => spans.forEach(([a, b]) => { for (let x = a; x <= b; x++) g[y * W + x] = OPEN }))
  return g
}
export const TILES: number[] = []
empty().forEach((t, i) => { if (t === OPEN) TILES.push(i) })
const ORDER_L = TILES.slice().sort((a, b) => Math.floor(b / W) - Math.floor(a / W) || a - b), ORDER_R = TILES.slice().sort((a, b) => b - a)
export const fresh = (): State => ({ g: empty(), you: [FLOOR * W + 5, FLOOR * W + 6], head: true })

/** A brace is nailed to the hull or to another brace. */
export const nailed = (g: Uint8Array, i: number) => [1, -1, W, -W].some(d => i + d < 0 || i + d >= g.length || g[i + d] === HULL || g[i + d] === BRACE)
export const hard = (t: number) => t === HULL || t === STONE || t === BRACE

/** Everything loose falls straight down. The player is not in g. */
export function settle(g: Uint8Array) {
  for (let y = H - 2; y >= 0; y--) for (let x = 0; x < W; x++) {
    let i = y * W + x
    const t = g[i]
    if (t !== STONE && t !== STRAW) continue
    while (g[i + W] === OPEN) { g[i + W] = t; g[i] = OPEN; i += W }
  }
}
export function seats(g: Uint8Array): [number, number][] {
  const out: [number, number][] = []
  for (const i of TILES) {
    if (g[i] !== OPEN) continue
    if (g[i + 1] === OPEN && (g[i + W] !== OPEN || g[i + 1 + W] !== OPEN)) out.push([i, i + 1])
    if (i >= W && g[i - W] === OPEN && g[i + W] !== OPEN) out.push([i, i - W])
  }
  return out
}
const moved = new Uint8Array(W * H), last = new Uint8Array(W * H)
export let noise = -1, hit = false
/** One hill. dir -1: up, so all that is loose goes to the tail. Sets noise to a tile where something was heard, or -1. */
export function tilt(s: State, dir: number): number {
  const g = s.g, you = s.you
  moved.fill(0); last.fill(0)
  let youMoved = 0, youLast = 0
  g[you[0]] = YOU; g[you[1]] = YOU
  const order = dir < 0 ? ORDER_L : ORDER_R
  let busy = true
  while (busy) {
    busy = false
    let youDone = false
    for (const i of order) {
      const t = g[i]
      if (t === OPEN) continue
      if (t === YOU) {
        if (youDone) continue
        youDone = true
        const upright = you[1] === you[0] - W
        const down = upright ? g[you[0] + W] === OPEN : g[you[0] + W] === OPEN && g[you[1] + W] === OPEN
        const front = dir < 0 ? you[0] : you[1]
        const on = upright ? g[you[0] + dir] === OPEN && g[you[1] + dir] === OPEN : g[front + dir] === OPEN
        const by = down ? W : on ? dir : 0
        if (by) {
          g[you[0]] = OPEN; g[you[1]] = OPEN
          you[0] += by; you[1] += by
          g[you[0]] = YOU; g[you[1]] = YOU
          youMoved++; youLast = down ? 2 : 1; busy = true
        }
      } else if (t === STONE || t === STRAW) {
        const by = g[i + W] === OPEN ? W : g[i + dir] === OPEN ? dir : 0
        if (by) {
          const m = moved[i]
          g[i] = OPEN; moved[i] = 0; last[i] = 0
          g[i + by] = t; moved[i + by] = m + 1; last[i + by] = by === W ? 2 : 1; busy = true
        }
      }
    }
  }
  noise = -1; hit = false
  for (const i of TILES) if (g[i] === STONE && moved[i] >= LOUD) {
    const on = g[i + (last[i] === 2 ? W : dir)]
    if (on !== STRAW && noise < 0) { noise = i; hit = on === YOU }
  }
  if (noise < 0 && youMoved >= LOUD) {
    const upright = you[1] === you[0] - W
    const front = dir < 0 ? you[0] : you[1]
    const soft = youLast === 2 ? (g[you[0] + W] === STRAW || (!upright && g[you[1] + W] === STRAW))
      : (g[front + dir] === STRAW || (upright && (g[you[0] + dir] === STRAW || g[you[1] + dir] === STRAW)))
    if (!soft) noise = you[0]
  }
  g[you[0]] = OPEN; g[you[1]] = OPEN
  return noise
}
export function torque(s: State): number {
  let t = s.head ? HEAD : 0
  for (const i of TILES) if (s.g[i] === STONE) t += 2 * (i % W) - 11
  return t + (s.you[0] % W) + (s.you[1] % W) - 11
}
export function load(s: State): number { let n = 0; for (const i of TILES) if (s.g[i] === STONE) n++; return n }

/** Runs one check on s, which it changes. Returns "" or what gave the player away. */
export function check(s: State, c: Check): string {
  const g = s.g, a = s.you[0], b = s.you[1]
  switch (c.kind) {
    case 'hill': return tilt(s, c.dir) >= 0 ? (hit ? 'ow' : 'noise') : ''
    case 'rut': return Math.abs(torque(s)) > c.limit ? 'tips' : ''
    case 'rider': return Math.abs(torque(s) + 2 * (2 * c.x - 11)) > c.limit ? 'tips' : ''
    case 'load': return load(s) > c.limit ? 'heavy' : ''
    case 'knock': {
      let was = -1
      for (const [x, y] of c.spots) {
        const i = y * W + x, dull = g[i] !== OPEN || i === a || i === b ? 1 : 0
        if (was >= 0 && was !== dull) return 'knock'
        was = dull
      }
      return ''
    }
    case 'light':
      for (let x = c.from; x <= c.to; x++) for (let y = FLOOR; y >= 0; y--) {
        const i = y * W + x
        if (i === a || i === b) return 'light'
        if (g[i] !== OPEN) break
      }
      return ''
    case 'spear': {
      let left = c.reach
      for (let x = c.x, y = c.y; x >= 0 && x < W && y >= 0 && y < H; x += c.dx, y += c.dy) {
        const i = y * W + x
        if (i === a || i === b) return 'spear'
        if (hard(g[i])) break
        if (g[i] === STRAW && --left < 0) break
        if (--left <= 0) break
      }
      return ''
    }
    case 'gate':
      for (const i of TILES) if (i < c.rows * W) {
        if (i === a || i === b) return 'sawn'
        if (g[i] === STONE || g[i] === STRAW) return 'spill'
        g[i] = HULL
      }
      s.head = false
      // They look down the neck.
      for (let x = 0; x < W; x++) if (SHAPE[c.rows].some(([p, q]) => x >= p && x <= q)) for (let y = c.rows; y < H; y++) {
        const i = y * W + x
        if (i === a || i === b) return 'neck'
        if (g[i] !== OPEN) break
      }
      return ''
    case 'tail':
      for (const i of TILES) if (i % W <= c.columns) {
        if (i === a || i === b) return 'sawn'
        if (g[i] === STONE || g[i] === STRAW) return 'spill'
        g[i] = HULL
      }
      for (let y = 0; y < H; y++) for (let x = c.columns + 1; x < W; x++) {
        const i = y * W + x
        if (i === a || i === b) return 'neck'
        if (g[i] !== OPEN) break
      }
      return ''
    case 'mouth': {
      const seen = new Uint8Array(W * H), q = [2 * W + 13]
      while (q.length) {
        const i = q.pop()!
        if (seen[i] || i < 0 || i >= 3 * W || g[i] !== OPEN) continue
        if (i === a || i === b) return 'mouth'
        seen[i] = 1
        q.push(i + 1, i - 1, i + W, i - W)
      }
      return ''
    }
    case 'out': {
      const seen = new Uint8Array(W * H), q = [a, b]
      seen[a] = seen[b] = 1
      while (q.length) {
        const i = q.pop()!
        if (i === FLOOR * W + HATCH[0] || i === FLOOR * W + HATCH[1]) return ''
        for (const d of [1, -1, W, -W]) if (!seen[i + d] && (g[i + d] === OPEN || g[i + d] === STRAW)) { seen[i + d] = 1; q.push(i + d) }
      }
      return 'stuck'
    }
  }
}
export const copy = (s: State): State => ({ g: s.g.slice(), you: [s.you[0], s.you[1]], head: s.head })
/** {fail: index of the check that found the player or -1, why, s: the horse afterwards} */
export function run(s0: State, checks: Check[]) {
  const s = copy(s0)
  for (let k = 0; k < checks.length; k++) { const why = check(s, checks[k]); if (why) return { fail: k, why, s } }
  return { fail: -1, why: '', s }
}
export function show(s: State): string {
  const rows: string[] = []
  for (let y = 0; y < H; y++) { let r = ''; for (let x = 0; x < W; x++) { const i = y * W + x; r += i === s.you[0] || i === s.you[1] ? '@' : ' .o%#'[s.g[i]] } rows.push(r) }
  return rows.join('\n')
}
