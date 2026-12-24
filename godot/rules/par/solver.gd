class_name Solver
extends RefCounted
## Looks for a way to get through the coming patrol from any state, and never claims one the rules did not confirm: every
## plan was built with Place.apply and searched with Place.run_search. It knows the kinds of hideout that work in each
## place (the subclasses), not the answers. Not finding one proves nothing.
##
## Work is cut in steps of a few milliseconds, so it can run in a thread, or between two frames. Nothing here touches nodes.
##
## A new place: a subclass that fills _todo, and a line in of().
##
##     var s := Solver.of(place, state)
##     while not s.step(): pass
##     s.best    # {jobs: [[job, Vector3i], ...], cost, end: GameState, gap: the plan for the second patrol, or {}}, or {}

var place: Place
var start: GameState
var best: Dictionary = {} ## The cheapest plan. On a night with two patrols one that also has a gap plan goes before others.
var found: Array[Dictionary] = [] ## All of them, when `all` is set.
var all := false ## Go through every candidate, for setting pars.
var tried := 0
var patience := 100000 ## Give up after this many candidates.
var look_ahead := true ## Also look for a way through the second patrol.

var _todo: Array[Dictionary] = [] ## Candidates, cheapest first: {cost, ...}.
var _at := 0
var _ready := false
var _gap: Solver
var _waiting: Dictionary = {} ## A plan that beats the first patrol, while its gap is looked into.
var _gaps_tried := 0


static func of(place_: Place, s: GameState) -> Solver:
	var solver: Solver
	match place_.id():
		"well":
			solver = WellSolver.new()
		"barrel":
			solver = BarrelSolver.new()
		"haystack":
			solver = HaystackSolver.new()
		"horse":
			solver = HorseSolver.new()
		_: # Knows nothing about this place, and says so by finding nothing.
			solver = Solver.new()
	solver.place = place_
	solver.start = s.copy() # Its own: a state keeps what can be reached, and that must not change under another thread.
	return solver


## One step. True when there is nothing more to do.
func step() -> bool:
	if not _ready:
		_ready = _prepare()
		return false
	if _gap:
		return _step_gap()
	if _at >= _todo.size() or tried >= patience:
		return true
	var c := _todo[_at]
	_at += 1
	if c.cost > start.minutes_left or (not all and not best.is_empty() and c.cost >= best.cost and _whole(best)):
		return _at >= _todo.size()
	tried += 1
	for jobs in _expand(c):
		var end := follow(start, jobs)
		if end == null or place.run_search(end).found:
			continue
		var plan := {"jobs": jobs, "cost": roundi(start.minutes_left - end.minutes_left), "end": end, "gap": {}}
		if look_ahead and place.visit_count(start.night) > start.visit + 1:
			_waiting = plan
			_gap = Solver.of(place, place.next_visit(end))
			_gap.patience = 400
			break
		_keep(plan)
		break
	return not all and _enough()


## True once looking further is not worth it: a whole plan was found, and the rest is dearer.
func _enough() -> bool:
	return not best.is_empty() and _whole(best) and (_at >= _todo.size() or _todo[_at].cost >= best.cost)


func _step_gap() -> bool:
	if not _gap.step():
		return false
	_waiting.gap = _gap.best
	_gap = null
	_gaps_tried += 1
	_keep(_waiting)
	return not all and (_enough() or _gaps_tried > 25)


func _whole(plan: Dictionary) -> bool:
	return not look_ahead or place.visit_count(start.night) <= start.visit + 1 or not plan.gap.is_empty()


func _keep(plan: Dictionary) -> void:
	if all:
		found.append(plan)
	if best.is_empty() or (_whole(plan) and not _whole(best)) or (_whole(plan) == _whole(best) and plan.cost < best.cost):
		best = plan


## Does the jobs one after the other. Null as soon as one is refused.
func follow(s: GameState, jobs: Array) -> GameState:
	for j: Array in jobs:
		if s:
			s = place.apply(s, j[0], j[1])
	return s


## Fills _todo, perhaps over more than one call. True when it is complete and sorted.
func _prepare() -> bool:
	return true


## The job lists to try for one candidate, in this order, until one works.
func _expand(_c: Dictionary) -> Array[Array]:
	return []


func _sort() -> void:
	_todo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
