class_name Place
extends RefCounted
## Somewhere to hide: its nights, its jobs and its search. No state of its own, so everything takes a GameState.

## The first seven have the same values as Sim.Job.
enum Job { DIG, BOARDS, CLAY, PIPE, REMOVE, MOVE, SCATTER, WALL, BAIL, HOSE, PULL, STUFF, BOARD, COMB, STONE, STRAW, BRACE }


static func by_id(place_id: String) -> Place:
	match place_id:
		"well":
			return WellPlace.new()
		"barrel":
			return BarrelPlace.new()
		"haystack":
			return HaystackPlace.new()
		"horse":
			return HorsePlace.new()
	return null


static func all_ids() -> Array[String]:
	return ["well", "barrel", "haystack", "horse"]


func id() -> String:
	return ""


func title() -> String:
	return ""


func night_count() -> int:
	return 0


## {title, briefing, minutes, checks: Array[Dictionary]}. A check is {kind, text} and what its kind needs.
## For the second patrol of a night visit is 1; see DESIGN-PATROLS.md.
func night_info(_night: int, _visit: int = 0) -> Dictionary:
	return {}


## How many patrols come this night.
func visit_count(_night: int) -> int:
	return 1


## The place as this patrol left it, with the minutes until the next one. Null after the last patrol of the night.
func next_visit(_s: GameState) -> GameState:
	return null


## {job, name, price, needs_tile} in toolbar order.
func jobs() -> Array[Dictionary]:
	return []


func new_game() -> GameState:
	return null


## {ok, cost, reason}. The cost is set even when refused.
func check(_s: GameState, _job: int, _at: Vector3i) -> Dictionary:
	return {"ok": false, "cost": 0, "reason": ""}


## A new state; the old one is untouched. Null when check says no.
func apply(_s: GameState, _job: int, _at: Vector3i) -> GameState:
	return null


func spend_minutes(s: GameState, minutes: float) -> GameState:
	var next := s.copy()
	next.minutes_left = maxf(0.0, s.minutes_left - maxf(0.0, minutes))
	return next


func run_search(_s: GameState) -> SearchResult:
	return null


## Null after the last night.
func next_night(_s: GameState) -> GameState:
	return null


## {vented, tiles, minutes}. Minutes is INF when vented.
func air_info(_s: GameState) -> Dictionary:
	return {}


## An untouched place on this night, to offer when a hideout has gone wrong beyond repair. Null when this place cannot
## promise that the night can be survived from there.
func fresh_night(_night: int) -> GameState:
	return null
