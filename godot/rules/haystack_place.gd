class_name HaystackPlace
extends Place
## The haystack. DESIGN-HAYSTACK.md says why each rule exists; HaystackSenses knows what shows, HaystackSearch plays the visit.

const W := 17
const H := 11
## The first and last column of hay in each row, from the top row of the stack down.
const SHAPE: Array[Array] = [[6, 10], [5, 11], [4, 12], [3, 13], [2, 14], [1, 15], [1, 15], [1, 15], [1, 15]]

const COST_PULL := 2
const COST_STUFF := 1
const COST_BOARD := 3
const COST_COMB := 4
const COST_REMOVE := 1
const ARMS := 4
## Hay holds itself up over a hollow this wide.
const SPAN := 3

## A night is a list of patrols; minutes is the evening, or the gap before the second. Rows count from the empty one above
## the stack, columns from the empty one beside it. Checks: look; stab: count, sides
## ("dog" is the side the dog pulled to), reach, and spots [side, row or column] for when nothing looks disturbed;
## dog: strength; cart: side and columns.
const NIGHTS: Array[Dictionary] = [
	{"title": "A fork", "patrols": [
		{"minutes": 20, "briefing": "One soldier with a hayfork. He stabs where the hay looks disturbed, so mind what you leave behind.",
			"checks": [
				{"kind": "look", "text": "Walks round with a lantern. No holes, no bare boards", "minutes": 4},
				{"kind": "stab", "text": "Stabs 3 times, from left and right, 4 packed tiles deep. Boards go thunk", "count": 3, "sides": ["left", "right"], "reach": 4,
					"spots": [["left", 8], ["right", 8], ["left", 6]], "minutes": 6},
			]},
	]},
	{"title": "A longer fork", "patrols": [
		{"minutes": 26, "briefing": "He has a longer fork now, and a ladder. Eight stabs. First where the hay looks wrong, then into the sides, and what he has left from above.",
			"checks": [
				{"kind": "look", "text": "Walks round with a lantern. No holes, no bare boards", "minutes": 4},
				{"kind": "stab", "text": "Stabs 8 times, from the sides or above, 6 packed tiles deep. Boards go thunk", "count": 8, "sides": ["left", "right", "above"],
					"reach": 6, "spots": [["left", 6], ["right", 6], ["left", 5], ["right", 5], ["left", 7], ["right", 7],
						["above", 8], ["above", 7]], "minutes": 12},
			]},
	]},
	{"title": "The dog", "patrols": [
		{"minutes": 32, "briefing": "The dog goes first, and he stabs where it pulls. Your scent runs through hollows and loose hay. A board stops it.",
			"checks": [
				{"kind": "dog", "text": "Leads a dog along the foot. It smells you through loose hay", "strength": 13.0, "minutes": 6},
				{"kind": "look", "text": "Walks round with a lantern. No holes, no bare boards", "minutes": 4},
				{"kind": "stab", "text": "Stabs 9 times, from the side the dog likes or above, 7 packed tiles deep. Boards go thunk", "count": 9, "sides": ["dog", "above"], "reach": 7,
					"spots": [["left", 6], ["right", 6], ["above", 8], ["above", 7], ["above", 9],
						["left", 5], ["right", 5], ["left", 7], ["right", 7]], "minutes": 12},
			]},
	]},
	{"title": "They need the hay", "patrols": [
		{"minutes": 32, "briefing": "Two patrols tonight. The first needs hay for the horses, and takes the left side of the stack. The second comes 14 minutes later, with the dog.",
			"checks": [
				{"kind": "cart", "text": "Forks the 5 columns on the left onto a cart, and sees what was behind them", "side": "left", "columns": 5, "minutes": 20},
				{"kind": "look", "text": "Walks round with a lantern. No holes, no bare boards", "minutes": 4},
				{"kind": "stab", "text": "Stabs 4 times, from the right or above, 5 packed tiles deep. Boards go thunk", "count": 4, "sides": ["right", "above"], "reach": 5,
					"spots": [["right", 7], ["above", 9], ["right", 5], ["above", 11]], "minutes": 6},
			]},
		{"title": "The dog again", "minutes": 14, "briefing": "The left side of the stack is on the cart, and you are nearer to the outside than you were. Now they bring the dog, and they know the hay is thin there.",
			"checks": [
				{"kind": "dog", "text": "Leads a dog along the foot. It smells you through loose hay", "strength": 9.0, "minutes": 6},
				{"kind": "look", "text": "Walks round with a lantern. No holes, no bare boards", "minutes": 4},
				{"kind": "stab", "text": "Stabs 6 times, from the left or above, 6 packed tiles deep. Boards go thunk", "count": 6, "sides": ["left", "above"], "reach": 6,
					"spots": [["left", 6], ["above", 10], ["left", 8], ["left", 4], ["above", 9], ["above", 11]], "minutes": 12},
			]},
	]},
]


func id() -> String:
	return "haystack"


func title() -> String:
	return "The haystack"


func night_count() -> int:
	return NIGHTS.size()


func visit_count(night: int) -> int:
	return _patrols(night).size()


func _patrols(night: int) -> Array:
	return NIGHTS[clampi(night, 1, NIGHTS.size()) - 1].patrols


## Hay breathes, so how long he stays does not matter, and it is not told.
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
		{"job": Job.PULL, "name": "Pull", "price": str(COST_PULL), "needs_tile": true},
		{"job": Job.STUFF, "name": "Stuff", "price": str(COST_STUFF), "needs_tile": true},
		{"job": Job.BOARD, "name": "Board", "price": str(COST_BOARD), "needs_tile": true},
		{"job": Job.COMB, "name": "Comb", "price": str(COST_COMB), "needs_tile": true},
		{"job": Job.REMOVE, "name": "Remove", "price": str(COST_REMOVE), "needs_tile": true},
		{"job": Job.MOVE, "name": "Move", "price": "free", "needs_tile": true},
	]


func new_game() -> GameState:
	return fresh_night(1)


## An untouched stack. Every night can be survived from one, so this is always a way out.
func fresh_night(night: int) -> GameState:
	var s := HaystackState.new()
	s.night = clampi(night, 1, NIGHTS.size())
	s.minutes_total = float(_patrols(s.night)[0].minutes)
	s.minutes_left = s.minutes_total
	s.depth = 1
	s.width = W
	s.height = H
	for part: PackedByteArray in [s.grid, s.loose, s.stack, s.combed, s.marks]:
		part.resize(W * H)
	for k in SHAPE.size():
		for x in range(SHAPE[k][0], SHAPE[k][1] + 1):
			s.grid[(k + 1) * W + x] = HaystackState.Tile.HAY
	s.stack = s.grid.duplicate()
	for x in W:
		s.grid[(H - 1) * W + x] = HaystackState.Tile.GROUND
	_stand(s, "left")
	return s


## Puts the player beside the stack.
func _stand(s: HaystackState, side: String) -> void:
	s.player = Vector3i(0 if side == "left" else W - 1, s.foot(), 0)
	s.seat = [s.player, s.player + Vector3i(0, -1, 0)]
	s.outside = true


# --- Building ---------------------------------------------------------------------------------------------------

func check(s: GameState, job: int, at: Vector3i) -> Dictionary:
	var cost := _cost(job)
	var reason: String = _try(s as HaystackState, job, at, false).reason
	if reason == "" and cost > s.minutes_left:
		reason = "Not enough time left"
	return {"ok": reason == "", "cost": cost, "reason": reason}


func apply(s: GameState, job: int, at: Vector3i) -> GameState:
	var cost := _cost(job)
	if cost > s.minutes_left:
		return null
	var result := _try(s as HaystackState, job, at, true)
	if result.reason != "":
		return null
	var next: HaystackState = result.state
	next.minutes_left -= float(cost)
	return next


func _cost(job: int) -> int:
	match job:
		Job.PULL:
			return COST_PULL
		Job.STUFF:
			return COST_STUFF
		Job.BOARD:
			return COST_BOARD
		Job.COMB:
			return COST_COMB
		Job.REMOVE:
			return COST_REMOVE
	return 0


## Does the job on a copy: {state: HaystackState, reason: String}. The reason says why it cannot be done, or is "".
## When nobody will use the state, marks is not brought up to date.
func _try(s: HaystackState, job: int, at: Vector3i, whole: bool) -> Dictionary:
	var reason := _problem(s, job, at)
	if reason != "" or (not whole and job != Job.PULL and job != Job.REMOVE):
		return {"state": null, "reason": reason}
	var next: HaystackState = s.copy()
	var i := s.idx(at)
	match job:
		Job.MOVE:
			var spot := seat_at(s, at)
			next.outside = spot.is_empty()
			if spot.is_empty():
				_stand(next, "left" if at.x * 2 < W else "right")
			else:
				next.seat = spot
				next.player = spot[0]
		Job.PULL:
			next.grid[i] = HaystackState.Tile.OPEN
			next.loose[i] = 0
			next.combed[i] = 0
			next.holes = _without(next.holes, at)
			next.carried += 1
		Job.STUFF:
			next.grid[i] = HaystackState.Tile.HAY
			next.loose[i] = 1
			next.combed[i] = 0
			next.carried -= 1
		Job.BOARD:
			next.grid[i] = HaystackState.Tile.BOARD
		Job.REMOVE:
			next.grid[i] = HaystackState.Tile.OPEN
		Job.COMB:
			next.combed[i] = 1
			next.holes = _without(next.holes, at)
	if job == Job.PULL or job == Job.REMOVE:
		_drop_player(next)
		if not sag(next):
			return {"state": null, "reason": "The hay above would come down on you"}
	if whole:
		HaystackSenses.refresh(next)
	return {"state": next, "reason": ""}


func _without(holes: Array[Dictionary], at: Vector3i) -> Array[Dictionary]:
	return holes.filter(func(h: Dictionary) -> bool: return h.from != at)


func _problem(s: HaystackState, job: int, at: Vector3i) -> String:
	if not s.inside(at):
		return "That is outside"
	var i := s.idx(at)
	var t := s.grid[i]
	if t == HaystackState.Tile.GROUND:
		return "The ground is too hard"
	match job:
		Job.PULL:
			if t != HaystackState.Tile.HAY:
				return "There is no hay here"
			if s.carried >= ARMS:
				return "Your arms are full. Stuff some hay back first"
			if not _touches(s, i):
				return "You cannot reach that"
			return ""
		Job.STUFF:
			if s.carried == 0:
				return "Your arms are empty. Pull some hay first"
			if t != HaystackState.Tile.OPEN:
				return "There is no room here"
			if s.seat.has(at) and not s.outside:
				return "You are in the way"
			if at.x == 0 or at.x == W - 1 or at.y == 0:
				return "Hay lying loose in the yard would not help"
			if _would_fall(s, at):
				return "It would fall. Start lower"
			return "" if s.in_reach(at) else "You cannot reach that"
		Job.BOARD:
			if t != HaystackState.Tile.OPEN:
				return "Pull the hay out first" if t == HaystackState.Tile.HAY else "There is a board already"
			if s.seat.has(at) and not s.outside:
				return "You are in the way"
			if s.stack[i] == 0:
				return "A board only holds inside the stack"
			return "" if s.in_reach(at) else "You cannot reach that"
		Job.COMB:
			return _comb_problem(s, i)
		Job.REMOVE:
			if t != HaystackState.Tile.BOARD:
				return "There is no board here"
			return "" if s.in_reach(at) else "You cannot reach that"
		Job.MOVE:
			if t != HaystackState.Tile.OPEN:
				return "You need an open space"
			if not s.in_reach(at):
				return "You cannot reach that"
			if s.stack[i] == 0:
				return "You are already there" if s.outside and (at.x * 2 < W) == (s.player.x * 2 < W) else ""
			var spot := seat_at(s, at)
			if spot.is_empty():
				return "You need two open tiles, side by side or one above the other"
			return "You are already there" if spot == s.seat else ""
	return "Not in the haystack"


func _comb_problem(s: HaystackState, i: int) -> String:
	if s.grid[i] != HaystackState.Tile.HAY:
		return "There is no hay here"
	if s.marks[i] == 0:
		return "It looks untouched already"
	var p := s.pos(i)
	var dent := 0
	for side in HaystackSenses.SIDES:
		var f := HaystackSenses.face(s, side, p.x if side == "above" else p.y)
		if f.at == p:
			dent = maxi(dent, int(f.dent))
	if dent > 1:
		return "Fill the hole first"
	if s.combed[i] == 0 and (s.loose[i] or dent > 0) or _has_hole(s, p):
		return ""
	if s.carried > 0 and p.y == s.foot():
		return "The hay from your arms shows here. Stuff it somewhere"
	return "There is a hollow close behind it. That shows, combed or not"


func _has_hole(s: HaystackState, p: Vector3i) -> bool:
	for h in s.holes:
		if h.from == p:
			return true
	return false


## Is the player beside this tile, or able to get there?
func _touches(s: HaystackState, i: int) -> bool:
	var reach := s.reach()
	for n in s.beside(i):
		if reach[n]:
			return true
	return false


## Digging away what they sat on lets the player down.
func _drop_player(s: HaystackState) -> void:
	while not s.outside and not s.seat.any(func(p: Vector3i) -> bool: return not s.seat.has(p + Vector3i(0, 1, 0)) and _held(s, p)):
		for k in s.seat.size():
			s.seat[k] += Vector3i(0, 1, 0)
		s.player = s.seat[0]


func _held(s: HaystackState, p: Vector3i) -> bool:
	return s.tile(p + Vector3i(0, 1, 0)) != HaystackState.Tile.OPEN


## The tiles the player would fill after a click on this one, lower left first: lying or sitting, with something under it.
## Where both fit, a click on the player's own place changes between them. Empty outside the stack, or without room.
func seat_at(s: HaystackState, at: Vector3i) -> Array[Vector3i]:
	var fits: Array[Array] = []
	var p := at
	while s.inside(p) and s.stack[s.idx(p)] and s.tile(p) == HaystackState.Tile.OPEN:
		for spot: Array in [[p, p + Vector3i(1, 0, 0)], [p + Vector3i(-1, 0, 0), p], [p, p + Vector3i(0, -1, 0)],
				[p + Vector3i(0, 1, 0), p]]:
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


func _fits(s: HaystackState, spot: Array) -> bool:
	var held := false
	for q: Vector3i in spot:
		if not s.inside(q) or s.tile(q) != HaystackState.Tile.OPEN or s.stack[s.idx(q)] == 0:
			return false
		held = held or (not spot.has(q + Vector3i(0, 1, 0)) and _held(s, q))
	return held


## Lets hay fall that nothing holds: a stretch over a hollow wider than SPAN, or one with nothing at either end. What falls
## is loose. False when it would fall on the player.
static func sag(s: HaystackState) -> bool:
	var y := s.height - 3
	while y >= 0:
		var fell := false
		var x := 0
		while x < s.width:
			if not _hangs(s, x, y):
				x += 1
				continue
			var to := x
			while to < s.width and _hangs(s, to, y):
				to += 1
			var held := _holds(s, x - 1, y) or _holds(s, to, y)
			if to - x > SPAN or not held:
				for k in range(x, to):
					if not s.outside and s.seat.has(Vector3i(k, y + 1, 0)):
						return false
					var i := y * s.width + k
					s.grid[i] = HaystackState.Tile.OPEN
					s.loose[i] = 0
					s.combed[i] = 0
					s.grid[i + s.width] = HaystackState.Tile.HAY
					s.loose[i + s.width] = 1
					s.combed[i + s.width] = 0
				fell = true
			x = to
		# What fell may fall on, and what lay on it may follow.
		y = mini(y + 1, s.height - 3) if fell else y - 1
	return true


## Would hay stuffed in here fall again? A narrow gap holds it, as sag does.
static func _would_fall(s: HaystackState, at: Vector3i) -> bool:
	if s.grid[(at.y + 1) * s.width + at.x] != HaystackState.Tile.OPEN:
		return false
	var from := at.x
	while from > 0 and _hangs(s, from - 1, at.y):
		from -= 1
	var to := at.x + 1
	while to < s.width and _hangs(s, to, at.y):
		to += 1
	return to - from > SPAN or not (_holds(s, from - 1, at.y) or _holds(s, to, at.y))


static func _hangs(s: HaystackState, x: int, y: int) -> bool:
	var i := y * s.width + x
	return s.grid[i] == HaystackState.Tile.HAY and s.grid[i + s.width] == HaystackState.Tile.OPEN


static func _holds(s: HaystackState, x: int, y: int) -> bool:
	return x >= 0 and x < s.width and s.grid[y * s.width + x] != HaystackState.Tile.OPEN


# --- The patrols ------------------------------------------------------------------------------------------------

func run_search(s: GameState) -> SearchResult:
	return HaystackSearch.new(s as HaystackState, night_info(s.night, s.visit).checks).run()


## Where he would stab now, for one check of the coming patrol: {from, dir, reach, marked}. From is the outside tile he aims
## at; marked is false for one of his usual spots. What the checks before it do is taken into account. Empty for other checks.
func stabs_for(s: GameState, check_index: int) -> Array[Dictionary]:
	var checks: Array[Dictionary] = night_info(s.night, s.visit).checks
	var none: Array[Dictionary] = []
	if check_index < 0 or check_index >= checks.size() or checks[check_index].kind != "stab":
		return none
	return HaystackSearch.new(s as HaystackState, checks).stabs(check_index)


## What the dog of this check would smell now: {left, right, strength, side, cost}. Left and right are what the scent spends
## on its way to the foot of the stack; the dog finds the player when that is no more than strength. Side is where it pulls.
func scent_for(s: GameState, check_index: int) -> Dictionary:
	var checks: Array[Dictionary] = night_info(s.night, s.visit).checks
	if check_index < 0 or check_index >= checks.size() or checks[check_index].kind != "dog":
		return {}
	return HaystackSearch.new(s as HaystackState, checks).scent(check_index)


## The stack as this patrol left it: hay carted off is gone and the stab holes are still there. Null after the last one.
func next_visit(s: GameState) -> GameState:
	if s.visit + 1 >= visit_count(s.night):
		return null
	var search := HaystackSearch.new(s as HaystackState, night_info(s.night, s.visit).checks)
	var next: HaystackState = search.left_behind()
	next.visit = s.visit + 1
	next.minutes_total = float(_patrols(s.night)[next.visit].minutes)
	next.minutes_left = next.minutes_total
	return next


## The hideout is kept; by the next evening the old stab holes have closed. Null after the last night.
func next_night(s: GameState) -> GameState:
	if s.night >= NIGHTS.size():
		return null
	var next: HaystackState = s.copy()
	next.night = s.night + 1
	next.visit = 0
	next.minutes_total = float(_patrols(next.night)[0].minutes)
	next.minutes_left = next.minutes_total
	next.holes = []
	HaystackSenses.refresh(next)
	return next


## Hay breathes.
func air_info(_s: GameState) -> Dictionary:
	return {"vented": true, "tiles": 2, "minutes": INF}
