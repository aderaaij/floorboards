// What the design claims, worked out: bun research/horse/verify.ts [night]. Exhaustive as far as it says so, a hunt beyond that.
import { NIGHTS } from './nights.ts'
import { fresh, run, State, load, seats } from './model.ts'
import { solve, hunt, beside, kindOf, Found } from './solve.ts'

const which = Number(process.argv[2] ?? 0)
const kinds = (l: Found[]) => { const seen = new Set<string>(); return l.filter(f => { const k = kindOf(f.s).split(' ').slice(0, 2).join(' ') + /braces/.test(kindOf(f.s)); return !seen.has(k) && seen.add(k) }) }
const pool = (start: State, n: number, v: number, budget: number, seeds: number, sec: number) => {
  const out: Found[] = []
  for (let q = 1; q <= seeds; q++) out.push(...hunt(start, NIGHTS[n][v].checks, budget, sec, q * 13 + n).found)
  return out.sort((a, b) => a.cost - b.cost)
}
const tally = (l: Found[], n: number, v: number) => { const why: Record<string, number> = {}; for (const f of l) { const r = run(f.s, NIGHTS[n][v].checks); const k = r.fail < 0 ? 'SURVIVES' : NIGHTS[n][v].checks[r.fail].kind + ':' + r.why; why[k] = (why[k] ?? 0) + 1 } return JSON.stringify(why) }
for (let n = 0; n < NIGHTS.length; n++) {
  if (which && which !== n + 1) continue
  const night = NIGHTS[n], budget = night[0].minutes
  console.log('\n===== night', n + 1)
  const free = solve(fresh(), night[0].checks, 0)
  console.log('doing nothing but sitting somewhere else:', seats(fresh().g).length, 'seats,', free.n, 'survive', JSON.stringify(free.why))
  const all = solve(fresh(), night[0].checks, n === 0 ? 6 : 8, 200, 1.2e6)
  console.log('every hideout up to', n === 0 ? 6 : 8, 'minutes from an untouched horse:', all.tried, 'tried,', all.n, 'work, cheapest', all.found[0]?.cost)
  const mine = pool(fresh(), n, 0, budget, 6, 6)
  console.log('hunt within', budget, 'minutes:', mine.length, 'answers kept, cheapest', mine[0]?.cost)
  console.log(beside(kinds(mine), 9))
  if (n + 1 < NIGHTS.length) console.log('the same hideouts the next night:', tally(mine, n + 1, 0))
  if (n > 0) {
    const before = pool(fresh(), n - 1, 0, NIGHTS[n - 1][0].minutes, 3, 4)
    console.log('last night\'s, unchanged:', tally(before, n, 0))
    const costs = kinds(before).slice(0, 12).map(f => { const r = hunt(f.s, night[0].checks, budget, 2, 5).found; return f.cost + '>' + (r[0]?.cost ?? 'NONE') })
    console.log('minutes to put them right:', costs.join(' '))
  }
  if (night.length > 1) {
    const after = mine.map(f => ({ cost: f.cost, s: run(f.s, night[0].checks).s }))
    console.log('as the first patrol leaves them, second patrol:', tally(after, n, 1))
    const worst = kinds(mine).slice(0, 14).map(f => { const s = run(f.s, night[0].checks).s; const r = hunt(s, night[1].checks, night[1].minutes, 2, 5).found; return f.cost + '+' + (r[0]?.cost ?? 'NONE') + ' (' + new Set(r.map(x => kindOf(x.s).split(' ').slice(0, 2).join(' '))).size + ' ideas)' })
    console.log('evening + gap:', worst.join(' '))
  }
}
