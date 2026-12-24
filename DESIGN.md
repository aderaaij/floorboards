# Hiding Game: prototype design

The question this prototype answers: **is hide -> get searched -> see what gave you away -> improve it fun?**
Nothing goes in that does not help answer that.

## Decisions

| Question | Decision | Why |
|---|---|---|
| Engine | Browser prototype (TypeScript, canvas, Bun, no dependencies). Leaning Godot for the real game. | No engine is installed, and the loop does not need one to be tested. Rules live in a pure module, so they port. |
| View | 2D side cutaway | Well, side room and smoke all read at a glance. Tiles make digging trivial. |
| Timer | Every job costs minutes; the patrol arrives when they run out. Optional "Pressure" toggle also runs the clock in real time. | Keeps it a puzzle, and lets both versions be compared. |
| Enemy | One soldier, two skills: **sight** and **smoke** | Follows the brief's own example: well, side room, smoke protection. |
| Persistence | Survive: the hideout carries over to the next night. Found: that night's building restarts from how it began. | You keep adding to one place, and failing never earns free time. |

## Map
40 x 22 tiles, y grows downward. Rows 0-6 are sky; row 7 is the first ground row. A well shaft one tile wide
at x=20 is open from row 7 to row 11 (5 deep). Mostly dirt, some stone, placed so that it shapes routes.
Three bushes stand on the surface at x=15, 28 and 34. Stone guards the direct way to the two near ones (go under it), and a
stone shelf lies below the well, so a deep dip has to go sideways or pay for the stone.
The player starts at the bottom of the well.

## Jobs (costs as tuned; the numbers live in src/sim.ts and src/sim-search.ts)
- **Dig** dirt 4 min, stone 10 min. Must touch an open tile the player can reach. Never row 7 (it would open a hole in the
  lawn). Each tile dug adds 1 to the spoil heap beside the well.
- **Boards** 5 min, in an open tile. Block sight and people-sized views; smoke leaks through slowly; air passes. Neither
  boards nor clay can go in the original five well tiles: he would notice a blocked well.
- **Clay** 8 min, in an open tile. Blocks sight, smoke and air.
- **Pipe** 3 min per tile in dirt, 6 in stone. Cheaper than digging and leaves no spoil, but nobody fits through it. Carries air and smoke, blocks sight. The one job allowed on row 7; there its
  mouth is visible unless it is under a bush. It must connect to an open tile or another pipe.
- **Remove** 2 min: takes out boards or clay (back to open).
- **Scatter spoil** 6 min: heap down by 4.
- **Move** the player: free, to any open tile reachable through open tiles. The player may pass boards and clay they built
  (they close it behind them), so these never lock the player in or out.

## The soldier
Walks in from the left, crosses the yard, searches the well, leaves. He notices any uncovered pipe mouth: found.
- **Sight.** Line of sight through open tiles, lantern range 6 tiles. From the rim he only looks down the shaft. When he climbs
  down he looks into every opening on the way, not just from the bottom: otherwise a short tunnel high in the shaft would be
  safe. He climbs as deep as the open shaft goes, so digging the well deeper only helps on night 1.
- **Smoke.** He lights a smoke pot at the shaft bottom. Smoke spreads through open tiles and pipes, slowly through boards, not
  through clay. It rises easily and sinks reluctantly, so a dip in a tunnel is a real defence. Each tile it moves
  keeps 97% sideways, 80% down, 100% up. The pot starts weak (35%) and thickens by 5 points a minute, so a longer search needs a
  deeper dip: 3 steps down on night 3, 6 on night 4. At the surface it drifts off; a vent gives air, it does not clear smoke.
  Too much smoke (30%) on the player's tile: they cough, found.
- **Suspicion.** A big spoil heap makes him search for longer. Up to 8 tiles looks normal; every tile above
  that adds a minute. Same skills, more patience.
- **Air.** A hideout with no path to the outside holds air in proportion to its size: 4 minutes per open tile. If the search outlasts it: found, gasping.
  An air path is open tiles, boards or pipe up to the surface.

## Nights
1. **A glance.** 16 min to build. Looks from the rim.
2. **He climbs down.** 16 min. Sight from every rung and the shaft bottom.
3. **Smoke.** 20 min. Sight, then a 5 minute smoke pot (7 minute search): a sealed cell needs 2 tiles.
4. **He's in no hurry.** 40 min. Same, but the pot burns 25 minutes (27 in all): a sealed cell needs 7 tiles, or a vent.
   40 minutes is enough to solve it from an untouched well (37), so a poor start is not a dead end.

Intended lesson per night: get deeper or sideways -> break the line of sight -> keep smoke out -> keep smoke out *and* breathe.
Each night needs at least two genuinely different solutions, and the cheapest solution to one night should fail the next.

## Later enemies (not in the prototype)
| Unlock | Enemy | Sense | Counter |
|---|---|---|---|
| 1 | Soldier | Sight, then smoke | Bends, boards; clay, dips, vents |
| 2 | Police officer | Knocks on walls, hears hollow space | Thick walls, packed fill, decoy hollows |
| 3 | Dog | Smell: follows air leaving your vents and your trail | Vent far away, cross water, strong-smelling cover |
| 4 | Engineer | Floods the shaft; probes with rods | Rooms above water level, drains; depth, stone |
| 5 | Drone | Heat on the surface | Depth, spread the warm air over several vents |

Each new sense should attack the previous counter: boards beat sight but sound hollow; vents beat bad air but smell.
