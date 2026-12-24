class_name Foretell
extends RefCounted
## What a job will not do, said beside the mouse before it is paid for: it runs back in, it shows in the grass. The rules are
## asked, never guessed at. A new place: a case in words(). Without one nothing is said.


## A line for the job at this tile. next: the state after it.
static func words(place: Place, s: GameState, next: GameState, job: int, at: Vector3i) -> String:
	match place.id():
		"well":
			if job == Place.Job.PIPE and next.tile(at) == Sim.Tile.PIPE and at.y == Sim.SURFACE:
				return mouth(place, s, at)
		"barrel":
			if job == Place.Job.BAIL and runs_back(next as BarrelState, at):
				return "Open to the wine: it will run back in"
		"horse":
			return "\n".join(on_the_road(place, s as HorseState, next as HorseState, job))
	return ""


## What is to be said of something that is there already, whatever is in the hand.
static func there(place: Place, s: GameState, at: Vector3i) -> String:
	return mouth(place, s, at) if place.id() == "well" and at.y == Sim.SURFACE and s.tile(at) == Sim.Tile.PIPE else ""


## The end of a pipe in the grass, as he will see it tonight.
static func mouth(place: Place, s: GameState, at: Vector3i) -> String:
	if not s.bushes.has(Vector2i(at.x, at.z)):
		return "Shows in the grass"
	for v in range(s.visit, place.visit_count(s.night)):
		for c: Dictionary in place.night_info(s.night, v).get("checks", []):
			if c.kind == "cut":
				return "Hidden by the bush, until they cut it"
	return "Hidden by the bush"


## After bailing here: is this tile still under the same wine as the hatch? Then the rest only came down a little.
static func runs_back(next: BarrelState, at: Vector3i) -> bool:
	if not next.is_wet(at):
		return false
	var pairs: Dictionary[int, int] = {} # A hose with both ends in the wine joins what is round them.
	for line in next.hose_lines():
		pairs[line[0]] = line[-1]
		pairs[line[-1]] = line[0]
	var seen: Dictionary[int, bool] = {next.idx(at): true}
	var queue: Array[Vector3i] = [at]
	while not queue.is_empty():
		var p: Vector3i = queue.pop_back()
		if next.hatch.has(p.x) and _open_above(next, p):
			return true
		var beside: Array[Vector3i] = []
		for d in BarrelSenses.SIDES:
			beside.append(p + d)
		if pairs.has(next.idx(p)):
			beside.append(next.pos(pairs[next.idx(p)]))
		for q in beside:
			if next.inside(q) and next.tile(q) == BarrelState.Tile.OPEN and next.is_wet(q) and not seen.has(next.idx(q)):
				seen[next.idx(q)] = true
				queue.append(q)
	return false


static func _open_above(s: BarrelState, p: Vector3i) -> bool:
	for y in p.y:
		if s.tile(Vector3i(p.x, y, 0)) != BarrelState.Tile.OPEN:
			return false
	return true


## How the horse leans after this, and what the coming patrol does first with what was put down, or with whoever moved.
static func on_the_road(place: Place, s: HorseState, next: HorseState, job: int) -> PackedStringArray:
	var out := PackedStringArray()
	var lean := HorseRide.lean(next)
	if lean != HorseRide.lean(s):
		out.append("Then in balance" if lean == 0 else "Then %d heavier %s" % [absi(lean), "in front" if lean > 0 else "at the tail"])
	if job != Place.Job.MOVE and job != Place.Job.STONE and job != Place.Job.STRAW:
		return out
	var thing := -1
	if job != Place.Job.MOVE: # it may have fallen further than where the mouse is
		for i in next.grid.size():
			if next.grid[i] > HorseState.Tile.OPEN and s.grid[i] == HorseState.Tile.OPEN:
				thing = i
	var checks: Array[Dictionary] = place.night_info(next.night, next.visit).checks
	var was: Array[Vector3i] = []
	was.assign(next.seat if thing < 0 else [next.pos(thing)])
	for k in checks.size():
		var c := checks[k]
		if c.kind == "gate" and was.any(func(p: Vector3i) -> bool: return p.y < int(c.rows)) \
				or c.kind == "tail" and was.any(func(p: Vector3i) -> bool: return p.x <= int(c.columns)):
			out.append("They saw you off here" if thing < 0 else "Falls out when they saw")
			return out
		if c.kind != "hill":
			continue
		var search := HorseSearch.new(next, checks)
		var then := search.left_after(k + 1)
		var now: Array[Vector3i] = []
		now.assign(then.seat if thing < 0 else [next.pos(search.ids().find(thing))])
		if now != was:
			out.append("%s slide to the %s" % ["You will" if thing < 0 else "This will", "tail" if int(c.dir) < 0 else "chest"])
			return out
	return out
