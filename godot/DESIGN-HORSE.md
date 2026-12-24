# The wooden horse

The fourth place to hide. Read ../DESIGN.md, DESIGN-3D.md, DESIGN-BARREL.md and DESIGN-PATROLS.md first.

## The idea to test
**Everything loose moves. Build it for where things will be, not for where they are.** In the other places the patrol comes to you. This one is a
present, and they drag it home: uphill everything that is not nailed down slides to the tail, downhill to the chest. Every check changes the
horse for the check after it, so the list is not a set of separate questions but one journey. And at the end you still have to get to the hatch.

As in the barrel, the player knows every move beforehand. Pointing at a check shows the horse as it will be by then.

## The story
Nobody wants the horse. Each garrison passes it on to the next, always a little nearer to where you are going, and every night one soldier says
that he does not trust it. He is right every time, and nobody ever listens to him. No country, no army, no names: it is only the old trick.

## The place
A grid of 15 x 10, one layer deep, y downward, seen cut open from the side. The horse looks to the right.
- The head: columns 10-11, 10-13 and 9-13 in rows 0 to 2. The neck: 8-11 in row 3. The belly: 1-10 in rows 4 to 7. Under it the tops of two
  legs, one tile each, at columns 2 and 9 in row 8. The hatch is in the floor at columns 5 and 6, and there the player starts, lying down.
- The player fills two tiles, lying or upright, with something under them. A click on their own place changes between the two.
- Building is done with the hatch open and all night to walk round the horse, so every tile is in reach. There is air enough between the planks.

## Jobs
| Job | Minutes | |
|---|---|---|
| Stone | 2 | Heavy. Falls straight down, slides on a hill, and is heard when it hits wood |
| Straw | 1 | Weighs nothing and makes no noise. Falls and slides like a stone. Light does not come through it, a spear does |
| Brace | 3 | Weighs nothing and never moves. Has to be nailed to the hull or to another brace |
| Remove | 1 | |
| Move | free | |

## How it moves and weighs
- **Hill**: tile by tile from the low end, whatever is loose falls if it can and else slides, you too. **Noise**: what moved two tiles or more and
  ends against wood or stone is heard. Ending in straw is quiet. A stone that ends against you is heard as well: ow.
- **Lean**: a stone weighs as much as you do. Each counts for twice its distance from the middle. The head is 3 to the front, as long as it is on.
  The number beside the clock is how far the horse leans.

## Checks
| Check | They do | What gives you away |
|---|---|---|
| **Hill** | Pull it up (all to the tail) or down (all to the chest) | Noise |
| **Rut** | Pull it through a hole in the road | It tips when it leans more than 3 |
| **Rider** | The sergeant sits on it, over column 7: 6 to the front | The same |
| **Gate** | Saw off the head, rows 0 to 2, and look down the neck | You, stones or straw in the head; you in sight in the neck |
| **Tail** | Saw off columns 1 to 3 for the stove, and look in | The same, from behind |
| **Mouth** | Look it in the mouth | You, when nothing in the head shuts you off |
| **Light** | A lantern under the belly shines up each column to the first thing in its way | You |
| **Knock** | Knock along a row | One knock unlike the one before it: open tiles sound hollow, the rest, you too, does not |
| **Spear** | One throw, along a row, 8 tiles. Straw counts double | You. When it stops in wood nobody is surprised |
| **Out** | Drink and sleep | No way to the hatch through open tiles and straw |

## Nights
| Night | To build | Checks, in order | What it teaches |
|---|---|---|---|
| 1. Nobody ordered a horse | 14 | hill up; rut; light; out | things slide, and straw is soft |
| 2. Passed on | 16 | hill up; hill down; rut; light; out | the second hill starts where the first one ended |
| 3. A low gate | 26 | hill up; rut; gate; hill down; rut; light; spear in row 5; out | balance, with a head and without one |
| 4. A present for the general | 24 | hill up; hill down; rider; knock in row 5; light | your place in the balance, against a sergeant |
| Firewood, the second patrol | 12 | tail; mouth; light under columns 4-10; knock in row 6, columns 4-10; out | the horse gets smaller, and stands still |

By the next night the hideout is as it was built, and what was sawn off is nailed on again, a little crooked. Between the two patrols of night 4
everything stays where the road left it.

Proven in tests/test_horse_nights.gd, minutes that night:
1. On end at the tail, on straw, 3. Lying at the chest between straw 5; in the middle 5; braced at the tail 5.
2. From these: 7, 4, 4. From an untouched horse: the middle between bales 8, at the chest 9, braced high at the tail 10, a braced corner 11.
3. From these: 6 each. Untouched: low in the middle under a screen of straw 12, low at the tail with braces 14.
4. From these: 3 and 5. Untouched: high at the tail 13, in the middle with stones behind 14, braced at the tail 15.
   In the gap, into the head, which was the worst place of all the night before: 3, 5 and 3.

Why the last answer fails: on night 2 it is quiet going up and heard going down. On night 3 the horse tips, first with its head and then without.
On night 4 the sergeant tips it, every time. In the gap what kept the balance at the tail is what falls out when the tail comes off.

## What the solver says
research/horse is the same set of rules in TypeScript, fast, with a search on top. `bun research/horse/verify.ts` prints all this, and
`bun research/horse/golden.ts` writes the 1286 hideouts with which tests/test_horse_rules.gd checks that both play by the same rules.
- Sitting somewhere else and building nothing: 25 places, 0 work, on every night.
- The cheapest answers from an untouched horse: 3, 7, 12 and 13 minutes. For nights 1 and 2 every hideout up to 6 and 8 minutes was tried. For
  nights 3 and 4 the first 1.2 million, cheapest first, and none worked. Beyond that it is a search by trial, not a proof: something cheaper than
  12 or 13 may exist.
- Left as it was: of 329 answers to night 1 none works on night 2. Of 192 to night 2, 4 work on night 3. Of 273 to night 3 none on night 4. Of 98 to
  the first patrol of night 4 none survives the second.
- No dead ends found: every one of the 250 answers followed up could be put right, in 8, 14, 6 and 7 minutes at the most. An untouched horse
  can be had for every night all the same (fresh_night).

Tried and thrown out: legs two tiles deep (free, and safe from everything), braces that float (two of them made a nook that always worked), a head
that weighs 7 (only the tail was left), a rut before the first hill.

## In the duel, later
The horse is not in the duel. It could join as it is: the grid is flat, a state is a list of tiles and one seat of two, and every check is a row, a
column or one of two directions with a price. The searcher would not get a list to choose from but a route: so many minutes for hills, ruts and
knocks in an order of their own making, which is exactly what the hider then has to guess. Two things would be needed. The hider must see
the route's length and the hills in it, though not their order, or nobody can build for it. And a hill has to leave something for the searcher to
read: a sound with a place, "something slid, near the chest", would do what the dog and the taps do in the other places.

## Contract
class HorsePlace (res://rules/horse_place.gd) extends Place, id "horse". Jobs in Place.Job: STONE, STRAW, BRACE; REMOVE and MOVE are reused.
z is always 0. air_info gives minutes = how far it leans, without a sign; the view says to which side.

HorseState (res://rules/horse_state.gd) extends GameState:
    enum Tile { HULL, OPEN, STONE, STRAW, BRACE };  width, height: int;  grid as in the others
    head: bool;  tail: int (columns gone);  hatch: Array[int];  seat: Array[Vector3i]  # two tiles, the left or the lower one first
HorsePlace.horse_at(s, index) -> HorseState     # as it is when check number index begins, found or not
HorsePlace.seat_at(s, tile) -> Array[Vector3i]  # where a click on Move would put the player
HorseRide.lean(s), rider(column), tilt(s, dir, ids), light_from_below, throw_spear, through_mouth, way_out: what the checks go by
HorseSearch.stations(checks) -> PackedFloat32Array  # how far the horse has been pulled when each check begins, in tiles

SearchResult frames as in DESIGN-3D.md, smoke empty, air -1, and also:
    check: int;  grid: PackedByteArray;  ids: PackedInt32Array (per tile, which thing lies there, -1 for nothing);  seat: the two tiles;
    way: float (tiles pulled so far);  head: bool;  tail: int;  saw: float (0..1);  spear: {} or {from, dir, depth, stuck};
    knock: int (the column, or -1);  rider: float (0..1);  asleep: float (0..1);  escape: float (0..1)
    pose: walk, pull, ride, saw, look, light, knock, aim, throw, sleep, found
SearchResult.kind: noise, tips, sawn, spill, seen, knock, spear, stuck. failed_check as in the barrel.
