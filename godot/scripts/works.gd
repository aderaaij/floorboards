class_name Works
extends RefCounted
## What the player builds inside the earth, and the lining of the well: boards, clay and pipe.

const WOOD := Color("b39f80")
const WOOD_DARK := Color("64584a")
const CLAY := Color("8f6d68")
const CLAY_LIGHT := Color("ab8b86")
const PIPE := Color("a9c0c5")
const PIPE_DARK := Color("50646c")
const STONE := Color("6f7f8c")

const SIDES: Array[Vector3i] = [Vector3i(0, -1, 0), Vector3i(0, 1, 0), Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]


static func to_world(d: Vector3i) -> Vector3:
	return Vector3(d.x, -d.y, -d.z)


static func build(s: GameState, cut: PackedInt32Array) -> ArrayMesh:
	var kit := MeshKit.new()
	for z in s.depth:
		for y in range(Sim.SURFACE, Sim.H):
			for x in Sim.W:
				var p := Vector3i(x, y, z)
				var t := s.tile(p)
				if t < Sim.Tile.BOARDS:
					continue
				# a pipe mouth in the lawn shows above ground whatever the cut
				if z < cut[y * Sim.W + x]:
					continue
				match t:
					Sim.Tile.BOARDS:
						boards(kit, MeshKit.at(p), upright(s, p), x * 31 + y * 7 + z)
					Sim.Tile.CLAY:
						clay(kit, MeshKit.at(p), x * 31 + y * 7 + z)
					Sim.Tile.PIPE:
						pipe(kit, MeshKit.at(p), links(s, p), y == Sim.SURFACE)
	_lining(kit, s, cut)
	return kit.mesh()


## Boards stand across a level tunnel and lie across a shaft.
static func upright(s: GameState, p: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]:
		if s.inside(p + d) and s.tile(p + d) == Sim.Tile.OPEN:
			return true
	return false


static func boards(kit: MeshKit, at: Vector3, stand: bool, seed_: int) -> void:
	var b := Basis.IDENTITY if stand else Basis(Vector3.BACK, PI / 2)
	for row in 4:
		for side in 4:
			if row > 0 and row < 3 and side > 0 and side < 3:
				continue
			var tone := 0.72 + 0.28 * MeshKit.rnd(seed_, row, side)
			var long := 0.93 + 0.06 * MeshKit.rnd(seed_, side, row + 9)
			kit.box(Transform3D(b, at + b * Vector3(-0.363 + side * 0.242, (MeshKit.rnd(seed_, row + 3, side) - 0.5) * 0.03, 0.363 - row * 0.242)),
				Vector3(0.222, long, 0.222), WOOD * tone, 0.025, seed_ + row * 4 + side)
	for bar_y: float in [-0.24, 0.24]:
		kit.box(Transform3D(b, at + b * Vector3(0, bar_y, 0.49)), Vector3(0.95, 0.11, 0.05), WOOD_DARK, 0.015, seed_)
		for n in 4:
			kit.box(Transform3D(b, at + b * Vector3(-0.363 + n * 0.242, bar_y, 0.52)), Vector3(0.035, 0.035, 0.02), PIPE)


static func clay(kit: MeshKit, at: Vector3, seed_: int) -> void:
	# a packed lump: a ball pushed out into the corners of its tile
	var t := Transform3D(Basis.IDENTITY, at)
	var first := kit.verts.size()
	kit.ball(t, Vector3.ONE, 8, 10, CLAY, 0.1, seed_)
	for i in range(first, kit.verts.size()):
		var v := kit.verts[i] - at
		var big := maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))
		kit.verts[i] = at + v.lerp(v / big, 0.72) * 0.5
	for i in range(first, kit.verts.size(), 3):
		var n := (kit.verts[i + 2] - kit.verts[i]).cross(kit.verts[i + 1] - kit.verts[i]).normalized()
		for k in 3:
			kit.normals[i + k] = n
	# thumb marks on the front
	for i in 5:
		var c := at + Vector3(-0.24 + (i % 2) * 0.42 + MeshKit.rnd(seed_, i) * 0.1, 0.27 - (i / 2) * 0.27, 0.5)
		kit.ball(Transform3D(Basis.IDENTITY, c), Vector3(0.095, 0.075, 0.03), 4, 7, CLAY_LIGHT if i % 2 else CLAY * 0.72, 0.1, seed_ + i)


static func links(s: GameState, p: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for d in SIDES:
		var q := p + d
		if not s.inside(q):
			continue
		var t := s.tile(q)
		if t == Sim.Tile.PIPE or t == Sim.Tile.OPEN or t == Sim.Tile.BOARDS or (t == Sim.Tile.SKY and d.y == -1):
			out.append(d)
	return out


static func pipe(kit: MeshKit, at: Vector3, to: Array[Vector3i], mouth: bool) -> void:
	var ways := to.duplicate()
	if ways.is_empty():
		ways = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0)]
	elif ways.size() == 1:
		ways.append(-ways[0]) # a loose end runs on into the dirt
	if ways.size() != 2 or ways[0] != -ways[1]:
		kit.ball(Transform3D(Basis.IDENTITY, at), Vector3.ONE * 0.18, 8, 12, PIPE)
	for d: Vector3i in ways:
		var v := to_world(d)
		var top := mouth and d.y == -1
		var reach := 0.82 if top else 0.52
		kit.bar(at, at + v * reach, 0.165, 0.165, 10, PIPE)
		kit.bar(at + v * (reach - 0.2), at + v * (reach - 0.06), 0.225, 0.225, 10, PIPE_DARK)
		if top or d in to:
			kit.bar(at + v * reach, at + v * (reach + 0.012), 0.12, 0.12, 10, Color("121a20"))


## Rough stones set around the old shaft, wherever nothing has been dug through it.
static func _lining(kit: MeshKit, s: GameState, cut: PackedInt32Array) -> void:
	for y in range(Sim.SURFACE, Sim.SURFACE + 5):
		var p := Vector3i(s.well.x, y, s.well.y)
		if cut[y * Sim.W + p.x] > p.z:
			continue
		for d: Vector3i in [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1)]:
			var q := p + d
			var t := s.tile(q)
			if t != Sim.Tile.DIRT and t != Sim.Tile.STONE:
				continue
			for k in 2:
				var v := to_world(d)
				var tone := 0.62 + 0.38 * MeshKit.rnd(y, k, d.x + d.z * 3)
				var at := MeshKit.at(p) + v * 0.53 + Vector3(0, 0.25 - k * 0.5, 0)
				var wide := 0.98 if d.x else 0.86
				var turn := Basis.IDENTITY if d.z else Basis(Vector3.UP, PI / 2)
				kit.box(Transform3D(turn, at), Vector3(wide, 0.43, 0.24), STONE * tone, 0.09, y * 5 + k + d.x * 40 + d.z * 90)
	# iron rungs
	for y in range(Sim.SURFACE, Sim.SURFACE + 5):
		if cut[y * Sim.W + s.well.x] <= s.well.y and s.tile(Vector3i(s.well.x, y, s.well.y + 1)) != Sim.Tile.OPEN if s.depth > s.well.y + 1 else true:
			var at := MeshKit.at(Vector3i(s.well.x, y, s.well.y))
			for k in 2:
				kit.bar(at + Vector3(-0.2, 0.2 - k * 0.5, -0.36), at + Vector3(0.2, 0.2 - k * 0.5, -0.36), 0.022, 0.022, 5, Color("28323a"))
