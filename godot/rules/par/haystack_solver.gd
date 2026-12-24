class_name HaystackSolver
extends Solver
## Burrows in the hay. First every short way in, or on from where the player is; then the ones that come furthest through
## the search are finished off: decoys, combing, a board, one thing at a time as long as it helps.

const J := Place.Job
const FINISH := 60 ## So many burrows are finished off.
const DEEP := 4 ## With at most so many things.
const WIDE := 3 ## Keeping so many versions after each.

var _now: HaystackState
var _ways: Array[Dictionary] = [] ## {tiles or steps}
var _bases: Array[Dictionary] = []
var _seen: Dictionary = {}
var _through := 0 ## Ways that need nothing more.


func _prepare() -> bool:
	if _now == null:
		_now = start as HaystackState
		_bases.append({"jobs": [], "cost": 0})
		if _now.outside:
			_ways_in()
		else:
			_ways_on()
		_ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.jobs.size() > b.jobs.size()) # The shortest is taken first.
		return false
	for k in 4:
		if _ways.is_empty():
			break
		var w: Dictionary = _ways.pop_back()
		var end := follow(_now, w.jobs)
		if end:
			w.cost = roundi(_now.minutes_left - end.minutes_left)
			w.score = _score(end)
			_bases.append(w)
			if w.score >= 1000.0 and not all:
				_through += 1
				if _through >= 6:
					_ways.clear()
	if not _ways.is_empty():
		return false
	for b in _bases:
		b.score = b.get("score", _score(_now))
	# What is through already first, by price; then what comes furthest.
	_bases.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score - a.cost * 0.01 > b.score - b.cost * 0.01)
	var rest := 0
	for b in _bases:
		if b.score < 1000.0:
			rest += 1
			if rest > (FINISH * 4 if all else FINISH):
				continue
		_todo.append({"cost": b.cost, "jobs": b.jobs, "score": b.score})
	return true


## Not sorted by price: how far a burrow comes says more. So the search only ends when all were tried, or enough found.
func _enough() -> bool:
	return not best.is_empty() and _whole(best) and tried >= mini(_todo.size(), 24)


func _sort() -> void:
	pass


func _ways_in() -> void:
	for side in HaystackSenses.SIDES:
		var d: Vector3i = HaystackSenses.DIRS[side]
		for n in HaystackSenses.lines(_now, side):
			var f := HaystackSenses.face(_now, side, n)
			if f.at == null:
				continue
			for first in range(1, 10):
				for turn: Vector3i in [Vector3i(d.y, d.x, 0), Vector3i(-d.y, -d.x, 0)]:
					for then in 6:
						if first + then < 3 or (then == 0 and turn.x + turn.y < 0) or (first + then) * 3 - 2 > _now.minutes_left:
							continue
						var tiles: Array[Vector3i] = []
						var p: Vector3i = f.at
						for k in first + then:
							tiles.append(p)
							p += d if k < first - 1 else turn
						_way_in(tiles)


func _way_in(tiles: Array[Vector3i]) -> void:
	for p in tiles:
		if not _now.inside(p) or _now.tile(p) != HaystackState.Tile.HAY:
			return
	var jobs := []
	for k in tiles.size():
		if k >= 2:
			jobs.append([J.STUFF, tiles[k - 2]])
		jobs.append([J.PULL, tiles[k]])
	jobs.append([J.MOVE, tiles[-1]])
	_ways.append({"jobs": jobs})


## On from where the player lies: up to four tiles, closed behind them, the last time perhaps with a board.
func _ways_on() -> void:
	var a := _now.seat[0]
	var b := _now.seat[1]
	var open: Array[Dictionary] = []
	for pair: Array in [[a, b], [b, a]]:
		open.append({"far": pair[0], "near": pair[1], "jobs": [], "tiles": [a, b], "cost": 0})
	while not open.is_empty():
		var w: Dictionary = open.pop_front()
		for d in BarrelSenses.SIDES:
			var t: Vector3i = w.near + d
			if w.tiles.has(t) or not _now.inside(t) or _now.stack[_now.idx(t)] == 0:
				continue
			var what := _now.tile(t)
			var jobs: Array = w.jobs.duplicate()
			var cost: int = w.cost
			if what == HaystackState.Tile.HAY:
				jobs.append([J.PULL, t])
				cost += 2
			elif what == HaystackState.Tile.BOARD:
				jobs.append([J.REMOVE, t])
				cost += 1
			if cost + 1 > _now.minutes_left:
				continue
			jobs.append([J.MOVE, t])
			_ways.append({"jobs": jobs + [[J.STUFF, w.far]]})
			_ways.append({"jobs": jobs + [[J.BOARD, w.far]]})
			if w.tiles.size() < 6:
				open.append({"far": w.near, "near": t, "jobs": jobs + [[J.STUFF, w.far]], "tiles": w.tiles + [t], "cost": cost + 1})


## As Solver.follow, but a move that changes nothing is no reason to stop: digging down may already have lowered them.
func follow(s: GameState, jobs: Array) -> GameState:
	for j: Array in jobs:
		if s == null:
			return null
		if j[0] == J.MOVE and (s as HaystackState).seat.has(j[1]) and not (s as HaystackState).outside:
			continue
		s = place.apply(s, j[0], j[1])
	return s


## How far he comes with his list before he finds the player. 1000 when he does not.
func _score(s: GameState) -> float:
	var r := place.run_search(s)
	return 1000.0 if not r.found else r.failed_check * 100.0 + minf(99.0, r.frames.size() * 0.2)


func _expand(c: Dictionary) -> Array[Array]:
	if c.score >= 1000.0:
		return [_clean(c.jobs)]
	var first := follow(_now, c.jobs)
	if first == null:
		return []
	var beam: Array[Dictionary] = [{"end": first, "jobs": c.jobs, "score": c.score}]
	for deep in DEEP:
		var next: Array[Dictionary] = []
		for b in beam:
			for more: Array in _touches(b.end):
				var end := follow(b.end, more)
				if end == null:
					continue
				var key := hash([(end as HaystackState).grid, (end as HaystackState).loose, (end as HaystackState).combed, (end as HaystackState).seat])
				if _seen.has(key):
					continue
				_seen[key] = true
				var score := _score(end)
				if score >= 1000.0:
					return [_clean(b.jobs + more)]
				if score >= b.score:
					next.append({"end": end, "jobs": b.jobs + more, "score": score})
		next.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.score > y.score)
		beam = next.slice(0, WIDE)
		if beam.is_empty():
			break
	return []


## Moves that would be refused are left out, so that a plan can be followed job by job.
func _clean(jobs: Array) -> Array:
	var out := []
	var s := _now
	for j: Array in jobs:
		if j[0] == J.MOVE and s.seat.has(j[1]) and not s.outside:
			continue
		out.append(j)
		s = place.apply(s, j[0], j[1]) as HaystackState
	return out


## Every single thing that could still be done to what shows, or round the player.
func _touches(s: HaystackState) -> Array:
	var out := []
	for i in s.grid.size():
		var p := s.pos(i)
		if s.grid[i] == HaystackState.Tile.OPEN and s.carried > 0 and place.check(s, J.STUFF, p).ok:
			out.append([[J.STUFF, p]])
		elif s.marks[i] > 0 and place.check(s, J.COMB, p).ok:
			out.append([[J.COMB, p]])
	for q in s.seat:
		for d in BarrelSenses.SIDES:
			var p := q + d
			if s.inside(p) and s.stack[s.idx(p)] and s.tile(p) == HaystackState.Tile.HAY and not s.seat.has(p):
				out.append([[J.PULL, p], [J.BOARD, p]])
	return out
