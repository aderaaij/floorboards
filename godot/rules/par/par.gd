class_name Par
extends RefCounted
## What a night survived is worth. Besides hiding till morning there are two more things to try for on every night: having so
## many minutes left over, and a dare. The rules have to be able to prove a dare from the states and the searches alone.
## The numbers come from research/par; tests/test_par.gd holds a hideout for every one of them.
##
## A new place: a line for each of its nights in NIGHTS, and its dares in dared(). Without them a night has one button.
##
## A record of a night is {evening: the state it began with, searched: Array of the state at every patrol, results: Array of
## what run_search said of each}.

const NIGHTS: Dictionary[String, Array] = {
	"well": [
		{"leave": 10, "dare": "shaft", "words": "Stay in the shaft, right under his nose"},
		{"leave": 6, "dare": "above", "words": "Hide above him. Let him climb past you"},
		{"leave": 8, "dare": "nothing_shut", "words": "No boards and no clay. Let the smoke lose its way"},
		{"leave": 16, "dare": "fresh_air", "words": "Fresh air all night, and not a whiff of smoke"},
		{"leave": 24, "dare": "sit_still", "words": "Change nothing between the two patrols"},
	],
	"barrel": [
		{"leave": 2, "dare": "under_rod", "words": "Sit right under his rod"},
		{"leave": 10, "dare": "no_bailing", "words": "He is thirsty. Do not bail out a drop tonight"},
		{"leave": 14, "dare": "at_tap", "words": "Sit behind the tap while they drink"},
		{"leave": 24, "dare": "idle_evening", "words": "Leave the evening alone. Do all your work in the gap"},
	],
	"haystack": [
		{"leave": 8, "dare": "no_trace", "words": "Give him nothing to look at. Let him stab at random"},
		{"leave": 12, "dare": "decoys", "words": "Choose for him. Five of his stabs go where you want them"},
		{"leave": 12, "dare": "yawn", "words": "Bore the dog until it yawns"},
		{"leave": 16, "dare": "only_hay", "words": "Nothing but hay. No boards, no combing"},
	],
	"horse": [
		{"leave": 10, "dare": "no_straw", "words": "Not one straw. It gets into everything"},
		{"leave": 9, "dare": "balance", "words": "Over the rut in perfect balance"},
		{"leave": 15, "dare": "spear", "words": "Let the spear stop right in front of you"},
		{"leave": 16, "dare": "in_head", "words": "Spend the second patrol in its head, behind the teeth"},
	],
}


static func of(place: String, night: int) -> Dictionary:
	var list: Array = NIGHTS.get(place, [])
	return list[night - 1] if night >= 1 and night <= list.size() else {}


## The minutes nobody needed, of the evening and the gap together.
static func left(record: Dictionary) -> int:
	var sum := 0.0
	for s: GameState in record.searched:
		sum += s.minutes_left
	return floori(sum + 0.001)


## {survived, quick, dare, left}.
static func judge(place: Place, record: Dictionary) -> Dictionary:
	var night: int = (record.evening as GameState).night
	var par := of(place.id(), night)
	var over := left(record)
	var safe: bool = record.results.size() == place.visit_count(night) and record.results.all(func(r: SearchResult) -> bool: return not r.found)
	return {"survived": safe, "quick": safe and not par.is_empty() and over >= int(par.leave), "left": over,
		"dare": safe and not par.is_empty() and dared(place, par.dare, record)}


static func dared(place: Place, what: String, record: Dictionary) -> bool:
	var evening: GameState = record.evening
	var first: GameState = record.searched[0]
	var last: GameState = record.searched[-1]
	match what:
		"shaft":
			return first.player.x == first.well.x and first.player.z == first.well.y
		"above":
			return first.player.y < Senses.shaft_bottom(first.grid, first.well)
		"nothing_shut":
			return not first.grid.has(Sim.Tile.BOARDS) and not first.grid.has(Sim.Tile.CLAY)
		"fresh_air":
			var me := first.idx(first.player)
			for f: Dictionary in record.results[0].frames:
				if f.air >= 0.0 or (not f.smoke.is_empty() and f.smoke[me] > 0.0):
					return false
			return true
		"sit_still":
			return record.searched.size() == 2 and same_work(place.next_visit(first), last)
		"idle_evening":
			return same_work(evening, first)
		"under_rod":
			return (first as BarrelState).seat.any(func(p: Vector3i) -> bool: return p.x == 4 and p.y > 0)
		"no_bailing":
			return (first as BarrelState).total_units() == (evening as BarrelState).total_units()
		"at_tap":
			return (first as BarrelState).seat.any(func(p: Vector3i) -> bool: return p.x >= (first as BarrelState).tap.x - 1)
		"no_trace", "decoys":
			var stabs := (place as HaystackPlace).stabs_for(first, place.night_info(first.night).checks.size() - 1)
			var drawn := stabs.filter(func(a: Dictionary) -> bool: return a.marked).size()
			return not stabs.is_empty() and (drawn == 0 if what == "no_trace" else drawn >= 5)
		"yawn":
			var smell := (place as HaystackPlace).scent_for(first, 0)
			return smell.left == INF and smell.right == INF
		"only_hay":
			for s: HaystackState in record.searched:
				if s.grid.has(HaystackState.Tile.BOARD) or s.combed.has(1):
					return false
			return true
		"no_straw":
			return not first.grid.has(HorseState.Tile.STRAW)
		"balance":
			var then := _horse_at(place, first, "rut")
			return then != null and HorseRide.lean(then) == 0
		"spear":
			var then := _horse_at(place, first, "spear")
			if then == null:
				return false
			for c: Dictionary in place.night_info(first.night).checks:
				if c.kind == "spear":
					var t := HorseRide.throw_spear(then, c.from, c.dir, c.reach)
					return t.wood and then.seat.has((c.from as Vector3i) + (c.dir as Vector3i) * ((t.path as Array).size() + 1))
		"in_head":
			return (last as HorseState).seat.all(func(p: Vector3i) -> bool: return p.y < HorsePlace.NECK)
	return false


## The horse as it is when the first check of this kind begins, or null.
static func _horse_at(place: Place, s: GameState, kind: String) -> HorseState:
	var checks: Array = place.night_info(s.night, s.visit).checks
	for i in checks.size():
		if checks[i].kind == kind:
			return (place as HorsePlace).horse_at(s, i)
	return null


## The same hideout with the player in the same spot, whatever time it is.
static func same_work(a: GameState, b: GameState) -> bool:
	for k in Progress.parts(a):
		if k not in ["minutes_left", "minutes_total"] and a.get(k) != b.get(k):
			return false
	return true
