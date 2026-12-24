# The barrel, and places in general

The second place to hide. Read ../DESIGN.md and DESIGN-3D.md first; the well must keep working exactly as it does now.

## The idea to test
**A search is a list of checks, done in order, and each check changes the place for the next one.** The player sees the list before
building. One hideout has to pass them all. In the barrel, you and the wine compete for the same space.

## The place
A very large upright wine barrel in a cellar, sliced open. The grid is 9 wide x 12 high and **one layer deep**: no layer switching
here, the depth is only in the picture. Row 0 is under the lid, y grows downward; the four corner tiles are staves. The hatch is over
columns 3-5. The tap is on the right, at row 10. The wine starts at the **mark**, halfway up row 1, and is brought back to it every
morning, so nobody can spoil the next night by bailing too much (not between the two patrols of night 4). The player starts standing in the hatch.

## How wine behaves (the one physical rule)
Wine runs down and sideways until it lies level; a part-filled row is shown as such. Open tiles that touch (four neighbours) join. A wall
that reaches above the surface parts the wine, and each side keeps its share; a lower one holds wine back only up to its top.
Nothing is lost: only bailing and the tap take wine out. Trapped air is ignored. Wine is opaque: nothing below its surface can be seen.

## Jobs
- **Wall** 3 min: blocks wine, sight, air and the rod. Can be built under wine; the wine in that tile is pushed out and the surface
  rises. Refused when it has nowhere to go (a sealed tile, or a barrel full to the brim), and never in the hatch.
- **Bail** 4 min: takes up to 4 tiles of wine from the surface of one body, down to its floor. It goes down the drain.
- **Hose** 1 min per tile, through walls, wine and rooms. Open only at its two ends. Both in wine: the surfaces come level.
  Both dry: air. One of each: tied off, nothing passes, so it can be laid from either end. An end in a wall is shut. An end at
  the tap is fastened to it and does not leak. No forks, no rings, and two hoses cannot lie side by side.
- **Remove** 2 min: a wall, or a whole hose at once. The hose goes first where a tile has both. Wine flows accordingly.
- **Move**: free, to a dry block two wide and two high with something under it. The player can swim and pass their own walls.
  A click anywhere in a room finds the seat. Going back to the hatch is always possible, also with wet feet.
Anything that would put wine on the player's seat is refused. A film under 2% of a tile counts as dry.

## The checks
| Check | He does | What gives you away |
|---|---|---|
| **Poke** | Pushes a rod straight down through the hatch, in stated columns, to a stated depth | It hits you, or it knocks on wood. Hoses give way |
| **Look** | Leans in with the lantern and sees every space joined to the hatch above the wine | You, a wall, or a hose there; or the surface is below a stated row |
| **Pour** | Opens the tap and takes a stated amount | Nothing comes out, or it runs dry too early. The surface falls for every later check |

He cannot see row 0 beside the hatch: it is behind the lid. That is where an air hose may end. Any wine in a tile hides a hose in
it, but a wall is only hidden when the surface is above its top.
Air works as in the well: 4 minutes per dry tile in a sealed room, and an air path to the hatch solves it. How long he stays is the sum
of the minutes of the checks.

## Nights
| Night | To build | Checks, in order | He stays |
|---|---|---|---|
| 1. A stick and a look | 22 | poke column 4, 7 deep; look (surface in row 2 or higher) | 12 |
| 2. He is thirsty | 24 | poke column 4, 10 deep; look (the same); pour 3 | 26 |
| 3. He brought friends | 42 | **pour 40, then** look (row 6 or higher), then poke columns 3-5, 11 deep | 34 |
| 4. A wedding | 30, then 14 | look (row 2 or higher), pour 50; **a second patrol:** look (row 8 or higher), poke columns 3-5, 11 deep | 30, then 15 |

Night 4 and its solutions: DESIGN-PATROLS.md, tests/test_barrel_patrols.gd.
Solutions proven in tests/test_barrel_nights.gd (minutes that night):
1. A cell in the bottom corner 19, left or on the side of the tap; a cell under the rod 22; right under the lid 22.
2. From the corner: a hose for air 10, or a wider cell 14. From the tap side: a hose for the tap and a wider cell 22.
   From under the rod 22, from under the lid 23, from an untouched barrel 23.
3. A tall room at the side 28; two rooms that share their air through a hose 39; a tall room over the tap 10. Untouched barrel: 30.

Known and left alone: with 22 minutes on night 2, more than twice the cheapest answer, the corner can already become the tall room.

What fails the next night, and why: the corner has too little air, the corner at the tap leaves it dry, the cell under the rod is
knocked on, the walls under the lid show. Then the air hose is laid bare by the pour, and the wider cell runs out of air.
The air hose passes the checks of night 3 in the order poke, look, pour, and fails them in the real order.
Bailing costs more than a wall because corners make cheap roofs: five walls can close off nine tiles, so the size of a room must cost.
fresh_night(night) in Place gives an untouched barrel on that night, for the interface to offer when a hideout is beyond repair.

## Contract
Each place is a subclass of Place (res://rules/place.gd, class_name Place, RefCounted, no state of its own). The well becomes one
(res://rules/well_place.gd, a thin wrapper around the existing Sim, whose behaviour and tests do not change).

    enum in Place: Job { DIG, BOARDS, CLAY, PIPE, REMOVE, MOVE, SCATTER, WALL, BAIL, HOSE }   # the first seven have the same values as Sim.Job
    static func by_id(id: String) -> Place                 # "well", "barrel"
    static func all_ids() -> Array[String]
    func id() -> String
    func title() -> String
    func night_count() -> int
    func night_info(night: int) -> Dictionary              # {title, briefing, minutes, checks: Array[Dictionary]}
                                                           # check: {kind: "poke"|"look"|"pour"|..., text: String, plus columns, depth or amount}
    func jobs() -> Array[Dictionary]                       # {job: int, name: String, price: String, needs_tile: bool} in toolbar order
    func new_game() -> GameState
    func check(s: GameState, job: int, at: Vector3i) -> Dictionary       # {ok, cost, reason}
    func apply(s: GameState, job: int, at: Vector3i) -> GameState
    func spend_minutes(s: GameState, minutes: float) -> GameState
    func run_search(s: GameState) -> SearchResult
    func next_night(s: GameState) -> GameState
    func air_info(s: GameState) -> Dictionary

Barrel states are BarrelState (res://rules/barrel_state.gd, class_name BarrelState, extends GameState). z is always 0.
    width, height: int;  grid of BarrelState.Tile { STAVE, OPEN, WALL };  hoses: PackedByteArray (1 where there is a hose)
    wine: PackedFloat32Array (0..1 filled, per tile, already settled);  hatch: Array[int] (columns);  tap: Vector3i
    seat: Array[Vector3i] (the tiles the player fills)
SearchResult frames for the barrel have the same keys as for the well, with smoke empty, and also:
    wine: PackedFloat32Array;  rod: {column: int, depth: float} or {};  pour: float (0..1 while the tap runs);  check: int (index in the list, -1 outside it)
    pose adds "poke", "lean", "pour". soldier is in tile coordinates; y -1 is standing at the hatch, on a ladder or platform.
SearchResult.kind adds "rod", "wall", "tap", "level". SearchResult.failed_check: int (index, -1 when none).
