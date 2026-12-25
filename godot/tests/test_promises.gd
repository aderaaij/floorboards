extends "test_foretold.gd"
## Nothing the game says may promise more than the rules keep: the guide, the timetable, the page in the morning, and the
## words themselves.

var _searched: Array[Array] = [] ## [place, state, result] of the hideouts of the other tests.
var many := {"well": 300, "barrel": 1000, "haystack": 1500, "horse": 1500} ## Hideouts to ask the guide about.


func run() -> bool:
	_dice.seed = 24
	for id in Place.all_ids():
		_guide(id)
	for id: String in ["well", "barrel"]:
		_timetable(id)
	_air_words()
	for id in Place.all_ids():
		var place := Place.by_id(id)
		for s in _known(id):
			_searched.append([place, s, place.run_search(s)])
	_pages()
	_second_thoughts()
	_plurals()
	return true


## Whatever was built on the first night: only when he would not be found is he told to let them come.
func _guide(id: String) -> void:
	var place := Place.by_id(id)
	var taught := {}
	for key: String in ["well_move", "well_dig", "barrel_in", "barrel_bail", "barrel_check", "barrel_wall", "barrel_undo", "hay_in", "hay_pull", "hay_stuff",
			"hay_check", "horse_check", "horse_straw", "horse_move", "horse_up", "horse_stone"]:
		taught[key] = true
	var states: Array[GameState] = []
	for s in _known(id):
		var now := s.copy()
		now.night = 1
		now.visit = 0
		states.append(now)
		for n in 3:
			states.append(_anything(place, now))
	var led := place.new_game() # where the guide leads to, and what may still go wrong with it there
	var so_far := {}
	for n in 40:
		var t := Lessons.first_night(place, led, so_far)
		if t.is_empty() or str(t.get("button", "")) == "come":
			break
		if t.has("button"):
			so_far[t.key] = true
		else:
			led = place.apply(led, t.job, t.tile)
	for n in 200 if id != "well" else 30:
		states.append_array(_walk(place, led, 5))
	while states.size() < many[id]:
		states.append_array(_walk(place, place.new_game(), 30))
	var come := 0
	var not_yet := 0
	for s in states:
		for known: Dictionary in [taught, {}]:
			var t := Lessons.first_night(place, s, known)
			var found := place.run_search(s).found
			if str(t.get("button", "")) == "come":
				come += 1
				ok(not found, "%s: told to let him come, and found" % id)
			elif str(t.get("key", "")).begins_with("not_yet"):
				not_yet += 1
				ok(found, "%s: told to wait, and it was good" % id)
	note("%s: %d hideouts, come %d, not yet %d" % [id, states.size(), come, not_yet])
	ok(come >= 5 and not_yet >= (3 if id != "well" else 0), "%s: it says both" % id)


## Every hideout on the way, job after job at random.
func _walk(place: Place, s: GameState, most: int) -> Array[GameState]:
	var out: Array[GameState] = []
	for n in most * 3:
		var b: Dictionary = place.jobs()[_dice.randi() % place.jobs().size()]
		var first := _dice.randi() % s.grid.size()
		for i in s.grid.size():
			var at := _tile(s, (first + i) % s.grid.size())
			if place.check(s, b.job, at).ok:
				s = place.apply(s, b.job, at)
				out.append(s)
				break
		if out.size() >= most:
			break
	return out


## The minutes on the list, against when the air is gone in the search.
func _timetable(id: String) -> void:
	var place := Place.by_id(id)
	var gone := 0
	for from in _known(id):
		for night in place.night_count(): # a room that is too small for the longer visits is what is wanted here
			var s := from.copy()
			if from.visit == 0:
				s.night = night + 1
				s.spoil += 6 * night if id == "well" else 0 # and a heap that keeps him longer
			elif night > 0:
				break
			var info := place.night_info(s.night, s.visit)
			var takes := Timetable.minutes(info, Timetable.longer(place, s))
			ok(takes.size() == info.checks.size() and Timetable.stays(takes) == int(info.stay) + Timetable.longer(place, s), "%s %d: they add up" % [id, s.night])
			var ends := Timetable.runs_out(takes, place.air_info(s))
			var r := place.run_search(s)
			if r.found and r.kind == "air":
				gone += 1
				ok(ends >= 0 and (r.failed_check < 0 or ends == r.failed_check), "%s %d: the air ends at %d, and it was %d" % [id, s.night, ends, r.failed_check])
			elif not r.found:
				ok(ends < 0, "%s %d: said to run out at %d, and it did not" % [id, s.night, ends])
	note("%s: out of air %d times" % [id, gone])
	ok(gone >= 5, "%s: it runs out now and then" % id)


func _air_words() -> void:
	ok(Timetable.change(6, 1, 0) == "Air for 1 minute instead of 6", "one minute")
	ok(Timetable.change(6, 9, 12) == "Air for 9 minutes, he stays 12", "too short")
	ok(Timetable.change(6, 19, 12, true) == "Air for 19 minutes instead of 6", "enough")
	ok(Timetable.short(16, 0, 34) == "minutes of air, he stays 34\nIt runs out at number 1", "and where")
	ok(Timetable.minutes(Place.by_id("haystack").night_info(1)).is_empty(), "hay breathes, so there it does not matter")


func _pages() -> void:
	var view := BarrelView.new()
	var dark := 0
	for one in _searched:
		var id: String = one[0].id()
		var r: SearchResult = one[2]
		if r.found or r.closest == "":
			continue
		ok(Pages.nearest(r.closest) != "any", "%s: a line for: %s" % [id, r.closest])
		if id == "barrel":
			view.state = one[1]
			if view.near_words(r) == Film.HOSE_IN_DARK:
				dark += 1
				ok(Pages.nearest(view.near_words(r)) == "hose_dark", "the page knows that it stuck out")
	view.free()
	note("a hose in the dark %d times" % dark)
	ok(dark > 0, "it happens")
	for line: String in Pages.CLOSE.hose_dark:
		ok(not line.contains("under") and not line.contains("over the hose"), "no wine covered it")


## He stops after his work, now and then, and never when he found something.
func _second_thoughts() -> void:
	var all := 0
	var stops := 0
	for one in _searched:
		var id: String = one[0].id()
		var s: GameState = one[1]
		var r: SearchResult = one[2]
		var film := Film.new(one[0], s, r, func(_i: float) -> float: return 1.0)
		var thought := SecondThought.of(film, r.frames.size(), id, s)
		if r.found or s.night == 1:
			ok(thought.is_empty(), "%s: not then" % id)
			continue
		all += 1
		if not thought.is_empty():
			stops += 1
			ok(thought.frame > film.leaves and thought.frame + 2 < r.frames.size(), "%s: on his way out" % id)
			film.wait_at(thought.frame, SecondThought.HOLDS)
			ok(film.stop_for(thought.frame) > 0.0, "%s: he stands still" % id)
	note("%d of %d times he stops once more" % [stops, all])
	ok(stops > 0 and stops < all / 2.0, "not always")


## "1 minutes" is a small thing, and it is seen at once. And no words that only we understand.
func _plurals() -> void:
	const NEVER_ONE: Array[String] = ["Survived all %d nights", "%d nights, not begun", ", %d minutes later", "They have %d minutes for", "looked %d tiles away", "%d tiles of good wine", "s, %d minutes. %s", "That takes %d minutes"]
	const OURS: Array[String] = ["Restart gap", "the gap", "All cut open", "This night from the evening"]
	var counted := RegEx.create_from_string("%d (minutes|tiles|nights|times|tries|rows|columns|stabs|walls|pages|hours|steps|patrols|games)\\b")
	var said := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	for path in _scripts("res://scripts") + _scripts("res://rules"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for m in said.search_all(line):
				var text := m.get_string()
				for word in OURS:
					ok(not text.contains(word), "%s: %s" % [path, text])
				if counted.search(text) and not NEVER_ONE.any(func(w: String) -> bool: return text.contains(w)):
					ok(line.contains("== 1") or line.contains("!= 1") or line.contains("> 1"), "%s: with 1? %s" % [path, text])


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out
