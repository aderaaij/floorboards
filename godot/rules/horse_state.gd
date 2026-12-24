class_name HorseState
extends GameState
## One moment of a night in the wooden horse. Immutable, like GameState. z is always 0; the horse looks to the right.

enum Tile { HULL, OPEN, STONE, STRAW, BRACE }

var width: int = 0
var height: int = 0
var head: bool = true ## False once it was sawn off.
var tail: int = 0 ## How many columns were sawn off at the tail.
var hatch: Array[int] = [] ## Columns, in the floor of the belly.
var seat: Array[Vector3i] = [] ## The two tiles the player fills. `player` is the first: the left one, or the lower one.


func idx(p: Vector3i) -> int:
	return p.y * width + p.x


func pos(i: int) -> Vector3i:
	@warning_ignore("integer_division")
	return Vector3i(i % width, i / width, 0)


func tile(p: Vector3i) -> int:
	return grid[p.y * width + p.x]


func inside(p: Vector3i) -> bool:
	return p.x >= 0 and p.x < width and p.y >= 0 and p.y < height and p.z == 0


## Building is done with the hatch open and all night to walk round it, so nothing in the horse is out of reach.
func in_reach(p: Vector3i) -> bool:
	return inside(p) and tile(p) != Tile.HULL


## Upright, and not lying down.
func upright() -> bool:
	return seat[1].y < seat[0].y


func copy() -> GameState:
	var s := HorseState.new()
	s.night = night
	s.visit = visit
	s.minutes_left = minutes_left
	s.minutes_total = minutes_total
	s.depth = depth
	s.grid = grid.duplicate()
	s.player = player
	s.foul = foul.duplicate()
	s.spoil = spoil
	s.bushes = bushes.duplicate()
	s.well = well
	s.width = width
	s.height = height
	s.head = head
	s.tail = tail
	s.hatch = hatch.duplicate()
	s.seat = seat.duplicate()
	return s
