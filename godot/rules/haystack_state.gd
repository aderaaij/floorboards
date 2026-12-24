class_name HaystackState
extends GameState
## One moment of a night in the haystack. Immutable, like GameState. z is always 0. The grid has one empty tile all round
## the stack, for walking, and the ground in its last row.

enum Tile { OPEN, HAY, BOARD, GROUND }

var width: int = 0
var height: int = 0
var loose: PackedByteArray = PackedByteArray() ## 1 where the hay was pulled out and stuffed back, or fell.
var stack: PackedByteArray = PackedByteArray() ## 1 where the stack belongs, whatever is there now. A cart takes it away.
var combed: PackedByteArray = PackedByteArray() ## 1 where an outside tile was tidied up.
var marks: PackedByteArray = PackedByteArray() ## 0..255: how disturbed an outside tile looks. HaystackSenses keeps it.
var holes: Array[Dictionary] = [] ## Stab holes that remain: {from: Vector3i, dir: Vector3i, length: int}.
var carried: int = 0 ## Hay in the player's arms, in tiles.
var seat: Array[Vector3i] = [] ## The two tiles the player fills. `player` is the lower left one.
var outside: bool = true ## The player stands beside the stack.


func idx(p: Vector3i) -> int:
	return p.y * width + p.x


func pos(i: int) -> Vector3i:
	@warning_ignore("integer_division")
	return Vector3i(i % width, i / width, 0)


func tile(p: Vector3i) -> int:
	return grid[p.y * width + p.x]


func inside(p: Vector3i) -> bool:
	return p.x >= 0 and p.x < width and p.y >= 0 and p.y < height and p.z == 0


## The last row above the ground.
func foot() -> int:
	return height - 2


## The player can push through loose hay and past their own boards, not through packed hay.
func can_pass(i: int) -> bool:
	return grid[i] == Tile.OPEN or grid[i] == Tile.BOARD or (grid[i] == Tile.HAY and loose[i] == 1)


## Can the player get to p, which must be inside?
func in_reach(p: Vector3i) -> bool:
	return reach()[idx(p)] == 1


## 1 for every tile the player can get to.
func reach() -> PackedByteArray:
	if _reach.is_empty() or _reach_from != player or _reach_grid != grid:
		_reach_from = player
		_reach_grid = grid
		_find_reach()
	return _reach


func _find_reach() -> void:
	_reach = PackedByteArray()
	_reach.resize(grid.size())
	var queue := PackedInt32Array([idx(player)])
	_reach[queue[0]] = 1
	while not queue.is_empty():
		var i := queue[-1]
		queue.resize(queue.size() - 1)
		for n in beside(i):
			if _reach[n] == 0 and can_pass(n):
				_reach[n] = 1
				queue.append(n)


## The tiles next to this one.
func beside(i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if i >= width:
		out.append(i - width)
	if i % width > 0:
		out.append(i - 1)
	if i % width < width - 1:
		out.append(i + 1)
	if i + width < grid.size():
		out.append(i + width)
	return out


func copy() -> GameState:
	var s := HaystackState.new()
	s.night = night
	s.visit = visit
	s.minutes_left = minutes_left
	s.minutes_total = minutes_total
	s.depth = depth
	s.grid = grid.duplicate()
	s.player = player
	s.spoil = spoil
	s.bushes = bushes.duplicate()
	s.well = well
	s.foul = foul.duplicate()
	s.width = width
	s.height = height
	s.loose = loose.duplicate()
	s.stack = stack.duplicate()
	s.combed = combed.duplicate()
	s.marks = marks.duplicate()
	s.holes = holes.duplicate()
	s.carried = carried
	s.seat = seat.duplicate()
	s.outside = outside
	return s
