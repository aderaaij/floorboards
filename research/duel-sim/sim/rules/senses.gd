class_name Senses
extends RefCounted
## What the soldier can see, and what air the player has. Static functions over the grid.

const LANTERN_RANGE := 6

const W := Sim.W
const H := Sim.H
const LAYER := W * H

const UP := Vector3i(0, -1, 0)
const DOWN := Vector3i(0, 1, 0)
const NEIGHBOURS: Array[Vector3i] = [
	UP, Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), DOWN,
]


static func pos_of(i: int) -> Vector3i:
	@warning_ignore("integer_division")
	return Vector3i(i % W, (i % LAYER) / W, i / LAYER)


## True when nothing solid touches the straight line between the centres of two tiles, within reach of the lantern.
## The tiles on the line, both ends included, are added to `line`.
static func sight_line(grid: PackedByteArray, depth: int, a: Vector3i, b: Vector3i, line: Array[Vector3i],
		reach: int = LANTERN_RANGE) -> bool:
	var d := b - a
	if d.length_squared() > reach * reach:
		return false
	var n := d.abs()
	var dir := d.sign()
	# The line enters its next tile along x at (1 + 2 * ix) / (2 * n.x) of the way, and so on. Times the common
	# denominator that stays in whole numbers, so exact corners are really exact.
	var m := Vector3i(maxi(n.x, 1), maxi(n.y, 1), maxi(n.z, 1))
	var step := Vector3i(m.y * m.z, m.x * m.z, m.x * m.y)
	const NEVER := 1 << 40
	var tx := step.x if n.x > 0 else NEVER
	var ty := step.y if n.y > 0 else NEVER
	var tz := step.z if n.z > 0 else NEVER
	var p := a
	line.append(p)
	while p != b:
		var t := mini(tx, mini(ty, tz))
		var to := p
		var axes := 0
		if tx == t:
			to.x += dir.x
			tx += 2 * step.x
			axes += 1
		if ty == t:
			to.y += dir.y
			ty += 2 * step.y
			axes += 1
		if tz == t:
			to.z += dir.z
			tz += 2 * step.z
			axes += 1
		if not _clear(grid, depth, to):
			return false
		# Exactly through an edge or a corner: he can lean past it if the tiles beside it leave a way round.
		if axes > 1 and not _way_round(grid, depth, p, to):
			return false
		p = to
		line.append(p)
	return true


static func _clear(grid: PackedByteArray, depth: int, p: Vector3i) -> bool:
	if p.x < 0 or p.x >= W or p.y < 0 or p.y >= H or p.z < 0 or p.z >= depth:
		return false
	return grid[(p.z * H + p.y) * W + p.x] <= Sim.Tile.OPEN # sky or open


## Can you get from p to a diagonal neighbour one axis at a time, through clear tiles?
static func _way_round(grid: PackedByteArray, depth: int, p: Vector3i, to: Vector3i) -> bool:
	if p == to:
		return true
	for axis in 3:
		if p[axis] == to[axis]:
			continue
		var q := p
		q[axis] = to[axis]
		if _clear(grid, depth, q) and _way_round(grid, depth, q, to):
			return true
	return false


## Everything he can see from here, as grid indices in order.
static func visible_from(grid: PackedByteArray, depth: int, eye: Vector3i, reach: int = LANTERN_RANGE) -> PackedInt32Array:
	var out := PackedInt32Array()
	var line: Array[Vector3i] = []
	for z in range(maxi(0, eye.z - reach), mini(depth, eye.z + reach + 1)):
		for y in range(maxi(0, eye.y - reach), mini(H, eye.y + reach + 1)):
			var row := (z * H + y) * W
			for x in range(maxi(0, eye.x - reach), mini(W, eye.x + reach + 1)):
				if grid[row + x] > Sim.Tile.OPEN:
					continue
				line.clear()
				if sight_line(grid, depth, eye, Vector3i(x, y, z), line, reach):
					out.append(row + x)
	return out


## From the rim he looks straight down the shaft and nowhere else.
static func visible_from_rim(grid: PackedByteArray, well: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(Sim.SURFACE, Sim.SURFACE + LANTERN_RANGE):
		var i := (well.y * H + y) * W + well.x
		if grid[i] != Sim.Tile.OPEN:
			break
		out.append(i)
	return out


## The lowest row he can climb to: straight down until something stops him.
static func shaft_bottom(grid: PackedByteArray, well: Vector2i) -> int:
	var y := Sim.SURFACE
	while y + 1 < H and grid[(well.y * H + y + 1) * W + well.x] == Sim.Tile.OPEN:
		y += 1
	return y


static func carries(t: int) -> bool:
	return t == Sim.Tile.OPEN or t == Sim.Tile.PIPE or t == Sim.Tile.BOARDS


## The air the player shares: does it reach the surface, how many open tiles hold it, and how many tiles' worth is breathed?
static func air_space(s: GameState) -> Dictionary:
	var space := space_at(s, s.idx(s.player))
	var foul := 0.0
	if not s.foul.is_empty():
		for i: int in space.open:
			foul += s.foul.get(i, 0.0)
	return {"vented": space.vented, "tiles": space.open.size(), "foul": foul}


## Used air spreads evenly through the space it is in, and is gone once that space reaches the surface.
static func mix_air(s: GameState) -> void:
	if s.foul.is_empty():
		return
	var mixed := {}
	var done := {}
	for i: int in s.foul:
		if done.has(i) or i < 0 or i >= s.grid.size() or s.grid[i] != Sim.Tile.OPEN:
			continue
		var space := space_at(s, i)
		var sum := 0.0
		for k: int in space.open:
			done[k] = true
			sum += s.foul.get(k, 0.0)
		if not space.vented and sum > 0.0:
			for k: int in space.open:
				mixed[k] = sum / space.open.size()
	s.foul = mixed


## Everything that shares its air with this tile: {vented, open: the open tiles}.
static func space_at(s: GameState, start: int) -> Dictionary:
	var grid := s.grid
	var seen := PackedByteArray()
	seen.resize(grid.size())
	seen[start] = 1
	var queue := PackedInt32Array([start])
	var at := 0
	var open := PackedInt32Array()
	var vented := false
	while at < queue.size():
		var i := queue[at]
		at += 1
		if grid[i] == Sim.Tile.OPEN:
			open.append(i)
		var p := pos_of(i)
		if p.y == Sim.SURFACE:
			vented = true
		for d in NEIGHBOURS:
			var q := p + d
			if not s.inside(q):
				continue
			var n := s.idx(q)
			if seen[n] == 0 and carries(grid[n]):
				seen[n] = 1
				queue.append(n)
	return {"vented": vented, "open": open}
