extends "res://tests/barrels.gd"
## Every night in the barrel has different answers, cheap ones do not last, and the order of the checks matters.


func run() -> bool:
	_answers()
	_cheap_answers()
	_order()
	_from_an_untouched_barrel()
	_tricks()
	_nothing_from_night_one_lasts()
	return true


func _answers() -> void:
	var cases := [
		["1: a cell in the bottom corner", corner, 1, 19],
		["1: the same on the side of the tap", tap_corner, 1, 19],
		["1: a cell under the rod", false_floor, 1, 22],
		["1: right under the lid", under_lid, 1, 22],
		["2: a hose for air", air_hose, 2, 10],
		["2: a wider cell", wider, 2, 14],
		["2: a hose for the tap, and a wider cell", tap_hose, 2, 22],
		["3: a tall room at the side", tall, 3, 28],
		["3: two rooms that share their air", two_rooms, 3, 39],
		["3: a tall room over the tap", tall_at_tap, 3, 10],
	]
	for c: Array in cases:
		var s: BarrelState = c[1]
		var r := barrel.run_search(s)
		ok(s.night == c[2] and not r.found and spent(s) == c[3],
			"%s: night %d, %d minutes, %s" % [c[0], s.night, spent(s), r.title])
		note("%s: %d of %d minutes. %s" % [c[0], spent(s), s.minutes_total, r.closest])
	ok(barrel.next_night(tall).night == 4 and barrel.next_night(on_barrel_night(tall, 4)) == null, "there is nothing after the last night")


func _cheap_answers() -> void:
	var cases := [
		["nothing on night 1", full, "rod", "The rod hit you", 0],
		["the corner on night 2", outlive(corner), "air", "You ran out of air", 2],
		["the corner at the tap on night 2", outlive(tap_corner), "tap", "Nothing came out of the tap", 2],
		["the cell under the rod on night 2", outlive(false_floor), "wall", "The rod knocked on wood too soon", 0],
		["under the lid on night 2", outlive(under_lid), "wall", "Your wall stuck out of the wine", 1],
		["the air hose on night 3", outlive(air_hose), "pipe", "He saw your hose above the wine", 1],
		["the wider cell on night 3", outlive(wider), "air", "You ran out of air", 1],
		["the tap hose on night 3", outlive(tap_hose), "air", "You ran out of air", 1],
	]
	for c: Array in cases:
		var r := barrel.run_search(c[1])
		ok(r.found and r.kind == c[2] and r.title == c[3] and r.failed_check == c[4],
			"%s: %s, %s, check %d" % [c[0], r.kind, r.title, r.failed_check])


## Exactly the checks of night 3, but searching before drinking.
func _order() -> void:
	var checks: Array[Dictionary] = barrel.night_info(3).checks
	var sober: Array[Dictionary] = [checks[2], checks[1], checks[0]]
	var s: BarrelState = outlive(air_hose)
	ok(not BarrelSearch.new(s, sober).run().found, "poke, look, pour: the air hose would do")
	var r := BarrelSearch.new(s, checks).run()
	ok(r.found and r.kind == "pipe", "pour, look, poke: it does not")
	var shallow := fit(rich(barrel.fresh_night(3)), [[WALL, 0, 3], [WALL, 1, 3], [WALL, 2, 4], [WALL, 2, 5], [WALL, 2, 6], [WALL, 2, 7],
		[WALL, 2, 8], [WALL, 0, 9], [WALL, 1, 9], [BAIL, 0, 8], [BAIL, 0, 8], [BAIL, 0, 8], [MOVE, 0, 8]])
	ok(not BarrelSearch.new(shallow, sober).run().found, "a room high up passes them in that order too")
	r = BarrelSearch.new(shallow, checks).run()
	ok(r.found and r.title == "Your wall stuck out of the wine", "and is laid bare in this one: %s" % r.title)


## So no hideout, however bad, is a dead end: the interface can always offer fresh_night.
func _from_an_untouched_barrel() -> void:
	var two := fit(barrel.fresh_night(2), [[WALL, 0, 8], [WALL, 1, 8], [WALL, 2, 9], [WALL, 3, 10], [WALL, 3, 11], [BAIL, 1, 10],
		[BAIL, 1, 10], [MOVE, 0, 10]])
	ok(spent(two) == 23 and not barrel.run_search(two).found, "night 2 from nothing: %s" % barrel.run_search(two).title)
	var three := fit(barrel.fresh_night(3), [[WALL, 0, 6], [WALL, 1, 7], [WALL, 2, 8], [WALL, 2, 9], [WALL, 2, 10], [WALL, 3, 11],
		[BAIL, 1, 10], [BAIL, 1, 10], [BAIL, 1, 11], [MOVE, 0, 10]])
	# Every answer to night 1 can also be turned into one for night 2.
	var moved := fit(outlive(false_floor), [[MOVE, 4, 0], [WALL, 0, 7], [WALL, 1, 7], [WALL, 2, 9], [WALL, 2, 8], [BAIL, 1, 10],
		[BAIL, 1, 10], [MOVE, 0, 10], [REMOVE, 4, 9]])
	ok(spent(moved) == 22 and not barrel.run_search(moved).found, "from under the rod: %s" % barrel.run_search(moved).title)
	moved = fit(outlive(under_lid), [[WALL, 0, 8], [WALL, 1, 8], [WALL, 2, 9], [WALL, 3, 10], [WALL, 3, 11], [BAIL, 1, 10],
		[BAIL, 1, 10], [MOVE, 0, 10]])
	ok(spent(moved) == 23 and not barrel.run_search(moved).found, "from under the lid: %s" % barrel.run_search(moved).title)
	ok(spent(three) == 30 and not barrel.run_search(three).found, "night 3 from nothing: %s" % barrel.run_search(three).title)


func _tricks() -> void:
	# The hatch and the lid.
	for night in range(1, 4):
		for x in full.hatch:
			var s: BarrelState = barrel.fresh_night(night)
			if x != 4:
				s = fit(s, [[MOVE, x, 0]])
			ok(barrel.run_search(s).found, "standing in the hatch, night %d" % night)
	# Bailing out nearly everything and sitting on the floor, or halfway.
	var s := rich(full)
	for i in 30:
		if barrel.check(s, BAIL, Vector3i(4, 11, 0)).ok:
			s = barrel.apply(s, BAIL, Vector3i(4, 11, 0))
	ok(s.total_units() == 0, "it can be bailed dry")
	s = fit(s, [[MOVE, 0, 10]])
	for night in range(1, 4):
		ok(barrel.run_search(on_barrel_night(s, night)).found, "an empty barrel hides nobody")
	# A tidy cell, but too much wine is gone.
	s = rich(corner)
	for i in 5:
		s = barrel.apply(s, BAIL, Vector3i(4, 5, 0))
	var r := barrel.run_search(s)
	ok(r.kind == "level", "too little wine: %s" % r.title)
	# A hose is not a wall.
	s = rich(corner)
	ok(not barrel.check(fit(s, [[HOSE, 1, 8]]), REMOVE, Vector3i(1, 9, 0)).ok, "nothing to remove inside the room")
	s = fit(s, [[HOSE, 1, 8], [REMOVE, 1, 8]])
	ok(s.hoses[s.idx(Vector3i(1, 8, 0))] == 0 and s.tile(Vector3i(1, 8, 0)) == BarrelState.Tile.WALL, "remove takes the hose first")
	ok(not barrel.check(s, REMOVE, Vector3i(1, 8, 0)).ok, "and then refuses to drown you")
	# Keeping the wine under the hatch up with a dam below the surface: the tap side is too small to fill a cask.
	s = rich(barrel.fresh_night(3))
	for y in range(2, 12):
		s = fit(s, [[WALL, 6, y]])
	r = BarrelSearch.new(s, [barrel.night_info(3).checks[0]] as Array[Dictionary]).run()
	ok(r.title == "The tap ran dry too soon", "a dam: %s" % r.title)


## A cell of two by two is all that night 1 has the minutes for. Every place for one is tried.
func _nothing_from_night_one_lasts() -> void:
	var hidden := 0
	var lasted := 0
	for y in range(1, full.height):
		for x in full.width - 1:
			var block := barrel._block(Vector3i(x, y, 0))
			var walls: Dictionary[Vector3i, bool] = {}
			var fits := true
			for p in block:
				fits = fits and full.tile(p) == BarrelState.Tile.OPEN
				for d in BarrelSenses.SIDES:
					var q := p + d
					if full.inside(q) and not block.has(q) and full.tile(q) == BarrelState.Tile.OPEN:
						walls[q] = true
			if not fits or walls.size() * BarrelPlace.COST_WALL + BarrelPlace.COST_BAIL > full.minutes_left:
				continue
			var s: BarrelState = full
			for q in walls:
				if s:
					s = barrel.apply(s, WALL, q)
			if s:
				s = barrel.apply(s, BAIL, block[0])
			if s:
				s = barrel.apply(s, MOVE, block[0])
			if s == null or barrel.run_search(s).found:
				continue
			hidden += 1
			for night: int in [2, 3]:
				var t := barrel.next_night(s) as BarrelState
				if not barrel.run_search(on_barrel_night(t, night)).found:
					lasted += 1
	ok(hidden >= 10 and lasted == 0, "%d cells hide you on night 1, %d of them later" % [hidden, lasted])
	note("night 1: %d cells of two by two hide you, %d of them also on a later night" % [hidden, lasted])
