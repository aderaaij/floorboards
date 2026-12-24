extends "res://tests/duel_yards.gd"
## Building in the duel: walking, leaving things behind, and sending a yard to somebody who does not trust you.


func run() -> bool:
	rng.seed = 11
	_walking()
	_left_behind()
	_free_moves()
	_there_and_back()
	_damaged_texts()
	_speed()
	return true


func _walking() -> void:
	ok(fresh.here == "barrel" and fresh.minutes_left == Duel.BUILD_MINUTES and Duel.encode_jobs(fresh) == "%d:" % Duel.VERSION, "a new yard")
	var hay := Duel.walk(fresh, "haystack")
	ok(hay.here == "haystack" and hay.minutes_left == Duel.BUILD_MINUTES, "you begin where you like")
	var back := Duel.walk(hay, "barrel")
	ok(back.jobs.is_empty() and back.minutes_left == Duel.BUILD_MINUTES, "looking round first costs nothing")
	var worked := Duel.apply(hay, PULL, Vector3i(1, 9, 0))
	var c := Duel.walk_check(worked, "barrel")
	ok(c.ok and c.cost == Duel.WALK, "after the first job it does")
	var over := Duel.walk(worked, "barrel")
	ok(over.minutes_left == worked.minutes_left - Duel.WALK and over.place().minutes_left == over.minutes_left, "one budget for the whole yard")
	ok(worked.here == "haystack" and worked.jobs.size() == 2 and fresh.jobs.is_empty(), "the old states are untouched")
	ok(Duel.walk_check(over, "barrel").reason == "You are already there" and Duel.walk(over, "barrel") == null, "already there")
	ok(not Duel.walk_check(over, "well").ok and Duel.walk(over, "well") == null and Duel.walk(over, "") == null, "no such place")
	var late := worked.copy()
	late.minutes_left = 1.0
	ok(Duel.walk_check(late, "barrel").reason == "Not enough time left" and Duel.walk(late, "barrel") == null, "too late to walk")
	ok(not Duel.hidden(fresh).ok and not Duel.hidden(hay).ok and Duel.hidden(in_corner).ok and Duel.hidden(in_stack).ok, "hidden or not")
	ok(Duel.begin_search(fresh).found and not Duel.begin_search(in_corner).found, "in plain sight it is over at once")


## Whatever is built stays as it is when the player walks off, and can be gone back to.
func _left_behind() -> void:
	var bad := {}
	var left := 0
	for game in 300:
		var y := any_yard(12) if game % 3 == 0 else any_hideout(90.0)
		var to := Duel.PLACES[1 - Duel.PLACES.find(y.here)]
		var c := Duel.walk_check(y, to)
		var w := Duel.walk(y, to)
		if c.ok != (w != null):
			bad["check and walk"] = true
		if w == null:
			if c.reason != "Not enough time left":
				bad[c.reason] = true
			continue
		left += 1
		var a := y.place()
		var b: GameState = w.places[y.here]
		if a.grid != b.grid or a.get("wine") != b.get("wine") or a.get("loose") != b.get("loose") or a.get("carried") != b.get("carried"):
			bad["it changed"] = true
		if b is HaystackState and (not b.outside or not HaystackPlace.sag(b.copy())):
			bad["hay in the air"] = true
		if b is BarrelState and not b.at_hatch():
			bad["still inside"] = true
		if Duel.outside(Duel.begin_search(w), y.here).seen:
			bad["somebody seen in an empty place"] = true
	ok(left > 100 and bad.is_empty(), "%d places left behind: %s" % [left, bad])


func _free_moves() -> void:
	var y := in_corner
	for k in 1000:
		var next := Duel.apply(y, MOVE, Vector3i(4, 0, 0) if k % 2 == 0 else Vector3i(0, 10, 0))
		y = next if next else y
	ok(y.jobs.size() <= in_corner.jobs.size() and y.minutes_left == in_corner.minutes_left, "moving to and fro is not remembered: %d jobs" % y.jobs.size())
	var longest := 0
	y = in_stack
	for k in 2000:
		var next := Duel.apply(y, MOVE, Vector3i(rng.randi_range(0, 16), rng.randi_range(0, 9), 0))
		y = next if next else y
		longest = maxi(longest, y.jobs.size())
	ok(longest < in_stack.jobs.size() + 12, "nor is any other wandering: %d jobs" % longest)
	ok(Duel.replay_jobs(Duel.encode_jobs(y)) != null, "and it can still be sent")
	y = lay(in_corner, [[WALL, 8, 3]])
	ok(lay(y, [[MOVE, 4, 0], [MOVE, 0, 10]]).jobs == y.jobs, "there and back again is as if nothing happened")
	y = lay(in_stack, [[PULL, 6, 5]])
	var before := y.jobs.size()
	for k in 500:
		y = Duel.apply(y, MOVE, Vector3i(7, 5, 0))
	ok(y.jobs.size() <= before + 4, "turning round and round neither: %d jobs" % (y.jobs.size() - before))


func _snapshot(y: YardState) -> String:
	var out := [y.here, y.minutes_left, y.minutes_total, y.jobs]
	for id in Duel.PLACES:
		var s := y.places[id]
		out.append([s.grid, s.player, s.get("seat"), s.get("wine"), s.get("hoses"), s.get("loose"), s.get("combed"), s.get("marks"), s.get("carried"), s.get("outside")])
	return var_to_str(out)


## What is built can be sent, and comes out exactly the same.
func _there_and_back() -> void:
	var wrong := 0
	var longest := 0
	var most := 0
	var walks := 0
	for game in 400:
		var y := any_yard(rng.randi_range(5, 400)) if game % 2 else any_hideout()
		var text := Duel.encode_jobs(y)
		var again := Duel.replay_jobs(text)
		if again == null or _snapshot(again) != _snapshot(y) or Duel.encode_jobs(again) != text:
			wrong += 1
		longest = maxi(longest, text.length())
		most = maxi(most, y.jobs.size())
		for j in y.jobs:
			walks += int(j[0] == WALK)
	ok(wrong == 0 and walks > 100, "400 yards come out as they were (%d not, %d walks)" % [wrong, walks])
	ok(longest < Duel.MAX_TEXT / 2 and most < Duel.MAX_JOBS / 2, "far from the limits: %d characters, %d jobs" % [longest, most])
	note("400 random yards sent and rebuilt; the longest is %d characters" % longest)


func _damaged_texts() -> void:
	var v := "%d:" % Duel.VERSION
	for text: String in ["", ":", "1", v + ";", v + "7", v + "7,3,4", v + "7,3,4,0,0", v + "-1,3,4,0", v + "7,-1,4,0", v + "7,3,4,1", v + "7,30,40,0",
			v + "999,3,4,0", v + "98,0,0,0", v + "99,2,0,0", v + "99,0,0,0", v + "99,1,0,1", v + "0,3,4,0", v + "7,03,4,0", v + "7,3,4,0;", v + " 7,3,4,0",
			v + "7,3,4,0\n", v + "7.0,3,4,0", v + "7,3,4,x", v + "+7,3,4,0", v + "7,3,3,0;7,3,3,0", v + "10,1,9,0", v + "5,4,0,0",
			"0:7,3,4,0", "%d:7,3,4,0" % (Duel.VERSION + 1), "[]", "{}", "null", v + "7,3,4,0".repeat(5000), v + "99,1,0,0;".repeat(40) + "99,1,0,0",
			v + "٧,3,4,0", Duel.encode_jobs(in_corner) + ";5,4,0,0;5,0,10,0"]:
		ok(Duel.replay_jobs(text) == null, "refused: %s" % text.left(60))
	ok(Duel.replay_jobs(v + "7,3,4,0") != null, "a single wall is fine")
	# Too much work for one evening.
	var walls := PackedStringArray()
	for y in range(2, 11):
		for x in 9:
			walls.append("7,%d,%d,0" % [x, y])
	var fit := int(Duel.BUILD_MINUTES / BarrelPlace.COST_WALL)
	ok(Duel.replay_jobs(v + ";".join(walls.slice(0, 5))) != null and Duel.replay_jobs(v + ";".join(walls.slice(0, fit + 1))) == null, "not beyond the budget")
	var wrong := {}
	var accepted := 0
	var letters := "0123456789,;:-. x"
	for k in 6000:
		var text := ""
		if k % 3 == 0:
			for i in rng.randi_range(0, 60):
				text += letters[rng.randi_range(0, letters.length() - 1)]
			if k % 2:
				text = v + text
		else:
			text = Duel.encode_jobs(any_hideout() if k % 15 == 1 else [in_corner, in_stack, both_corner, both_stack][k % 4])
			for i in rng.randi_range(1, 3):
				var at := rng.randi_range(0, text.length() - 1)
				match rng.randi_range(0, 3):
					0:
						text = text.erase(at)
					1:
						text = text.insert(at, letters[rng.randi_range(0, letters.length() - 1)])
					2:
						text[at] = letters[rng.randi_range(0, letters.length() - 1)]
					3:
						var parts := text.split(";")
						parts.remove_at(rng.randi_range(0, parts.size() - 1))
						text = ";".join(parts)
				if text == "":
					break
		var y := Duel.replay_jobs(text)
		if (y != null) != _legal(text):
			wrong[text] = y != null
		if y:
			accepted += 1
			if Duel.encode_jobs(y) != text or y.minutes_left < 0.0:
				wrong["not the same: " + text] = true
	ok(wrong.is_empty() and accepted > 100, "6000 damaged texts, %d still legal: %s" % [accepted, str(wrong).left(300)])
	note("6000 random and damaged texts: %d were still legal yards, the others were refused" % accepted)


## Judged a second time, one job after another through check and walk_check, and written out by hand.
func _legal(text: String) -> bool:
	var parts := text.split(":")
	if parts.size() != 2 or parts[0] != str(Duel.VERSION):
		return false
	var y := fresh
	var jobs := parts[1].split(";", false)
	for j in jobs:
		var n := j.split(",")
		if n.size() != 4:
			return false
		var v: Array[int] = []
		for t in n:
			if not t.is_valid_int() or t.to_int() < 0 or str(t.to_int()) != t:
				return false
			v.append(t.to_int())
		var before := y.jobs.size()
		if v[0] == WALK:
			if v[1] > 1 or v[2] or v[3] or not Duel.walk_check(y, Duel.PLACES[v[1]]).ok:
				return false
			y = Duel.walk(y, Duel.PLACES[v[1]])
		else:
			var at := Vector3i(v[1], v[2], v[3])
			if not Duel.check(y, v[0], at).ok:
				return false
			y = Duel.apply(y, v[0], at)
		if y.jobs.size() != before + 1:
			return false
	return ";".join(jobs) == parts[1]


func _speed() -> void:
	var worst := {"check": 0.0, "apply": 0.0, "walk_check": 0.0, "replay_jobs": 0.0}
	for y: YardState in [fresh, in_corner, in_stack, both_corner, both_stack]:
		var s := y.place()
		for i in s.grid.size():
			for j in Duel.place(y.here).rules().jobs():
				var at := Vector3i(i % s.width, i / s.width, 0)
				worst.check = maxf(worst.check, best_of(Duel.check.bind(y, j.job, at)))
				worst.apply = maxf(worst.apply, best_of(Duel.apply.bind(y, j.job, at)))
		worst.walk_check = maxf(worst.walk_check, best_of(Duel.walk_check.bind(y, "haystack")))
		worst.replay_jobs = maxf(worst.replay_jobs, best_of(Duel.replay_jobs.bind(Duel.encode_jobs(y))))
	ok(worst.check < 1.0 and worst.walk_check < 1.0 and worst.replay_jobs < 100.0, "fast enough: %s" % worst)
	note("slowest: check %.2f ms, apply %.2f ms, walk_check %.2f ms, replay_jobs %.1f ms" % [worst.check, worst.apply, worst.walk_check, worst.replay_jobs])
