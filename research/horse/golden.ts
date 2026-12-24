// Hideouts and what becomes of them, for godot/tests/test_horse_rules.gd: bun research/horse/golden.ts
import { NIGHTS } from './nights.ts'
import { fresh, run, copy, torque, seats, settle, TILES, OPEN, STONE, STRAW, BRACE, State } from './model.ts'
import { hunt } from './solve.ts'
let r = 4242
const rnd = () => { r = (Math.imul(r, 1103515245) + 12345) >>> 0; return (r >>> 8) / 16777216 }
const cases: unknown[] = []
const add = (s: State, n: number, v: number) => {
  const e = run(s, NIGHTS[n][v].checks)
  cases.push([n + 1, v, [...s.g].join(''), s.you, torque(s), e.fail, [...e.s.g].join(''), e.s.you])
}
for (let n = 0; n < 4; n++) {
  for (let k = 0; k < 150; k++) {
    const s = fresh()
    const many = Math.floor(rnd() * 26)
    for (let q = 0; q < many; q++) { const i = TILES[Math.floor(rnd() * TILES.length)], p = rnd(); if (s.g[i] === OPEN) s.g[i] = p < 0.3 ? STONE : p < 0.75 ? STRAW : BRACE }
    settle(s.g)
    const l = seats(s.g)
    if (!l.length) continue
    s.you = l[Math.floor(rnd() * l.length)]
    for (let v = 0; v < NIGHTS[n].length; v++) add(s, n, v)
  }
  for (const f of hunt(fresh(), NIGHTS[n][0].checks, NIGHTS[n][0].minutes, 4, 77).found.slice(0, 40)) {
    for (let m = 0; m < 4; m++) add(f.s, m, 0)
    if (n === 3) { const after = run(f.s, NIGHTS[3][0].checks).s; add(after, 3, 1); for (const g of hunt(after, NIGHTS[3][1].checks, 12, 0.3, 7).found.slice(0, 3)) add(g.s, 3, 1) }
  }
}
await Bun.write(new URL('../../godot/tests/horse_golden.json', import.meta.url).pathname, JSON.stringify(cases))
console.log(cases.length, 'cases')
