import { Check } from './model.ts'
const up: Check = { kind: 'hill', dir: -1 }, down: Check = { kind: 'hill', dir: 1 }, out: Check = { kind: 'out' }
const rut: Check = { kind: 'rut', limit: 3 }, light: Check = { kind: 'light', from: 1, to: 10 }, gate: Check = { kind: 'gate', rows: 3 }
const flank = (y: number, from: number): Check => ({ kind: 'knock', spots: Array.from({ length: 11 - from }, (_, k) => [from + k, y] as [number, number]) })
export const NIGHTS: { minutes: number, checks: Check[] }[][] = [
  [{ minutes: 14, checks: [up, rut, light, out] }],
  [{ minutes: 16, checks: [up, down, rut, light, out] }],
  [{ minutes: 26, checks: [up, rut, gate, down, rut, light, { kind: 'spear', x: 1, y: 5, dx: 1, dy: 0, reach: 8 }, out] }],
  [{ minutes: 24, checks: [up, down, { kind: 'rider', x: 7, limit: 3 }, flank(5, 1), light] },
   { minutes: 12, checks: [{ kind: 'tail', columns: 3 }, { kind: 'mouth' }, { ...light, from: 4 }, flank(6, 4), out] }],
]
