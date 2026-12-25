class_name FarmPlace
extends RefCounted
## The rules of the evening: what can be done to the kitchen, what it costs, and what is known of the visit.

enum Job { NAIL, RUG, TABLE, TIDY, BLANKET, MOVE }

const MINUTES := 14.0
const CREAKING: Array[int] = [4, 7, 11]
const SAWDUST := 5
const KEY := 11 ## Where the key of his watch falls through: beside the loose board next to the window.
const RUG_WIDE := 3
const TABLE_FROM := 4
const TABLE_TO := 8
const BLANKETS := 2 ## One in the chest. The other hangs over a chair, where it is one too many.
const COST: Dictionary[int, float] = {Job.NAIL: 3.0, Job.RUG: 2.0, Job.TABLE: 4.0, Job.TIDY: 1.0, Job.BLANKET: 2.0, Job.MOVE: 0.0}

## The three below. dust: how fast a cough comes by itself, per second. fear: how much faster with boots right overhead.
const FOLK: Array[Dictionary] = [
	{"id": &"hider", "dust": 0.006, "fear": 0.036},
	{"id": &"old", "dust": 0.018, "fear": 0.022},
	{"id": &"small", "dust": 0.003, "fear": 0.055},
]


static func new_game() -> FarmState:
	var s := FarmState.new()
	s.boards.resize(FarmState.BOARDS)
	for b in CREAKING:
		s.boards[b] |= FarmState.Flag.CREAKS
	s.minutes_total = MINUTES
	s.minutes_left = MINUTES
	_mark(s)
	return s


## Fixed order: keys 1 to 6. aim says what `at` is: a board, one of s.clues, the number of somebody below, or Vector2i(who, board).
static func jobs() -> Array[Dictionary]:
	return [
		{"job": Job.NAIL, "id": &"nail", "cost": COST[Job.NAIL], "aim": &"board"},
		{"job": Job.RUG, "id": &"rug", "cost": COST[Job.RUG], "aim": &"board"},
		{"job": Job.TABLE, "id": &"table", "cost": COST[Job.TABLE], "aim": &"board"},
		{"job": Job.TIDY, "id": &"tidy", "cost": COST[Job.TIDY], "aim": &"clue"},
		{"job": Job.BLANKET, "id": &"blanket", "cost": COST[Job.BLANKET], "aim": &"folk"},
		{"job": Job.MOVE, "id": &"move", "cost": COST[Job.MOVE], "aim": &"folk_to"},
	]


## Can this be done here? {ok, cost, reason}. Rug and table are aimed at with their leftmost board.
static func check(s: FarmState, job: int, at: Variant) -> Dictionary:
	var cost: float = COST.get(job, 0.0)
	var why := ""
	match job:
		Job.NAIL:
			if not at is int or not s.has(at, FarmState.Flag.CREAKS):
				why = "This board is quiet as it is"
			elif s.has(at, FarmState.Flag.NAILED):
				why = "It is nailed down"
		Job.RUG:
			if not at is int or at < 1 or at + RUG_WIDE > FarmState.BOARDS:
				why = "The rug does not fit there"
			elif s.rug() == at:
				why = "It lies there"
		Job.TABLE:
			if not at is int or at < TABLE_FROM or at > TABLE_TO:
				why = "Something else stands there"
			elif at == s.table:
				why = "It stands there"
			else:
				cost *= absi(at - s.table)
		Job.TIDY:
			if not (at is StringName or at is String) or not s.clues.has(StringName(at)):
				why = "Nothing to put away here"
		Job.BLANKET:
			if not at is int or at < 0 or at >= FOLK.size():
				why = "Nobody lies there"
			elif s.blankets[at]:
				why = "They have one"
			elif s.blankets.count(true) >= BLANKETS:
				why = "There are only two blankets"
		Job.MOVE:
			if not at is Vector2i or at.x < 0 or at.x >= FOLK.size() or at.y < FarmState.HOLLOW.x or at.y + 1 > FarmState.HOLLOW.y:
				why = "The hollow ends there"
			elif s.folk[at.x] == at.y:
				why = "They lie there"
			else:
				for i in FOLK.size():
					if i != at.x and absi(s.folk[i] - at.y) < 2:
						why = "Somebody lies there"
	if why == "" and cost > s.minutes_left:
		why = "That takes one minute" if int(cost) == 1 else "That takes %d minutes" % int(cost)
	return {"ok": why == "", "cost": cost, "reason": why}


## The kitchen after the job. Asks check first: what is not allowed changes nothing.
static func apply(s: FarmState, job: int, at: Variant) -> FarmState:
	var c := check(s, job, at)
	if not c.ok:
		return s
	var n := s.copy()
	n.minutes_left -= c.cost
	match job:
		Job.NAIL:
			n.boards[at] |= FarmState.Flag.NAILED
		Job.RUG:
			for b in FarmState.BOARDS:
				n.boards[b] = n.boards[b] & ~FarmState.Flag.RUG | (FarmState.Flag.RUG if b >= at and b < at + RUG_WIDE else 0)
		Job.TABLE:
			n.table = at
		Job.TIDY:
			n.clues.erase(StringName(at))
		Job.BLANKET:
			n.blankets[at] = true
			if n.blankets.count(true) == BLANKETS:
				n.clues.erase(&"blanket") # it is of use now
		Job.MOVE:
			n.folk[at.x] = at.y
	_mark(n)
	return n


static func _mark(s: FarmState) -> void:
	for b in FarmState.BOARDS:
		s.boards[b] &= ~FarmState.Flag.CLUE
	for c in s.clues:
		s.boards[s.clue_at(c)] |= FarmState.Flag.CLUE


## What he will do, in order: {id, path: the boards he walks over, at: where he stops, sees: boards of the floor he looks at,
## clues: what he notices there, listens: how far he hears a breath, or -1}. For the list, and for pointing at a line of it.
static func plan(s: FarmState = null) -> Array[Dictionary]:
	if s == null:
		s = new_game()
	var seat := s.his_chair()
	var out: Array[Dictionary] = []
	out.append(_line(&"arrive", FarmState.DOOR, FarmState.DOOR, [], [], -1))
	out.append(_line(&"sit", FarmState.DOOR, seat, range(seat - 3, seat + 4), [&"sawdust", &"blanket"], Visit.REACH))
	out.append(_line(&"milk", seat, seat, [], [], -1))
	out.append(_line(&"dresser", seat, FarmState.DRESSER, [], [&"cup"], Visit.REACH))
	out.append(_line(&"window", FarmState.DRESSER, FarmState.WINDOW, range(9, FarmState.BOARDS), [], -1 if s.has(KEY, FarmState.Flag.RUG) else Visit.REACH))
	out[-1]["key"] = KEY # it lies there on the rug, or falls through
	out.append(_line(&"stove", FarmState.WINDOW, FarmState.STOVE, range(2, 6), [&"mitten"], Visit.REACH))
	out.append(_line(&"again", FarmState.STOVE, seat, [], [], -1))
	out.append(_line(&"turn", seat, seat, [], [], FarmState.BOARDS))
	out.append(_line(&"leave", seat, FarmState.DOOR, [], [], -1))
	return out


static func _line(id: StringName, from: int, to: int, sees: Array, clues: Array, listens: int) -> Dictionary:
	var path: Array[int] = []
	var b := from
	while b != to:
		b += signi(to - b)
		path.append(b)
	return {"id": id, "from": from, "at": to, "path": path, "sees": sees, "clues": clues, "listens": listens}
