class_name BarrelPlace
extends Place
## The wine barrel. DESIGN-BARREL.md says why each rule exists; BarrelWine moves the wine, BarrelSearch plays the visit.

const W := 9
const H := 12
const HATCH: Array[int] = [3, 4, 5]
const TAP := Vector3i(8, 10, 0)
## The wine stands halfway up this row at the start of every night.
const MARK_ROW := 1
const MARK_PART := 0.5

const COST_WALL := 3
const COST_BAIL := 4
const COST_HOSE := 1
const COST_REMOVE := 2
const BAIL_TILES := 4
## Minutes of air in each dry tile of a sealed room.
const AIR_PER_TILE := 4.0

## poke: columns, and depth in rows from the lid. look: the lowest row where the wine may stand. pour: amount in tiles.
## minutes is how long each takes him; together they are how long the player's air has to last.
const NIGHTS: Array[Dictionary] = [
	{"title": "A stick and a look", "minutes": 22,
		"briefing": "One soldier with a rod. He has 12 minutes for this barrel.",
		"checks": [
			{"kind": "poke", "text": "Pushes a rod down the middle, 7 tiles deep. It should hit nothing", "columns": [4], "depth": 7, "minutes": 6},
			{"kind": "look", "text": "Leans in with a lantern. Nothing may stick out, and it should be full", "level": 2, "minutes": 6},
		]},
	{"title": "He is thirsty", "minutes": 24,
		"briefing": "The barrel has been topped up. The same rod, pushed deeper. Then he wants a drink, and he will not hurry it: 26 minutes in all.",
		"checks": [
			{"kind": "poke", "text": "Pushes a rod down the middle, 10 tiles deep. It should hit nothing", "columns": [4], "depth": 10, "minutes": 3},
			{"kind": "look", "text": "Leans in with a lantern. Nothing may stick out, and it should be full", "level": 2, "minutes": 3},
			{"kind": "pour", "text": "Fills a jug at the tap, and drinks it", "amount": 3, "minutes": 20},
		]},
	{"title": "He brought friends", "minutes": 42,
		"briefing": "The barrel has been topped up again. They drink first, and they drink a lot. Only then do they search. They stay 34 minutes. Mind the order.",
		"checks": [
			{"kind": "pour", "text": "Fills a cask at the tap: more than four rows of wine", "amount": 40, "minutes": 24},
			{"kind": "look", "text": "Leans in with a lantern. Nothing may stick out, and half should be left", "level": 6, "minutes": 5},
			{"kind": "poke", "text": "Pushes a rod down all over the hatch, 11 tiles deep. It should hit nothing", "columns": [3, 4, 5], "depth": 11, "minutes": 5},
		]},
	{"title": "A wedding", "minutes": 30,
		"briefing": "Two patrols tonight. The first looks, and then takes more than half the barrel for a wedding. Nobody tops it up. The second comes 14 minutes later, and searches what is left.",
		"checks": [
			{"kind": "look", "text": "Leans in with a lantern. Nothing may stick out, and it should be full", "level": 2, "minutes": 4},
			{"kind": "pour", "text": "Fills casks at the tap: more than five rows of wine", "amount": 50, "minutes": 26},
		]},
]
## The second patrol of a night that has one. Its minutes are the gap after the first.
const SECOND: Dictionary[int, Dictionary] = {
	4: {"title": "They count the wine", "minutes": 14,
		"briefing": "The wine stands low, and the next patrol knows it. What it covered may be bare now. He stays 15 minutes. Air you have breathed stays used, until you let in new.",
		"checks": [
			{"kind": "look", "text": "Leans in with a lantern. Nothing may stick out, and a third should be left", "level": 8, "minutes": 5},
			{"kind": "poke", "text": "Pushes a rod down all over the hatch, 11 tiles deep. It should hit nothing", "columns": [3, 4, 5], "depth": 11, "minutes": 10},
		]},
}


func id() -> String:
	return "barrel"


func title() -> String:
	return "The wine barrel"


func night_count() -> int:
	return NIGHTS.size()


## As in Place, and stay: the minutes he is there.
func night_info(night: int, visit: int = 0) -> Dictionary:
	var info := _patrol(night, visit)
	var patrols: Array[Dictionary] = []
	for v in visit_count(night):
		var p := _patrol(night, v)
		p.erase("briefing")
		patrols.append(p)
	info["patrols"] = patrols
	return info


func _patrol(night: int, visit: int) -> Dictionary:
	var n := NIGHTS[clampi(night, 1, NIGHTS.size()) - 1]
	if visit > 0 and SECOND.has(night):
		n = SECOND[night]
	var checks: Array[Dictionary] = []
	var stay := 0
	for c: Dictionary in n.checks:
		checks.append(c.duplicate(true))
		stay += int(c.minutes)
	return {"title": n.title, "briefing": n.briefing, "minutes": n.minutes, "checks": checks, "stay": stay}


func visit_count(night: int) -> int:
	return 2 if SECOND.has(night) else 1


func jobs() -> Array[Dictionary]:
	return [
		{"job": Job.WALL, "name": "Wall", "price": str(COST_WALL), "needs_tile": true},
		{"job": Job.BAIL, "name": "Bail", "price": str(COST_BAIL), "needs_tile": true},
		{"job": Job.HOSE, "name": "Hose", "price": str(COST_HOSE), "needs_tile": true},
		{"job": Job.REMOVE, "name": "Remove", "price": str(COST_REMOVE), "needs_tile": true},
		{"job": Job.MOVE, "name": "Move", "price": "free", "needs_tile": true},
	]


func new_game() -> GameState:
	return fresh_night(1)


## An untouched barrel. Every night can be survived from one, so this is always a way out.
func fresh_night(night: int) -> GameState:
	var s := BarrelState.new()
	s.night = clampi(night, 1, NIGHTS.size())
	s.minutes_total = float(NIGHTS[s.night - 1].minutes)
	s.minutes_left = s.minutes_total
	s.depth = 1
	s.width = W
	s.height = H
	s.hatch = HATCH.duplicate()
	s.tap = TAP
	s.grid.resize(W * H)
	s.grid.fill(BarrelState.Tile.OPEN)
	for corner: int in [0, W - 1, (H - 1) * W, H * W - 1]:
		s.grid[corner] = BarrelState.Tile.STAVE
	s.hoses.resize(W * H)
	s.wine.resize(W * H)
	@warning_ignore("integer_division")
	s.player = Vector3i(W / 2, 0, 0)
	s.seat = [s.player]
	_fill_to_mark(s)
	return s


# --- Building ---------------------------------------------------------------------------------------------------

func check(s: GameState, job: int, at: Vector3i) -> Dictionary:
	var cost := _cost(job)
	var reason: String = _try(s as BarrelState, job, at).reason
	if reason == "" and cost > s.minutes_left:
		reason = "Not enough time left"
	return {"ok": reason == "", "cost": cost, "reason": reason}


func apply(s: GameState, job: int, at: Vector3i) -> GameState:
	var cost := _cost(job)
	var result := _try(s as BarrelState, job, at)
	if result.reason != "" or cost > s.minutes_left:
		return null
	var next: BarrelState = result.state
	next.minutes_left -= float(cost)
	return next


func _cost(job: int) -> int:
	match job:
		Job.WALL:
			return COST_WALL
		Job.BAIL:
			return COST_BAIL
		Job.HOSE:
			return COST_HOSE
		Job.REMOVE:
			return COST_REMOVE
	return 0


## Does the job on a copy: {state: BarrelState, reason: String}. The reason says why it cannot be done, or is "".
func _try(s: BarrelState, job: int, at: Vector3i) -> Dictionary:
	var reason := _problem(s, job, at)
	if reason != "":
		return {"state": null, "reason": reason}
	var next: BarrelState = s.copy()
	var i := s.idx(at)
	match job:
		Job.MOVE:
			next.seat = seat_at(s, at)
			next.player = next.seat[0]
			return {"state": next, "reason": ""}
		Job.BAIL:
			var wine := BarrelWine.new(s)
			wine.bail(wine.node(i), BAIL_TILES * BarrelState.UNIT)
			wine.settle()
			next.wine = wine.to_tiles()
		Job.WALL:
			next.grid[i] = BarrelState.Tile.WALL
			next.wine[i] = 0.0
			if not _settle(next, i, s.units(i)):
				return {"state": null, "reason": "The wine here has nowhere to go. Bail some out"}
		Job.HOSE:
			next.hoses[i] = 1
			_settle(next)
		Job.REMOVE:
			if s.hoses[i]:
				for line in s.hose_lines():
					if line.has(i):
						for k in line:
							next.hoses[k] = 0
			else:
				next.grid[i] = BarrelState.Tile.OPEN
			_settle(next)
	BarrelSenses.mix_air(next)
	if not next.at_hatch():
		for p in next.seat:
			if next.is_wet(p):
				return {"state": null, "reason": "The wine would drown you"}
		if not _has_floor(next, next.player):
			return {"state": null, "reason": "You are sitting on it"}
	return {"state": next, "reason": ""}


## Lets the wine find its place. `pushed` units come out of tile `from`, to the side with the most room. False when
## they do not fit.
func _settle(s: BarrelState, from: int = -1, pushed: int = 0) -> bool:
	var wine := BarrelWine.new(s)
	if pushed > 0:
		var best := -1
		var most := -1
		for d in _SIDES:
			var p := s.pos(from) + d
			if not s.inside(p) or s.tile(p) != BarrelState.Tile.OPEN:
				continue
			var n := wine.node(s.idx(p))
			var room := wine.room(n)
			if room > most:
				most = room
				best = n
		if best < 0 or wine.insert(best, pushed) > 0:
			return false
	wine.settle()
	s.wine = wine.to_tiles()
	return true


const _SIDES: Array[Vector3i] = [Vector3i(0, -1, 0), Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0)]


func _problem(s: BarrelState, job: int, at: Vector3i) -> String:
	if not s.inside(at) or s.tile(at) == BarrelState.Tile.STAVE:
		return "That is outside the barrel"
	var t := s.tile(at)
	var i := s.idx(at)
	match job:
		Job.WALL:
			if t == BarrelState.Tile.WALL:
				return "There is a wall already"
			if at.y == 0 and s.hatch.has(at.x):
				return "He would notice a blocked hatch"
			return "You are sitting there" if s.seat.has(at) else ""
		Job.BAIL:
			return "" if t == BarrelState.Tile.OPEN and s.units(i) > 0 else "There is no wine here"
		Job.HOSE:
			return _hose_problem(s, i)
		Job.REMOVE:
			return "" if s.hoses[i] or t == BarrelState.Tile.WALL else "No wall or hose here"
		Job.MOVE:
			if t != BarrelState.Tile.OPEN:
				return "You need an open space"
			var spot := seat_at(s, at)
			if spot.is_empty():
				return "You cannot sit in wine" if s.is_wet(at) else "You need a dry space, two wide and two high"
			return "You are already there" if spot == s.seat else ""
	return "Not in the barrel"


func _hose_problem(s: BarrelState, i: int) -> String:
	if s.hoses[i]:
		return "There is a hose already"
	var beside := s.hose_neighbours(i)
	for n in beside:
		if s.hose_neighbours(n).size() > 1:
			return "Two hoses would touch, or one would fork"
	if beside.size() > 2:
		return "Two hoses would touch, or one would fork"
	if beside.size() == 2:
		for line in s.hose_lines():
			if line.has(beside[0]) and line.has(beside[1]):
				return "A hose cannot run in a ring"
	return ""


## The tiles the player would fill after a click on this one, lower left first: the hatch itself, or a dry block two wide
## and two high with something under it. Empty when there is no such place.
func seat_at(s: BarrelState, at: Vector3i) -> Array[Vector3i]:
	if at.y == 0 and s.hatch.has(at.x):
		return [at]
	for step: Vector3i in [Vector3i.ZERO, Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(-1, 1, 0)]:
		var p := at + step
		while _fits(s, p):
			if _has_floor(s, p):
				return _block(p)
			p.y += 1
	return []


func _block(p: Vector3i) -> Array[Vector3i]:
	return [p, p + Vector3i(1, 0, 0), p + Vector3i(0, -1, 0), p + Vector3i(1, -1, 0)]


func _fits(s: BarrelState, p: Vector3i) -> bool:
	for q in _block(p):
		if not s.inside(q) or s.tile(q) != BarrelState.Tile.OPEN or s.is_wet(q):
			return false
	return true


func _has_floor(s: BarrelState, p: Vector3i) -> bool:
	for x in 2:
		var q := p + Vector3i(x, 1, 0)
		if not s.inside(q) or s.tile(q) != BarrelState.Tile.OPEN:
			return true
	return false


## The hideout is kept, and the barrel is brought back to its mark. Null after the last night.
func next_night(s: GameState) -> GameState:
	if s.night >= NIGHTS.size():
		return null
	var next: BarrelState = s.copy()
	next.night = s.night + 1
	next.visit = 0
	next.foul = {}
	next.minutes_total = float(NIGHTS[next.night - 1].minutes)
	next.minutes_left = next.minutes_total
	var before := next.wine
	_fill_to_mark(next)
	for p in next.seat:
		if not next.at_hatch() and next.is_wet(p):
			next.wine = before
			break
	return next


## The barrel as this patrol left it: the wine it took is gone, and so is the air that was breathed. Null after the last
## patrol of the night.
func next_visit(s: GameState) -> GameState:
	if s.visit + 1 >= visit_count(s.night):
		return null
	var search := _search(s)
	search.run()
	var next := search.left()
	next.visit = s.visit + 1
	next.minutes_total = float(SECOND[s.night].minutes)
	next.minutes_left = next.minutes_total
	return next


func _fill_to_mark(s: BarrelState) -> void:
	var wine := BarrelWine.new(s)
	for x in s.hatch:
		var i := MARK_ROW * s.width + x
		if wine.node(i) >= 0:
			wine.set_level(i, MARK_PART)
			break
	wine.settle()
	s.wine = wine.to_tiles()


func air_info(s: GameState) -> Dictionary:
	return BarrelSenses.air(s as BarrelState)


func run_search(s: GameState) -> SearchResult:
	return _search(s).run()


func _search(s: GameState) -> BarrelSearch:
	return BarrelSearch.new(s as BarrelState, night_info(s.night, s.visit).checks)
