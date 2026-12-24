class_name GameState
extends RefCounted
## One moment of a night. Treat it as immutable: Sim.apply returns a new one, so undo is a stack of these.

var night: int = 1
var visit: int = 0 ## Which patrol of the night is next: 0 for the first.
var minutes_left: float = 0.0
var minutes_total: float = 0.0
var depth: int = 5
var grid: PackedByteArray = PackedByteArray()
var player: Vector3i = Vector3i.ZERO
var foul: Dictionary = {} ## Tile to the share of its air that is breathed already, 0..1. Only between two patrols of one night.
var spoil: int = 0 ## The heap of dirt beside the well, in tiles.
var bushes: Array[Vector2i] = [] ## (x, z) on the surface.
var well: Vector2i = Vector2i.ZERO ## (x, z)

# What the player can reach, kept because Sim.check runs for the tile under the mouse in every frame.
var _reach: PackedByteArray = PackedByteArray()
var _reach_grid: PackedByteArray = PackedByteArray()
var _reach_from: Vector3i = Vector3i(-1, -1, -1)


func idx(p: Vector3i) -> int:
	return (p.z * Sim.H + p.y) * Sim.W + p.x


## The Sim.Tile at p, which must be inside.
func tile(p: Vector3i) -> int:
	return grid[(p.z * Sim.H + p.y) * Sim.W + p.x]


func inside(p: Vector3i) -> bool:
	return p.x >= 0 and p.x < Sim.W and p.y >= 0 and p.y < Sim.H and p.z >= 0 and p.z < depth


## Can the player get to p, which must be inside, walking through their own boards and clay?
func in_reach(p: Vector3i) -> bool:
	if _reach_from != player or _reach_grid != grid:
		_reach_from = player
		_reach_grid = grid.duplicate()
		_find_reach()
	return _reach[idx(p)] == 1


func _find_reach() -> void:
	_reach = PackedByteArray()
	_reach.resize(grid.size())
	_reach[idx(player)] = 1
	var queue: Array[Vector3i] = [player]
	while not queue.is_empty():
		var p: Vector3i = queue.pop_back()
		for d in Senses.NEIGHBOURS:
			var q := p + d
			if not inside(q):
				continue
			var i := idx(q)
			var t := grid[i]
			if _reach[i] == 0 and (t == Sim.Tile.OPEN or t == Sim.Tile.BOARDS or t == Sim.Tile.CLAY):
				_reach[i] = 1
				queue.append(q)


func copy() -> GameState:
	var s := GameState.new()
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
	return s
