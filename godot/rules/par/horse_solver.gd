class_name HorseSolver
extends Solver
## Tries things out in the horse as somebody would who has all the time in the world: puts something in, takes something out,
## lies down somewhere else, and keeps it when it is better, or now and then when it is not. HorseSearch.flaws() says how much
## is still wrong, so nothing here knows what a good hideout looks like. What works is then built from the horse as it is.
## The same horse always gets the same answer.

const J := Place.Job
const T := HorseState.Tile
const FLAW := 5.0 ## So many minutes a flaw is worth.
const LOOK := 5 ## So many versions are looked at in one step.
const ROUND := 1500 ## After so many it begins again from the horse as it is, or from the best way so far.
const HOT := 3.0
const COLD := 0.4
const MOST := 45000 ## So many versions in all, or in the short time before a second patrol,
const MOST_GAP := 24000
const AFTER := 9000 ## and so many after the first way was found, for a cheaper one.

var _checks: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()
var _from: HorseState
var _at_now: HorseState
var _bad := INF ## Of the version it is at.
var _good: HorseState ## The cheapest that works.
var _good_cost := 9999
var _n := 0
var _last := 0
var _known: Dictionary[int, bool] = {} ## What works and was built.


func _prepare() -> bool:
	if _from == null:
		_from = start as HorseState
		_checks.assign(place.night_info(start.night, start.visit).checks)
		_dice.seed = hash([_from.grid, _from.seat, start.night, start.visit])
		_last = MOST_GAP if start.visit > 0 else MOST
		if all:
			_last = MOST
		_begin()
	for k in LOOK:
		if _n >= _last:
			_sort()
			return true
		_n += 1
		if _n % ROUND == 0:
			_begin()
		_try_one()
	return false


func _begin() -> void:
	@warning_ignore("integer_division")
	_at_now = _good if _good and (_n / ROUND) % 2 == 1 else _from
	_bad = INF
	_weigh(_at_now)


func _try_one() -> void:
	var s := _change(_at_now)
	if s:
		_weigh(s)


## Goes over to this version when it is better, or worse by so little that it is worth a try.
func _weigh(s: HorseState) -> void:
	var cost := _price(s)
	var wrong := HorseSearch.new(s, _checks).flaws()
	var bad := wrong * FLAW + cost + maxf(0.0, cost - start.minutes_left) * 3.0
	var heat := lerpf(HOT, COLD, float(_n % ROUND) / ROUND)
	if bad > _bad and _dice.randf() > exp((_bad - bad) / heat):
		return
	_at_now = s
	_bad = bad
	if wrong > 0.0 or cost > start.minutes_left or (cost >= _good_cost and not all and not _twice()):
		return
	var key := hash([s.grid, s.seat])
	if _known.has(key):
		return
	_known[key] = true
	var jobs := _build(s)
	var end := follow(start, jobs) as HorseState if not jobs.is_empty() or same(s, _from) else null
	if end == null or not same(end, s):
		return
	_todo.append({"cost": roundi(start.minutes_left - end.minutes_left), "jobs": jobs})
	if cost < _good_cost:
		if _good == null and not all:
			_last = mini(_last, _n + AFTER)
		_good = s
		_good_cost = cost


## With a second patrol to come the cheapest way is not always the one that lasts.
func _twice() -> bool:
	return place.visit_count(start.night) > start.visit + 1 and _todo.size() < 25


static func same(a: HorseState, b: HorseState) -> bool:
	return a.grid == b.grid and a.seat == b.seat


static func _cost_of(t: int) -> int:
	return HorsePlace.COST_STONE if t == T.STONE else HorsePlace.COST_STRAW if t == T.STRAW else HorsePlace.COST_BRACE if t == T.BRACE else 0


## The minutes it takes to make this out of the horse as it is.
func _price(s: HorseState) -> int:
	var sum := 0
	for i in s.grid.size():
		if s.grid[i] != _from.grid[i]:
			sum += _cost_of(s.grid[i]) + (HorsePlace.COST_REMOVE if _from.grid[i] != T.OPEN else 0)
	return sum


# --- Another version ---------------------------------------------------------------------------------------------

func _change(from: HorseState) -> HorseState:
	var s: HorseState = from.copy()
	var what := _dice.randi_range(0, 9)
	if what < 2: # lie somewhere else
		var seat := (place as HorsePlace).seat_at(s, _anywhere(s))
		if seat.is_empty():
			return null
		s.seat = seat
	elif what < 7: # one more thing
		var at := _anywhere(s)
		if what < 4: # close by, to lie on or behind
			at = s.seat[_dice.randi_range(0, 1)] + Vector3i(_dice.randi_range(-2, 2), _dice.randi_range(-1, 2), 0)
			if not s.inside(at):
				return null
		if s.tile(at) != T.OPEN:
			return null
		var t: int = [T.STRAW, T.STRAW, T.STRAW, T.STONE, T.BRACE][_dice.randi_range(0, 4)]
		if t == T.BRACE and not HorsePlace._nailed(s, at):
			return null
		s.grid[s.idx(at)] = t
	else: # away with one, or put it beside itself
		var things := PackedInt32Array()
		for i in s.grid.size():
			if s.grid[i] > T.OPEN:
				things.append(i)
		if things.is_empty():
			return null
		var i := things[_dice.randi_range(0, things.size() - 1)]
		var t := s.grid[i]
		s.grid[i] = T.OPEN
		if what == 8:
			i += 1 if _dice.randf() < 0.5 else -1
			if s.grid[i] != T.OPEN:
				return null
			s.grid[i] = t
		elif what == 9:
			s.grid[i] = T.STONE if t == T.STRAW else T.STRAW
	for p in s.seat:
		if s.tile(p) != T.OPEN:
			return null
	if not HorseRide.settle(s):
		return null
	while not HorseRide.rests(s):
		s.seat = [s.seat[0] + Vector3i(0, 1, 0), s.seat[1] + Vector3i(0, 1, 0)]
	s.player = s.seat[0]
	return s


func _anywhere(s: HorseState) -> Vector3i:
	while true:
		var i := _dice.randi_range(0, s.grid.size() - 1)
		if s.grid[i] != T.HULL:
			return s.pos(i)
	return Vector3i.ZERO


# --- Building it -------------------------------------------------------------------------------------------------

## The jobs that make this out of the horse as it is: what is wrong goes first, then what is missing, from the floor up. The
## player steps aside when they are in the way. Empty when that does not get there.
func _build(to: HorseState) -> Array:
	const JOB := {T.STONE: J.STONE, T.STRAW: J.STRAW, T.BRACE: J.BRACE}
	var s := _from
	var jobs := []
	for turn in 80:
		if s.grid == to.grid:
			var last := _go_to(s, to.seat)
			return jobs + last if s.seat == to.seat or not last.is_empty() else []
		var j := []
		for i in s.grid.size():
			if s.grid[i] != to.grid[i] and s.grid[i] != T.OPEN and place.check(s, J.REMOVE, s.pos(i)).ok:
				j = [[J.REMOVE, s.pos(i)]]
				break
		if j.is_empty():
			for brace: bool in [true, false]:
				for i in range(s.grid.size() - 1, -1, -1):
					if j.is_empty() and s.grid[i] != to.grid[i] and s.grid[i] == T.OPEN and (to.grid[i] == T.BRACE) == brace \
							and (brace or s.grid[i + s.width] != T.OPEN) and place.check(s, JOB[to.grid[i]], s.pos(i)).ok:
						j = [[JOB[to.grid[i]], s.pos(i)]]
		if j.is_empty():
			j = _aside(s, to)
		if j.is_empty():
			return []
		s = follow(s, j) as HorseState
		jobs += j
	return []


## Out of the way of everything that is still to come, or at least of something.
func _aside(s: HorseState, to: HorseState) -> Array:
	var first := []
	for i in range(s.grid.size() - 1, -1, -1):
		if s.grid[i] != T.OPEN:
			continue
		var t := s
		for click in 2:
			t = place.apply(t, J.MOVE, s.pos(i)) as HorseState
			if t == null:
				break
			if t.seat == s.seat:
				continue
			var free := t.seat.all(func(p: Vector3i) -> bool: return to.tile(p) == T.OPEN)
			var how := []
			for k in click + 1:
				how.append([J.MOVE, s.pos(i)])
			if free:
				return how
			if first.is_empty() and s.seat.any(func(p: Vector3i) -> bool: return not t.seat.has(p) and to.tile(p) != T.OPEN):
				first = how
	return first


func _go_to(s: HorseState, seat: Array[Vector3i]) -> Array:
	for p in seat:
		var t := s
		var how := []
		for click in 4:
			if t == null:
				break
			if t.seat == seat:
				return how
			t = place.apply(t, J.MOVE, p) as HorseState
			how.append([J.MOVE, p])
	return []


func _expand(c: Dictionary) -> Array[Array]:
	return [c.jobs]
