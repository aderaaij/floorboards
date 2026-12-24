class_name HorseRide
extends RefCounted
## How things move and weigh in the horse. Static functions over a HorseState; the ones that change it say so.

const T := HorseState.Tile
## Sliding or falling this many tiles is heard, when it ends against something hard.
const LOUD := 2
## The horse is this much heavier in front, as long as it has its head.
const HEAD := 3


## Everything loose falls straight down. Changes s. The player holds nothing up here: false when something would land on them.
static func settle(s: HorseState) -> bool:
	for y in range(s.height - 2, -1, -1):
		for x in s.width:
			var i := y * s.width + x
			var t := s.grid[i]
			if t != T.STONE and t != T.STRAW:
				continue
			while s.grid[i + s.width] == T.OPEN:
				s.grid[i + s.width] = t
				s.grid[i] = T.OPEN
				i += s.width
	for p in s.seat:
		if s.tile(p) != T.OPEN:
			return false
	return true


## Is there something under the player?
static func rests(s: HorseState) -> bool:
	return s.tile(s.seat[0] + Vector3i(0, 1, 0)) != T.OPEN or (not s.upright() and s.tile(s.seat[1] + Vector3i(0, 1, 0)) != T.OPEN)


## How much too heavy the horse is in front, or at the tail when it is below 0. A stone weighs as much as the player, and
## everything weighs more the further it is from the middle.
static func lean(s: HorseState) -> int:
	var sum := HEAD if s.head else 0
	for i in s.grid.size():
		if s.grid[i] == T.STONE:
			sum += 2 * (i % s.width) - 11
	return sum + s.seat[0].x + s.seat[1].x - 11


## What somebody on its back adds to that.
static func rider(column: int) -> int:
	return 2 * (2 * column - 11)


static func is_hard(t: int) -> bool:
	return t == T.HULL or t == T.STONE or t == T.BRACE


## Lets everything loose slide to the tail (dir -1) or to the chest (1), one tile at a time. Changes s. ids: what lies in each
## tile, kept in step. {steps: how it looked after each step, as {grid, ids, seat}; noise: Vector3i or null, the first thing
## that was heard; from: Vector3i, where that began; you: it was the player; hurt: a stone ran into the player;
## near: how far the furthest quiet one slid onto something hard}. tell: false leaves the steps empty.
static func tilt(s: HorseState, dir: int, ids: PackedInt32Array, tell := true) -> Dictionary:
	var w := s.width
	var size := s.grid.size()
	var moved := PackedInt32Array()
	moved.resize(size)
	var fell := PackedByteArray() # 1 when the last step was down
	fell.resize(size)
	var began := PackedInt32Array(range(size))
	var steps: Array[Dictionary] = []
	var you_moved := 0
	var you_fell := false
	var you_from := s.seat[0]
	var order := PackedInt32Array()
	for y in range(s.height - 1, -1, -1):
		for k in w:
			order.append(y * w + (k if dir < 0 else w - 1 - k))
	var busy := true
	while busy:
		busy = false
		var you_done := false
		for i in order:
			if s.grid[i] == T.HULL or s.grid[i] == T.BRACE:
				continue
			var a := s.idx(s.seat[0])
			var b := s.idx(s.seat[1])
			if i == a or i == b:
				if you_done:
					continue
				you_done = true
				var by := _you_step(s, a, b, dir)
				if by == 0:
					continue
				var step := Vector3i(0, 1, 0) if by == w else Vector3i(dir, 0, 0)
				s.seat = [s.seat[0] + step, s.seat[1] + step]
				s.player = s.seat[0]
				you_moved += 1
				you_fell = by == w
				busy = true
			elif s.grid[i] == T.STONE or s.grid[i] == T.STRAW:
				var by := w if _free(s, i + w, a, b) else dir if _free(s, i + dir, a, b) else 0
				if by == 0:
					continue
				var to := i + by
				s.grid[to] = s.grid[i]
				s.grid[i] = T.OPEN
				ids[to] = ids[i]
				ids[i] = -1
				moved[to] = moved[i] + 1
				moved[i] = 0
				fell[to] = 1 if by == w else 0
				began[to] = began[i]
				busy = true
		if busy and tell:
			steps.append({"grid": s.grid.duplicate(), "ids": ids.duplicate(), "seat": s.seat.duplicate()})
	var out := {"steps": steps, "noise": null, "from": Vector3i.ZERO, "you": false, "hurt": false, "near": 0}
	for i in size:
		if s.grid[i] != T.STONE or moved[i] == 0:
			continue
		var on := s.pos(i + (w if fell[i] else dir))
		var you := s.seat.has(on)
		if s.tile(on) == T.STRAW:
			continue
		if moved[i] < LOUD:
			out.near = maxi(out.near, moved[i])
		elif out.noise == null:
			out.noise = s.pos(i)
			out.from = s.pos(began[i])
			out.hurt = you
	if out.noise == null and you_moved > 0 and not _soft_for_you(s, dir, you_fell):
		if you_moved < LOUD:
			out.near = maxi(out.near, you_moved)
		else:
			out.noise = s.seat[0]
			out.from = you_from
			out.you = true
	return out


static func _free(s: HorseState, i: int, a: int, b: int) -> bool:
	return s.grid[i] == T.OPEN and i != a and i != b


static func _you_step(s: HorseState, a: int, b: int, dir: int) -> int:
	if s.upright():
		if s.grid[a + s.width] == T.OPEN:
			return s.width
		return dir if s.grid[a + dir] == T.OPEN and s.grid[b + dir] == T.OPEN else 0
	if s.grid[a + s.width] == T.OPEN and s.grid[b + s.width] == T.OPEN:
		return s.width
	return dir if s.grid[(a if dir < 0 else b) + dir] == T.OPEN else 0


static func _soft_for_you(s: HorseState, dir: int, fell: bool) -> bool:
	var down := Vector3i(0, 1, 0)
	var ahead := Vector3i(dir, 0, 0)
	if fell:
		return s.tile(s.seat[0] + down) == T.STRAW or (not s.upright() and s.tile(s.seat[1] + down) == T.STRAW)
	if s.upright():
		return s.tile(s.seat[0] + ahead) == T.STRAW or s.tile(s.seat[1] + ahead) == T.STRAW
	return s.tile((s.seat[0] if dir < 0 else s.seat[1]) + ahead) == T.STRAW


## What the lantern under the belly lights: for each column from the floor up to the first thing in its way, and over a leg
## from the leg up. That thing is not in the list, save the player.
static func light_from_below(s: HorseState, from: int, to: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in range(from, to + 1):
		for y in range(HorsePlace.FLOOR + (0 if s.tile(Vector3i(x, HorsePlace.FLOOR + 1, 0)) == T.HULL else 1), -1, -1):
			var p := Vector3i(x, y, 0)
			if s.tile(p) != T.OPEN:
				break
			out.append(p)
			if s.seat.has(p):
				break
	return out


## How far a spear gets: the tiles it goes through, and what stops it. {path, hit: the player, wood: something hard}.
static func throw_spear(s: HorseState, from: Vector3i, dir: Vector3i, reach: int) -> Dictionary:
	var path: Array[Vector3i] = []
	var left := reach
	var p := from
	while s.inside(p) and left > 0:
		if s.seat.has(p):
			path.append(p)
			return {"path": path, "hit": true, "wood": false}
		if is_hard(s.tile(p)):
			return {"path": path, "hit": false, "wood": true}
		path.append(p)
		left -= 2 if s.tile(p) == T.STRAW else 1
		p += dir
	return {"path": path, "hit": false, "wood": false}


## Everything in the head that can be seen through the mouth.
static func through_mouth(s: HorseState) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var queue: Array[Vector3i] = [HorsePlace.MOUTH]
	while not queue.is_empty():
		var p: Vector3i = queue.pop_back()
		if not s.inside(p) or p.y >= HorsePlace.NECK or out.has(p) or s.tile(p) != T.OPEN:
			continue
		out.append(p)
		if s.seat.has(p):
			continue
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			queue.append(p + d)
	return out


## The way from the player to the hatch, past straw but not past stones and braces. Empty when there is none.
static func way_out(s: HorseState) -> Array[Vector3i]:
	var came: Dictionary[Vector3i, Vector3i] = {}
	var queue: Array[Vector3i] = []
	for p in s.seat:
		came[p] = p
		queue.append(p)
	var at := 0
	while at < queue.size():
		var p := queue[at]
		at += 1
		if p.y == HorsePlace.FLOOR and s.hatch.has(p.x):
			var way: Array[Vector3i] = [p]
			while came[p] != p:
				p = came[p]
				way.append(p)
			way.reverse()
			return way
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			var q := p + d
			if s.inside(q) and not came.has(q) and (s.tile(q) == T.OPEN or s.tile(q) == T.STRAW):
				came[q] = p
				queue.append(q)
	return []
