class_name WellPlace
extends Place
## The well. Everything is decided in Sim; this only passes it on.

const LOOK := {"kind": "look", "text": "Looks for pipes in the grass, then straight down the well", "yard": true}
const LOOK_ONLY := {"kind": "look", "text": "Looks straight down the well"} ## After a search of the yard, which has a line of its own.
const CLIMB := {"kind": "climb", "text": "Climbs down and looks into every opening"}
const CHECKS: Array[Array] = [
	[LOOK],
	[LOOK, CLIMB],
	[LOOK, CLIMB, {"kind": "smoke", "text": "Burns a smoke pot for 5 minutes", "amount": 5}],
	[LOOK, CLIMB, {"kind": "smoke", "text": "Burns a smoke pot for 25 minutes", "amount": 25}],
	[LOOK, CLIMB, {"kind": "smoke", "text": "Burns four smoke pots for 25 minutes", "amount": 25},
		{"kind": "cut", "text": "Cuts the bushes on the way out"}],
]
const SECOND: Dictionary[int, Array] = {
	5: [{"kind": "yard", "text": "Looks over the yard for pipes"}, LOOK_ONLY, CLIMB,
		{"kind": "smoke", "text": "Burns a smoke pot for 12 minutes", "amount": 12}],
}
## The yard and the look take him this long, and the climb as long again.
const WALK := 1


func id() -> String:
	return "well"


func title() -> String:
	return "The well"


func night_count() -> int:
	return Sim.NIGHT_COUNT


## stay: how long the air has to last. A heap that is too big makes it longer.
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
	var info := Sim.night_info(night, visit)
	var checks: Array[Dictionary] = []
	checks.assign(SECOND[night] if visit > 0 and SECOND.has(night) else CHECKS[clampi(night, 1, Sim.NIGHT_COUNT) - 1])
	info["checks"] = checks
	var patrol := Sim.patrol(night, visit)
	info["stay"] = int(patrol.smoke) + WALK * (2 if patrol.climbs else 1)
	return info


func visit_count(night: int) -> int:
	return Sim.visit_count(night)


func next_visit(s: GameState) -> GameState:
	return Sim.next_visit(s)


func jobs() -> Array[Dictionary]:
	return [
		{"job": Job.DIG, "name": "Dig", "price": "%d, stone %d" % [Sim.COST_DIG, Sim.COST_DIG_STONE], "needs_tile": true},
		{"job": Job.BOARDS, "name": "Boards", "price": str(Sim.COST_BOARDS), "needs_tile": true},
		{"job": Job.CLAY, "name": "Clay", "price": str(Sim.COST_CLAY), "needs_tile": true},
		{"job": Job.PIPE, "name": "Pipe", "price": "%d, stone %d" % [Sim.COST_PIPE, Sim.COST_PIPE_STONE], "needs_tile": true},
		{"job": Job.REMOVE, "name": "Remove", "price": str(Sim.COST_REMOVE), "needs_tile": true},
		{"job": Job.MOVE, "name": "Move", "price": "free", "needs_tile": true},
		{"job": Job.SCATTER, "name": "Scatter dirt", "price": str(Sim.COST_SCATTER), "needs_tile": false},
	]


func new_game() -> GameState:
	return Sim.new_game()


func check(s: GameState, job: int, at: Vector3i) -> Dictionary:
	if job > Sim.Job.SCATTER:
		return {"ok": false, "cost": 0, "reason": "Not in the well"}
	return Sim.check(s, job as Sim.Job, at)


func apply(s: GameState, job: int, at: Vector3i) -> GameState:
	return null if job > Sim.Job.SCATTER else Sim.apply(s, job as Sim.Job, at)


func spend_minutes(s: GameState, minutes: float) -> GameState:
	return Sim.spend_minutes(s, minutes)


func run_search(s: GameState) -> SearchResult:
	return Sim.run_search(s)


func next_night(s: GameState) -> GameState:
	return Sim.next_night(s)


## Where a pipe comes up in the grass.
static func mouths(s: GameState) -> Array[Vector3i]:
	var up: Array[Vector3i] = []
	for z in s.depth:
		for x in Sim.W:
			var p := Vector3i(x, Sim.SURFACE, z)
			if s.tile(p) == Sim.Tile.PIPE:
				up.append(p)
	return up


## A bush hides a mouth only when it stands on the same tile: the same column and the same layer.
static func in_bush(s: GameState, mouth: Vector3i) -> bool:
	return s.bushes.has(Vector2i(mouth.x, mouth.z))


## True when no mouth shows in the grass, also when there is none at all. This is what he goes by, in every check.
static func mouth_hidden(s: GameState) -> bool:
	return mouths(s).all(func(p: Vector3i) -> bool: return in_bush(s, p))


func air_info(s: GameState) -> Dictionary:
	return Sim.air_info(s)


## An untouched well is too little to start the last night from. This is a small room behind clay, as it could have been
## built by night 3: enough for a vent, or for a bigger room. The nights before it need no such help.
func fresh_night(night: int) -> GameState:
	if night < Sim.NIGHT_COUNT:
		return null
	var s := Sim.new_game()
	s.minutes_left = 9999.0
	for j: Array in [[Job.DIG, 21], [Job.DIG, 22], [Job.DIG, 23], [Job.MOVE, 23], [Job.CLAY, 21]]:
		s = apply(s, j[0], Vector3i(j[1], 11, 2))
	s.night = Sim.NIGHT_COUNT
	s.minutes_total = float(Sim.night_info(s.night).minutes)
	s.minutes_left = s.minutes_total
	return s
