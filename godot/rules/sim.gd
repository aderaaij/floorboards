class_name Sim
extends RefCounted
## The rules. No nodes, no randomness, no clock. DESIGN.md and DESIGN-3D.md say why each rule exists.

const W := 40
const H := 22
const SURFACE := 7 ## The first ground row.
const WELL_BOTTOM := SURFACE + 4

enum Tile { SKY, OPEN, DIRT, STONE, BOARDS, CLAY, PIPE }
enum Job { DIG, BOARDS, CLAY, PIPE, REMOVE, MOVE, SCATTER }

const COST_DIG := 4
const COST_DIG_STONE := 10
const COST_BOARDS := 5
const COST_CLAY := 8
const COST_PIPE := 3
const COST_PIPE_STONE := 6
const COST_REMOVE := 2
const COST_SCATTER := 6

const SCATTER_TILES := 4
## A heap up to this size looks normal. Every tile above it adds a minute to the search.
const NORMAL_HEAP := 8
## Minutes of air in each open tile of a sealed hideout.
const AIR_PER_TILE := 4.0

## From this night on a pipe can be pulled out again.
const PULL_NIGHT := 5

const NIGHT_COUNT := 5
const NIGHTS: Array[Dictionary] = [
	{"title": "A glance", "minutes": 16, "climbs": false, "smoke": 0,
		"briefing": "One soldier. He will stop at the well and look straight down it. Do not be there."},
	{"title": "He climbs down", "minutes": 16, "climbs": true, "smoke": 0,
		"briefing": "Tonight he brings a rope. He looks into every opening on the way down."},
	{"title": "Smoke", "minutes": 20, "climbs": true, "smoke": 5,
		"briefing": "He has a smoke pot. It burns at the bottom of the well for a few minutes. Smoke rises easily and sinks badly."},
	{"title": "He's in no hurry", "minutes": 40, "climbs": true, "smoke": 25,
		"briefing": "The same pot, but it burns for nearly half an hour. Boards only buy time, and you still have to breathe."},
	{"title": "They come twice", "minutes": 28, "climbs": true, "smoke": 25, "pots": 4, "checks": ["look", "climb", "smoke", "cut"],
		"briefing": "Two patrols tonight. The first burns four pots at once, too thick for any dip. On the way out they cut the bushes. The second comes 12 minutes later, with a better light. You can now pull a pipe out again, from its end."},
]
## The second patrol of a night that has one. Its minutes are the gap after the first.
const SECOND: Dictionary[int, Dictionary] = {
	5: {"title": "The bushes are gone", "minutes": 12, "climbs": true, "smoke": 12, "checks": ["yard", "look", "climb", "smoke"],
		"briefing": "What stood in them is bare. The next patrol looks for pipes first, and stays 14 minutes. Air you have breathed stays used, until you let in new."},
}


static func new_game(depth: int = 5) -> GameState:
	var s := GameState.new()
	s.depth = depth
	s.minutes_left = float(NIGHTS[0].minutes)
	s.minutes_total = s.minutes_left
	Yard.lay_out(s)
	s.player = Vector3i(s.well.x, WELL_BOTTOM, s.well.y)
	return s


static func night_info(night: int, visit: int = 0) -> Dictionary:
	var n := patrol(night, visit)
	return {"title": n.title, "briefing": n.briefing, "minutes": n.minutes}


## What the rules know of one patrol.
static func patrol(night: int, visit: int) -> Dictionary:
	if visit > 0 and SECOND.has(night):
		return SECOND[night]
	return NIGHTS[clampi(night, 1, NIGHT_COUNT) - 1]


static func visit_count(night: int) -> int:
	return 2 if SECOND.has(night) else 1


# --- Building ---------------------------------------------------------------------------------------------------

## {ok: bool, cost: int, reason: String}. Cheap enough to call for the tile under the mouse in every frame.
static func check(s: GameState, job: Job, at: Vector3i) -> Dictionary:
	var cost := _cost(s, job, at)
	var reason := _problem(s, job, at)
	if reason == "" and cost > s.minutes_left:
		reason = "Not enough time left"
	return {"ok": reason == "", "cost": cost, "reason": reason}


## A new state; the old one is untouched. Null when check says no.
static func apply(s: GameState, job: Job, at: Vector3i) -> GameState:
	var c := check(s, job, at)
	if not c.ok:
		return null
	var next := s.copy()
	next.minutes_left -= float(c.cost)
	match job:
		Job.SCATTER:
			next.spoil = maxi(0, s.spoil - SCATTER_TILES)
		Job.MOVE:
			next.player = at
		Job.DIG:
			next.grid[s.idx(at)] = Tile.OPEN
			next.spoil += 1
		Job.REMOVE:
			next.grid[s.idx(at)] = Tile.OPEN if s.tile(at) != Tile.PIPE else new_game(s.depth).grid[s.idx(at)]
		Job.BOARDS:
			next.grid[s.idx(at)] = Tile.BOARDS
		Job.CLAY:
			next.grid[s.idx(at)] = Tile.CLAY
		Job.PIPE:
			next.grid[s.idx(at)] = Tile.PIPE
	if job != Job.MOVE and job != Job.SCATTER:
		Senses.mix_air(next)
	return next


## For playing against the clock.
static func spend_minutes(s: GameState, minutes: float) -> GameState:
	var next := s.copy()
	next.minutes_left = maxf(0.0, s.minutes_left - maxf(0.0, minutes))
	return next


## The hideout is kept and the minutes start again. Null after the last night.
static func next_night(s: GameState) -> GameState:
	if s.night >= NIGHT_COUNT:
		return null
	var next := s.copy()
	next.night = s.night + 1
	next.visit = 0
	next.foul = {}
	next.minutes_total = float(NIGHTS[next.night - 1].minutes)
	next.minutes_left = next.minutes_total
	return next


## The hideout as this patrol leaves it for the next one, before the clock and the air are looked at.
static func yard_after(s: GameState) -> GameState:
	if s.visit + 1 >= visit_count(s.night):
		return null
	var next := s.copy()
	next.visit = s.visit + 1
	if "cut" in patrol(s.night, s.visit).checks:
		next.bushes.clear()
	return next


## The hideout as this patrol left it, with what is left of the air, and the minutes until the next one. Null after the
## last patrol of the night.
static func next_visit(s: GameState) -> GameState:
	if s.visit + 1 >= visit_count(s.night):
		return null
	var next := yard_after(s)
	next.minutes_total = float(patrol(s.night, next.visit).minutes)
	next.minutes_left = next.minutes_total
	var left: float = run_search(s).frames[-1].air
	if left >= 0.0:
		for i: int in Senses.space_at(s, s.idx(s.player)).open:
			next.foul[i] = 1.0 - (1.0 - s.foul.get(i, 0.0)) * left
	return next


## {vented: bool, tiles: int, minutes: float}. Minutes is INF when vented.
static func air_info(s: GameState) -> Dictionary:
	var space := Senses.air_space(s)
	space["minutes"] = INF if space.vented else (float(space.tiles) - space.foul) * AIR_PER_TILE
	return space


static func _cost(s: GameState, job: Job, at: Vector3i) -> int:
	match job:
		Job.DIG:
			return COST_DIG_STONE if s.inside(at) and s.tile(at) == Tile.STONE else COST_DIG
		Job.PIPE:
			return COST_PIPE_STONE if s.inside(at) and s.tile(at) == Tile.STONE else COST_PIPE
		Job.BOARDS:
			return COST_BOARDS
		Job.CLAY:
			return COST_CLAY
		Job.REMOVE:
			return COST_REMOVE
		Job.SCATTER:
			return COST_SCATTER
	return 0


## Why this job cannot be done, or "".
static func _problem(s: GameState, job: Job, at: Vector3i) -> String:
	if job == Job.SCATTER:
		return "" if s.spoil > 0 else "There is no dirt to scatter"
	if not s.inside(at):
		return "That is outside the yard"
	var t := s.tile(at)
	if t == Tile.SKY:
		return "Not above ground"
	match job:
		Job.MOVE:
			if t != Tile.OPEN:
				return "You need an open space"
			if at == s.player:
				return "You are already there"
			return "" if s.in_reach(at) else "You cannot get there"
		Job.DIG:
			if t != Tile.DIRT and t != Tile.STONE:
				return "Nothing to dig here"
			if at.y == SURFACE:
				return "That would open a hole in the lawn"
			return "" if _touches(s, at, false) else "Too far to reach"
		Job.PIPE:
			if t != Tile.DIRT and t != Tile.STONE:
				return "Pipe goes through dirt or stone"
			return "" if _touches(s, at, true) else "Must connect to a space or a pipe"
		Job.BOARDS, Job.CLAY:
			if t != Tile.OPEN:
				return "You need an open space"
			if at.x == s.well.x and at.z == s.well.y and at.y <= WELL_BOTTOM:
				return "He would notice a blocked well"
			if not s.in_reach(at):
				return "Too far to reach"
			return "You are standing there" if at == s.player else ""
		Job.REMOVE:
			if t == Tile.PIPE and s.night >= PULL_NIGHT:
				return "" if _pipe_end(s, at) else "Pull a pipe out at one of its ends"
			if t != Tile.BOARDS and t != Tile.CLAY:
				return "No boards or clay here"
			return "" if s.in_reach(at) else "Too far to reach"
	return ""


static func _touches(s: GameState, at: Vector3i, or_pipe: bool) -> bool:
	for d in Senses.NEIGHBOURS:
		var p := at + d
		if not s.inside(p):
			continue
		var t := s.tile(p)
		if or_pipe and t == Tile.PIPE or t == Tile.OPEN and s.in_reach(p):
			return true
	return false


## Where a pipe can be pulled out: in the lawn, at a loose end, or from a space the player can reach.
static func _pipe_end(s: GameState, at: Vector3i) -> bool:
	if at.y == SURFACE or _touches(s, at, false):
		return true
	var joined := 0
	for d in Senses.NEIGHBOURS:
		if s.inside(at + d) and s.tile(at + d) == Tile.PIPE:
			joined += 1
	return joined < 2


# --- The search -------------------------------------------------------------------------------------------------

static func run_search(s: GameState) -> SearchResult:
	return Search.new(s).run()
