extends "res://tests/barrels.gd"
## The wine, the jobs and the frames.

const U := BarrelState.UNIT


func run() -> bool:
	_wine()
	_hoses()
	_building()
	_random_building()
	_searches()
	_places()
	_speed()
	return true


func _at(s: BarrelState, x: int, y: int) -> float:
	return s.wine[s.idx(Vector3i(x, y, 0))]


## Tiles of wine in a column: how high it stands.
func _column(s: BarrelState, x: int) -> float:
	var sum := 0.0
	for y in s.height:
		sum += _at(s, x, y)
	return sum


func _wine() -> void:
	ok(full.total_units() == U * 185 / 2, "it starts with 92.5 tiles of wine")
	ok(_at(full, 4, 0) == 0.0 and _at(full, 4, 1) == 0.5 and _at(full, 4, 2) == 1.0, "up to halfway row 1")
	# A wall in the wine pushes it up.
	var s := fit(rich(full), [[WALL, 4, 6]])
	ok(s.total_units() == full.total_units() and _at(s, 4, 6) == 0.0 and _at(s, 0, 1) > 0.6, "a wall raises the surface")
	# A wall across: both parts keep their share, and only one of them is bailed.
	for x in s.width:
		if x != 4:
			s = fit(s, [[WALL, x, 6]])
	var below := 5 * 9 - 2
	for i in 20:
		if barrel.check(s, BAIL, Vector3i(4, 11, 0)).ok:
			s = barrel.apply(s, BAIL, Vector3i(4, 11, 0))
	ok(s.total_units() == full.total_units() - below * U, "bailing empties only the lower half")
	ok(_at(s, 4, 11) == 0.0 and _at(s, 4, 5) == 1.0, "and a floor holds up the rest")
	# Opening it lets everything fall, and nothing is lost.
	var fallen := fit(s, [[REMOVE, 4, 6]])
	ok(fallen.total_units() == s.total_units() and _at(fallen, 0, 11) == 0.0 and _at(fallen, 1, 11) == 1.0
		and _at(fallen, 4, 2) == 0.0, "through one hole it all runs down")
	# With the player down there it is refused.
	s = fit(s, [[MOVE, 0, 10]])
	var c := barrel.check(s, REMOVE, Vector3i(4, 6, 0))
	ok(not c.ok and c.reason == "The wine would drown you", "not on your own head: %s" % c.reason)
	# A low wall holds wine back until it runs over the top.
	s = rich(full)
	for y in range(7, 12):
		s = fit(s, [[WALL, 2, y]])
	for i in 25:
		s = barrel.apply(s, BAIL, Vector3i(5, 11, 0)) if barrel.check(s, BAIL, Vector3i(5, 11, 0)).ok else s
	ok(_at(s, 5, 11) == 0.0 and _at(s, 0, 7) == 1.0 and _at(s, 1, 11) == 1.0, "bailing one side leaves the other, up to the top of the wall")
	# A closed tile full of wine cannot become a wall.
	s = fit(rich(full), [[WALL, 4, 5], [WALL, 3, 6], [WALL, 5, 6], [WALL, 4, 7]])
	c = barrel.check(s, WALL, Vector3i(4, 6, 0))
	ok(not c.ok and c.reason.begins_with("The wine here has nowhere to go"), "a sealed tile: %s" % c.reason)
	s = fit(s, [[BAIL, 4, 6], [WALL, 4, 6]])
	# To the brim, and no further.
	s = rich(full)
	var built := 0
	for y in range(3, 8):
		for x in range(0, 9, 2):
			var n := barrel.apply(s, WALL, Vector3i(x, y, 0)) as BarrelState
			if n:
				built += 1
				s = n
	ok(built == 11 and s.total_units() == full.total_units(), "eleven walls fill it to the brim (%d)" % built)
	# The player may stand in the hatch with wet feet.
	ok(s.at_hatch() and s.is_wet(s.player), "standing in the hatch is never drowning")


func _hoses() -> void:
	# It can be laid from either end: with one end in the wine and one in a dry room it is tied off.
	var up: BarrelState = outlive(corner)
	for y in range(9, 0, -1):
		up = fit(up, [[HOSE, 1, y]])
		ok(not up.is_wet(up.player) and not barrel.air_info(up).vented, "a hose that ends in the wine does nothing")
	up = fit(up, [[HOSE, 1, 0]])
	ok(barrel.air_info(up).vented and not barrel.run_search(up).found, "and gives air once it is out")
	ok(barrel.air_info(air_hose).vented and not barrel.air_info(corner).vented, "a hose under the lid gives air")
	ok(is_equal_approx(barrel.air_info(corner).minutes, 16.0) and barrel.air_info(corner).tiles == 4, "four tiles hold 16 minutes")
	ok(barrel.air_info(two_rooms).tiles == 10, "a hose joins the air of two rooms")
	# With both ends in wine the surfaces come level, and no wine is lost.
	var s := rich(full)
	for y in range(1, 12):
		s = fit(s, [[WALL, 4, y]])
	for i in 8:
		s = barrel.apply(s, BAIL, Vector3i(0, 10, 0))
	ok(_column(s, 0) < _column(s, 8) - 3.0, "two halves, one lower")
	var before := s.total_units()
	s = fit(s, [[HOSE, 3, 9], [HOSE, 4, 9], [HOSE, 5, 9]])
	ok(s.total_units() == before and absf(_column(s, 0) - _column(s, 8)) < 0.01, "a hose brings them level")
	s = fit(s, [[REMOVE, 4, 9]])
	ok(s.hoses.count(1) == 0 and s.tile(Vector3i(4, 9, 0)) == BarrelState.Tile.WALL, "the whole hose comes out at once")
	# The end on the tap is fastened to it and does not leak.
	ok(not tap_hose.is_wet(tap_hose.tap) and barrel.run_search(on_barrel_night(tap_hose, 2)).kind == "", "the tap hose")
	var one := fit(rich(full), [[HOSE, 1, 5], [HOSE, 1, 6], [HOSE, 1, 7], [HOSE, 3, 6]])
	ok(not barrel.check(one, HOSE, Vector3i(2, 6, 0)).ok, "no forks")
	var ring := fit(rich(full), [[HOSE, 1, 5], [HOSE, 2, 5], [HOSE, 3, 5], [HOSE, 3, 6], [HOSE, 3, 7], [HOSE, 2, 7], [HOSE, 1, 7]])
	ok(barrel.check(ring, HOSE, Vector3i(1, 6, 0)).reason == "A hose cannot run in a ring", "no rings")


func _building() -> void:
	var refused := [
		[full, WALL, Vector3i(0, 0, 0), "That is outside the barrel"],
		[full, WALL, Vector3i(9, 4, 0), "That is outside the barrel"],
		[full, WALL, Vector3i(4, 4, 1), "That is outside the barrel"],
		[full, WALL, Vector3i(3, 0, 0), "He would notice a blocked hatch"],
		[corner, WALL, Vector3i(0, 10, 0), "You are sitting there"],
		[corner, WALL, Vector3i(0, 8, 0), "There is a wall already"],
		[full, BAIL, Vector3i(4, 0, 0), "There is no wine here"],
		[full, REMOVE, Vector3i(4, 5, 0), "No wall or hose here"],
		[full, MOVE, Vector3i(4, 5, 0), "You cannot sit in wine"],
		[full, MOVE, Vector3i(1, 0, 0), "You need a dry space, two wide and two high"],
		[full, MOVE, Vector3i(4, 0, 0), "You are already there"],
		[corner, MOVE, Vector3i(1, 9, 0), "You are already there"],
		[barrel.spend_minutes(full, 21.0), WALL, Vector3i(4, 5, 0), "Not enough time left"],
		[full, DIG, Vector3i(4, 5, 0), "Not in the barrel"],
	]
	for c: Array in refused:
		var r := barrel.check(c[0], c[1], c[2])
		ok(not r.ok and r.reason == c[3], "%s at %s: %s" % [Place.Job.find_key(c[1]), c[2], r.reason])
	ok(barrel.check(corner, MOVE, Vector3i(5, 0, 0)).ok, "the way back to the hatch is always open")
	ok(tall.player == Vector3i(0, 10, 0) and barrel.seat_at(tall, Vector3i(0, 7, 0)).is_empty(), "no seat in a chimney one wide")


## Whatever is built, in any order: no wine is lost, nobody drowns, and check and apply agree.
func _random_building() -> void:
	var bad: Dictionary[String, int] = {}
	var steps := 0
	var jobs: Array[int] = [WALL, WALL, WALL, BAIL, HOSE, HOSE, HOSE, REMOVE, MOVE]
	for game in 60:
		var s := rich(corner if game % 3 == 0 else tap_hose if game % 3 == 1 else full)
		var last := Vector3i(4, 5, 0)
		for k in 60:
			var n := hash(game * 1000 + k)
			var job := jobs[n % jobs.size()]
			var at := Vector3i((n / 16) % 9, (n / 256) % 12, 0)
			if job == HOSE and n % 5:
				at = last + BarrelSenses.SIDES[(n / 64) % 4]
			var snap := _snapshot(s)
			var c := barrel.check(s, job, at)
			var next := barrel.apply(s, job, at) as BarrelState
			if c.ok != (next != null) or c.ok != (c.reason == ""):
				_bad(bad, "check and apply")
			if _snapshot(s) != snap:
				_bad(bad, "a state was changed")
			if next == null:
				continue
			steps += 1
			if job == HOSE:
				last = at
			if not is_equal_approx(s.minutes_left - next.minutes_left, c.cost):
				_bad(bad, "the cost")
			var lost := s.total_units() - next.total_units()
			if job != BAIL and lost != 0 or job == BAIL and (lost <= 0 or lost > BarrelPlace.BAIL_TILES * U):
				_bad(bad, "wine lost by %s" % Place.Job.find_key(job))
			_look_over(next, bad)
			s = next
		for night in range(1, 4):
			var t := on_barrel_night(s, night)
			var r := barrel.run_search(t)
			for f in r.frames:
				for p in t.seat:
					if not t.at_hatch() and roundi(f.wine[t.idx(p)] * U) > BarrelState.DAMP:
						_bad(bad, "drowned during the search")
			var after := barrel.next_night(t) as BarrelState
			if after:
				_look_over(after, bad)
	ok(steps > 1500 and bad.is_empty(), "%d random jobs: %s" % [steps, bad])
	note("%d random jobs: every unit of wine accounted for" % steps)


func _bad(bad: Dictionary[String, int], what: String) -> void:
	bad[what] = bad.get(what, 0) + 1


func _look_over(s: BarrelState, bad: Dictionary[String, int]) -> void:
	for i in s.grid.size():
		if s.wine[i] < 0.0 or s.wine[i] > 1.0 or s.grid[i] != BarrelState.Tile.OPEN and s.wine[i] > 0.0:
			_bad(bad, "wine where it cannot be")
		var below := i + s.width
		if s.units(i) > 1 and below < s.grid.size() and s.grid[below] == BarrelState.Tile.OPEN and s.units(below) < U:
			_bad(bad, "wine hangs in the air")
		if i % s.width and s.grid[i] == BarrelState.Tile.OPEN and s.grid[i - 1] == BarrelState.Tile.OPEN and absi(s.units(i) - s.units(i - 1)) > 1:
			_bad(bad, "wine does not lie level")
	for p in s.seat:
		if not s.at_hatch() and s.is_wet(p):
			_bad(bad, "drowned")
	var wine := BarrelWine.new(s)
	wine.settle()
	if wine.to_tiles() != s.wine:
		_bad(bad, "not settled")


func _snapshot(s: BarrelState) -> Array:
	return [s.night, s.minutes_left, s.minutes_total, s.grid.duplicate(), s.hoses.duplicate(), s.wine.duplicate(), s.player, s.seat.duplicate()]


func _searches() -> void:
	var keys := ["minute", "soldier", "pose", "facing", "lit", "smoke", "air", "caption", "wine", "rod", "pour", "check"]
	for s: BarrelState in [full, corner, tap_corner, false_floor, under_lid, air_hose, wider, tap_hose, tall, two_rooms, tall_at_tap]:
		for night in range(1, 4):
			var t := on_barrel_night(s, night)
			var before := _snapshot(t)
			var r := barrel.run_search(t)
			var again := barrel.run_search(t)
			ok(_snapshot(t) == before, "a search changes nothing")
			ok(r.frames == again.frames and r.title == again.title and r.path == again.path, "the same hideout, the same search")
			ok(r.frames.size() >= 80 and r.frames.size() <= 250, "a search lasts 8 to 25 seconds (%d)" % r.frames.size())
			ok((r.frames[-1].pose == "found") == r.found and r.found == (r.kind != "") and r.found == (r.closest == "")
				and r.found == (r.failed_check >= 0) and r.found == (r.title != "" and r.hint != ""), "a clear ending")
			var minute := 0.0
			var last := -1
			var fine: bool = r.frames[0].caption != ""
			for f in r.frames:
				fine = fine and f.has_all(keys) and f.minute >= minute and f.wine.size() == t.grid.size() and f.smoke.is_empty()
				fine = fine and (f.check == -1 or f.check >= last)
				minute = f.minute
				last = maxi(last, f.check)
			ok(fine, "every frame is whole and time goes forward")
			if not r.found:
				ok(is_equal_approx(minute, barrel.night_info(night).stay), "he stays as long as he said: %.1f" % minute)
			for i in range(1, r.path.size()):
				var step := (r.path[i] - r.path[i - 1]).abs()
				ok(step.x + step.y == 1, "the path is joined up")
			if r.path:
				ok(r.path.has(r.at), "the path leads to the cause")
	# The pour takes exactly what he asked for.
	var frames := barrel.run_search(tall).frames
	var first := 0.0
	var end := 0.0
	for i in tall.grid.size():
		first += frames[0].wine[i]
		end += frames[-1].wine[i]
	ok(absf(first - end - 40.0) < 0.001, "he pours 40 tiles: %f" % (first - end))


func _places() -> void:
	ok(Place.all_ids().slice(0, 2) == (["well", "barrel"] as Array[String]) and Place.by_id("moat") == null, "the well first, then the barrel")
	for name: String in Place.all_ids():
		var place := Place.by_id(name)
		ok(place.id() == name and place.title() != "" and place.jobs().size() >= 5, "%s introduces itself" % name)
		for night in range(1, place.night_count() + 1):
			var info := place.night_info(night)
			ok(info.has_all(["title", "briefing", "minutes", "checks"]) and info.checks.size() > 0, "night %d is complete" % night)
		ok(place.new_game().night == 1 and (place.air_info(place.new_game()).vented or name == "horse"), "a new game") # The horse shows how far it leans there.
	for job: String in Sim.Job.keys():
		ok(Sim.Job[job] == Place.Job[job], "%s has the same value" % job)
	var well := Place.by_id("well")
	var a := well.new_game()
	ok(well.check(a, DIG, Vector3i(21, 11, 2)) == Sim.check(a, DIG, Vector3i(21, 11, 2)), "the well checks as before")
	ok(well.run_search(a).title == Sim.run_search(a).title and well.apply(a, WALL, Vector3i(20, 11, 2)) == null, "and searches as before")


func _speed() -> void:
	var worst := {"check": 0.0, "air_info": 0.0, "run_search": 0.0}
	for s: BarrelState in [full, air_hose, tap_hose, two_rooms]:
		var t := on_barrel_night(rich(s), 3)
		for i in t.grid.size():
			for job: int in [WALL, BAIL, HOSE, REMOVE, MOVE]:
				worst.check = maxf(worst.check, _time(barrel.check.bind(t, job, t.pos(i))))
		worst.air_info = maxf(worst.air_info, _time(barrel.air_info.bind(t)))
		worst.run_search = maxf(worst.run_search, _time(barrel.run_search.bind(t)))
	ok(worst.check < 5.0 and worst.air_info < 1.0 and worst.run_search < 500.0, "fast enough: %s" % worst)
	note("slowest of all: check %.2f ms, air_info %.2f ms, search %.1f ms" % [worst.check, worst.air_info, worst.run_search])


## The better of three, in milliseconds.
func _time(what: Callable) -> float:
	var best := INF
	for i in 3:
		var from := Time.get_ticks_usec()
		what.call()
		best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	return best
