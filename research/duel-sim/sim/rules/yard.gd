class_name Yard
extends RefCounted
## Where the well, the bushes and the stone are. All placed by hand.

const WELL := Vector2i(20, 2)
const BUSHES: Array[Vector2i] = [Vector2i(16, 1), Vector2i(26, 4), Vector2i(34, 0)]

## Stone, as boxes: the corner nearest the camera, then the size.
const STONE: Array[Array] = [
	# The well is lined with masonry down to row 9, and at its corners to the bottom. So the easy way out is low, where
	# a dip is hard to make, and a tunnel has to go straight for two tiles before it can turn.
	[Vector3i(19, 7, 1), Vector3i(3, 3, 3)],
	[Vector3i(19, 10, 1), Vector3i(1, 2, 1)], [Vector3i(21, 10, 1), Vector3i(1, 2, 1)],
	[Vector3i(19, 10, 3), Vector3i(1, 2, 1)], [Vector3i(21, 10, 3), Vector3i(1, 2, 1)],
	# West: a boulder in front guards the near bush. Go under it, or round the back.
	[Vector3i(17, 8, 0), Vector3i(2, 3, 3)], [Vector3i(17, 9, 3), Vector3i(1, 2, 1)],
	# East: a rib at the back guards the other bush. Go under it, or round the front.
	[Vector3i(25, 8, 3), Vector3i(1, 3, 2)], [Vector3i(24, 9, 4), Vector3i(1, 2, 1)],
	# A slab in front of the well: that way there is room for one layer only.
	[Vector3i(19, 10, 0), Vector3i(4, 3, 1)],
	# A shelf below the well: no easy deep dip. The one crack in it is at the back, at x 22, and a second slab lies under it.
	[Vector3i(17, 14, 0), Vector3i(9, 1, 4)], [Vector3i(17, 14, 4), Vector3i(5, 1, 1)], [Vector3i(23, 14, 4), Vector3i(3, 1, 1)],
	[Vector3i(18, 15, 0), Vector3i(6, 1, 5)],
	# Further out.
	[Vector3i(10, 12, 1), Vector3i(3, 2, 3)], [Vector3i(11, 14, 1), Vector3i(1, 1, 2)],
	[Vector3i(30, 13, 0), Vector3i(3, 2, 3)], [Vector3i(31, 12, 0), Vector3i(1, 1, 2)],
	[Vector3i(5, 9, 1), Vector3i(2, 1, 3)], [Vector3i(5, 10, 1), Vector3i(1, 1, 2)],
	[Vector3i(36, 10, 2), Vector3i(1, 3, 3)],
	[Vector3i(12, 18, 0), Vector3i(4, 1, 3)], [Vector3i(26, 18, 1), Vector3i(4, 2, 4)],
	[Vector3i(20, 19, 1), Vector3i(3, 1, 3)], [Vector3i(2, 16, 0), Vector3i(3, 2, 4)],
	[Vector3i(35, 17, 2), Vector3i(2, 2, 3)],
]

# The flat yard of the browser version. With depth 1 the rules must match it exactly.
const FLAT_WELL := Vector2i(20, 0)
const FLAT_BUSHES: Array[Vector2i] = [Vector2i(15, 0), Vector2i(28, 0), Vector2i(34, 0)]
const FLAT_STONE: Array[Rect2i] = [
	Rect2i(16, 8, 3, 3), Rect2i(17, 14, 9, 1), Rect2i(18, 15, 6, 1), Rect2i(25, 8, 1, 3), Rect2i(26, 9, 1, 1),
	Rect2i(10, 12, 3, 2), Rect2i(11, 14, 1, 1), Rect2i(30, 13, 3, 2), Rect2i(31, 12, 1, 1), Rect2i(5, 9, 2, 1),
	Rect2i(5, 10, 1, 1), Rect2i(36, 10, 1, 3), Rect2i(12, 18, 4, 1), Rect2i(26, 18, 4, 2), Rect2i(20, 19, 3, 1),
	Rect2i(2, 16, 3, 2), Rect2i(35, 17, 2, 2),
]


static func lay_out(s: GameState) -> void:
	s.grid.resize(Sim.W * Sim.H * s.depth)
	s.grid.fill(Sim.Tile.DIRT)
	for z in s.depth:
		for y in Sim.SURFACE:
			for x in Sim.W:
				s.grid[s.idx(Vector3i(x, y, z))] = Sim.Tile.SKY
	if s.depth == 1:
		s.well = FLAT_WELL
		s.bushes = FLAT_BUSHES.duplicate()
		for r in FLAT_STONE:
			_stone(s, Vector3i(r.position.x, r.position.y, 0), Vector3i(r.size.x, r.size.y, 1))
	else:
		s.well = WELL
		s.bushes = BUSHES.duplicate()
		for box in STONE:
			_stone(s, box[0], box[1])
	for y in range(Sim.SURFACE, Sim.WELL_BOTTOM + 1):
		s.grid[s.idx(Vector3i(s.well.x, y, s.well.y))] = Sim.Tile.OPEN


static func _stone(s: GameState, corner: Vector3i, size: Vector3i) -> void:
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var p := corner + Vector3i(x, y, z)
				if s.inside(p):
					s.grid[s.idx(p)] = Sim.Tile.STONE
