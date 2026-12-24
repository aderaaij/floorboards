extends "res://tests/hideouts.gd"
## What is written comes back, and what older versions wrote still opens. All in a file of its own.

const FILE := "user://test-saves.cfg"
const NEW_PARTS: Array[String] = ["visit", "foul"]

var well: WellPlace = WellPlace.new()
var barrel: BarrelPlace = BarrelPlace.new()


func run() -> bool:
	var path := Progress.path
	var off := Progress.off
	Progress.path = FILE
	Progress.off = false
	_clean()
	_the_gap()
	_older()
	_finished_before()
	_first_version()
	_damaged()
	_clean()
	Progress.path = path
	Progress.off = off
	return true


func _clean() -> void:
	for f: String in [FILE, "user://test-saves-v1.cfg", FILE + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


## A file as the version before two patrols wrote it.
func _old_file(id: String, now: GameState, start_: GameState, phase: String) -> ConfigFile:
	var f := ConfigFile.new()
	f.set_value("game", "version", 2)
	f.set_value("game", "place", id)
	f.set_value("game", "phase_" + id, phase)
	for part: Array in [[".now", now], [".start", start_]]:
		for k in Progress.parts(part[1]):
			if not k in NEW_PARTS:
				f.set_value(id + part[0], k, part[1].get(k))
	return f


## Quit in the gap, with work done in it: all three moments come back exactly.
func _the_gap() -> void:
	for id: String in ["well", "barrel", "horse"]:
		var place := Place.by_id(id)
		var evening: GameState
		var now: GameState
		if id == "well":
			evening = Sim.next_night(big_room)
			now = place.next_visit(evening)
			now = place.apply(now, Place.Job.DIG, Vector3i(24, 11, 2))
		elif id == "horse":
			var h = load("res://tests/horses.gd").new()
			h.build_all()
			evening = h.built.n4a
			now = place.next_visit(evening)
			now = place.apply(now, Place.Job.MOVE, Vector3i(10, 3, 0))
		else:
			var b = load("res://tests/barrels.gd").new()
			evening = place.next_night(b.tall)
			now = place.next_visit(evening)
			now = place.apply(now, Place.Job.WALL, Vector3i(0, 8, 0))
		var gap := place.next_visit(evening)
		ok((id == "horse" or not now.foul.is_empty()) and now.visit == 1, "%s: there is used air to keep" % id)
		Progress.save(id, {id: {"now": now, "start": gap, "evening": evening, "phase": "build"}}, {"sound": false})
		var back := Progress.read()
		ok(back.place == id and back.settings.sound == false and back.places.has(id), "%s: it is read" % id)
		var was: Dictionary = back.places[id]
		ok(Progress.same(was.now, now) and Progress.same(was.start, gap) and Progress.same(was.evening, evening), "%s: all three moments are the same" % id)
		ok(is_equal_approx(place.air_info(was.now).minutes, place.air_info(now).minutes), "%s: with the same air" % id)
		ok(place.run_search(was.now).title == place.run_search(now).title, "%s: and the same end" % id)
	ok(FileAccess.get_file_as_string(FILE).contains("version=2"), "still version 2")
	ok(Progress.read().places.size() == 3, "the other places are kept")


func _older() -> void:
	var began: GameState = survive(clay_room)
	_old_file("well", vent, began, "build").save(FILE)
	var was: Dictionary = Progress.read().places.well
	ok(was.phase == "build" and Progress.same(was.now, vent) and Progress.same(was.start, began) and Progress.same(was.evening, began),
		"a file without visit opens as it was")
	ok(was.now.visit == 0 and was.now.foul.is_empty(), "before the first patrol")
	# A place this version does not know is left alone.
	var f := _old_file("well", vent, began, "build")
	f.set_value("moat.now", "depth", 3)
	f.set_value("game", "phase_moat", "build")
	f.save(FILE)
	Progress.save("well", Progress.read().places, {})
	f = ConfigFile.new()
	f.load(FILE)
	ok(f.get_value("moat.now", "depth", 0) == 3 and f.get_value("game", "phase_moat", "") == "build", "the moat is left alone")


## Finished when night 4 of the well, or night 3 of the barrel, was the last.
func _finished_before() -> void:
	_old_file("well", vent, survive(clay_room), "end").save(FILE)
	var was: Dictionary = Progress.read().places.well
	ok(was.phase == "build" and was.now.night == 5 and was.now.visit == 0 and was.now.minutes_left == 28.0, "the well opens on night 5")
	ok(was.now.grid == vent.grid and was.now.player == vent.player and was.now.spoil == vent.spoil, "with the old hideout")
	ok(Progress.same(was.now, was.start) and Progress.same(was.now, was.evening), "and nothing done yet")
	var b = load("res://tests/barrels.gd").new()
	_old_file("barrel", b.tall, b.outlive(b.air_hose), "end").save(FILE)
	was = Progress.read().places.barrel
	ok(was.phase == "build" and was.now.night == 4 and was.now.grid == b.tall.grid and was.now.seat == b.tall.seat, "the barrel opens on night 4")
	ok(was.now.wine == (barrel.next_night(b.tall) as BarrelState).wine and was.now.minutes_left == 30.0, "topped up as ever")
	# Finished for good.
	var evening: GameState = Sim.next_night(vent)
	var gap := build(Sim.next_visit(evening), [[REMOVE, 26, 7, 4], [DIG, 22, 12, 2], [DIG, 23, 12, 2]])
	Progress.save("well", {"well": {"now": gap, "start": Sim.next_visit(evening), "evening": evening, "phase": "end"}}, {})
	was = Progress.read().places.well
	ok(was.phase == "end" and was.now.night == 5 and was.now.visit == 1, "and stays finished after the new last night")


func _first_version() -> void:
	var f := ConfigFile.new()
	f.set_value("game", "version", 1)
	f.set_value("game", "phase", "end")
	for part: Array in [["now", vent], ["start", survive(clay_room)]]:
		for k in Progress.parts(part[1]):
			if not k in NEW_PARTS:
				f.set_value(part[0], k, part[1].get(k))
	f.save(FILE)
	var was: Dictionary = Progress.read().places.well
	ok(was.now.night == 5 and was.now.grid == vent.grid and was.phase == "build", "version 1 opens on the new night as well")


func _damaged() -> void:
	var evening: GameState = Sim.next_night(vent)
	var gap := Sim.next_visit(evening)
	Progress.save("well", {"well": {"now": gap, "start": gap, "evening": evening, "phase": "build"}}, {})
	var f := ConfigFile.new()
	f.load(FILE)
	f.erase_section("well.evening")
	f.save(FILE)
	var was: Dictionary = Progress.read().places.well
	ok(was.now.visit == 1 and Progress.same(was.evening, gap), "without the evening the gap still opens")
	f.set_value("well.now", "visit", 7)
	f.set_value("well.start", "visit", 7)
	f.save(FILE)
	ok(Progress.read().places.well.now.visit == 1, "a patrol that does not exist becomes the last")
	f.set_value("well.now", "night", 3)
	f.set_value("well.start", "night", 3)
	f.save(FILE)
	ok(Progress.read().places.well.now.visit == 0, "or the only one")
