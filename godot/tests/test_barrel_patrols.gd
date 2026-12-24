extends "res://tests/barrels.gd"
## Night 4 in the barrel: the first patrol takes the wine you hid under, and the second searches what is left.

const LOWER := [[REMOVE, 0, 6], [WALL, 0, 8], [WALL, 1, 8], [REMOVE, 1, 7]]
const CORNER := [[WALL, 0, 8], [WALL, 1, 8], [WALL, 2, 9], [WALL, 2, 10], [WALL, 1, 11], [BAIL, 0, 10], [MOVE, 0, 10]]

# Night 4 in the evening, as night 3 left it or with some work done.
var old_tall: BarrelState = outlive(tall)
var old_tap: BarrelState = outlive(tall_at_tap)
var old_two: BarrelState = outlive(two_rooms)
var low_and_hose: BarrelState = fit(old_tall, [[WALL, 0, 8], [WALL, 1, 8], [REMOVE, 0, 6], [REMOVE, 1, 7]] + hose_down(1, 0, 9))
var fresh_corner: BarrelState = fit(barrel.fresh_night(4), CORNER + hose_down(1, 0, 9))
var fresh_tall: BarrelState = fit(barrel.fresh_night(4), [[WALL, 0, 6], [WALL, 1, 7], [WALL, 2, 8], [WALL, 2, 9], [WALL, 2, 10], [WALL, 3, 11],
	[BAIL, 1, 10], [BAIL, 1, 10], [BAIL, 1, 11], [MOVE, 0, 10]])


func run() -> bool:
	_the_night()
	_as_it_was()
	_answers()
	_not_enough()
	_used_air()
	_hunt()
	return true


## The barrel as the first patrol left it, but only if it was survived.
func gap(s: BarrelState) -> BarrelState:
	var r := barrel.run_search(s)
	if not ok(not r.found, "the first patrol should be survived: %s" % r.title):
		return null
	return barrel.next_visit(s) as BarrelState


func _the_night() -> void:
	ok(barrel.night_count() == 4 and barrel.next_night(old_tall) == null, "there is nothing after night 4")
	for night in range(1, 4):
		var info := barrel.night_info(night)
		ok(barrel.visit_count(night) == 1 and info.patrols.size() == 1 and info.patrols[0].checks == info.checks, "one patrol on night %d" % night)
		ok(barrel.next_visit(on_barrel_night(tall, night)) == null, "and none after it")
	var first := barrel.night_info(4)
	var second := barrel.night_info(4, 1)
	ok(barrel.visit_count(4) == 2 and first.patrols == second.patrols and first.patrols[1].checks == second.checks, "two on night 4")
	ok(first.minutes == 30 and first.stay == 30 and second.minutes == 14 and second.stay == 15, "their minutes")
	var g := gap(old_tall)
	ok(g.visit == 1 and g.night == 4 and g.minutes_left == 14.0 and g.minutes_total == 14.0, "the gap has its own minutes")
	ok(old_tall.total_units() - g.total_units() == 50 * BarrelState.UNIT, "50 tiles of wine are gone, and nobody tops it up")
	ok(g.wine == barrel.run_search(old_tall).frames[-1].wine, "as the search left it")
	ok(g.grid == old_tall.grid and g.seat == old_tall.seat, "the rest is as it was")
	ok(barrel.next_visit(g) == null, "nobody comes after the second")
	ok(old_tall.visit == 0 and barrel.fresh_night(4).visit == 0, "a night starts with the first")


## Nothing done in the evening and nothing in the gap: every answer to night 3 beats the first patrol, and none the second.
func _as_it_was() -> void:
	var cases := [
		["the tall room", old_tall, 0, "wall", 0],
		["the tall room over the tap", old_tap, 0, "wall", 0],
		["two rooms", old_two, 0, "wall", 0],
		["a low room with an air hose", low_and_hose, 20, "pipe", 0],
		["the corner with an air hose", fresh_corner, 29, "pipe", 0],
		["the tall room, from an untouched barrel", fresh_tall, 30, "wall", 0],
	]
	for c: Array in cases:
		var r := barrel.run_search(gap(c[1]))
		ok(spent(c[1]) == c[2] and r.found and r.kind == c[3] and r.failed_check == c[4], "%s: %s, %s, check %d" % [c[0], r.kind, r.title, r.failed_check])


func _answers() -> void:
	var cases := [
		["the tall room: open it, and close it lower down", old_tall, 0, LOWER, 10],
		["the same over the tap", old_tap, 0, [[REMOVE, 8, 6], [WALL, 8, 8], [WALL, 7, 8], [REMOVE, 7, 7]], 10],
		["two rooms: a hose for new air, then a lower roof", old_two, 0,
			[[HOSE, 0, 8], [HOSE, 0, 7], [HOSE, 0, 6], [REMOVE, 0, 8], [WALL, 0, 8], [REMOVE, 0, 7]], 10],
		["a low room and a hose in the evening, then pull the hose", low_and_hose, 20, [[REMOVE, 1, 3]], 2],
		["from an untouched barrel: the corner and a hose, then pull it", fresh_corner, 29, [[REMOVE, 1, 3]], 2],
		["from an untouched barrel: the tall room, new air by hose, a lower roof", fresh_tall, 30,
			[[HOSE, 0, 7], [HOSE, 0, 6], [HOSE, 0, 5], [REMOVE, 0, 5], [WALL, 0, 8], [WALL, 1, 8], [REMOVE, 0, 6]], 13],
	]
	for c: Array in cases:
		var s := fit(gap(c[1]), c[3])
		var r := barrel.run_search(s)
		ok(spent(c[1]) == c[2] and spent(s) == c[4] and not r.found, "%s: %d + %d minutes, %s" % [c[0], spent(c[1]), spent(s), r.title])
		note("4: %s: %d + %d minutes. %s" % [c[0], spent(c[1]), spent(s), r.closest])


func _not_enough() -> void:
	var cases := [
		["closing it lower before opening it", old_tall, [[WALL, 0, 8], [WALL, 1, 8], [REMOVE, 0, 6], [REMOVE, 1, 7]], "air"],
		["a lower roof with the old one still there", old_tall, [[REMOVE, 0, 6], [WALL, 0, 8], [WALL, 1, 8]], "wall"],
		["pulling the hose from a tall room", fit(old_tall, hose_down(1, 0, 6) + [[HOSE, 1, 7], [HOSE, 1, 8]]), [[REMOVE, 1, 3]], "wall"],
		["standing in the hatch", old_tall, [[MOVE, 4, 0]], "seen"],
	]
	for c: Array in cases:
		var r := barrel.run_search(fit(gap(c[1]), c[2]))
		ok(r.found and r.kind == c[3], "%s: %s, %s" % [c[0], r.kind, r.title])


func _used_air() -> void:
	var g := gap(old_tall)
	ok(absf(barrel.air_info(g).minutes - 6.0) < 0.001 and barrel.air_info(g).tiles == 9, "36 minutes less 30: %.3f" % barrel.air_info(g).minutes)
	var low := fit(g, [[WALL, 0, 8], [WALL, 1, 8]])
	ok(absf(barrel.air_info(low).minutes - 4.0) < 0.001, "a smaller room keeps its share: %.3f" % barrel.air_info(low).minutes)
	var open := fit(g, [[REMOVE, 0, 6]])
	ok(barrel.air_info(open).vented and open.foul.is_empty(), "opened up, it is fresh")
	ok(absf(barrel.air_info(fit(open, [[WALL, 0, 8], [WALL, 1, 8]])).minutes - 24.0) < 0.001, "and stays so when it is closed again")
	ok(not g.foul.is_empty(), "the state before is untouched")
	ok(gap(fresh_corner).foul.is_empty(), "a hose to the hatch keeps the air fresh")
	ok((barrel.next_night(on_barrel_night(g, 3)) as BarrelState).foul.is_empty(), "a new night has new air")
	# The pair of rooms shares it through the hose.
	var two := gap(old_two)
	ok(absf(barrel.air_info(two).minutes - 10.0) < 0.001, "40 less 30: %.3f" % barrel.air_info(two).minutes)
	for s: BarrelState in [g, two, low]:
		var r := barrel.run_search(s)
		var air: float = barrel.air_info(s).minutes
		for f in r.frames:
			if f.air > 0.0 and absf(f.air * air + f.minute - air) > 0.001:
				ok(false, "the search uses other air than air_info shows")
				break


## Every room on either side whose rows are each one stretch against the staves, from an untouched barrel, with and
## without a hose to the lid: what fits in the evening and beats the first patrol, never beats both as it is.
func _hunt() -> void:
	var tried := 0
	var first := 0
	var both := 0
	var seen := {}
	for top in range(1, 11):
		for tall_ in range(2, 6):
			var shapes := 1
			for i in tall_:
				shapes *= 3
			for shape in shapes:
				var rows: Array[int] = []
				var left := shape
				for i in tall_:
					rows.append(left % 3 + 1)
					@warning_ignore("integer_division")
					left /= 3
				if top + tall_ > 12:
					continue
				for hose: bool in [false, true]:
					var s := _room(top, rows, hose)
					if s == null or seen.has([s.grid, s.hoses]):
						continue
					seen[[s.grid, s.hoses]] = true
					tried += 1
					if barrel.run_search(s).found:
						continue
					first += 1
					if not barrel.run_search(barrel.next_visit(s)).found:
						both += 1
	ok(tried > 50 and first > 5 and both == 0, "%d of %d rooms beat the first patrol, %d both" % [first, tried, both])
	note("night 4: %d rooms tried from an untouched barrel, %d beat the first patrol, %d the second as well with nothing changed" % [tried, first, both])


func _room(top: int, rows: Array[int], hose: bool) -> BarrelState:
	var s: BarrelState = barrel.fresh_night(4)
	var inside: Dictionary[Vector3i, bool] = {}
	for r in rows.size():
		for x in rows[r]:
			var p := Vector3i(x, top + r, 0)
			if s.tile(p) == BarrelState.Tile.OPEN:
				inside[p] = true
	var walls: Dictionary[Vector3i, bool] = {}
	for p in inside:
		for d in BarrelSenses.SIDES:
			var q := p + d
			if s.inside(q) and not inside.has(q) and s.tile(q) == BarrelState.Tile.OPEN:
				walls[q] = true
	if walls.size() * BarrelPlace.COST_WALL + BarrelPlace.COST_BAIL > s.minutes_left:
		return null
	for q in walls:
		s = barrel.apply(s, WALL, q)
		if s == null:
			return null
	for p in inside:
		while s.is_wet(p):
			s = barrel.apply(s, BAIL, p)
			if s == null:
				return null
	var sat := false
	for p in inside:
		var n := barrel.apply(s, MOVE, p)
		if n and not (n as BarrelState).at_hatch() and inside.has(n.player):
			s = n
			sat = true
			break
	if not sat:
		return null
	if hose:
		for y in range(0, s.player.y):
			s = barrel.apply(s, HOSE, Vector3i(1, y, 0))
			if s == null:
				return null
	return s
