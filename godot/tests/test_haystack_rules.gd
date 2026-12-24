extends "res://tests/haystacks.gd"
## The rules of the hay: digging, sagging, traces, forks, the dog and the cart; and the promises the interface leans on.

const FRAME_LIMIT_MS := 1.0
const STABS_LIMIT_MS := 5.0
const SEARCH_LIMIT_MS := 300.0


func run() -> bool:
	_the_stack()
	_digging()
	_sagging()
	_traces()
	_forks()
	_scent()
	_cart()
	_promises()
	_searches()
	_speed()
	return true


func _no(s: HaystackState, job: int, x: int, y: int, reason: String) -> void:
	var c := hay.check(s, job, Vector3i(x, y, 0))
	ok(not c.ok and c.reason == reason and hay.apply(s, job, Vector3i(x, y, 0)) == null, "%s at %d, %d: %s" % [Place.Job.find_key(job), x, y, c.reason])


func _the_stack() -> void:
	ok(Place.by_id("haystack") is HaystackPlace and Place.all_ids().has("haystack") and hay.title() == "The haystack", "it is a place")
	ok(whole.width == 17 and whole.height == 11 and whole.depth == 1 and whole.outside and whole.inside(whole.player), "its size")
	ok(whole.grid.count(HaystackState.Tile.HAY) == 105, "105 tiles of hay: %d" % whole.grid.count(HaystackState.Tile.HAY))
	ok(whole.marks.count(0) == whole.marks.size() and whole.loose.count(1) == 0, "untouched")
	for i in whole.grid.size():
		var p := whole.pos(i)
		if p.x == 0 or p.x == 16 or p.y == 0:
			ok(whole.tile(p) == (HaystackState.Tile.GROUND if p.y == 10 else HaystackState.Tile.OPEN), "free all round")
	ok(hay.air_info(whole).vented, "hay breathes")
	for night in range(1, hay.night_count() + 1):
		var info := hay.night_info(night)
		ok(info.patrols.size() == hay.visit_count(night) and info.patrols[0].checks == info.checks and info.minutes == hay.fresh_night(night).minutes_left,
			"night %d is told in full" % night)


func _digging() -> void:
	_no(whole, PULL, 5, 5, "You cannot reach that")
	_no(whole, PULL, 0, 5, "There is no hay here")
	_no(whole, PULL, 5, 10, "The ground is too hard")
	_no(whole, STUFF, 1, 5, "Your arms are empty. Pull some hay first")
	_no(whole, BOARD, 1, 9, "Pull the hay out first")
	_no(whole, COMB, 1, 9, "It looks untouched already")
	_no(whole, MOVE, 5, 5, "You need an open space")
	_no(whole, MOVE, 0, 3, "You are already there")
	_no(whole, Place.Job.DIG, 1, 9, "Not in the haystack")
	var s := fit(whole, [[PULL, 1, 9]])
	ok(s.carried == 1 and spent(s) == 2 and whole.carried == 0 and whole.tile(Vector3i(1, 9, 0)) == HaystackState.Tile.HAY, "the old state is untouched")
	_no(s, MOVE, 1, 9, "You need two open tiles, side by side or one above the other")
	_no(s, STUFF, 0, 9, "Hay lying loose in the yard would not help")
	_no(s, BOARD, 0, 9, "A board only holds inside the stack")
	s = fit(s, [[PULL, 2, 9], [PULL, 1, 8], [PULL, 2, 8]])
	_no(s, PULL, 3, 9, "Your arms are full. Stuff some hay back first")
	# Lying or sitting: a click on the same place changes between them.
	s = fit(s, [[MOVE, 1, 9]])
	ok(not s.outside and s.seat == ([Vector3i(1, 9, 0), Vector3i(2, 9, 0)] as Array[Vector3i]), "lying")
	_no(s, STUFF, 2, 9, "You are in the way")
	s = fit(s, [[MOVE, 1, 9]])
	ok(s.seat == ([Vector3i(1, 9, 0), Vector3i(1, 8, 0)] as Array[Vector3i]), "sitting: %s" % str(s.seat))
	s = fit(s, [[MOVE, 0, 2]])
	ok(s.outside and s.player == Vector3i(0, 9, 0), "outside again")
	s = fit(s, [[MOVE, 16, 5]])
	ok(s.outside and s.player == Vector3i(16, 9, 0), "on the other side")
	# Only loose hay lets you through.
	s = straight_down
	ok(s.in_reach(Vector3i(0, 0, 0)) and not s.in_reach(Vector3i(7, 4, 0)), "through loose hay, not through packed")
	# Digging away the floor lets the player down.
	s = fit(rich(straight_down), [[PULL, 8, 5]])
	ok(s.player == Vector3i(8, 5, 0) and s.seat[1] == Vector3i(8, 4, 0), "down one: %s" % str(s.seat))
	var poor: HaystackState = whole.copy()
	poor.minutes_left = 1.0
	_no(poor, PULL, 1, 9, "Not enough time left")


func _sagging() -> void:
	var s := fit(rich(whole), [[PULL, 1, 9], [PULL, 2, 9], [PULL, 3, 9]])
	ok(s.loose.count(1) == 0 and s.tile(Vector3i(2, 8, 0)) == HaystackState.Tile.HAY, "three wide holds")
	var fallen := fit(s, [[PULL, 4, 9]])
	ok(fallen.tile(Vector3i(2, 9, 0)) == HaystackState.Tile.HAY and fallen.loose[fallen.idx(Vector3i(2, 9, 0))] == 1, "four wide falls in, loose")
	var sunk := fit(rich(whole), [[PULL, 8, 1], [PULL, 8, 2], [PULL, 8, 3], [PULL, 7, 3], [STUFF, 8, 2], [PULL, 9, 3], [STUFF, 8, 1], [PULL, 10, 3]])
	ok(sunk.tile(Vector3i(9, 1, 0)) == HaystackState.Tile.OPEN and _mark(sunk, 9, 2) > 0, "and the outline sinks, which shows")
	ok(fallen.grid.count(HaystackState.Tile.HAY) + fallen.carried == 105, "no hay is lost")
	var held := fit(s, [[STUFF, 3, 9], [PULL, 3, 9], [BOARD, 3, 9], [PULL, 4, 9]])
	ok(held.loose.count(1) == 0, "a board holds it")
	held = fit(held, [[STUFF, 1, 9], [Place.Job.REMOVE, 3, 9]])
	ok(held.loose.count(1) == 1, "three wide again: %d" % held.loose.count(1))
	# Not on the player's head.
	s = fit(rich(whole), tunnel(line(1, 9, 5, 9)) + [[PULL, 6, 9]])
	_no(s, PULL, 7, 9, "The hay above would come down on you")
	# In a shaft a stopper stays up, over a hollow wider than that it does not.
	s = fit(rich(whole), [[PULL, 1, 9], [PULL, 2, 9], [PULL, 1, 8], [PULL, 2, 8], [STUFF, 2, 8]])
	ok(s.tile(Vector3i(2, 8, 0)) == HaystackState.Tile.HAY, "held on one side")
	s = fit(rich(whole), [[PULL, 6, 1], [PULL, 6, 2]])
	_no(s, STUFF, 4, 1, "It would fall. Start lower")


func _mark(s: HaystackState, x: int, y: int) -> int:
	return s.marks[s.idx(Vector3i(x, y, 0))]


func _traces() -> void:
	var s := fit(rich(whole), [[PULL, 1, 7], [PULL, 2, 7]])
	ok(_mark(s, 3, 7) == 160 and _mark(s, 1, 9) == 80, "a hole, and the hay in your arms: %d, %d" % [_mark(s, 3, 7), _mark(s, 1, 9)])
	_no(s, COMB, 3, 7, "Fill the hole first")
	_no(s, COMB, 1, 9, "The hay from your arms shows here. Stuff it somewhere")
	s = fit(s, [[STUFF, 2, 7]])
	ok(_mark(s, 2, 7) == 140 and _mark(s, 3, 7) == 0, "a shallow one, with loose hay in it")
	s = fit(s, [[STUFF, 1, 7]])
	ok(_mark(s, 1, 7) == 100 and _mark(s, 2, 7) == 0 and _mark(s, 1, 9) == 0, "closed: only loose hay shows")
	s = fit(s, [[COMB, 1, 7]])
	ok(_mark(s, 1, 7) == 0 and s.loose[s.idx(Vector3i(1, 7, 0))] == 1, "combed, but still loose")
	s = fit(s, [[PULL, 1, 7], [STUFF, 1, 7]])
	ok(_mark(s, 1, 7) == 100, "and disturbed again")
	# A hollow close to the outside shows, and cannot be combed away.
	s = fit(rich(whole), tunnel(line(8, 1, 8, 3)))
	ok(_mark(s, 8, 1) == 210, "one tile thick: %d" % _mark(s, 8, 1))
	s = fit(s, [[STUFF, 2, 4], [STUFF, 3, 3], [COMB, 8, 1]])
	_no(s, COMB, 8, 1, "There is a hollow close behind it. That shows, combed or not")
	ok(_mark(fit(rich(whole), tunnel(line(1, 6, 5, 6)) + [[COMB, 1, 6]]), 1, 6) == 150, "three tiles thick")
	ok(_mark(fit(rich(whole), tunnel(line(1, 6, 6, 6)) + [[COMB, 1, 6]]), 1, 6) == 0, "four tiles thick")
	# The heap lies on the side the player is nearest to.
	s = fit(rich(whole), [[PULL, 8, 1], [MOVE, 16, 9]])
	ok(_mark(s, 15, 9) == 60 and _mark(s, 1, 9) == 0, "on the right")


func _forks() -> void:
	# From most to least disturbed, then the usual spots, never the same tile twice.
	var s := fit(rich(hay.fresh_night(2)), [[PULL, 1, 7], [PULL, 1, 8], [PULL, 2, 8], [STUFF, 15, 5], [STUFF, 14, 4], [STUFF, 13, 3]])
	var stabs := hay.stabs_for(s, 1)
	var at := stabs.map(func(a: Dictionary) -> Vector3i: return a.from)
	ok(stabs.size() == 8 and at.slice(0, 5) == [Vector3i(3, 8, 0), Vector3i(2, 7, 0), Vector3i(15, 5, 0), Vector3i(14, 4, 0), Vector3i(13, 3, 0)],
		"in order: %s" % str(at))
	ok(stabs[4].marked and not stabs[5].marked and at[5] == Vector3i(1, 6, 0) and stabs[5].reach == 6, "then his usual spots")
	var once: Dictionary[Vector3i, bool] = {}
	for p: Vector3i in at:
		once[p] = true
	ok(once.size() == stabs.size(), "no tile twice")
	ok(hay.stabs_for(s, 0).is_empty() and hay.stabs_for(s, 9).is_empty() and hay.stabs_for(s, -1).is_empty(), "only for stabs")
	# Reach is counted in packed hay.
	s = fit(rich(whole), tunnel(line(1, 9, 6, 9)))
	var t := HaystackSenses.thrust(s, Vector3i(1, 9, 0), Vector3i(1, 0, 0), 1)
	ok(t.hit and t.length == 5 and t.packed == 0, "loose hay does not stop a fork: %s" % str(t))
	s = fit(rich(whole), tunnel(line(8, 1, 8, 6)))
	t = HaystackSenses.thrust(s, Vector3i(1, 6, 0), Vector3i(1, 0, 0), 7)
	ok(not t.hit and t.length == 7 and t.near == 1, "seven tiles of packed hay before it: %s" % str(t))
	t = HaystackSenses.thrust(s, Vector3i(1, 6, 0), Vector3i(1, 0, 0), 8)
	ok(t.hit and t.length == 8, "reach eight gets there: %s" % str(t))


func _scent() -> void:
	var s := on_night(fit(rich(whole), tunnel(line(1, 9, 4, 9))), 3) as HaystackState
	var m := hay.scent_for(s, 0)
	ok(m.left == 2.5 and m.right == 22.5 and m.side == "left" and m.strength == 13.0, "through loose hay: %s, %s" % [m.left, m.right])
	var shut := fit(s, [[STUFF, 15, 5], [STUFF, 14, 4], [MOVE, 0, 9], [PULL, 2, 9], [BOARD, 2, 9], [MOVE, 4, 9]])
	ok(shut != null and hay.scent_for(shut, 0).left > 6.0, "a board sends it round: %s" % hay.scent_for(shut, 0).left)
	ok(hay.scent_for(s, 1).is_empty(), "only for the dog")
	# He stabs on the side the dog pulls to, and from above.
	for a in hay.stabs_for(on_night(middle, 3) as HaystackState, 2):
		ok(a.dir != Vector3i(-1, 0, 0) if hay.scent_for(middle, 0).side == "left" else a.dir != Vector3i(1, 0, 0), "on the side of the dog")


func _cart() -> void:
	var s := rich(hay.fresh_night(4))
	var r := hay.run_search(fit(s, tunnel(line(1, 9, 5, 9))))
	ok(r.title == "They forked you out" and r.kind == "cart" and r.failed_check == 0, "in the cart's way: %s" % r.title)
	r = hay.run_search(fit(s, tunnel(line(1, 9, 7, 9))))
	ok(r.title == "They took the hay you were behind" and r.kind == "cart", "right behind it: %s" % r.title)
	r = hay.run_search(fit(s, [[PULL, 1, 9], [BOARD, 1, 9]] + tunnel(line(15, 8, 9, 8))))
	ok(r.title == "They forked out a board", "a board in the way: %s" % r.title)


func _promises() -> void:
	for s: HaystackState in [whole, low, decoys, boarded, middle, gap(bend_right), stay_put, from_low_right]:
		var bad := 0
		for job: Dictionary in hay.jobs():
			for i in s.grid.size():
				var c := hay.check(s, job.job, s.pos(i))
				var next := hay.apply(s, job.job, s.pos(i)) as HaystackState
				if c.ok != (next != null) or c.ok != (c.reason == ""):
					bad += 1
				if next == null:
					continue
				if next.grid.count(HaystackState.Tile.HAY) + next.carried != s.grid.count(HaystackState.Tile.HAY) + s.carried:
					bad += 1
				if next.minutes_left != s.minutes_left - c.cost or next.player != next.seat[0]:
					bad += 1
				var again: HaystackState = next.copy()
				HaystackSenses.refresh(again)
				if again.marks != next.marks or again.combed != next.combed:
					bad += 1
				for p in next.seat:
					if next.tile(p) != HaystackState.Tile.OPEN:
						bad += 1
		ok(bad == 0, "check and apply agree everywhere (%d do not)" % bad)
	var twin := from_low_right.copy() as HaystackState
	for p in from_low_right.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not (p.name as String).begins_with("_"):
			ok(twin.get(p.name) == from_low_right.get(p.name), "copy keeps %s" % p.name)
	twin.grid[0] = HaystackState.Tile.BOARD
	twin.seat[0] = Vector3i.ZERO
	ok(from_low_right.grid[0] == HaystackState.Tile.OPEN and from_low_right.seat[0] != Vector3i.ZERO, "and shares nothing")


func _searches() -> void:
	var keys := ["minute", "soldier", "pose", "facing", "lit", "smoke", "air", "caption", "check", "hay", "loose", "holes", "fork", "dog", "scent", "cart"]
	var poses: Dictionary[String, bool] = {}
	for s: HaystackState in [whole, straight_down, foot_bend, further_down, low, decoys, boarded, more_decoys, low_right, bend_right,
			gap(bend_right), stay_put, move_on, no_change]:
		for night in range(1, 5):
			var t := on_night(s, night) as HaystackState
			var before := t.copy() as HaystackState
			var r := hay.run_search(t)
			var again := hay.run_search(t)
			ok(r.frames == again.frames and r.title == again.title and r.path == again.path, "the same stack, the same search")
			ok(t.grid == before.grid and t.holes == before.holes and t.marks == before.marks, "and it is only looked at")
			ok(r.found or (r.frames.size() >= 80 and r.frames.size() <= 250), "a search lasts 8 to 25 seconds: %d" % r.frames.size())
			ok(r.found == (r.title != "") and r.found == (r.hint != "") and r.found == (r.closest == "") and r.found == (r.failed_check >= 0), "it is told")
			var minute := 0.0
			var fine := true
			for f in r.frames:
				fine = fine and f.has_all(keys) and f.minute >= minute and f.hay.size() == s.grid.size()
				minute = f.minute
				poses[f.pose] = true
			ok(fine, "every frame has everything")
			# What was shown beforehand is what he does.
			var i: int = r.frames[-1].check
			for k in hay.night_info(t.night, t.visit).checks.size():
				var stabs := hay.stabs_for(t, k)
				var forks := []
				for f in r.frames:
					if f.check == k and not f.fork.is_empty() and (forks.is_empty() or forks[-1] != f.fork.from):
						forks.append(f.fork.from)
				if forks.size() > 0:
					ok(forks == stabs.slice(0, forks.size()).map(func(a: Dictionary) -> Vector3i: return a.from), "stabs_for tells the truth")
			ok(i == (r.failed_check if r.found else -1), "the last check")
	ok(poses.has_all(["walk", "look", "climb", "aim", "stab", "fork", "found"]), "poses: %s" % str(poses.keys()))


func _speed() -> void:
	var worst := 0.0
	var s := no_change.copy() as HaystackState
	for job: Dictionary in hay.jobs():
		var from := Time.get_ticks_usec()
		for i in s.grid.size():
			hay.check(s, job.job, s.pos(i))
		worst = maxf(worst, (Time.get_ticks_usec() - from) / 1000.0 / s.grid.size())
	var fresh := s.copy()
	var start := Time.get_ticks_usec()
	hay.check(fresh, PULL, Vector3i(8, 1, 0))
	var first := (Time.get_ticks_usec() - start) / 1000.0
	ok(worst < FRAME_LIMIT_MS and first < FRAME_LIMIT_MS, "check takes %.3f ms, %.2f ms the first time" % [worst, first])
	var stabs := 0.0
	var search := 0.0
	for t: HaystackState in [more_decoys, no_change, stay_put, decoys]:
		var index: int = hay.night_info(t.night, t.visit).checks.size() - 1
		start = Time.get_ticks_usec()
		for i in 10:
			hay.stabs_for(t, index)
		stabs = maxf(stabs, (Time.get_ticks_usec() - start) / 10000.0)
		start = Time.get_ticks_usec()
		hay.run_search(t)
		search = maxf(search, (Time.get_ticks_usec() - start) / 1000.0)
	ok(stabs < STABS_LIMIT_MS, "stabs_for takes %.2f ms" % stabs)
	ok(search < SEARCH_LIMIT_MS, "a search takes %.1f ms" % search)
	note("check %.3f ms, stabs_for %.2f ms, a search %.1f ms" % [worst, stabs, search])
