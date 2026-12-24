class_name BarrelState
extends GameState
## One moment of a night in the barrel. Immutable, like GameState. z is always 0; row 0 is under the lid.

enum Tile { STAVE, OPEN, WALL }

## Wine is counted in whole units, so none is ever lost to rounding. A tile holds this many.
const UNIT := 2520
## A film of wine up to this many units counts as dry.
const DAMP := 50

var width: int = 0
var height: int = 0
var hoses: PackedByteArray = PackedByteArray() ## 1 where there is a hose. It may share a tile with a wall.
var wine: PackedFloat32Array = PackedFloat32Array() ## 0..1 per tile, already settled. Always a whole number of units.
var hatch: Array[int] = [] ## Columns.
var tap: Vector3i = Vector3i.ZERO ## The tile inside, right behind the tap.
var seat: Array[Vector3i] = [] ## The tiles the player fills. `player` is the lower left one.


func idx(p: Vector3i) -> int:
	return p.y * width + p.x


func pos(i: int) -> Vector3i:
	@warning_ignore("integer_division")
	return Vector3i(i % width, i / width, 0)


func tile(p: Vector3i) -> int:
	return grid[p.y * width + p.x]


func inside(p: Vector3i) -> bool:
	return p.x >= 0 and p.x < width and p.y >= 0 and p.y < height and p.z == 0


## The player can pass their own walls and swim, so nothing but the staves stops them.
func in_reach(p: Vector3i) -> bool:
	return inside(p) and tile(p) != Tile.STAVE


func units(i: int) -> int:
	return roundi(wine[i] * UNIT)


func is_wet(p: Vector3i) -> bool:
	return units(idx(p)) > DAMP


## All the wine in the barrel, in units.
func total_units() -> int:
	var sum := 0
	for i in wine.size():
		sum += units(i)
	return sum


## Standing in the open hatch, with the legs in the barrel.
func at_hatch() -> bool:
	return player.y == 0 and seat.size() == 1


## Every hose as the tiles it runs through, from one end to the other.
func hose_lines() -> Array[PackedInt32Array]:
	var lines: Array[PackedInt32Array] = []
	if not hoses.has(1):
		return lines
	var seen := PackedByteArray()
	seen.resize(hoses.size())
	for start in hoses.size():
		if hoses[start] == 0 or seen[start] or hose_neighbours(start).size() > 1:
			continue
		var line := PackedInt32Array([start])
		seen[start] = 1
		var i := start
		while i >= 0:
			var next := -1
			for n in hose_neighbours(i):
				if seen[n] == 0:
					next = n
			if next >= 0:
				seen[next] = 1
				line.append(next)
			i = next
		lines.append(line)
	return lines


func hose_neighbours(i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if i >= width and hoses[i - width]:
		out.append(i - width)
	if i % width > 0 and hoses[i - 1]:
		out.append(i - 1)
	if i % width < width - 1 and hoses[i + 1]:
		out.append(i + 1)
	if i + width < hoses.size() and hoses[i + width]:
		out.append(i + width)
	return out


func copy() -> GameState:
	var s := BarrelState.new()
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
	s.hoses = hoses.duplicate()
	s.wine = wine.duplicate()
	s.hatch = hatch.duplicate()
	s.tap = tap
	s.seat = seat.duplicate()
	return s
