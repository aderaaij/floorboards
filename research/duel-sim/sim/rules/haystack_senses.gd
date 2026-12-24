class_name HaystackSenses
extends RefCounted
## What the stack gives away: how it looks from outside, where the fork goes and what the dog smells. Pure functions.

const SIDES: Array[String] = ["left", "right", "above"]
const DIRS: Dictionary[String, Vector3i] = {
	"left": Vector3i(1, 0, 0), "right": Vector3i(-1, 0, 0), "above": Vector3i(0, 1, 0),
}

# How disturbed a tile looks, up to 255. Whatever is worse counts.
const MARK_HOLE := 50 # An old stab hole.
const MARK_HEAP := 40 # Hay from the player's arms at the foot of the stack, and as much again for every tile of it:
const MARK_HEAP_TILE := 20
const MARK_LOOSE := 100
const MARK_DENT := 120 # The end of a hole, and more for every tile it is deep.
const MARK_DEPTH := 20
const MARK_THIN := 240 # The hay sinks in over a hidden hollow, less for every tile of hay before it, up to THIN:
const MARK_THICKNESS := 30
const THIN := 3
const MARK_BARE := 255 # A board.

# What a tile takes from the scent.
const SCENT_OPEN := 0.5
const SCENT_LOOSE := 1.0
const SCENT_PACKED := 2.0


## Where a straight line into the stack begins: the tile outside the grid's edge, for column or row n.
static func edge(s: HaystackState, side: String, n: int) -> Vector3i:
	match side:
		"left":
			return Vector3i(0, n, 0)
		"right":
			return Vector3i(s.width - 1, n, 0)
	return Vector3i(n, 0, 0)


## The rows seen from a side, or the columns seen from above.
static func lines(s: HaystackState, side: String) -> int:
	return s.width if side == "above" else s.height - 1


## The first tile of hay or board on a line from outside: {at, dent, seen}. Dent is how many tiles are missing before it.
## Seen is true when the player is in plain sight on the way. At is null when the line meets no stack.
static func face(s: HaystackState, side: String, n: int) -> Dictionary:
	var p := edge(s, side, n)
	var d := DIRS[side]
	var dent := 0
	var seen := false
	while s.inside(p):
		var i := s.idx(p)
		if s.grid[i] == HaystackState.Tile.GROUND:
			break
		if s.grid[i] != HaystackState.Tile.OPEN:
			return {"at": p, "dent": dent, "seen": seen}
		dent += s.stack[i]
		seen = seen or s.seat.has(p)
		p += d
	return {"at": null, "dent": dent, "seen": seen}


## The side of the stack where the hay in the player's arms ends up: the nearest one.
static func heap_side(s: HaystackState) -> String:
	return "left" if s.player.x * 2 < s.width else "right"


## 1 for every tile that is in plain sight from some side: open, and with nothing but open tiles before it.
static func plain(s: HaystackState) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(s.grid.size())
	for side in SIDES:
		var step := s.idx(DIRS[side])
		for n in lines(s, side):
			var i := s.idx(edge(s, side, n))
			while s.grid[i] == HaystackState.Tile.OPEN:
				out[i] = 1
				if side != "above" and (i + step) % s.width == (0 if step > 0 else s.width - 1):
					break
				i += step
	return out


## How many tiles of hay are between the face of a line and the first hidden hollow behind it. More than THIN is all the same.
static func thickness(s: HaystackState, side: String, at: Vector3i, sight: PackedByteArray) -> int:
	var p := at
	for k in THIN + 1:
		if not s.inside(p):
			break
		var i := s.idx(p)
		if s.grid[i] == HaystackState.Tile.OPEN:
			if s.stack[i] and sight[i] == 0:
				return k
			break
		if s.grid[i] != HaystackState.Tile.HAY:
			break
		p += DIRS[side]
	return THIN + 1


## How disturbed the face of this line looks from its side, 0..255. Sight is what plain says.
static func mark(s: HaystackState, side: String, n: int, f: Dictionary, sight: PackedByteArray) -> int:
	if f.at == null:
		return 0
	var i := s.idx(f.at)
	if s.grid[i] == HaystackState.Tile.BOARD:
		return MARK_BARE
	var most := 0
	if s.combed[i] == 0:
		if s.loose[i]:
			most = MARK_LOOSE
		if int(f.dent) > 0:
			most = maxi(most, mini(MARK_DENT + MARK_DEPTH * int(f.dent), MARK_BARE - 1))
	for h in s.holes:
		if h.from == f.at and h.dir == DIRS[side]:
			most = maxi(most, MARK_HOLE)
	if s.carried > 0 and n == s.foot() and side == heap_side(s):
		most = maxi(most, MARK_HEAP + MARK_HEAP_TILE * s.carried)
	var thick := thickness(s, side, f.at, sight)
	if thick <= THIN:
		most = maxi(most, MARK_THIN - MARK_THICKNESS * thick)
	return most


## Brings marks up to date with everything else. Only for a state that is still being made.
static func refresh(s: HaystackState) -> void:
	var marks := PackedByteArray()
	marks.resize(s.grid.size())
	var out := PackedByteArray()
	out.resize(s.grid.size())
	var sight := plain(s)
	for side in SIDES:
		for n in lines(s, side):
			var f := face(s, side, n)
			if f.at != null:
				var i := s.idx(f.at)
				marks[i] = maxi(marks[i], mark(s, side, n, f, sight))
				out[i] = 1
	for i in s.combed.size():
		if out[i] == 0:
			s.combed[i] = 0
	s.marks = marks


## Where he stabs, in order, when he may stab `count` times from these sides. First the most disturbed, the lowest first
## when equal; then his usual spots, as [side, row or column]. Never the same tile twice.
static func aims(s: HaystackState, count: int, sides: Array, spots: Array, reach: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var sight := plain(s)
	for k in sides.size():
		for n in lines(s, sides[k]):
			var f := face(s, sides[k], n)
			var m := mark(s, sides[k], n, f, sight)
			if m > 0:
				found.append({"at": f.at, "side": sides[k], "rank": m * 10000 + f.at.y * 100 + (10 - k)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank > b.rank)
	for spot: Array in spots:
		if sides.has(spot[0]):
			var f := face(s, spot[0], spot[1])
			if f.at != null:
				found.append({"at": f.at, "side": spot[0], "rank": 0})
	var out: Array[Dictionary] = []
	var done: Dictionary[Vector3i, bool] = {}
	for a in found:
		if out.size() < count and not done.has(a.at):
			done[a.at] = true
			out.append({"from": a.at, "dir": DIRS[a.side], "reach": reach, "marked": int(a.rank) > 0})
	return out


## One stab: {length, hit, board, packed, near}. Only packed hay stops a fork: reach is how many packed tiles deep it goes.
## Near is the packed hay left between the tip and the player, when the line leads to them; -1 when it does not.
static func thrust(s: HaystackState, from: Vector3i, dir: Vector3i, reach: int) -> Dictionary:
	var p := from
	var packed := 0
	var length := 0
	while s.inside(p) and s.tile(p) != HaystackState.Tile.GROUND:
		if s.seat.has(p):
			if packed < reach:
				return {"length": length + 1, "hit": true, "board": false, "packed": packed, "near": 0}
			return {"length": length, "hit": false, "board": false, "packed": packed, "near": packed - reach + 1}
		var i := s.idx(p)
		if s.grid[i] == HaystackState.Tile.BOARD and packed < reach:
			return {"length": length + 1, "hit": false, "board": true, "packed": packed, "near": -1}
		if s.grid[i] == HaystackState.Tile.HAY and s.loose[i] == 0:
			packed += 1
		if packed <= reach and not (packed == reach and (s.grid[i] != HaystackState.Tile.HAY or s.loose[i] == 1)):
			length += 1
		p += dir
	return {"length": length, "hit": false, "board": false, "packed": packed, "near": -1}


## The player's scent: {cost, left, right}. Cost is what it takes to reach each tile, INF where it never gets; left and
## right are what it takes to reach the foot of the stack on that side. Boards stop it, and outside it blows away.
static func scent(s: HaystackState) -> Dictionary:
	var cost := PackedFloat32Array()
	cost.resize(s.grid.size())
	cost.fill(INF)
	var open: Array[PackedInt32Array] = [PackedInt32Array()] # By cost, in halves.
	for p in s.seat:
		cost[s.idx(p)] = 0.0
		open[0].append(s.idx(p))
	var c := 0
	while c < open.size():
		var k := 0
		while k < open[c].size():
			var i := open[c][k]
			k += 1
			if cost[i] < c * 0.5:
				continue
			if s.stack[i] == 0 and s.grid[i] == HaystackState.Tile.OPEN:
				continue
			for n in s.beside(i):
				var step := _scent_step(s, n)
				if step < 0 or cost[n] <= (c + step) * 0.5:
					continue
				cost[n] = (c + step) * 0.5
				while open.size() <= c + step:
					open.append(PackedInt32Array())
				open[c + step].append(n)
		c += 1
	return {"cost": cost, "left": _at_foot(s, "left", cost), "right": _at_foot(s, "right", cost)}


static func _scent_step(s: HaystackState, i: int) -> int:
	match s.grid[i]:
		HaystackState.Tile.OPEN:
			return roundi(SCENT_OPEN * 2.0)
		HaystackState.Tile.HAY:
			return roundi((SCENT_LOOSE if s.loose[i] else SCENT_PACKED) * 2.0)
	return -1


## The tile where the dog's nose is: the last free one before the stack.
static func nose(s: HaystackState, side: String) -> Vector3i:
	var p := edge(s, side, s.foot())
	var d := DIRS[side]
	while s.inside(p + d) and s.stack[s.idx(p + d)] == 0 and s.tile(p + d) == HaystackState.Tile.OPEN:
		p += d
	return p


static func _at_foot(s: HaystackState, side: String, cost: PackedFloat32Array) -> float:
	return cost[s.idx(nose(s, side))]
