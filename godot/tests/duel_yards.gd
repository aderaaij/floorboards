extends "res://tests/test_case.gd"
## The yards the tests of the duel are about, and yards built at random.

const WALL := Place.Job.WALL
const BAIL := Place.Job.BAIL
const HOSE := Place.Job.HOSE
const PULL := Place.Job.PULL
const STUFF := Place.Job.STUFF
const BOARD := Place.Job.BOARD
const COMB := Place.Job.COMB
const WALK := Duel.WALK_JOB

const CORNER: Array = [[WALL, 0, 8], [WALL, 1, 8], [WALL, 2, 9], [WALL, 2, 10], [WALL, 1, 11], [BAIL, 0, 10]]
const TUNNEL: Array = [[PULL, 5, 2], [PULL, 6, 2], [STUFF, 5, 2], [PULL, 7, 2], [STUFF, 6, 2], [PULL, 7, 3], [STUFF, 7, 2], [PULL, 7, 4], [PULL, 7, 5]]

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var fresh: YardState = Duel.new_yard()
## A room in the bottom corner of the barrel, and somebody in it.
var in_corner: YardState = lay(fresh, CORNER + [[MOVE, 0, 10]])
## Sitting in the middle of the stack.
var in_stack: YardState = lay(fresh, [[WALK, 1]] + TUNNEL + [[MOVE, 7, 5]])
## The same two hideouts, one of them empty.
var both_corner: YardState = lay(fresh, [[WALK, 1]] + TUNNEL + [[WALK, 0]] + CORNER + [[MOVE, 0, 10]])
var both_stack: YardState = lay(fresh, CORNER + [[WALK, 1]] + TUNNEL + [[MOVE, 7, 5]])


## Jobs as [job, x, y] or [WALK, place]. Null, and a failed test, as soon as one is refused.
func lay(y: YardState, jobs: Array) -> YardState:
	for j: Array in jobs:
		if y == null:
			return null
		if j[0] == WALK:
			var c := Duel.walk_check(y, Duel.PLACES[j[1]])
			if not ok(c.ok, "walk to %s: %s" % [Duel.PLACES[j[1]], c.reason]):
				return null
			y = Duel.walk(y, Duel.PLACES[j[1]])
			continue
		var at := Vector3i(j[1], j[2], 0)
		var c := Duel.check(y, j[0], at)
		if not ok(c.ok, "%s at %s in the %s: %s" % [Place.Job.find_key(j[0]), at, y.here, c.reason]):
			return null
		y = Duel.apply(y, j[0], at)
	return y


## Whatever comes to mind, for this many tries.
func any_yard(tries: int) -> YardState:
	var y := fresh
	for k in tries:
		var next: YardState = null
		if rng.randf() < 0.04:
			next = Duel.walk(y, Duel.PLACES[rng.randi_range(0, 1)])
		else:
			var s := y.place()
			var jobs := Duel.place(y.here).rules().jobs()
			var job: int = jobs[rng.randi_range(0, jobs.size() - 1)].job
			next = Duel.apply(y, job, Vector3i(rng.randi_range(0, s.width - 1), rng.randi_range(0, s.height - 1), 0))
		if next:
			y = next
	return y


## A yard with a real hideout: work in one place or in both, a little disorder, and the player out of sight at the end.
func any_hideout(minutes: float = Duel.BUILD_MINUTES) -> YardState:
	while true:
		var y := fresh.copy()
		if minutes != y.minutes_left:
			y.minutes_left = minutes
			for id in Duel.PLACES:
				y.places[id] = y.places[id].copy()
				y.places[id].minutes_left = minutes
		var order := Duel.PLACES.duplicate()
		if rng.randf() < 0.5:
			order.reverse()
		for id in order:
			if id != y.here:
				y = Duel.walk(y, id)
			if y and (id == order[-1] or rng.randf() < 0.7):
				y = _room(y) if id == "barrel" else _tunnel(y)
			for k in rng.randi_range(0, 40):
				if y:
					var jobs := Duel.place(id).rules().jobs()
					var s := y.place()
					var next := Duel.apply(y, jobs[rng.randi_range(0, jobs.size() - 2)].job, Vector3i(rng.randi_range(0, s.width - 1), rng.randi_range(0, s.height - 1), 0))
					y = next if next and next.minutes_left >= 8.0 else y
			if y == null:
				break
		if y and Duel.hidden(y).ok:
			return y
	return null


## A dry room somewhere in the barrel, and the player in it. Null when it does not work out.
func _room(y: YardState) -> YardState:
	var from := Vector3i(rng.randi_range(0, 7), rng.randi_range(2, 10), 0)
	var tiles: Array[Vector3i] = []
	for x in rng.randi_range(2, 3):
		for h in rng.randi_range(2, 3):
			var p := from + Vector3i(x, h, 0)
			if y.place().inside(p) and y.place().tile(p) == BarrelState.Tile.OPEN:
				tiles.append(p)
	for p in tiles:
		for d in BarrelSenses.SIDES:
			var q := p + d
			if not tiles.has(q) and y.place().inside(q) and y.place().tile(q) == BarrelState.Tile.OPEN:
				y = Duel.apply(y, WALL, q)
				if y == null:
					return null
	for p in tiles:
		while y.place().is_wet(p):
			y = Duel.apply(y, BAIL, p)
			if y == null:
				return null
	return Duel.apply(y, MOVE, tiles[-1]) if tiles else null


## A way into the stack, closed again, and the player at the end of it. Null when it does not work out.
func _tunnel(y: YardState) -> YardState:
	var above := rng.randf() < 0.4
	var row := rng.randi_range(2, 9)
	var side := rng.randi_range(0, 1)
	var p := Vector3i(rng.randi_range(6, 10), 1, 0) if above else Vector3i(HaystackPlace.SHAPE[row - 1][side], row, 0)
	var d := Vector3i(0, 1, 0) if above else Vector3i(1 - 2 * side, 0, 0)
	var path: Array[Vector3i] = []
	for k in rng.randi_range(4, 8):
		if k > 1 and y:
			y = Duel.apply(y, STUFF, path[k - 2])
		y = Duel.apply(y, PULL, p) if y else null
		if y == null:
			return null
		path.append(p)
		if k > 1 and rng.randf() < 0.25:
			d = Vector3i(0, 1, 0) if d.y == 0 else Vector3i(rng.randi_range(0, 1) * 2 - 1, 0, 0)
		p += d
	return Duel.apply(y, MOVE, path[-1])


## Something the searcher could do now, walks and giving up included now and then.
func any_action(book: SearchBook) -> Dictionary:
	if book.here == "" or rng.randf() < 0.08:
		return {"method": "walk", "place": Duel.PLACES[rng.randi_range(0, 1)], "at": null}
	var list := Duel.methods(book.here)
	var m: String = list[rng.randi_range(0, list.size() - 1)].method
	var at := Duel.aims(book, book.here, m)
	return {"method": m, "place": book.here, "at": at[rng.randi_range(0, at.size() - 1)] if at else null}


## The best of three, in milliseconds.
func best_of(what: Callable) -> float:
	var best := INF
	for i in 3:
		var from := Time.get_ticks_usec()
		what.call()
		best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	return best


## As it arrives on the other computer.
func over_the_wire(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))
