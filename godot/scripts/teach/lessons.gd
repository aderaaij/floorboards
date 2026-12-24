class_name Lessons
extends RefCounted
## What is explained, when, and how often: once. The first night of a place shows the first few things to do, in the scene,
## one at a time and only while they are the next thing to do. A job or a check that is new on a later night gets one line.
##
## A new place: its case in first_night(), and its jobs and checks here. Without them nothing is shown.

## Said when the job is picked for the first time.
const JOBS: Dictionary[int, String] = {
	Place.Job.BOARDS: "Stops his eyes. Smoke still leaks through, slowly.",
	Place.Job.CLAY: "Stops eyes, smoke and air.",
	Place.Job.PIPE: "Brings air, or smoke. The end shows in the grass, unless it is under a bush.",
	Place.Job.SCATTER: "A big heap of dirt makes him stay longer.",
	Place.Job.HOSE: "Air goes through when both ends are dry, wine when both are wet.",
	Place.Job.STUFF: "Stops his eyes. His fork goes through loose hay as if it were air.",
	Place.Job.BOARD: "Stops the fork and the dog's nose. But he hears it when he hits one.",
	Place.Job.STONE: "As heavy as you are. It slides on a hill, and it is not quiet.",
	Place.Job.STRAW: "Soft, and nobody hears it. Stops the lantern, but not a spear.",
	Place.Job.BRACE: "Stays where you nail it. Stops a spear too.",
	Place.Job.COMB: "Makes loose hay look untouched. A hollow close behind it still shows.",
}
## Said beside the check on the first night that has one.
const CHECKS: Dictionary[String, String] = {
	"climb": "New. From the rope he sees along every straight line.",
	"smoke": "New. Smoke goes round corners. Boards let a little through, clay lets none.",
	"cut": "New. After this the end of a pipe stands bare.",
	"yard": "New. He looks for pipes in the grass first.",
	"pour": "New. The tap has to give wine, and the surface goes down.",
	"dog": "New. Your scent runs through loose hay and hollows.",
	"cart": "New. This hay does not come back.",
	"gate": "New. What is in the head falls out. It was 3 of the weight in front.",
	"spear": "New. A brace stops a spear. Straw only slows it.",
	"rider": "New. He sits in front. Put something heavy at the tail.",
	"knock": "New. All hollow is fine, and all full is fine.",
	"tail": "New. Stones and straw in the tail end would fall out.",
	"mouth": "New. He sees the whole head, unless something shuts it off.",
	"second": "New. A second patrol. In between you get a few minutes.",
}


## The next thing to show on the first night: {key, words, job, tile: Vector3i, or button: "come", "undo" or a check's number}.
## Empty when there is nothing. The key is what is remembered once it was done. For something bigger than a tile there are also
## room and walls: the tiles that stay open, and those that still have to be built.
static func first_night(place: Place, s: GameState, taught: Dictionary) -> Dictionary:
	var steps: Array[Dictionary] = []
	match place.id():
		"well":
			steps = _well(place, s)
		"barrel":
			steps = _barrel(place, s as BarrelState)
		"haystack":
			steps = _haystack(place, s as HaystackState)
		"horse":
			steps = _horse(place, s as HorseState)
	for step in steps:
		if not taught.has(step.key):
			if step.get("button") is String and step.button == "come":
				var r := place.run_search(s)
				if r.found:
					return _not_yet(place, r, taught)
			return step
	return {}


## Nobody is told to let him come while the rules know better. Points at what would go wrong instead, once.
static func _not_yet(place: Place, r: SearchResult, taught: Dictionary) -> Dictionary:
	var key := "not_yet_" + place.id()
	if taught.has(key):
		return {}
	if r.kind == "air":
		return {"key": key, "words": "Not yet. Look at your air first", "button": "air"}
	return {"key": key, "words": "Not yet. Look at this one again", "button": r.failed_check} if r.failed_check >= 0 else {}


## The very first night somebody plays: the jobs it takes. The others are there too, but they keep quiet.
const FIRST: Dictionary[String, Array] = {
	"well": [Place.Job.DIG, Place.Job.MOVE],
	"barrel": [Place.Job.WALL, Place.Job.BAIL, Place.Job.MOVE],
	"haystack": [Place.Job.PULL, Place.Job.STUFF, Place.Job.MOVE],
	"horse": [Place.Job.STONE, Place.Job.STRAW, Place.Job.MOVE],
}


static func _well(place: Place, s: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if s.player.x != s.well.x or s.player.z != s.well.y:
		out.append({"key": "well_come", "words": "Out of sight. Let him come and look", "button": "come"})
		return out
	for way: int in [1, -1]:
		var beside := s.player + Vector3i(way, 0, 0)
		if place.check(s, Place.Job.MOVE, beside).ok:
			out.append({"key": "well_move", "words": "Now get in", "job": Place.Job.MOVE, "tile": beside})
			return out
	for way: int in [1, -1]:
		var beside := s.player + Vector3i(way, 0, 0)
		if place.check(s, Place.Job.DIG, beside).ok:
			out.append({"key": "well_dig", "words": "Dig a hole to the side", "job": Place.Job.DIG, "tile": beside})
			break
	return out


static func _barrel(place: Place, s: BarrelState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not s.at_hatch():
		out.append({"key": "barrel_come", "words": "Inside. Let him come when you are ready", "button": "come"})
		return out
	# What is walled off from the hatch, if there is room in it.
	var seen: Dictionary[int, bool] = {}
	var queue: Array[Vector3i] = []
	for x in s.hatch:
		queue.append(Vector3i(x, 0, 0))
		seen[x] = true
	while not queue.is_empty():
		var p: Vector3i = queue.pop_back()
		for d in BarrelSenses.SIDES:
			var q := p + d
			if s.inside(q) and s.tile(q) == BarrelState.Tile.OPEN and not seen.has(s.idx(q)):
				seen[s.idx(q)] = true
				queue.append(q)
	for i in range(s.grid.size() - 1, -1, -1):
		if s.grid[i] != BarrelState.Tile.OPEN or seen.has(i):
			continue
		if place.check(s, Place.Job.MOVE, s.pos(i)).ok:
			out.append({"key": "barrel_in", "words": "Dry, and closed on all sides. Climb in", "job": Place.Job.MOVE, "tile": s.pos(i)})
			return out
		if s.is_wet(s.pos(i)) and _roomy(s, s.pos(i)) and place.check(s, Place.Job.BAIL, s.pos(i)).ok:
			out.append({"key": "barrel_bail", "words": "Closed on all sides. Bail it dry", "job": Place.Job.BAIL, "tile": s.pos(i)})
			return out
	out.append({"key": "barrel_check", "words": "Point here to see how far his rod goes", "button": 0})
	var plan := _room_plan(place, s)
	if not plan.is_empty():
		var n: int = plan.walls.size()
		out.append({"key": "barrel_wall", "words": "One more wall and it is closed" if n == 1 else "Wall off this room. %d walls to go" % n,
			"job": Place.Job.WALL, "tile": plan.walls[0], "room": plan.room, "walls": plan.walls})
	elif s.grid.has(BarrelState.Tile.WALL):
		out.append({"key": "barrel_undo", "words": "I see no room that closes in time. Undo gives minutes back", "button": "undo"})
	return out


## The room of two by two that takes the fewest walls from here, as {room, walls}: in time, dry, and out of his reach. The
## rules play it to the end before it is shown. Empty when there is none.
static func _room_plan(place: Place, s: BarrelState) -> Dictionary:
	const TRIES := 8
	var ways: Array[Dictionary] = []
	for y: int in [10, 11, 9, 8, 7, 6, 5, 4]:
		for x: int in [0, 7, 1, 6, 2, 5, 3, 4]:
			var room: Array[Vector3i] = [Vector3i(x, y - 1, 0), Vector3i(x + 1, y - 1, 0), Vector3i(x, y, 0), Vector3i(x + 1, y, 0)]
			if not room.all(func(p: Vector3i) -> bool: return s.inside(p) and s.tile(p) == BarrelState.Tile.OPEN):
				continue
			var walls: Array[Vector3i] = []
			for q: Vector3i in [Vector3i(x, y - 2, 0), Vector3i(x + 1, y - 2, 0), Vector3i(x - 1, y - 1, 0), Vector3i(x + 2, y - 1, 0),
					Vector3i(x - 1, y, 0), Vector3i(x + 2, y, 0), Vector3i(x, y + 1, 0), Vector3i(x + 1, y + 1, 0)]:
				if s.inside(q) and s.tile(q) == BarrelState.Tile.OPEN:
					walls.append(q)
			ways.append({"room": room, "walls": walls, "rank": walls.size() * 100 + ways.size()})
	ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)
	for w in ways.slice(0, TRIES):
		if not w.walls.is_empty() and _works(place, s, w):
			return w
	return {}


static func _works(place: Place, from: BarrelState, way: Dictionary) -> bool:
	var inside: Vector3i = way.room[2]
	var s: GameState = from
	for p: Vector3i in way.walls:
		s = place.apply(s, Place.Job.WALL, p)
		if s == null:
			return false
	while s != null and (s as BarrelState).is_wet(inside):
		s = place.apply(s, Place.Job.BAIL, inside)
	if s == null:
		return false
	s = place.apply(s, Place.Job.MOVE, inside)
	return s != null and not place.run_search(s).found


## Is this tile part of an open block of two by two?
static func _roomy(s: BarrelState, p: Vector3i) -> bool:
	for c: Vector3i in [Vector3i.ZERO, Vector3i(-1, 0, 0), Vector3i(0, -1, 0), Vector3i(-1, -1, 0)]:
		var all := true
		for d: Vector3i in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0)]:
			all = all and s.inside(p + c + d) and s.tile(p + c + d) == BarrelState.Tile.OPEN
		if all:
			return true
	return false


static func _haystack(place: Place, s: HaystackState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if s.outside:
		for i in range(s.grid.size() - 1, -1, -1):
			if s.stack[i] and s.grid[i] == HaystackState.Tile.OPEN and place.check(s, Place.Job.MOVE, s.pos(i)).ok:
				out.append({"key": "hay_in", "words": "Room for one. Crawl in", "job": Place.Job.MOVE, "tile": s.pos(i)})
				return out
		var row := s.foot() - 1
		var f := HaystackSenses.face(s, "left", row)
		if f.at != null and place.check(s, Place.Job.PULL, f.at).ok:
			out.append({"key": "hay_pull", "words": "Pull hay out, one tile after the other", "job": Place.Job.PULL, "tile": f.at})
		return out
	if s.carried > 0:
		var sight := HaystackSenses.plain(s)
		for i in s.grid.size():
			if s.stack[i] and sight[i] and not s.seat.has(s.pos(i)) and place.check(s, Place.Job.STUFF, s.pos(i)).ok:
				out.append({"key": "hay_stuff", "words": "Stuff the hole shut. That stops his eyes, not his fork", "job": Place.Job.STUFF, "tile": s.pos(i)})
				return out
	out.append({"key": "hay_check", "words": "Point here to see where he would stab now", "button": 1})
	out.append({"key": "hay_come", "words": "Dug in. Let him come when you are ready", "button": "come"})
	return out


## On end at the tail, with straw under them, and a stone in a front leg to make up for it.
static func _horse(place: Place, s: HorseState) -> Array[Dictionary]:
	const UNDER := Vector3i(1, 7, 0)
	const SPOT := Vector3i(1, 6, 0)
	const LEG := Vector3i(9, 8, 0)
	var out: Array[Dictionary] = [{"key": "horse_check", "words": "Point here to see what the hill does", "button": 0}]
	if s.tile(UNDER) != HorseState.Tile.STRAW:
		if place.check(s, Place.Job.STRAW, UNDER).ok:
			out.append({"key": "horse_straw", "words": "Put straw where you will slide to", "job": Place.Job.STRAW, "tile": UNDER})
		return out
	if s.seat[0] != SPOT:
		if place.check(s, Place.Job.MOVE, SPOT).ok:
			out.append({"key": "horse_move", "words": "Lie down on it", "job": Place.Job.MOVE, "tile": SPOT})
		return out
	if not s.upright():
		out.append({"key": "horse_up", "words": "Click again to sit up. The straw is small", "job": Place.Job.MOVE, "tile": SPOT})
		return out
	if HorseRide.lean(s) < -3 and place.check(s, Place.Job.STONE, LEG).ok:
		out.append({"key": "horse_stone", "words": "Too heavy at the tail now. A stone up front", "job": Place.Job.STONE, "tile": LEG})
		return out
	if absi(HorseRide.lean(s)) <= 3:
		out.append({"key": "horse_come", "words": "In balance, and out of the light. Let them have it", "button": "come"})
	return out


## The check on this night that was never there before in this place: {key, number, words}. For a night with two patrols that
## is the first with them, the number is -1.
static func new_check(place: Place, night: int, visit: int, taught: Dictionary) -> Dictionary:
	if night < 2:
		return {}
	var checks: Array = place.night_info(night, visit).get("checks", [])
	for i in checks.size():
		var kind: String = checks[i].kind
		if CHECKS.has(kind) and not taught.has("check_" + kind) and not _met(place, night, visit, kind):
			return {"key": "check_" + kind, "number": i, "words": CHECKS[kind]}
	if visit == 0 and place.visit_count(night) > 1 and not taught.has("check_second_" + place.id()):
		return {"key": "check_second_" + place.id(), "number": -1, "words": CHECKS.second}
	return {}


static func _met(place: Place, night: int, visit: int, kind: String) -> bool:
	for n in range(1, night + 1):
		for v in place.visit_count(n):
			if n == night and v >= visit:
				break
			for c: Dictionary in place.night_info(n, v).get("checks", []):
				if c.kind == kind:
					return true
	return false
