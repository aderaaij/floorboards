extends "res://tests/haystacks.gd"
## Every night in the haystack has different answers, what worked last night does not last, and the known tricks fail.


func run() -> bool:
	_answers()
	_what_does_not_last()
	_two_patrols()
	_tricks()
	_nothing_cheap_lasts()
	return true


func _answers() -> void:
	var cases := [
		["1: straight down from the top", straight_down, 1, 0, 10],
		["1: in at the foot, and up round a bend", foot_bend, 1, 0, 19],
		["1: straight in from the side, combed", combed_side, 1, 0, 20],
		["2: further down, round a bend", further_down, 2, 0, 12],
		["2: from the foot, one tile on", beside_foot, 2, 0, 3],
		["2: straight in between his usual spots, combed", low, 2, 0, 20],
		["2: deep, round a bend", deep_bend, 2, 0, 22],
		["2: decoys", decoys, 2, 0, 21],
		["3: on to the middle, with a board behind", boarded, 3, 0, 8],
		["3: on to the middle, from above", middle, 3, 0, 9],
		["3: decoys on top", more_decoys, 3, 0, 23],
		["3: in from the right, with a board", low_right, 3, 0, 28],
		["4: down on the right", bend_right, 4, 0, 22],
		["4, second: stay, and leave decoys", stay_put, 4, 1, 4],
		["4, second: move on, and a decoy", move_on, 4, 1, 7],
		["4, second: from the answer to night 3, with a board", from_low_right, 4, 1, 14],
	]
	for c: Array in cases:
		var s: HaystackState = c[1]
		if not ok(s != null, "%s can be built" % c[0]):
			continue
		var r := hay.run_search(s)
		ok(s.night == c[2] and s.visit == c[3] and not r.found and spent(s) == c[4],
			"%s: night %d, %d minutes, %s" % [c[0], s.night, spent(s), r.title])
		ok(r.closest != "" and r.failed_check == -1, "%s: %s" % [c[0], r.closest])
		note("%s: %d of %d minutes. %s" % [c[0], spent(s), s.minutes_total, r.closest])
	ok(hay.next_night(no_change) == null, "there is nothing after the last night")


func _what_does_not_last() -> void:
	var cases := [
		["nothing on night 1", whole, "seen", "He looked straight at you", 0],
		["straight down on night 2", outlive(straight_down), "fork", "The hay had sunk in over your hollow", 1],
		["round the bend on night 2", outlive(foot_bend), "fork", "One of his usual spots", 1],
		["the combed side on night 2", outlive(combed_side), "fork", "The hay had sunk in over your hollow", 1],
		["between his spots on night 3", outlive(low), "scent", "The dog smelled you", 0],
		["beside the foot on night 3", outlive(beside_foot), "scent", "The dog smelled you", 0],
		["deep round a bend on night 3", outlive(deep_bend), "fork", "One of his usual spots", 2],
		["decoys on night 3", outlive(decoys), "fork", "One of his usual spots", 2],
		["the board on night 4", outlive(boarded), "cart", "The cart laid a board bare", 0],
		["decoys on top on night 4", outlive(more_decoys), "fork", "The fork went in where the hay was disturbed", 2],
		["the middle in the gap", gap(outlive(middle)), "scent", "The dog smelled you", 0],
		["from the right in the gap", gap(outlive(low_right)), "scent", "The dog smelled you", 0],
	]
	for c: Array in cases:
		var r := hay.run_search(c[1])
		ok(r.found and r.kind == c[2] and r.title == c[3] and r.failed_check == c[4],
			"%s: %s, %s, check %d" % [c[0], r.kind, r.title, r.failed_check])
		ok(r.hint != "" and r.closest == "", "%s has a hint" % c[0])


func _two_patrols() -> void:
	var after := gap(bend_right)
	ok(after.visit == 1 and after.night == 4 and after.minutes_left == 14.0 and after.seat == bend_right.seat, "the gap")
	var kept := true
	for i in after.grid.size():
		var x := i % after.width
		if x >= 1 and x <= 5 and i < after.width * (after.height - 1):
			kept = kept and after.grid[i] == HaystackState.Tile.OPEN and after.stack[i] == 0
		else:
			kept = kept and after.grid[i] == bend_right.grid[i] and after.loose[i] == bend_right.loose[i]
	ok(kept, "five columns are gone, and nothing else")
	var stabs := hay.stabs_for(bend_right, 2)
	ok(stabs.size() == 4 and after.holes.size() == 4, "the holes are still there")
	for k in stabs.size():
		ok(after.holes[k].from == stabs[k].from and after.holes[k].dir == stabs[k].dir and after.marks[after.idx(stabs[k].from)] > 0,
			"hole %d is where he stabbed, and shows" % k)
	var last: Dictionary = hay.run_search(bend_right).frames[-1]
	ok(last.hay == after.grid and last.loose == after.loose and last.holes == after.holes, "as the last frame showed it")
	var r := hay.run_search(after)
	ok(r.found and r.title == "One of his usual spots", "doing nothing in the gap: %s" % r.title)
	ok(hay.next_visit(stay_put) == null and hay.next_night(stay_put) == null, "and that was the last patrol")
	ok(hay.next_visit(low) == null, "one patrol on the other nights")
	# It can be done without a gap, for seven minutes more in the evening than the cheapest way past the first patrol.
	r = hay.run_search(gap(no_change))
	ok(spent(no_change) == 23 and not r.found, "decoys for both patrols: %s" % r.title)
	note("4: ready for both patrols: 23 of 32 minutes. %s" % r.closest)
	var cheapest := fit(hay.fresh_night(4), tunnel(line(10, 1, 10, 6)))
	ok(spent(cheapest) == 16 and hay.run_search(gap(cheapest)).found, "sixteen minutes will do for the first patrol, not for both")


func _tricks() -> void:
	for night in range(1, 5):
		var s := rich(hay.fresh_night(night))
		var r := hay.run_search(s)
		ok(r.found and r.kind == "seen" and r.failed_check == 0, "standing outside on night %d" % night)
		r = hay.run_search(fit(s, tunnel([[8, 1], [8, 2]])))
		ok(r.found and r.title == "He could see right in", "right under the top on night %d: %s" % [night, r.title])
		r = hay.run_search(fit(s, tunnel(line(1, 9, 3, 9))))
		ok(r.found, "just inside on night %d" % night)
		# A box of boards in the middle: a fork that finds a board has found you.
		if night > 1:
			var box := fit(s, tunnel(line(8, 1, 8, 6)) + [[PULL, 7, 6], [BOARD, 7, 6], [STUFF, 1, 5], [PULL, 9, 6], [BOARD, 9, 6],
				[STUFF, 15, 5], [PULL, 7, 5], [BOARD, 7, 5], [STUFF, 2, 4], [PULL, 9, 5], [BOARD, 9, 5], [STUFF, 14, 4],
				[PULL, 8, 4], [BOARD, 8, 4], [STUFF, 3, 3]])
			r = hay.run_search(box)
			ok(r.found and r.title == "The fork hit a board", "a box of boards on night %d: %s" % [night, r.title])
		# One huge hole is still only one place to stab.
		var huge := fit(s, tunnel(line(8, 1, 8, 4)) + [[STUFF, 2, 4], [STUFF, 3, 3], [PULL, 1, 9], [PULL, 2, 9], [PULL, 3, 9]])
		if night > 1:
			ok(hay.run_search(huge).found, "one huge decoy on night %d" % night)
	for night in range(1, 4):
		var s := rich(hay.fresh_night(night))
		ok(hay.run_search(fit(s, tunnel(line(1, 9, 8, 9)))).found, "along the ground to the middle on night %d" % night)
		ok(hay.run_search(fit(s, tunnel(line(1, 6, 8, 6)))).found, "straight to the exact middle on night %d" % night)
	for night in range(2, 5):
		var s := rich(hay.fresh_night(night))
		ok(hay.run_search(fit(s, tunnel(line(8, 1, 8, 5)) + [[COMB, 8, 1]])).found, "the middle from the top, combed, on night %d" % night)


## Every way in that goes straight and then turns once at most, with all the hay it leaves over still in the player's arms.
func _nothing_cheap_lasts() -> void:
	var hidden := [0, 0, 0, 0]
	var lasted := [0, 0, 0, 0]
	for side in HaystackSenses.SIDES:
		var d: Vector3i = HaystackSenses.DIRS[side]
		for n in HaystackSenses.lines(whole, side):
			var f := HaystackSenses.face(whole, side, n)
			if f.at == null:
				continue
			for first in range(1, 10):
				for turn: Vector3i in [Vector3i(d.y, d.x, 0), Vector3i(-d.y, -d.x, 0)]:
					for then in 6:
						if first + then < 3 or (then == 0 and turn.x + turn.y < 0):
							continue
						var tiles := []
						var p: Vector3i = f.at
						for k in first + then:
							tiles.append(p)
							p += d if k < first - 1 else turn
						_try_way(tiles, hidden, lasted)
	ok(hidden[0] > 50 and hidden[1] > 20 and hidden[3] > 50, "ways in that hide you: %s" % str(hidden))
	ok(lasted[0] == 0 and lasted[1] == 0 and lasted[2] == 0 and lasted[3] == 0, "of them also the next time: %s" % str(lasted))
	note("simple ways in that hide you on nights 1 to 4: %s. As they are, also from the next patrol: %s" % [hidden, lasted])


func _try_way(tiles: Array, hidden: Array, lasted: Array) -> void:
	for p: Vector3i in tiles:
		if not whole.inside(p) or whole.tile(p) != HaystackState.Tile.HAY:
			return
	var jobs := tunnel(tiles.map(func(p: Vector3i) -> Array: return [p.x, p.y]))
	var built := rich(whole)
	for j: Array in jobs:
		if built:
			built = hay.apply(built, j[0], Vector3i(j[1], j[2], 0))
	if built == null:
		return
	for night in range(1, 5):
		if tiles.size() * 3 - 2 > int(hay.night_info(night).minutes):
			continue
		var s := on_night(built, night) as HaystackState
		if hay.run_search(s).found:
			continue
		hidden[night - 1] += 1
		var next := hay.next_visit(s) if night == 4 else hay.next_night(s)
		if not hay.run_search(next).found:
			# The first patrol of night 4 only wants hay. The night is not over then.
			if night != 3 or not hay.run_search(hay.next_visit(next)).found:
				lasted[night - 1] += 1
