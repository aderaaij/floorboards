extends "res://tests/horses.gd"
## The rules of the wooden horse: building, sliding, weight, and every check. And that the solver in research/horse, which
## the nights were made with, plays by the same rules.


func run() -> bool:
	_golden()
	_building()
	_sliding()
	_weight()
	_checks()
	_frames()
	_kept()
	return true


## [night, visit, grid, seat, lean, failed check, grid after, seat after] for hideouts of every sort.
func _golden() -> void:
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/horse_golden.json"))
	ok(cases.size() > 1000, "%d hideouts from the solver" % cases.size())
	var wrong := 0
	var lived := 0
	for c: Array in cases:
		var s: HorseState = horse.fresh_night(int(c[0]))
		s.visit = int(c[1])
		for i in s.grid.size():
			s.grid[i] = int(c[2][i])
		s.seat = [s.pos(int(c[3][0])), s.pos(int(c[3][1]))]
		s.player = s.seat[0]
		var before := s.grid.duplicate()
		var r := horse.run_search(s)
		var fine := HorseRide.lean(s) == int(c[4]) and r.failed_check == int(c[5]) and r.found == (int(c[5]) >= 0) and s.grid == before
		if not r.found:
			lived += 1
			var last: Dictionary = r.frames[-1]
			for i in s.grid.size():
				fine = fine and last.grid[i] == int(c[6][i])
			fine = fine and s.idx(last.seat[0]) == int(c[7][0]) and s.idx(last.seat[1]) == int(c[7][1])
		if not fine:
			wrong += 1
			if wrong < 4:
				ok(false, "the solver says check %s, lean %s: %s, %d (%s)" % [c[5], c[4], r.failed_check, HorseRide.lean(s), r.title])
		else:
			passed += 1
	ok(wrong == 0 and lived > 100, "the solver agrees: %d wrong, %d survived" % [wrong, lived])


func _refused(s: HorseState, job: int, x: int, y: int, reason: String) -> void:
	var c := horse.check(s, job, Vector3i(x, y, 0))
	ok(not c.ok and c.reason == reason and horse.apply(s, job, Vector3i(x, y, 0)) == null, "%d,%d: %s" % [x, y, c.reason])


func _building() -> void:
	var s: HorseState = horse.new_game()
	ok(s.seat == [Vector3i(5, 7, 0), Vector3i(6, 7, 0)] and s.night == 1 and s.minutes_left == 14.0, "it begins on the hatch")
	_refused(s, Place.Job.STONE, 0, 0, "That is outside the horse")
	_refused(s, Place.Job.STONE, 2, 9, "That is solid wood")
	_refused(s, Place.Job.STONE, 5, 7, "You are in the way")
	_refused(s, Place.Job.STONE, 5, 4, "That would land on you")
	_refused(s, Place.Job.BRACE, 4, 6, "A brace has to be nailed to the hull, or to another brace")
	_refused(s, Place.Job.REMOVE, 4, 6, "There is nothing to remove here")
	var t: HorseState = horse.apply(s, Place.Job.STONE, Vector3i(9, 4, 0))
	ok(t.tile(Vector3i(9, 8, 0)) == HorseState.Tile.STONE and spent(t) == 2, "a stone falls down to the bottom of the leg")
	_refused(t, Place.Job.STRAW, 9, 8, "There is something here already")
	_refused(t, Place.Job.MOVE, 9, 8, "You need an open space")
	t = horse.apply(s, Place.Job.BRACE, Vector3i(1, 5, 0))
	ok(t.tile(Vector3i(1, 5, 0)) == HorseState.Tile.BRACE and spent(t) == 3, "a brace stays where it is nailed")
	t = horse.apply(t, Place.Job.BRACE, Vector3i(2, 5, 0))
	t = horse.apply(t, Place.Job.STONE, Vector3i(2, 4, 0))
	ok(t.tile(Vector3i(2, 4, 0)) == HorseState.Tile.STONE, "and carries a stone")
	t = horse.apply(t, Place.Job.REMOVE, Vector3i(2, 5, 0))
	ok(t.tile(Vector3i(2, 4, 0)) == HorseState.Tile.OPEN and t.tile(Vector3i(2, 8, 0)) == HorseState.Tile.STONE, "until it is taken away")
	t = horse.apply(s, Place.Job.MOVE, Vector3i(5, 7, 0))
	ok(t and t.upright() and spent(t) == 0, "a click on yourself makes you sit up")
	var fell: HorseState = horse.apply(rich(s), Place.Job.MOVE, Vector3i(11, 0, 0))
	ok(fell != null and HorseRide.rests(fell), "in the ears, on something")
	var poor: HorseState = s.copy()
	poor.minutes_left = 1.0
	_refused(poor, Place.Job.STONE, 3, 7, "Not enough time left")


func _tilt(rows: Array, dir: int) -> Dictionary:
	var s := drawn(1, rows)
	var ids := PackedInt32Array()
	for i in s.grid.size():
		ids.append(i if s.grid[i] > HorseState.Tile.OPEN else -1)
	var t := HorseRide.tilt(s, dir, ids)
	t["s"] = s
	return t


func _belly(row: String) -> Array:
	return ["", "", "", "", "", "", "", row]


func _sliding() -> void:
	var t := _tilt(_belly("....@@...."), -1)
	ok(t.noise != null and t.you and t.s.seat[0] == Vector3i(1, 7, 0), "you slide to the tail, and are heard")
	t = _tilt(_belly("%...@@...."), -1)
	ok(t.noise == null and t.s.seat[0] == Vector3i(2, 7, 0), "into straw, and are not")
	t = _tilt(_belly("..#.@@...."), -1)
	ok(t.noise == null and t.near == 1 and t.s.seat[0] == Vector3i(4, 7, 0), "one tile is not heard either")
	t = _tilt(_belly(".o..#@@#.."), -1)
	ok(t.noise == Vector3i(2, 8, 0) or t.noise == null, "a stone may drop into the leg on the way")
	t = _tilt(_belly("#@@...o..."), -1)
	ok(t.noise != null and t.hurt, "a stone against you says ow")
	t = _tilt(_belly("#@@%..o..."), -1)
	ok(t.noise == null, "but not with straw between")
	t = _tilt(_belly("...%..#@@#"), -1)
	ok(t.noise == null and t.s.grid.count(HorseState.Tile.STRAW) == 1, "straw makes no noise at all")
	t = _tilt(_belly("..#.@@...."), 1)
	ok(t.noise != null and t.s.seat[1] == Vector3i(10, 7, 0), "downhill the other way")


func _weight() -> void:
	var s := drawn(1, _belly("....@@...."))
	ok(HorseRide.lean(s) == 3, "in the middle you weigh nothing, and the head 3")
	s.head = false
	ok(HorseRide.lean(s) == 0, "without it there is balance")
	ok(HorseRide.lean(drawn(1, _belly("o...@@...."))) == 3 - 9, "a stone at the tail")
	ok(HorseRide.lean(drawn(1, _belly("%#..@@...."))) == 3, "straw and braces weigh nothing")
	ok(HorseRide.rider(7) == 6, "the sergeant")
	ok(horse.air_info(drawn(1, _belly("o...@@....")))["minutes"] == 6.0, "and the number beside the clock")


## Runs only the checks of these kinds of that night.
func _only(rows: Array, night: int, visit: int, kind: String) -> SearchResult:
	var checks: Array[Dictionary] = []
	for c: Dictionary in horse.night_info(night, visit).checks:
		if c.kind == kind:
			checks.append(c)
			break
	return HorseSearch.new(drawn(night, rows, visit), checks).run()


func _checks() -> void:
	var cases := [
		["over the rut, too far back", _belly("@@........"), 1, 0, "rut", "tips", "The horse went over backwards"],
		["over the rut, on its nose", _belly("........@@"), 1, 0, "rut", "tips", "The horse went over on its nose"],
		["over the rut, in the middle", _belly("....@@...."), 1, 0, "rut", "", ""],
		["the light finds you", _belly("...@@....."), 1, 0, "light", "seen", "The light came up through the floor, and found you"],
		["not on straw", ["", "", "", "", "", "", "...@@.....", "...%%....."], 1, 0, "light", "", ""],
		["over a leg", ["", "", "", "", "", "", ".@", ".@"], 1, 0, "light", "seen", "The light came up through the floor, and found you"],
		["over a leg with a brace in it", ["", "", "", "", "", "", ".@", ".@", " #"], 1, 0, "light", "", ""],
		["over a leg with a stone in it, and beside it", ["", "", "", "", "", "", "", ".@@", " o"], 1, 0, "light", "seen", "The light came up through the floor, and found you"],
		["the head comes off with you in it", ["", "", ".........@@", "........%%"], 3, 0, "gate", "sawn", "They sawed off the end you were in"],
		["with a stone in it", ["", "", ".........oo", "........%%", "", "", "", "....@@...."], 3, 0, "gate", "spill", "Something fell out of the head"],
		["you in the neck", ["", "", "", "........@", "........@", "........%", "........%", "........%", "........%"], 3, 0, "gate", "seen", "They looked down the neck, and there you were"],
		["with a brace over you", ["", "", "", "........#", "........@", "........@", "........%", "........%", "........%"], 3, 0, "gate", "", ""],
		["the spear", ["", "", "", "", "", "", "...@@.....", "...%%....."], 4, 0, "spear", "spear", "He was right, and he hit you"],
		["the spear in a brace", ["", "", "", "", "", "", "..#@@.....", "...%%....."], 4, 0, "spear", "", ""],
		["the spear in enough straw", ["", "", "", "", "", "", "%%%%..@@..", "%%%%%%%%.."], 4, 0, "spear", "", ""],
		["a knock beside you", ["", "", "", "", "", "...@@.....", "...%%.....", "...%%....."], 4, 0, "knock", "knock", "One knock sounded different"],
		["all hollow", _belly("...@@....."), 4, 0, "knock", "", ""],
		["the sergeant", _belly("....@@...."), 4, 0, "rider", "tips", "The horse went over on its nose"],
		["the tail end", _belly("@@........"), 4, 1, "tail", "sawn", "They sawed off the end you were in"],
		["behind it", _belly("...@@....."), 4, 1, "tail", "seen", "They looked in at the back, and there you were"],
		["behind straw", _belly("...%@@...."), 4, 1, "tail", "", ""],
		["in the mouth", ["", "", ".........@@", "........%%"], 4, 1, "mouth", "seen", "He looked it in the mouth, and saw you"],
		["behind straw in the mouth", ["", ".........%", "........@@%", ".......%%%"], 4, 1, "mouth", "", ""],
		["the way out", _belly("@@%%%....."), 1, 0, "out", "", ""],
		["a brace in it", ["", "", "", "", "#", "#", "##", "@@#"], 1, 0, "out", "stuck", "You could not get to the hatch"],
	]
	for c: Array in cases:
		var r := _only(c[1], c[2], c[3], c[4])
		ok(r.kind == c[5] and r.title == c[6] and r.found == (c[5] != ""), "%s: %s, %s" % [c[0], r.kind, r.title])
	var told := 0
	for d in DRAWN: # what is pointed at says found when it is so: every check, on every hideout, on every night
		for night in range(1, 5):
			for visit in horse.visit_count(night):
				var s: HorseState = drawn(night, d.horse, visit)
				var checks: Array[Dictionary] = horse.night_info(night, visit).checks
				var r := horse.run_search(s)
				for i in checks.size() if not r.found else r.failed_check + 1:
					var v := HorseSearch.new(s, checks).verdict(i)
					ok(v.found == (i == r.failed_check) and (not v.found or v.title == r.title), "%s on night %d, check %d: %s" % [d.key, night, i, v.title])
					told += 1 if v.found else 0
	ok(told > 40, "many are found: %d" % told)
	var kinds := {}
	for night in range(1, 5):
		for visit in horse.visit_count(night):
			for c: Dictionary in horse.night_info(night, visit).checks:
				kinds[c.kind] = true
				ok(c.text != "" and not c.text.contains("!") and c.minutes > 0, "night %d, %s: %s" % [night, c.kind, c.text])
	ok(kinds.size() == 10, "every check is used: %s" % str(kinds.keys()))


func _frames() -> void:
	for d: Array in [[1, 0], [2, 0], [3, 0], [4, 0], [4, 1]]:
		var s := drawn(d[0], _belly("....@@...."), d[1])
		var r := horse.run_search(s)
		var whole := true
		var minute := 0.0
		for f in r.frames:
			for k: String in ["minute", "soldier", "pose", "facing", "lit", "smoke", "air", "caption", "check", "grid", "ids", "seat", "way", "head", "tail",
					"saw", "spear", "knock", "rider", "asleep", "escape"]:
				whole = whole and f.has(k)
			whole = whole and f.minute >= minute
			minute = f.minute
		ok(whole and r.frames.size() > 40, "night %d has whole frames: %d" % [d[0], r.frames.size()])
		var again := horse.run_search(s)
		ok(again.frames == r.frames and again.title == r.title, "and the same ones every time")
	ok(HorseSearch.stations(horse.night_info(2).checks)[-1] == 74.0, "how far the road goes")


func _kept() -> void:
	const FILE := "user://test_horse.cfg"
	ok(Place.all_ids().has("horse") and Place.by_id("horse") is HorsePlace, "the horse is a place")
	var was_file := Progress.path
	var was_off := Progress.off
	Progress.off = false # --fresh would keep nothing; this file is the test's own.
	Progress.path = FILE
	DirAccess.remove_absolute(FILE)
	build_all()
	var evening := built["n4b"]
	var gap: HorseState = horse.next_visit(evening)
	var now := built["n4b5"]
	Progress.save("horse", {"horse": {"now": now, "start": gap, "evening": evening, "phase": "build"}}, {})
	var back := Progress.read()
	var was: Dictionary = back.places.get("horse", {})
	ok(not was.is_empty() and Progress.same(was.now, now) and Progress.same(was.start, gap) and Progress.same(was.evening, evening), "saved and read again")
	ok(not was.is_empty() and horse.run_search(was.now).title == horse.run_search(now).title and was.now.seat == now.seat, "with the same end")
	for end: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(FILE + end)
	Progress.path = was_file
	Progress.off = was_off
