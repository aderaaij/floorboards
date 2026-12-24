class_name BarrelSenses
extends RefCounted
## What he can see through the hatch, and what air the player has. Static functions over a BarrelState.

const SIDES: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]


## {vented, tiles, minutes}. Air is every space above the wine that is joined to the player's, through dry hoses too.
static func air(s: BarrelState) -> Dictionary:
	var found := space_at(s, s.idx(s.player))
	var tiles := float(found.units) / BarrelState.UNIT
	if found.vented:
		return {"vented": true, "tiles": roundi(tiles), "minutes": INF}
	return {"vented": false, "tiles": roundi(tiles), "minutes": (tiles - found.foul) * BarrelPlace.AIR_PER_TILE}


## Used air spreads evenly through the space it is in, and is gone once that space is joined to the hatch.
static func mix_air(s: BarrelState) -> void:
	if s.foul.is_empty():
		return
	var mixed := {}
	var done := {}
	for i: int in s.foul:
		if done.has(i) or i < 0 or i >= s.grid.size() or not _airy(s, i):
			continue
		var space := space_at(s, i)
		for k: int in space.tiles:
			done[k] = true
			if not space.vented and space.foul > 0.0:
				mixed[k] = space.foul * BarrelState.UNIT / space.units
	s.foul = mixed


## Everything that shares its air with tile `start`: {vented, tiles, units: the room for air in them, foul: how many tiles'
## worth of it is breathed}.
static func space_at(s: BarrelState, start: int) -> Dictionary:
	var seen := PackedByteArray()
	seen.resize(s.grid.size())
	var queue := PackedInt32Array([start])
	seen[queue[0]] = 1
	var lines: Array[PackedInt32Array] = s.hose_lines()
	var at := 0
	var space := 0
	var foul := 0.0
	var vented := s.at_hatch() and start == s.idx(s.player)
	while at < queue.size():
		var i := queue[at]
		at += 1
		space += BarrelState.UNIT - s.units(i)
		if not s.foul.is_empty():
			foul += s.foul.get(i, 0.0) * (1.0 - s.wine[i])
		var p := s.pos(i)
		if p.y == 0 and s.hatch.has(p.x):
			vented = true
		for d in SIDES:
			var q := p + d
			if not s.inside(q):
				continue
			var n := s.idx(q)
			if seen[n] == 0 and _airy(s, n) and not (d.y == 1 and s.units(i) > BarrelState.DAMP):
				seen[n] = 1
				queue.append(n)
		if s.hoses[i]:
			var n := breathes_to(s, lines, i)
			if n >= 0 and seen[n] == 0:
				seen[n] = 1
				queue.append(n)
	return {"vented": vented, "tiles": queue, "units": space, "foul": foul}


## The tile that air gets to through a hose that ends in tile i, or -1. Both ends must be open and dry.
static func breathes_to(s: BarrelState, lines: Array[PackedInt32Array], i: int) -> int:
	for line in lines:
		var a := line[0]
		var b := line[-1]
		if a == b or (i != a and i != b):
			continue
		for e: int in [a, b]:
			if e == s.idx(s.tap) or s.grid[e] != BarrelState.Tile.OPEN or s.units(e) > BarrelState.DAMP:
				return -1
		return b if i == a else a
	return -1


static func _airy(s: BarrelState, i: int) -> bool:
	return s.grid[i] == BarrelState.Tile.OPEN and s.units(i) < BarrelState.UNIT - BarrelState.DAMP


## What he sees when he leans in: every space above the wine that is joined to the hatch, nearest first. The top row beside
## the hatch is behind the lid, and he does not see it. Value: the tile it was seen from.
static func seen_from_hatch(s: BarrelState) -> Dictionary[int, int]:
	var from: Dictionary[int, int] = {}
	var queue := PackedInt32Array()
	for x in s.hatch:
		from[x] = -1
		queue.append(x)
	var at := 0
	while at < queue.size():
		var i := queue[at]
		at += 1
		var p := s.pos(i)
		for d in SIDES:
			var q := p + d
			if not s.inside(q) or q.y == 0 or (d.y == 1 and s.units(i) > BarrelState.DAMP):
				continue
			var n := s.idx(q)
			if not from.has(n) and _airy(s, n):
				from[n] = i
				queue.append(n)
	return from


## Walls that show above the wine, as {wall: the tile it was seen from}, nearest first.
static func bare_walls(s: BarrelState, seen: Dictionary[int, int]) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for i in seen:
		var p := s.pos(i)
		for d in SIDES:
			var q := p + d
			if not s.inside(q) or q.y == 0 or s.tile(q) != BarrelState.Tile.WALL:
				continue
			if d.y == 1 and s.units(i) > BarrelState.DAMP:
				continue
			if not out.has(s.idx(q)):
				out[s.idx(q)] = i
	return out
