// Tries every hideout up to a number of minutes, cheapest first: every way to add stones, straw and braces and to take out what was there.
import { W, H, HULL, OPEN, STONE, STRAW, BRACE, COST, TILES, State, Check, seats, settle, check, copy, show, empty, nailed, torque, load } from './model.ts'

const A = new Uint32Array(TILES.length * 5), B = new Uint32Array(TILES.length * 5)
{ let r = 123456789; const next = () => (r = Math.imul(r ^ (r >>> 15), 2246822519) + 0x9e3779b9 | 0) >>> 0; for (let i = 0; i < A.length; i++) { A[i] = next(); B[i] = next() } }
const key = (g: Uint8Array) => { let a = 0, b = 0; for (let k = 0; k < TILES.length; k++) { const n = k * 5 + g[TILES[k]]; a ^= A[n]; b ^= B[n] } return (a >>> 0) * 2097152 + ((b >>> 0) & 2097151) }

export type Found = { cost: number, s: State }
/** Every state that can be built for up to max minutes, by cost. */
export function* states(start: Uint8Array, max: number, limit = 6e6): Generator<[number, Uint8Array]> {
  const levels: Uint8Array[][] = Array.from({ length: max + 1 }, () => [])
  const seen = new Set<number>([key(start)])
  levels[0].push(start.slice())
  const add = (g: Uint8Array, cost: number) => { if (cost > max || seen.size > limit) return; const k = key(g); if (seen.has(k)) return; seen.add(k); levels[cost].push(g) }
  for (let c = 0; c <= max; c++) {
    for (const g of levels[c]) {
      yield [c, g]
      if (c === max) continue
      for (const i of TILES) {
        if (g[i] === OPEN) {
          if (c + COST.brace <= max && nailed(g, i)) { const n = g.slice(); n[i] = BRACE; add(n, c + COST.brace) }
          if (g[i + W] !== OPEN) for (const [t, p] of [[STONE, COST.stone], [STRAW, COST.straw]]) if (c + p <= max) { const n = g.slice(); n[i] = t; add(n, c + p) }
        } else if (start[i] === g[i]) { const n = g.slice(); n[i] = OPEN; settle(n); add(n, c + COST.remove) }
      }
    }
    levels[c] = []
  }
}
export function solve(start: State, checks: Check[], max: number, keep = 400, limit = 6e6) {
  const found: Found[] = []
  let n = 0, tried = 0
  const why: Record<string, number> = {}
  for (const [cost, g] of states(start.g, max, limit)) {
    tried++
    for (const you of seats(g)) {
      const s: State = { g: g.slice(), you: [you[0], you[1]], head: start.head }
      let bad = ''
      for (let k = 0; k < checks.length && !bad; k++) { bad = check(s, checks[k]); if (bad) { bad = k + bad } }
      if (cost === 0) why[bad] = (why[bad] ?? 0) + 1
      if (!bad) { n++; if (found.length < keep) found.push({ cost, s: { g: g.slice(), you, head: start.head } }) }
    }
    if (found.length >= keep) break
  }
  return { found, n, tried, why }
}
/** Side by side. */
export function beside(list: Found[], n = 6): string {
  const parts = list.slice(0, n).map(f => [('cost ' + f.cost).padEnd(16), ...show(f.s).split('\n').map(r => r.padEnd(16))])
  return parts.length ? parts[0].map((_, r) => parts.map(p => p[r]).join('')).join('\n') : 'none'
}

/** How bad a hideout is: 0 when it works. Goes down a little for every check that is passed, and near a balance. */
function badness(s0: State, checks: Check[]): number {
  const s = copy(s0)
  for (let k = 0; k < checks.length; k++) {
    const c = checks[k], why = check(s, c)
    if (why) return (checks.length - k) * 10 + (c.kind === 'rut' ? Math.min(9, Math.abs(torque(s)) - c.limit) : c.kind === 'rider' ? Math.min(9, Math.abs(torque(s) + 2 * (2 * c.x - 11)) - c.limit) : 0)
  }
  return 0
}
/** A hunt, not a proof: cheap hideouts that need more minutes than solve can go through. Each piece costs what it costs, what was there costs 1 to take out. */
export function hunt(start: State, checks: Check[], budget: number, seconds: number, seed = 1) {
  let r = seed * 7919 + 1
  const rnd = () => { r = Math.imul(r ^ (r >>> 15), 1 | r) + 0x6d2b79f5 | 0; let t = Math.imul(r ^ (r >>> 7), 61 | r) ^ r; return ((t ^ (t >>> 14)) >>> 0) / 4294967296 }
  const best = new Map<string, Found>()
  const price = (g: Uint8Array) => { let c = 0; for (const i of TILES) if (g[i] !== start.g[i]) c += (start.g[i] !== OPEN ? COST.remove : 0) + (g[i] === STONE ? COST.stone : g[i] === STRAW ? COST.straw : g[i] === BRACE ? COST.brace : 0); return c }
  const until = Date.now() + seconds * 1000
  let tries = 0
  while (Date.now() < until) {
    let g = start.g.slice(), all = seats(g), you = all[Math.floor(rnd() * all.length)], cost = 0
    let e = badness({ g, you, head: start.head }, checks) * 1.5
    const steps = 6000
    for (let n = 0; n < steps; n++) {
      const heat = 6 * (1 - n / steps) + 0.25
      const h = g.slice()
      let y: [number, number] = you
      const what = rnd()
      if (what < 0.3) { const l = seats(h); y = l[Math.floor(rnd() * l.length)] }
      else {
        const moves = what > 0.8 ? 2 : 1
        for (let q = 0; q < moves; q++) {
          const i = TILES[Math.floor(rnd() * TILES.length)]
          if (h[i] !== OPEN) h[i] = OPEN
          else { const p = rnd(); h[i] = p < 0.35 ? STONE : p < 0.7 ? STRAW : BRACE; if (h[i] === BRACE && !nailed(h, i)) h[i] = OPEN }
        }
        for (const i of TILES) if (h[i] === BRACE && start.g[i] !== BRACE && !nailed(h, i)) h[i] = OPEN
        settle(h)
        if (h[y[0]] !== OPEN || h[y[1]] !== OPEN) { const l = seats(h); if (!l.length) continue; y = l[Math.floor(rnd() * l.length)] }
        else if (!seats(h).some(s => s[0] === y[0] && s[1] === y[1])) { const l = seats(h); if (!l.length) continue; y = l[Math.floor(rnd() * l.length)] }
      }
      const c = price(h)
      if (c > budget) continue
      tries++
      const b = badness({ g: h, you: y, head: start.head }, checks), f = c + b * 1.5
      if (f <= e || rnd() < Math.exp((e - f) / heat)) { g = h; you = y; e = f }
      if (b === 0) { const k = kindOf({ g: h, you: y, head: true }); const was = best.get(k); if (!was || was.cost > c) best.set(k, { cost: c, s: { g: h.slice(), you: [y[0], y[1]], head: start.head } }) }
    }
  }
  return { tries, found: [...best.values()].sort((a, b) => a.cost - b.cost) }
}
/** Roughly where the player is and how: two answers with another kind are different ideas. */
export function kindOf(s: State): string {
  const x = s.you[0] % W, y = Math.floor(s.you[0] / W), up = s.you[1] === s.you[0] - W
  const n = [0, 0, 0, 0, 0]
  for (const i of TILES) n[s.g[i]]++
  const part = y <= 3 ? 'head' : y >= 8 ? (x < 5 ? 'hind leg' : 'front leg') : (x < 4 ? 'tail' : x < 7 ? 'middle' : 'chest') + (y < 6 ? ' high' : ' low')
  return part + (up ? ' up' : ' lying') + (n[BRACE] ? ' braces' : '') + (n[STONE] ? ' stones' : '') + (n[STRAW] ? ' straw' : '')
}
