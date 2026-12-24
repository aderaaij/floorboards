extends "res://tests/test_case.gd"
## The hideouts in the wooden horse that the other tests are about, drawn as they are when done, and built through apply.
## . open, o stone, % straw, # brace, @ the player. Rows from the ears down, columns 1 to 13.

const DRAWN: Array[Dictionary] = [
	{"key": "n1a", "what": "on end at the tail, on straw, a stone in the hind leg", "night": 1, "visit": 0, "from": "", "cost": 3, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"@.........",
		"@.........",
		"%.........",
		" .      o",]},
	{"key": "n1a2", "what": "the same, one night on", "night": 2, "visit": 0, "from": "n1a", "cost": 7, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"@@......%.",
		"%.......%%",
		" o      %",]},
	{"key": "n1b", "what": "lying at the chest between straw", "night": 1, "visit": 0, "from": "", "cost": 5, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		".....%@@..",
		".....%%%..",
		" %      .",]},
	{"key": "n1b2", "what": "the same, one night on", "night": 2, "visit": 0, "from": "n1b", "cost": 4, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"@@...%....",
		"%....%%%..",
		" o      .",]},
	{"key": "n1c", "what": "in the middle", "night": 1, "visit": 0, "from": "", "cost": 5, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"..%.@@....",
		"..%%.%.%..",
		" .      .",]},
	{"key": "n1c2", "what": "the middle, one night on", "night": 2, "visit": 0, "from": "n1c", "cost": 4, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"..%.@@%...",
		"..%%.%%%..",
		" o      .",]},
	{"key": "n1d", "what": "braced at the tail", "night": 1, "visit": 0, "from": "", "cost": 5, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"@.........",
		"@.........",
		"#.........",
		" .      o",]},
	{"key": "n2a", "what": "the middle between bales", "night": 2, "visit": 0, "from": "", "cost": 8, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"%...@@%...",
		"%...%.%%..",
		" o      .",]},
	{"key": "n2a3", "what": "up in the neck, for the low gate", "night": 3, "visit": 0, "from": "n2a", "cost": 14, "horse": [
		"         ..",
		"         ....",
		"        ...%%",
		"       ..@.",
		"........%@",
		"........%%",
		"%.....%%%%",
		"%%%.%%%%%%",
		" o      %",]},
	{"key": "n2b", "what": "at the chest", "night": 2, "visit": 0, "from": "", "cost": 9, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"%.....@@%.",
		"%.....%.%%",
		" o      %",]},
	{"key": "n2b3", "what": "from the chest into the head, and out of it in time", "night": 3, "visit": 0, "from": "n2b", "cost": 12, "horse": [
		"         ..",
		"         ...%",
		"        ..@@%",
		"       ....",
		"........%.",
		"%.......%%",
		"%...%.%.%%",
		"%..%%.%%%%",
		" o      %",]},
	{"key": "n2c", "what": "braced high at the tail", "night": 2, "visit": 0, "from": "", "cost": 10, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"@@........",
		"%.........",
		"#..%......",
		"...%%..%..",
		" o      .",]},
	{"key": "n2d", "what": "a braced corner in the middle", "night": 2, "visit": 0, "from": "", "cost": 11, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"%...@@%...",
		"%...%.%%..",
		" o      #",]},
	{"key": "n2d3", "what": "on straw over the front leg", "night": 3, "visit": 0, "from": "n2d", "cost": 14, "horse": [
		"         ..",
		"         ..%.",
		"        ...%%",
		"       ....",
		"..........",
		"......@@..",
		"%.%.%%%..%",
		"%%%.%%%%%%",
		" o      %",]},
	{"key": "n3a", "what": "in a braced corner high at the tail", "night": 3, "visit": 0, "from": "", "cost": 17, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"@@#.......",
		"#.........",
		".........%",
		"%.%.%%%%.o",
		" %      %",]},
	{"key": "n3a4", "what": "down into the hind leg, with somebody on top", "night": 4, "visit": 0, "from": "n3a", "cost": 8, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"#@%......%",
		"%@%.%%%%.%",
		" %      %",]},
	{"key": "n3b", "what": "low at the chest, packed in", "night": 3, "visit": 0, "from": "", "cost": 20, "horse": [
		"         ..",
		"         ....",
		"        ..%%%",
		"       ...%",
		"..........",
		".......%..",
		".%%..%%%@@",
		"%%%.%%%%.%",
		" %      %",]},
	{"key": "n3b4", "what": "the same straw, stones at the tail", "night": 4, "visit": 0, "from": "n3b", "cost": 3, "horse": [
		"         ..",
		"         ....",
		"        ..%%%",
		"       ...%",
		"..........",
		"..@@...%..",
		".%o..%%%..",
		"%%%.%%%%.%",
		" %      %",]},
	{"key": "n4a", "what": "on end at the chest", "night": 4, "visit": 0, "from": "", "cost": 13, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ...%",
		".........@",
		".........@",
		".........%",
		"o.%o.%%.%%",
		" %      %",]},
	{"key": "n4a5", "what": "into the neck for the last patrol", "night": 4, "visit": 1, "from": "n4a", "cost": 4, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ..@@",
		"..........",
		"..........",
		"..........",
		"...%%%%%.%",
		" .      %",]},
	{"key": "n4a6", "what": "into the head, behind the teeth", "night": 4, "visit": 1, "from": "n4a", "cost": 5, "horse": [
		"         ..",
		"         ....",
		"        ..@@%",
		"       ....",
		"..........",
		"..........",
		"..........",
		"...%%%%%.%",
		" .      %",]},
	{"key": "n4b", "what": "low in the middle, stones behind", "night": 4, "visit": 0, "from": "", "cost": 15, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ....",
		"..........",
		"..........",
		"%%..@@..%%",
		"o%..%.%%%%",
		" o      %",]},
	{"key": "n4b5", "what": "up into the neck", "night": 4, "visit": 1, "from": "n4b", "cost": 5, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ..@@",
		"..........",
		"..........",
		"..........",
		"...%%%%%%%",
		" .      %",]},
	{"key": "n4c", "what": "lying at the chest, stones at the tail", "night": 4, "visit": 0, "from": "", "cost": 16, "horse": [
		"         ..",
		"         ....",
		"        ...%.",
		"       ...%",
		"..........",
		"........@@",
		"..%......%",
		".o%o%%.%%%",
		" %      %",]},
	{"key": "n4c5", "what": "the neck again, on more straw", "night": 4, "visit": 1, "from": "n4c", "cost": 6, "horse": [
		"         ..",
		"         ....",
		"        .....",
		"       ..@@",
		"..........",
		"..........",
		"..........",
		"...%%%%%%%",
		" .      %",]},
]

var horse: HorsePlace = HorsePlace.new()
var built: Dictionary[String, HorseState] = {}
var jobs: Array = [] ## What the last refit did, as [job, x, y].


## Builds everything in DRAWN, each from an untouched horse or from the hideout it says, a patrol or a night later.
func build_all() -> void:
	for d in DRAWN:
		var s: HorseState = horse.fresh_night(d.night)
		if d.from != "":
			var was: HorseState = built[d.from]
			ok(not horse.run_search(was).found, "%s is survived" % d.from)
			s = horse.next_visit(was) if d.visit > 0 else horse.next_night(was)
		built[d.key] = refit(s, d.horse)
		ok(built[d.key] != null, "%s (%s) can be built" % [d.key, d.what])


## The state as drawn: {grid, seat}, on top of what is wood in s.
func drawing(s: HorseState, rows: Array) -> Dictionary:
	var grid := s.grid.duplicate()
	var seat: Array[Vector3i] = []
	for y in s.height:
		for x in s.width:
			var p := Vector3i(x, y, 0)
			if s.tile(p) == HorseState.Tile.HULL:
				continue
			var row: String = rows[y] if y < rows.size() else ""
			var c := row[x - 1] if x - 1 < row.length() else "."
			if c == "@":
				seat.append(p)
			grid[s.idx(p)] = {"o": HorseState.Tile.STONE, "%": HorseState.Tile.STRAW, "#": HorseState.Tile.BRACE}.get(c, HorseState.Tile.OPEN)
	if seat.size() == 2 and seat[0].y < seat[1].y: # The lower one comes first.
		seat.reverse()
	return {"grid": grid, "seat": seat}


## Builds what is drawn, by jobs only: take away what is wrong, then put in what is missing from the bottom up. The player
## steps aside when they are in the way. Null when that does not get there.
func refit(s: HorseState, rows: Array) -> HorseState:
	var want := drawing(s, rows)
	jobs.clear()
	for turn in 300:
		if s.grid == want.grid:
			return to_seat(s, want.seat)
		var next := _one_job(s, want)
		if next == null:
			next = _aside(s, want)
		if next == null:
			return null
		s = next
	return null


func _one_job(s: HorseState, want: Dictionary) -> HorseState:
	const JOB := {HorseState.Tile.STONE: Place.Job.STONE, HorseState.Tile.STRAW: Place.Job.STRAW, HorseState.Tile.BRACE: Place.Job.BRACE}
	for i in s.grid.size():
		if s.grid[i] != want.grid[i] and s.grid[i] != HorseState.Tile.OPEN:
			var next: HorseState = horse.apply(s, Place.Job.REMOVE, s.pos(i))
			if next:
				jobs.append([Place.Job.REMOVE, i % s.width, s.pos(i).y])
				return next
	for brace: bool in [true, false]:
		for i in range(s.grid.size() - 1, -1, -1):
			if s.grid[i] == want.grid[i] or (want.grid[i] == HorseState.Tile.BRACE) != brace or s.grid[i] != HorseState.Tile.OPEN:
				continue
			var next: HorseState = horse.apply(s, JOB[want.grid[i]], s.pos(i))
			if next and next.tile(s.pos(i)) == want.grid[i]: # Not when it would fall further down.
				jobs.append([JOB[want.grid[i]], i % s.width, s.pos(i).y])
				return next
	return null


func _aside(s: HorseState, want: Dictionary) -> HorseState:
	var done := jobs.duplicate()
	var best: HorseState = null
	var how: Array = []
	for i in s.grid.size():
		var next := s
		for click in 4:
			next = horse.apply(next, Place.Job.MOVE, s.pos(i))
			if next == null:
				break
			var free := true
			for p in next.seat:
				free = free and want.grid[s.idx(p)] == HorseState.Tile.OPEN
			if next.seat != s.seat and (free or best == null) and _one_job(next, want):
				best = next
				how = []
				for k in click + 1:
					how.append([Place.Job.MOVE, i % s.width, s.pos(i).y])
			if best and free:
				jobs = done + how
				return best
	jobs = done + how
	return best


func to_seat(s: HorseState, seat: Array[Vector3i]) -> HorseState:
	for p in seat:
		var t := s
		for click in 5:
			if t == null:
				break
			if t.seat == seat:
				for k in click:
					jobs.append([Place.Job.MOVE, p.x, p.y])
				return t
			t = horse.apply(t, Place.Job.MOVE, p)
	return null


## With all the time in the world.
func rich(s: HorseState) -> HorseState:
	var t: HorseState = s.copy()
	t.minutes_left = 9999.0
	t.minutes_total = 9999.0
	return t


## An untouched horse with this drawn in it, however long it took.
func drawn(night: int, rows: Array, visit: int = 0) -> HorseState:
	var s: HorseState = rich(horse.fresh_night(night))
	var want := drawing(s, rows)
	s.grid = want.grid
	s.seat = want.seat
	s.player = s.seat[0]
	s.visit = visit
	return s
