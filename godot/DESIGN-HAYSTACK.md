# The haystack

The third place to hide. Read ../DESIGN.md, DESIGN-3D.md, DESIGN-BARREL.md and DESIGN-PATROLS.md first.

## The idea to test
**He stabs where the stack looks disturbed, so your traces decide where he strikes.** In the well you leave no traces, in the barrel you
know every move beforehand. Here his list is known, but his aim follows what you did. You can hide your traces, or leave some on purpose
somewhere else. Everything stays deterministic: the same stack always gets the same stabs, and the game can show them.

## The place
A big stack beside a barn at night, sliced open. One layer deep, 15 wide and 9 high, with sloping shoulders; y grows downward. The grid is
17 x 11: one empty column on both sides and one empty row above, for walking, and the ground as its last row. So the stack is in columns
1-15 and rows 1-9; row 9 is its foot. The player starts beside the stack, on the left. Air is never a problem: hay breathes.

## Hay
- Tiles: OPEN, HAY, BOARD, GROUND. Hay is **packed** (untouched) or **loose** (pulled out and stuffed back, or fallen).
- Hay is not made or lost by the player: pulling puts it in your arms, stuffing takes it out. You can carry 4 tiles. You fill two tiles
  yourself, so there is always hay left over, and it has to go somewhere. What is in your arms when he comes lies at the foot of the stack on
  the side you are nearest to, and shows there.
- **Sag**: hay over a hollow wider than **three** tiles falls in, unless a board holds it; so does hay with nothing at either end. What falls is
  loose, and the outline above sinks, which shows. Nothing may be dug that would bring hay down on the player.
  (Three and not two: a player lying down has to be able to dig one tile ahead.)

## Jobs
| Job | Minutes | |
|---|---|---|
| Pull | 2 | Hay into your arms. Digging away what you sit on lets you down |
| Stuff | 1 | Hay from your arms into an open tile, loose. It must rest on something, or be held in a narrow gap. Also outside, on the shoulders |
| Board | 3 | Inside the stack only. Props the hay, stops the scent, and stops the fork, with a *thunk* |
| Comb | 4 | A loose or dented outside tile looks untouched again. It stays loose |
| Remove | 1 | A board |
| Move | free | To where you fit: lying or sitting, with something under it. The same click again changes between them. Loose hay and your own boards let you through |

A tunnel goes with you: pull ahead, move, stuff behind. Every tile costs 3.

## What shows
Each outside tile has a mark, 0..255. Whatever is worse counts. Sides are left, right and above.
| | Mark |
|---|---|
| A hollow with 1, 2 or 3 tiles of hay before it, seen from that side: the hay sinks in. **Combing does not help** | 210, 180, 150 |
| The end of a hole 1, 2, ... deep | 140, 160, ... |
| Loose hay | 100 |
| The hay from your arms, 1 to 4 tiles | 60, 80, 100, 120 |
| An old stab hole | 50 |
A bare board is 255, but the look finds it first.

## Checks
| Check | He does | What gives you away |
|---|---|---|
| **Look** | Walks round with the lantern and sees straight in from left, right and above | You, or a bare board |
| **Stab** | A stated number of stabs, from stated sides, to a stated reach. First the most disturbed tile, the lowest first when equal; when nothing is disturbed any more, his usual spots in their order. Never the same tile twice | The fork hits you, or goes *thunk* on a board |
| **Dog** | Sniffs at the foot of the stack, left and right | Your scent gets there within the stated strength. The side where it is strongest is where he stabs next |
| **Cart** | Forks away stated columns from one side. They stay gone | You, or a board, come out or are laid bare |

**Only packed hay slows a fork**: reach counts packed tiles, loose hay and hollows are free. So a straight tunnel, however long, leads him to you.
Scent costs 0.5 in an open tile, 1 in loose hay and 2 in packed hay. A board stops it, and outside the stack it blows away.
Standing outside is always found. By the next evening the stab holes have closed; between two patrols they stay, and draw the fork.

## Nights
| Night | To build | Checks, in order |
|---|---|---|
| 1. A fork | 20 | look; stab 3, left and right, reach 4 |
| 2. He has read the hay | 26 | look; stab 8, from all sides, reach 6 |
| 3. The dog | 32 | dog 13; look; stab 9, on the side of the dog and from above, reach 7 |
| 4. They need the hay | 32 | cart, 5 columns on the left; look; stab 4, right and above, reach 5 |
| the second patrol | 14 | dog 9; look; stab 6, left and above, reach 6 |

His usual spots are in HaystackPlace.NIGHTS, and shown while building.

Solutions proven in tests/test_haystack_nights.gd (minutes that night):
1. Straight down from the top 10; in at the foot and up round a bend 19; straight in from the side, combed 20.
2. From these: 12, and 3. From an untouched stack: straight in between his usual spots, combed 20; deep, round a bend 22; four decoys 21.
3. From these: on to the middle with a board behind 8, or from above 9. Untouched: five decoys on top 23; in from the right with a board 28.
4. Down on the right 22 (the cheapest closed tunnel is 16, a half open one 14). In the gap: stay and leave decoys 4; move on, with one decoy 7; from the answer to night 3 14.
   Ready for both patrols in the evening, with nothing to do in the gap: 23.

What fails the next time, and why: straight down and the combed side are too close under the top; the bend is one of his spots. The low tunnel
leads the dog to you; the deep bend is one of his spots again; the decoys are too few. The cart lays the board bare, and in the gap the middle is
too near the new outside for the dog. Of all ways in that go straight and turn at most once, with nothing else done, none lasts two patrols.

Known and left alone: a bent tunnel left half open, with four tiles in the arms, is the cheapest on night 1 (8), and a longer one (17) hides you
on nights 1 and 2. So do a few hideouts with decoys that take all 20 minutes of night 1. The low middle, seats (7, 8) and (8, 8), would pass nights 1 to 3, but it costs 26 minutes or more, so it does not fit in night 1.
On night 2, 23 minutes of decoys on top can last through night 3.

## Contract
class HaystackPlace (res://rules/haystack_place.gd) extends Place, id "haystack". Jobs in Place.Job: PULL, STUFF, BOARD, COMB.
REMOVE and MOVE are reused. z is always 0. night_info gives no stay, since it does not matter here.

HaystackState (res://rules/haystack_state.gd) extends GameState:
    enum Tile { OPEN, HAY, BOARD, GROUND };  width, height: int;  grid as in the others
    loose: PackedByteArray        # 1 where the hay is loose
    stack: PackedByteArray        # 1 where the stack belongs, whatever is there now; the cart takes it away. OPEN with stack 1 is a hollow
    combed: PackedByteArray       # 1 where an outside tile was tidied up
    marks: PackedByteArray        # 0..255 per tile: how disturbed this outside tile looks to him; 0 for inside tiles. Kept up to date by the rules
    holes: Array[Dictionary]      # stab holes that remain: {from: Vector3i, dir: Vector3i, length: int}
    carried: int;  seat: Array[Vector3i]  # the two tiles the player fills;  outside: bool  # the player stands beside the stack
HaystackPlace.stabs_for(s, check_index) -> Array[Dictionary]    # {from, dir, reach, marked} as he would do it now, after the checks before it.
                                                                # from is the outside tile he aims at; marked is false for a usual spot
HaystackPlace.scent_for(s, check_index) -> Dictionary           # {left, right, strength, side, cost: per tile}; found when left or right <= strength
HaystackSenses.thrust(s, from, dir, reach) -> Dictionary        # {length, hit, board, packed, near}: how far one stab gets
HaystackSenses.heap_side(s) -> "left" | "right"                 # where the hay from the arms lies. nose(s, side): the dog's tile there

SearchResult frames as in DESIGN-3D.md, smoke empty, air -1, and also:
    check: int (index, -1 outside);  hay: PackedByteArray (the grid at that moment);  loose: PackedByteArray;  holes: Array;
    fork: {from: Vector3i, dir: Vector3i, depth: float} or {} (depth in tiles, from the outer edge of from);  dog: Vector3 or null;
    scent: PackedFloat32Array (0..1 per tile, empty when no dog);  cart: float (0..1 loaded, -1 when there is none)
    pose adds "stab", "aim", "fork" (loading). soldier is in tile coordinates; he can stand left (x < 1), right (x > 15), nearer once the cart
    has been, or on the ladder on top (y 0 and lower down on the shoulders, pose "climb" on the way).
SearchResult.kind adds "fork", "thunk", "scent", "cart"; a bare board is "seen". failed_check as in the barrel.
