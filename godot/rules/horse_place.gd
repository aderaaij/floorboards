class_name HorsePlace
extends Place
## The wooden horse. DESIGN-HORSE.md says why each rule exists; HorseRide moves and weighs things, HorseSearch plays the journey.

const W := 15
const H := 10
## Where there is room inside, as [first, last] columns, from the ears down: the head, the neck, four rows of belly, and the
## top of the legs.
const SHAPE: Array[Array] = [[[10, 11]], [[10, 13]], [[9, 13]], [[8, 11]], [[1, 10]], [[1, 10]], [[1, 10]], [[1, 10]], [[2, 2], [9, 9]], []]
const FLOOR := 7 ## The last row of the belly.
const NECK := 3 ## The first row under the head.
const HATCH: Array[int] = [5, 6]
const MOUTH := Vector3i(13, 2, 0)

const COST_STONE := 2
const COST_STRAW := 1
const COST_BRACE := 3
const COST_REMOVE := 1

## A night is a list of patrols; minutes is the evening, or the gap before the second. Checks: hill: dir -1 is up, so that all
## that is loose goes to the tail; rut: limit is the most it may lean; rider: the same with somebody on its back, over a
## column; light: columns; knock: a row and its columns; spear: from, dir and reach; gate: rows of the head that go; tail:
## columns that go; mouth; out: the way to the hatch.
const NIGHTS: Array[Dictionary] = [
	{"title": "Nobody ordered a horse", "patrols": [
		{"minutes": 14, "briefing": "It stands at the gate, a present, with no card. One soldier would rather burn it, and nobody listens to him. They pull it uphill to their yard, with you inside. When they sleep, climb out.",
			"checks": [
				{"kind": "hill", "text": "Go uphill. What is loose slides to the tail and must land softly", "dir": -1, "minutes": 6},
				{"kind": "rut", "text": "Over a rut. It tips when one end is 4 heavier", "limit": 3, "minutes": 2},
				{"kind": "light", "text": "Hold a lantern under the belly. It shines up between the planks", "from": 1, "to": 10, "minutes": 4},
				{"kind": "out", "text": "Drink, and sleep. You have to get to the hatch", "minutes": 30},
			]},
	]},
	{"title": "Passed on", "patrols": [
		{"minutes": 16, "briefing": "It was a kind thought, and it was in the way. They have given it to the next garrison, on the other side of the hill. That is where you are going too, so you climb back in.",
			"checks": [
				{"kind": "hill", "text": "Go uphill. What is loose slides to the tail and must land softly", "dir": -1, "minutes": 6},
				{"kind": "hill", "text": "Go downhill. What is loose slides to the chest and must land softly", "dir": 1, "minutes": 5},
				{"kind": "rut", "text": "Over a rut. It tips when one end is 4 heavier", "limit": 3, "minutes": 2},
				{"kind": "light", "text": "Hold a lantern under the belly. It shines through the floor", "from": 1, "to": 10, "minutes": 4},
				{"kind": "out", "text": "Drink, and sleep. You have to get to the hatch", "minutes": 30},
			]},
	]},
	{"title": "A low gate", "patrols": [
		{"minutes": 28, "briefing": "The third garrison has a low gate and a good saw. The head makes the horse 3 heavier in front, until it is off. The soldier who trusts no presents has come along. He would like somebody to knock on it first.",
			"checks": [
				{"kind": "hill", "text": "Go uphill. What is loose slides to the tail and must land softly", "dir": -1, "minutes": 6},
				{"kind": "rut", "text": "Over a rut. It tips when one end is 4 heavier", "limit": 3, "minutes": 2},
				{"kind": "gate", "text": "Saw off the head and look down the neck. Nothing may fall out", "rows": 3, "minutes": 8},
				{"kind": "hill", "text": "Go downhill. What is loose slides to the chest and must land softly", "dir": 1, "minutes": 5},
				{"kind": "rut", "text": "Over the doorstep, now 3 lighter in front. It tips at 4 heavier", "limit": 3, "minutes": 2},
				{"kind": "light", "text": "Hold a lantern under the belly. It shines through the floor", "from": 1, "to": 10, "minutes": 4},
				{"kind": "knock", "text": "Knock low along the flank. Every knock should sound the same", "row": 6, "from": 1, "to": 10, "minutes": 3},
				{"kind": "out", "text": "Drink, and sleep. You have to get to the hatch", "minutes": 30},
			]},
	]},
	{"title": "A present for the general", "patrols": [
		{"minutes": 24, "briefing": "The head is back on, a little crooked. The last garrison is the general's, and the sergeant wants to arrive on horseback. One soldier has brought a spear. Then they leave you in the yard and go in to eat. It is a cold night, and 22 minutes later they are back for firewood.",
			"checks": [
				{"kind": "hill", "text": "Go uphill. What is loose slides to the tail and must land softly", "dir": -1, "minutes": 6},
				{"kind": "hill", "text": "Go downhill. What is loose slides to the chest and must land softly", "dir": 1, "minutes": 5},
				{"kind": "rider", "text": "The sergeant rides in. That is 6 more in front. It tips at 4 heavier", "column": 7, "limit": 3, "minutes": 4},
				{"kind": "knock", "text": "Knock high along the flank. Every knock should sound the same", "row": 5, "from": 1, "to": 10, "minutes": 3},
				{"kind": "spear", "text": "One of them throws a spear, in under the tail", "from": Vector3i(1, 6, 0), "dir": Vector3i(1, 0, 0), "reach": 8, "minutes": 2},
				{"kind": "light", "text": "Hold a lantern under the belly. It shines through the floor", "from": 1, "to": 10, "minutes": 4},
			]},
		{"title": "Firewood", "minutes": 22, "briefing": "He has said it for four nights, and it is cold enough now for them to listen, a little. They will only take the tail end. The horse stands still from here on.",
			"checks": [
				{"kind": "tail", "text": "Saw off 3 columns of tail and look in. Nothing may fall out", "columns": 3, "minutes": 8},
				{"kind": "mouth", "text": "One looks it in the mouth. He has been told not to", "minutes": 2},
				{"kind": "light", "text": "Hold a lantern under what is left", "from": 4, "to": 10, "minutes": 4},
				{"kind": "knock", "text": "Knock low along the flank. Every knock should sound the same", "row": 6, "from": 4, "to": 10, "minutes": 3},
				{"kind": "out", "text": "Sleep, at last by a warm stove. You have to get to the hatch", "minutes": 30},
			]},
	]},
]


func id() -> String:
	return "horse"


func title() -> String:
	return "The wooden horse"


func night_count() -> int:
	return NIGHTS.size()


func visit_count(night: int) -> int:
	return _patrols(night).size()


func _patrols(night: int) -> Array:
	return NIGHTS[clampi(night, 1, NIGHTS.size()) - 1].patrols


## There is air enough between the planks, so how long they take does not matter, and it is not told.
func night_info(night: int, visit: int = 0) -> Dictionary:
	var patrols: Array[Dictionary] = []
	for v in visit_count(night):
		var p := _patrol(night, v)
		p.erase("briefing")
		patrols.append(p)
	var info := _patrol(night, visit)
	info["patrols"] = patrols
	return info


func _patrol(night: int, visit: int) -> Dictionary:
	var n := NIGHTS[clampi(night, 1, NIGHTS.size()) - 1]
	var p: Dictionary = n.patrols[clampi(visit, 0, n.patrols.size() - 1)]
	var checks: Array[Dictionary] = []
	for c: Dictionary in p.checks:
		checks.append(c.duplicate(true))
	return {"title": p.get("title", n.title), "briefing": p.briefing, "minutes": p.minutes, "checks": checks}


func jobs() -> Array[Dictionary]:
	return [
		{"job": Job.STONE, "name": "Stone", "price": str(COST_STONE), "needs_tile": true},
		{"job": Job.STRAW, "name": "Straw", "price": str(COST_STRAW), "needs_tile": true},
		{"job": Job.BRACE, "name": "Brace", "price": str(COST_BRACE), "needs_tile": true},
		{"job": Job.REMOVE, "name": "Remove", "price": str(COST_REMOVE), "needs_tile": true},
		{"job": Job.MOVE, "name": "Move", "price": "free", "needs_tile": true},
	]


func new_game() -> GameState:
	return fresh_night(1)


## An empty horse. Every night can be survived from one, so this is always a way out.
func fresh_night(night: int) -> GameState:
	var s := HorseState.new()
	s.night = clampi(night, 1, NIGHTS.size())
	s.minutes_total = float(_patrols(s.night)[0].minutes)
	s.minutes_left = s.minutes_total
	s.depth = 1
	s.width = W
	s.height = H
	s.hatch = HATCH.duplicate()
	s.grid.resize(W * H)
	for y in H:
		for span: Array in SHAPE[y]:
			for x in range(span[0], span[1] + 1):
				s.grid[y * W + x] = HorseState.Tile.OPEN
	s.seat = [Vector3i(HATCH[0], FLOOR, 0), Vector3i(HATCH[1], FLOOR, 0)]
	s.player = s.seat[0]
	return s


# --- Building ---------------------------------------------------------------------------------------------------

func check(s: GameState, job: int, at: Vector3i) -> Dictionary:
	var cost := _cost(job)
	var reason: String = _try(s as HorseState, job, at).reason
	if reason == "" and cost > s.minutes_left:
		reason = "Not enough time left"
	return {"ok": reason == "", "cost": cost, "reason": reason}


func apply(s: GameState, job: int, at: Vector3i) -> GameState:
	var cost := _cost(job)
	var result := _try(s as HorseState, job, at)
	if result.reason != "" or cost > s.minutes_left:
		return null
	var next: HorseState = result.state
	next.minutes_left -= float(cost)
	return next


func _cost(job: int) -> int:
	match job:
		Job.STONE:
			return COST_STONE
		Job.STRAW:
			return COST_STRAW
		Job.BRACE:
			return COST_BRACE
		Job.REMOVE:
			return COST_REMOVE
	return 0


## Does the job on a copy: {state: HorseState, reason: String}. The reason says why it cannot be done, or is "".
func _try(s: HorseState, job: int, at: Vector3i) -> Dictionary:
	var reason := _problem(s, job, at)
	if reason != "":
		return {"state": null, "reason": reason}
	var next: HorseState = s.copy()
	var i := s.idx(at)
	match job:
		Job.MOVE:
			next.seat = seat_at(s, at)
			next.player = next.seat[0]
		Job.STONE:
			next.grid[i] = HorseState.Tile.STONE
		Job.STRAW:
			next.grid[i] = HorseState.Tile.STRAW
		Job.BRACE:
			next.grid[i] = HorseState.Tile.BRACE
		Job.REMOVE:
			next.grid[i] = HorseState.Tile.OPEN
	if job != Job.MOVE:
		if not HorseRide.settle(next):
			return {"state": null, "reason": "That would land on you"}
		while not HorseRide.rests(next):
			next.seat = [next.seat[0] + Vector3i(0, 1, 0), next.seat[1] + Vector3i(0, 1, 0)]
			next.player = next.seat[0]
	return {"state": next, "reason": ""}


func _problem(s: HorseState, job: int, at: Vector3i) -> String:
	if not s.inside(at) or s.tile(at) == HorseState.Tile.HULL:
		return "That is solid wood" if s.inside(at) and _is_wood(at) else "That is outside the horse"
	var t := s.tile(at)
	match job:
		Job.STONE, Job.STRAW, Job.BRACE:
			if t != HorseState.Tile.OPEN:
				return "There is something here already"
			if s.seat.has(at):
				return "You are in the way"
			if job == Job.BRACE and not _nailed(s, at):
				return "A brace has to be nailed to the hull, or to another brace"
		Job.REMOVE:
			return "There is nothing to remove here" if t == HorseState.Tile.OPEN else ""
		Job.MOVE:
			if t != HorseState.Tile.OPEN:
				return "You need an open space"
			var spot := seat_at(s, at)
			if spot.is_empty():
				return "You need two open tiles, side by side or one above the other"
			return "You are already there" if spot == s.seat else ""
	return ""


## Legs and the like, against the air around the horse.
static func _is_wood(at: Vector3i) -> bool:
	return at.y > FLOOR and (absi(at.x - 2) <= 1 or absi(at.x - 9) <= 1)


static func _nailed(s: HorseState, at: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
		var q := at + d
		if not s.inside(q) or s.tile(q) == HorseState.Tile.HULL or s.tile(q) == HorseState.Tile.BRACE:
			return true
	return false


## The tiles the player would fill after a click on this one: lying or upright, with something under it. Where both fit, a
## click on the player's own place changes between them. Empty when there is no room.
func seat_at(s: HorseState, at: Vector3i) -> Array[Vector3i]:
	var fits: Array[Array] = []
	var p := at
	while s.inside(p) and s.tile(p) == HorseState.Tile.OPEN:
		for spot: Array in [[p, p + Vector3i(1, 0, 0)], [p, p + Vector3i(0, -1, 0)], [p + Vector3i(-1, 0, 0), p],
				[p + Vector3i(0, 1, 0), p]]: # Lying and upright by turns.
			if _fits(s, spot):
				fits.append(spot)
		if not fits.is_empty():
			break
		p.y += 1
	if fits.is_empty():
		return []
	var now := fits.find(s.seat)
	var out: Array[Vector3i] = []
	out.assign(fits[(now + 1) % fits.size()])
	return out


func _fits(s: HorseState, spot: Array) -> bool:
	var held := false
	for q: Vector3i in spot:
		if not s.inside(q) or s.tile(q) != HorseState.Tile.OPEN:
			return false
		var under := q + Vector3i(0, 1, 0)
		held = held or (not spot.has(under) and s.tile(under) != HorseState.Tile.OPEN)
	return held


# --- The patrols ------------------------------------------------------------------------------------------------

func run_search(s: GameState) -> SearchResult:
	return _search(s).run()


func _search(s: GameState) -> HorseSearch:
	return HorseSearch.new(s as HorseState, night_info(s.night, s.visit).checks)


## The horse as it is when check number index of the coming patrol begins, whether or not the player gets that far.
func horse_at(s: GameState, index: int) -> HorseState:
	return _search(s).left_after(index)


## The horse as this patrol left it: everything lies where the road brought it. Null after the last patrol of the night.
func next_visit(s: GameState) -> GameState:
	if s.visit + 1 >= visit_count(s.night):
		return null
	var checks: Array = night_info(s.night, s.visit).checks
	var next := horse_at(s, checks.size())
	next.visit = s.visit + 1
	next.minutes_total = float(_patrols(s.night)[next.visit].minutes)
	next.minutes_left = next.minutes_total
	return next


## The hideout is kept as it was built, and what was sawn off is nailed on again. Null after the last night.
func next_night(s: GameState) -> GameState:
	if s.night >= NIGHTS.size():
		return null
	var next: HorseState = s.copy()
	next.night = s.night + 1
	next.visit = 0
	next.minutes_total = float(_patrols(next.night)[0].minutes)
	next.minutes_left = next.minutes_total
	return next


## Air is never a problem here. The number beside the clock is how far the horse leans.
func air_info(s: GameState) -> Dictionary:
	return {"vented": false, "tiles": 0, "minutes": float(absi(HorseRide.lean(s as HorseState))), "lean": HorseRide.lean(s as HorseState)}
