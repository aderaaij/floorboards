# Two patrols in one night

Read DESIGN-3D.md and DESIGN-BARREL.md first. All existing nights must keep working exactly as they do now.

## The idea
**A hideout that beats the first patrol gives you away to the second, and there are only a few minutes in between to change it.**
So far a hideout only had to be right. Now it also has to be quick to change. The player sees both lists before building.

## Rules, the same everywhere
- A night has one or more **patrols**. Each has its own ordered checks and its own stay. The first building time is the evening;
  between two patrols there is a short **gap** (roughly 6-14 minutes), in which every job works as usual.
- What a patrol did **stays done**: wine poured is gone, hay carted off is gone, stab holes remain, bushes that were cut are bare.
- Minutes left over from the evening are lost. The gap has its own minutes.
- **Used air stays used.** Air breathed during the first patrol is missing in the second, unless the space is open to the outside
  at some moment in the gap or was vented all along: then it is fresh. Building shows the air that is really left.
- Everything the second patrol does is known beforehand. Nothing is random.
- Caught by the first patrol: the whole night again from the evening. Caught by the second: the player chooses between the gap again
  and the whole night again. There must never be a dead end.

## The two nights built here (the haystack's own is in DESIGN-HAYSTACK.md)
| Night | Time | Patrol | Checks, in order | He stays |
|---|---|---|---|---|
| Well 5, They come twice | evening 28 | first | look, climb, **four pots for 25 minutes**, cut the bushes on the way out | 27 |
| | gap 12 | second | **look over the yard for pipes**, look, climb, one pot for 12 minutes | 14 |
| Barrel 4, A wedding | evening 30 | first | look (surface in row 2 or higher), pour 50 | 30 |
| | gap 14 | second | look (row 8 or higher), poke columns 3-5, 11 deep | 15 |

A heap above 8 keeps both patrols at the well a minute longer per tile, as on the other nights.

**New in the well.** Four pots at once are too thick for any open dip that was found, so the first patrol asks for clay. From night 5 on, Remove
also pulls a pipe out, one tile at a time, from an end: in the lawn, a loose end, or beside a space the player can reach. The ground
closes behind it, dirt or stone as it was. A stump that no longer reaches the lawn is not seen from the yard.
**New in the barrel.** Nothing but the order: nobody tops the wine up between the patrols. He looks before he pokes, so that a room
carried over fails on the bare wall, where the player can see why.

## Used air
GameState.foul keeps, per tile, which share of its air has been breathed. Spaces that touch, or that a pipe or hose joins, share it
evenly; a new tile brings fresh air; a space that is open to the outside at any moment is fresh again. air_info counts what is left.
So closing the lower roof before opening the old one keeps the used air in, and fails.

## Proven in tests/test_well_patrols.gd and tests/test_barrel_patrols.gd (minutes: evening + gap)
Well, from the vent of night 4 unless stated:
- pull the vent's mouth and dig two tiles 0 + 10; dig that room in the evening, then pull 8 + 2
- from the clay room: open the clay and close it again 0 + 10; air it through a two-tile pipe and pull that 0 + 8
- from the dip: clay in front in the evening, take it out in the gap 8 + 2
- an untouched well does not fit (37 minutes), so fresh_night(5) gives a small clay room: from there a vent 27 + 10, or a bigger room 20 + 10
- **needs no change:** a room big enough for both patrols, 22 + 0 from the big room of night 4

Barrel, from the tall room of night 3 unless stated:
- open the room and close it lower down 0 + 10; the same over the tap 0 + 10
- two rooms: a hose for new air, then a lower roof 0 + 10
- a low room and a hose in the evening, then pull the hose 20 + 2
- untouched barrel: the corner and a hose, then pull it 29 + 2; the tall room, new air by hose, a lower roof 30 + 13

What fails unchanged: the vent stands bare in the grass; the big room and the clay room have a minute of air left; the dip behind clay
runs out of air; an open dip does not outlast the four pots. In the barrel a wall or a hose stands out of the low wine.
Not enough in the gap: only pulling the pipe, pulling and one tile, boards for clay, leaving the clay out, three more tiles on used air.
A scripted hunt over simple hideouts found none that beats both patrols unchanged: 486 tried in the well by the test (2324 in the full
hunt), 317 rooms from an untouched barrel. It is a hunt, not a proof.

## In the game
"They are coming back" after the first patrol, then a card about what it left behind. Undo and "Restart gap" go back to the start of
the gap. Caught by the second: "Try the gap again" or "The whole night again"; the menu has "Start this night from the evening" too.
The check list shows both patrols: the current one lit, the other dimmed, past checks ticked.

## Contract
    GameState.visit: int                                    # 0 for the first patrol of a night, 1 for the second. Saved like the rest.
    Place.visit_count(night) -> int                         # 1 for all existing nights
    Place.night_info(night, visit := 0) -> Dictionary       # as before, for that patrol. minutes is the evening, or the gap for visit 1.
                                                            # New: patrols: Array[Dictionary] {title, checks, stay (if known), minutes}, all patrols of the night
    Place.next_visit(s) -> GameState                        # the place as this patrol left it, visit + 1, the gap's minutes. Null after the last patrol of
                                                            # the night. Only meaningful when run_search(s) did not find the player
    Place.next_night(s)                                     # visit back to 0
    Place.fresh_night(night)                                # always visit 0

    GameState.foul: Dictionary                              # tile index -> share of its air breathed, 0..1. Saved
    PlaceView.air_words(s, info) -> String                  # the words beside the air; has a default
    Frames in the well: poses "yard" and "cut", keys check, bushes (what still stands) and roams

Saves stay version 2. <id>.evening is saved beside .now and .start. A missing visit is 0, a missing evening is the start of the night.
A place that was finished before it got a new last night opens on that night, with the hideout. Proven in tests/test_saves.gd.
