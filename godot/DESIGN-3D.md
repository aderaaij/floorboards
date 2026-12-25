# Floorboards in 3D (Godot 4.8)

The browser prototype in the parent folder showed that the loop works. This version makes it 3D and releasable as a desktop app.
Read ../DESIGN.md first: every rule there still holds unless this file says otherwise. ../src is the reference implementation.
Never change anything outside this godot/ folder.

## Decisions
| Question | Decision |
|---|---|
| Engine | Godot 4.8 standard build, GDScript with static types, Forward+ renderer. No plugins, no C#. |
| World | 40 wide x 22 high x **5 deep** (z 0 = front, nearest the camera; z 4 = back). The well is at x 20, z 2. |
| View | A block of earth sliced open like a doll's house. Orbit and zoom within limits; the front is always readable. |
| Working in depth | One layer is active. Layers in front of it fade to a faint ghost. The view follows the active layer. |
| Light | Light is danger. Cool, dim night; the soldier's lantern is the only warm light, casts real shadows, and what it lights is what he can see. |
| Smoke | Visible volume in the rooms, driven by the simulation, never decorative only. |
| Air | The minutes of air in the player's space are shown **while building**. In the browser version this felt like guessing. |
| Assets | Free to use, CC0 preferred. Everything listed in CREDITS.md. |

## Coordinates
Rules use Vector3i(x, y, z) with y **down** (row 7 is the first ground row), as in the browser version.
World position of a tile centre: Vector3(x + 0.5, 7 - y - 0.5, -(z + 0.5)). So the ground surface is at world y = 0, one tile is one unit,
and the front face of the block is at world z = 0 with the camera on +z.

## Rules in depth
Neighbours are now six (add z +/- 1; it counts as sideways for smoke). Sight lines, reach, air and smoke are all fully 3D.
The well is the same single column, five tiles deep. Row 7 is lawn across all five layers. Bushes stand at an (x, z).
With depth = 1 the rules must give exactly the results of ../src/sim.ts; that is how the port is proven.

Three choices the browser version did not need:
- **Sight** follows the exact line between two tile centres. Where it passes through an edge or a corner, he sees past it only if
  the tiles beside it leave a way round, one axis at a time.
- **The bare pipe he finds first** is the leftmost, then the one nearest the layer of the well. A bush hides only the tile it stands on.
- **The numbers** (costs, minutes, smoke, air, heap) are all unchanged. The balance is in the stone.

## The yard at depth 5 (res://rules/yard.gd)
In depth there are four ways out of the well instead of two, so without stone almost any corner hides you.
| Stone | What it does |
|---|---|
| Masonry round the well: all sides to row 9, the four corners to row 11 | The cheap ways out are rows 10 and 11, and a tunnel goes straight for two tiles before it can turn. Closes the trick of diving from the top of the well: 32 minutes, done by night 2, and it beat all four nights. |
| A slab in front of the well (z 0, rows 10-12) | Room for one layer only on that side |
| A boulder west (x 17-18), low at the back; a rib east (x 24-25), only at the back | Guard the bushes at (16, 1) and (26, 4): go under, or round |
| A shelf below (row 14, x 17-25) with one crack at (22, 4), and a slab under it (row 15, x 18-23) | A dip pays for stone, goes the long way round, or finds the crack |

The third bush is at (34, 0).

## Solutions proven in tests/test_nights.gd (minutes that night)
1. Step sideways or back 4; dig the well deeper 8.
2. Boards 9; **round a corner in depth 8**; a bend upwards 8; a false floor 5.
3. More boards 9; clay and two tiles 14; **down the crack at the back 16**.
4. **Clay and a vent to the back bush 27**; clay and a seven-tile room 20 (32 from boards); **on down under the crack 14**. From an
   untouched well: 37.

5. Two patrols: 28 minutes, and 12 in between. See DESIGN-PATROLS.md, proven in tests/test_well_patrols.gd.

No hideout that fits in night 1 survives night 3, and no open tunnel that fits in nights 1 and 2 survives night 4.
Tests: Godot --headless --path godot --script res://tests/run.gd. After a change to ../src: bun godot/tests/export_golden.ts first.

## Contract: res://rules/sim.gd (class_name Sim, static functions only; no nodes, no randomness, no clock)
    const W := 40; const H := 22; const SURFACE := 7
    enum Tile { SKY, OPEN, DIRT, STONE, BOARDS, CLAY, PIPE }
    enum Job { DIG, BOARDS, CLAY, PIPE, REMOVE, MOVE, SCATTER }

    static func new_game(depth: int = 5) -> GameState
    static func night_info(night: int) -> Dictionary      # {title, briefing, minutes}; NIGHT_COUNT is a const
    static func check(s: GameState, job: Job, at: Vector3i) -> Dictionary   # {ok: bool, cost: int, reason: String}; cost is set even when refused
    static func apply(s: GameState, job: Job, at: Vector3i) -> GameState    # a new state; the old one is untouched; null if check fails
    static func spend_minutes(s: GameState, minutes: float) -> GameState
    static func run_search(s: GameState) -> SearchResult   # deterministic, under 0.5 s
    static func next_night(s: GameState) -> GameState      # null after the last
    static func air_info(s: GameState) -> Dictionary       # {vented: bool, tiles: int, minutes: float}; minutes is INF when vented

GameState (res://rules/game_state.gd, class_name GameState, RefCounted):
    night: int, minutes_left: float, minutes_total: float, depth: int, grid: PackedByteArray, player: Vector3i, spoil: int,
    bushes: Array[Vector2i] (x, z), well: Vector2i (x, z);  func idx(p: Vector3i) -> int = (p.z * H + p.y) * W + p.x;  func tile(p: Vector3i) -> int

SearchResult (res://rules/search_result.gd, class_name SearchResult, RefCounted):
    found: bool, closest: String, kind: String ("seen" | "pipe" | "smoke" | "air" | ""), at: Vector3i, path: Array[Vector3i], title: String, hint: String,
    frames: Array[Dictionary]      # 10 per second, 8-25 s in all
      {minute: float, soldier: Vector3 (tile coordinates, may be fractional), pose: String ("walk" | "look" | "climb" | "smoke" | "found"), facing: int,
       lit: PackedInt32Array, smoke: PackedFloat32Array (empty when none), air: float (-1 when vented), caption: String ("" when unchanged)}
