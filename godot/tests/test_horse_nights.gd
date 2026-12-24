extends "res://tests/horses.gd"
## Every night in the wooden horse has different answers, what worked last night does not last, and the known tricks fail.


func run() -> bool:
	build_all()
	for d in DRAWN:
		var s := built[d.key]
		if s == null:
			continue
		var r := horse.run_search(s)
		ok(s.night == d.night and s.visit == d.visit and spent(s) == d.cost and s.minutes_left >= 0.0, "%s: %d minutes, %d expected" % [d.key, spent(s), d.cost])
		ok(not r.found and r.failed_check == -1 and r.closest != "", "%s is survived: %s %s" % [d.key, r.title, r.closest])
		note("%d%s: %s, %d of %d minutes. %s" % [d.night, ", second" if d.visit else "", d.what, spent(s), s.minutes_total, r.closest])
	_nothing()
	_what_does_not_last()
	_two_patrols()
	_flaws()
	return true


## What the solver goes by says the same as the search itself.
func _flaws() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var found := 0
	for d in DRAWN:
		var s := built[d.key]
		ok(HorseSearch.new(s, horse.night_info(d.night, d.visit).checks).flaws() == 0.0, "%s has no flaws" % d.key)
		for i in 24:
			var t: HorseState = rich(s)
			var p := t.pos(dice.randi() % t.grid.size())
			if t.tile(p) == HorseState.Tile.HULL or t.seat.has(p):
				continue
			t.grid[t.idx(p)] = [HorseState.Tile.OPEN, HorseState.Tile.STRAW, HorseState.Tile.BRACE][dice.randi() % 3]
			var r := horse.run_search(t)
			found += 1 if r.found else 0
			ok((HorseSearch.new(t, horse.night_info(d.night, d.visit).checks).flaws() > 0.0) == r.found, "%s, changed at %s: %s" % [d.key, p, r.title])
	ok(found > 20, "some of them are found: %d" % found)


func _nothing() -> void:
	for night in range(1, 5):
		var s: HorseState = horse.fresh_night(night)
		ok(horse.run_search(s).found, "doing nothing on night %d" % night)
		var tried := 0
		var lasted := 0
		for i in s.grid.size():
			var t := s
			for click in 4:
				t = horse.apply(t, Place.Job.MOVE, s.pos(i))
				if t == null:
					break
				tried += 1
				lasted += 0 if horse.run_search(t).found else 1
		ok(tried > 40 and lasted == 0, "sitting anywhere on night %d: %d of %d" % [night, lasted, tried])


## Every answer in DRAWN, left as it is for the next patrol, and why it fails.
func _what_does_not_last() -> void:
	const WHY := {1: ["noise", "tips"], 2: ["tips", "sawn", "spill", "seen", "spear"], 3: ["tips"], 4: ["sawn", "spill"]}
	for d in DRAWN:
		if d.visit > 0:
			continue
		var s := built[d.key]
		var next: HorseState = horse.next_visit(s) if d.night == 4 else horse.next_night(s)
		var r := horse.run_search(next)
		ok(r.found and WHY[d.night].has(r.kind), "%s one patrol later: %s, %s" % [d.key, r.kind, r.title])
		ok(r.hint != "" and r.closest == "", "%s has a hint" % d.key)
	for night in range(1, 5):
		var fresh: HorseState = horse.fresh_night(night)
		ok(fresh.head and fresh.tail == 0 and fresh.night == night and fresh.minutes_left == fresh.minutes_total, "a fresh horse for night %d" % night)


func _two_patrols() -> void:
	var s := built["n4a"]
	var next: HorseState = horse.next_visit(s)
	var last: Dictionary = horse.run_search(s).frames[-1]
	ok(next.visit == 1 and next.night == 4 and next.minutes_left == 22.0, "the gap")
	ok(next.grid == last.grid and next.seat == last.seat, "everything lies where the road brought it")
	ok(next.grid != s.grid, "and that is not where it was")
	ok(horse.next_visit(next) == null and horse.next_night(next) == null, "that is the last patrol")
	ok(horse.next_visit(built["n1a"]) == null and horse.visit_count(3) == 1, "one patrol on the other nights")
	var after: HorseState = horse.next_night(built["n3a"])
	ok(after.head and after.grid == built["n3a"].grid, "the head is nailed on again, and the hideout is as it was built")
