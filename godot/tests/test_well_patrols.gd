extends "res://tests/hideouts.gd"
## Night 5 in the well: what saves you from the first patrol gives you away to the second, and the gap is long enough to
## change it in more than one way.

var well: WellPlace = WellPlace.new()
# Night 5 in the evening, as night 4 left it or with some work done.
var old_vent: GameState = survive(vent)
var old_room: GameState = survive(big_room)
var old_dip: GameState = survive(deep_dip)
var dip_shut: GameState = build(old_dip, [[CLAY, 20, 11, 3]])
var vent_and_room: GameState = build(old_vent, [[DIG, 22, 12, 2], [DIG, 23, 12, 2]])
var no_change: GameState = build(old_room, [[DIG, 24, 11, 2], [DIG, 24, 12, 2], [DIG, 24, 11, 3], [DIG, 24, 11, 1], [SCATTER, 0, 0, 0]])

const PULL_AND_DIG := [[REMOVE, 26, 7, 4], [DIG, 22, 12, 2], [DIG, 23, 12, 2]]
const AIR_THE_ROOM := [[REMOVE, 21, 11, 2], [CLAY, 21, 11, 2]]


func run() -> bool:
	_the_night()
	_as_it_was()
	_answers()
	_not_enough()
	_from_the_small_room()
	_used_air()
	_pulling_pipe()
	_no_dip_is_deep_enough()
	_hunt()
	return true


## The place as the first patrol left it, but only if it was survived.
func gap(s: GameState) -> GameState:
	var r := Sim.run_search(s)
	if not ok(not r.found, "the first patrol should be survived: %s" % r.title):
		return null
	return well.next_visit(s)


func _the_night() -> void:
	ok(well.night_count() == 5 and well.next_night(on_night(vent, 5)) == null, "there is nothing after night 5")
	for night in range(1, 5):
		var info := well.night_info(night)
		ok(well.visit_count(night) == 1 and info.patrols.size() == 1 and info.patrols[0].checks == info.checks, "one patrol on night %d" % night)
		ok(well.next_visit(on_night(vent, night)) == null, "and none after it")
	var first := well.night_info(5)
	var second := well.night_info(5, 1)
	ok(well.visit_count(5) == 2 and first.patrols.size() == 2, "two on night 5")
	ok(first.minutes == 28 and first.stay == 27 and second.minutes == 12 and second.stay == 14, "their minutes")
	ok(first.patrols == second.patrols and first.patrols[1].checks == second.checks and first.patrols[1].title == second.title
		and first.patrols[1].minutes == 12 and first.patrols[1].stay == 14, "both are known from the start")
	var g := gap(old_vent)
	ok(g.visit == 1 and g.night == 5 and g.minutes_left == 12.0 and g.minutes_total == 12.0, "the gap has its own minutes")
	ok(g.bushes.is_empty() and old_vent.bushes.size() == 3 and g.grid == old_vent.grid and g.player == old_vent.player, "only the bushes are gone")
	ok(well.next_visit(g) == null, "nobody comes after the second")
	ok(old_vent.visit == 0 and well.fresh_night(5).visit == 0, "a night starts with the first")
	for v: int in [0, 1]:
		var s: GameState = [vent_and_room, build(g, PULL_AND_DIG)][v]
		var kinds := []
		for f in Sim.run_search(s).frames:
			if f.check >= 0 and (kinds.is_empty() or kinds[-1] != f.check):
				kinds.append(f.check)
		ok(kinds == [0, 1, 2, 3], "patrol %d does its list in order: %s" % [v + 1, kinds])
	var left: Array = Sim.run_search(old_vent).frames[-1].bushes
	ok(left.is_empty() and Sim.run_search(old_vent).frames[0].bushes.size() == 3, "the bushes go while he leaves")


## Nothing done in the gap, after the natural answers to the first patrol.
func _as_it_was() -> void:
	var cases := [
		["the vent", old_vent, 0, "pipe", "He found your pipe in the grass", 0],
		["the vent and a room", vent_and_room, 8, "pipe", "He found your pipe in the grass", 0],
		["the big room", old_room, 0, "air", "You ran out of air", 2],
		["boards swapped for clay", survive(swap_for_clay), 0, "air", "You ran out of air", 2],
		["the dip behind clay", dip_shut, 8, "air", "You ran out of air", 3],
	]
	for c: Array in cases:
		var g := gap(c[1])
		var r := Sim.run_search(g)
		ok(spent(c[1]) == c[2] and r.found and r.kind == c[3] and r.title == c[4], "%s: %s, %s" % [c[0], r.kind, r.title])
		ok(r.failed_check >= 0 and r.failed_check <= c[5], "%s: found by check %d" % [c[0], r.failed_check])
	var r := Sim.run_search(old_dip)
	ok(r.kind == "smoke" and r.title == "The smoke sank down to you" and r.failed_check == 2, "the open dip: %s" % r.title)
	# It can be done without the gap, at a price.
	r = Sim.run_search(gap(no_change))
	ok(spent(no_change) == 22 and not r.found, "a room for both patrols: %d minutes in the evening, %s" % [spent(no_change), r.title])
	note("5: a room big enough for both patrols: 22 + 0 minutes. %s" % r.closest)


func _answers() -> void:
	var cases := [
		["pull the vent's mouth, and dig two tiles", old_vent, 0, PULL_AND_DIG, 10],
		["the room dug in the evening, then pull", vent_and_room, 8, [[REMOVE, 26, 7, 4]], 2],
		["open the clay and close it again", old_room, 0, AIR_THE_ROOM, 10],
		["air the room through a pipe, and pull that", old_room, 0, [[PIPE, 21, 10, 2], [PIPE, 22, 10, 2], [REMOVE, 21, 10, 2]], 8],
		["clay before the dip, then take it out", dip_shut, 8, [[REMOVE, 20, 11, 3]], 2],
	]
	for c: Array in cases:
		var s := build(gap(c[1]), c[3])
		var r := Sim.run_search(s)
		ok(spent(c[1]) == c[2] and spent(s) == c[4] and not r.found, "%s: %d + %d minutes, %s" % [c[0], spent(c[1]), spent(s), r.title])
		note("5: %s: %d + %d minutes. %s" % [c[0], spent(c[1]), spent(s), r.closest])


func _not_enough() -> void:
	var cases := [
		["only pulling the pipe", old_vent, [[REMOVE, 26, 7, 4]], "air"],
		["pulling it and one more tile", old_vent, [[REMOVE, 26, 7, 4], [DIG, 22, 12, 2]], "air"],
		["leaving the clay out", old_room, [[REMOVE, 21, 11, 2]], "seen"],
		["boards instead of clay", old_room, [[REMOVE, 21, 11, 2], [BOARDS, 21, 11, 2]], "smoke"],
		["three more tiles to the used air", old_room, [[DIG, 24, 11, 2], [DIG, 24, 12, 2], [DIG, 24, 11, 3]], "air"],
	]
	for c: Array in cases:
		var r := Sim.run_search(build(gap(c[1]), c[2]))
		ok(r.found and r.kind == c[3], "%s: %s, %s" % [c[0], r.kind, r.title])


## fresh_night: from there the night can be won too.
func _from_the_small_room() -> void:
	for night in range(1, 5):
		ok(well.fresh_night(night) == null, "nothing is promised for night %d" % night)
	var s := well.fresh_night(5) as GameState
	ok(s.night == 5 and s.minutes_left == 28.0 and s.minutes_total == 28.0 and s.spoil == 3 and Sim.air_info(s).minutes == 8.0, "a small room behind clay")
	ok(Sim.run_search(s).found, "which does not do by itself")
	var piped := build(s, [[PIPE, 24, 11, 2], [PIPE, 25, 11, 2], [PIPE, 26, 11, 2], [PIPE, 26, 11, 3], [PIPE, 26, 11, 4],
		[PIPE, 26, 10, 4], [PIPE, 26, 9, 4], [PIPE, 26, 8, 4], [PIPE, 26, 7, 4]])
	var end := build(gap(piped), PULL_AND_DIG)
	ok(spent(piped) == 27 and spent(end) == 10 and not Sim.run_search(end).found, "from the small room with a vent")
	var dug := build(s, [[DIG, 22, 12, 2], [DIG, 23, 12, 2], [DIG, 22, 11, 3], [DIG, 23, 11, 3], [DIG, 23, 11, 1]])
	end = build(gap(dug), AIR_THE_ROOM)
	ok(spent(dug) == 20 and spent(end) == 10 and not Sim.run_search(end).found, "from the small room with a bigger one")


func _used_air() -> void:
	var g := gap(old_room)
	ok(absf(Sim.air_info(g).minutes - 1.0) < 0.001 and Sim.air_info(g).tiles == 7, "28 minutes less 27: %.3f" % Sim.air_info(g).minutes)
	var wider := build(g, [[DIG, 24, 11, 2]])
	ok(absf(Sim.air_info(wider).minutes - 5.0) < 0.001, "a new tile brings its own air: %.3f" % Sim.air_info(wider).minutes)
	var parted := build(wider, [[MOVE, 24, 11, 2]])
	ok(absf(Sim.air_info(parted).minutes - 5.0) < 0.001, "moving about in it changes nothing")
	var open := build(g, [[REMOVE, 21, 11, 2]])
	ok(Sim.air_info(open).vented and open.foul.is_empty(), "opened up, it is fresh")
	ok(absf(Sim.air_info(build(open, [[CLAY, 21, 11, 2]])).minutes - 28.0) < 0.001, "and stays so when it is closed again")
	ok(absf(Sim.air_info(g).minutes - 1.0) < 0.001 and not g.foul.is_empty(), "the state before is untouched")
	# A second room keeps its own air, until the two are joined.
	var other := g.copy()
	other.minutes_left = 999.0
	other = build(other, [[DIG, 24, 11, 2], [DIG, 25, 11, 2], [CLAY, 24, 11, 2], [MOVE, 25, 11, 2]])
	var here: float = Sim.air_info(other).minutes
	ok(here > 1.0 / 7.0 * 4.0 / 4.0 and here < 4.0, "a room dug out of a used one shares its air: %.3f" % here)
	ok(gap(old_vent).foul.is_empty() and Sim.air_info(gap(old_vent)).vented, "a vent keeps the air fresh")
	var sealed := build(gap(old_vent), [[REMOVE, 26, 7, 4]])
	ok(Sim.air_info(sealed).minutes == 8.0, "until it is pulled")
	# The search uses exactly what air_info shows.
	var r := Sim.run_search(g)
	ok(absf(r.frames[0].minute + r.frames[0].air * 1.0 - 1.0) < 0.01, "the search starts with what is left")
	ok(Sim.next_night(on_night(g, 3)).foul.is_empty() and Sim.next_night(on_night(g, 3)).visit == 0, "a new night has new air")


func _pulling_pipe() -> void:
	var mouth := Vector3i(26, 7, 4)
	for night in range(1, 5):
		var s := on_night(vent, night)
		s.minutes_left = 99.0
		ok(Sim.check(s, REMOVE, mouth).reason == "No boards or clay here", "no pipe is pulled on night %d" % night)
	ok(Sim.check(old_vent, REMOVE, mouth).ok, "on night 5 it is")
	ok(not Sim.check(old_vent, REMOVE, Vector3i(26, 9, 4)).ok, "but not from the middle")
	ok(Sim.check(old_vent, REMOVE, Vector3i(24, 11, 2)).ok, "from the room it is")
	var s := build(old_vent, [[REMOVE, 26, 7, 4], [REMOVE, 26, 8, 4]])
	ok(s.tile(mouth) == Sim.Tile.DIRT and s.tile(Vector3i(26, 8, 4)) == Sim.Tile.DIRT, "earth falls in where it was")
	var rock := on_night(start, 5)
	rock.minutes_left = 99.0
	rock = build(rock, [[PIPE, 20, 12, 2], [PIPE, 20, 13, 2], [PIPE, 20, 14, 2], [REMOVE, 20, 14, 2]])
	ok(rock.tile(Vector3i(20, 14, 2)) == Sim.Tile.STONE, "and stone stays stone")


## So a dip always needs something shut on this night. Four pots, after every step down there is and the four sideways that
## a shaft clear of the well takes, are still too thick; what is missing would take ten more minutes than any evening has.
func _no_dip_is_deep_enough() -> void:
	var steps := Sim.H - 1 - Sim.WELL_BOTTOM
	var strong := 4.0 * pow(SmokeField.KEEP_DOWN, steps)
	var aside := 0
	while strong >= SmokeField.COUGH:
		strong *= SmokeField.KEEP_SIDE
		aside += 1
	ok(steps == 10 and aside >= 12 and (steps + aside) * Sim.COST_DIG > 28 * 2, "%d down and %d aside" % [steps, aside])
	var s := old_dip.copy()
	s.minutes_left = 999.0
	s = build(s, [[DIG, 22, 17, 4], [DIG, 22, 18, 4], [DIG, 22, 19, 4], [DIG, 22, 20, 4], [DIG, 22, 21, 4], [MOVE, 22, 21, 4]])
	ok(Sim.run_search(s).kind == "smoke", "down to the last row")


## Up to two jobs more, anywhere: nothing that needs no gap. All of the first, and one in six of the second.
func _hunt() -> void:
	var tried := 0
	var first := 0
	var both := 0
	for base: GameState in [old_vent, old_room, dip_shut, well.fresh_night(5)]:
		var seen := {base.grid: true}
		var edge: Array[GameState] = [base]
		for turn in 2:
			var next: Array[GameState] = []
			for s in edge:
				for i in s.grid.size():
					if s.grid[i] != Sim.Tile.DIRT and s.grid[i] != Sim.Tile.OPEN:
						continue
					for job: Sim.Job in [DIG, CLAY, BOARDS]:
						var n := Sim.apply(s, job, Senses.pos_of(i))
						if n and not seen.has(n.grid):
							seen[n.grid] = true
							next.append(n)
			edge = next
			for k in range(0, next.size(), 1 if turn == 0 else 6):
				var s := next[k]
				tried += 1
				if Sim.run_search(s).found:
					continue
				first += 1
				if not Sim.run_search(Sim.next_visit(s)).found:
					both += 1
	ok(tried > 400 and first > 100 and both == 0, "%d of %d hideouts beat the first patrol, %d both" % [first, tried, both])
	note("night 5: %d hideouts tried, %d beat the first patrol, %d the second as well with nothing changed" % [tried, first, both])
