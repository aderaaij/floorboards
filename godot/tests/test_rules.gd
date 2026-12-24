extends "res://tests/hideouts.gd"
## The rules keep their promises, in depth too.


func run() -> bool:
	_yard()
	_sight()
	_smoke_and_air()
	_building()
	_check_and_apply_agree()
	_searches()
	return true


func _yard() -> void:
	ok(start.depth == 5 and start.grid.size() == Sim.W * Sim.H * 5, "five layers")
	ok(start.well == Vector2i(20, 2) and start.player == Vector3i(20, 11, 2), "the well is in the middle layer")
	ok(start.minutes_left == 16.0 and start.minutes_total == 16.0 and start.night == 1, "night 1 has 16 minutes")
	var open := 0
	var lawn := true
	for i in start.grid.size():
		var p := Senses.pos_of(i)
		ok(start.idx(p) == i, "pos_of and idx agree")
		if start.grid[i] == Sim.Tile.OPEN:
			open += 1
			lawn = lawn and p.x == 20 and p.z == 2
		if (start.grid[i] == Sim.Tile.SKY) != (p.y < Sim.SURFACE):
			lawn = false
	ok(open == 5 and lawn, "only the well is open")
	var layers: Dictionary[int, bool] = {}
	for b in start.bushes:
		layers[b.y] = true
		ok(start.tile(Vector3i(b.x, Sim.SURFACE, b.y)) == Sim.Tile.DIRT, "a pipe can come up under the bush at %s" % b)
	ok(layers.size() == start.bushes.size(), "the bushes stand in different layers")
	for n in range(1, Sim.NIGHT_COUNT + 1):
		var info := Sim.night_info(n)
		ok(info.title != "" and info.briefing != "" and info.minutes > 0, "night %d is announced" % n)


func _sees(s: GameState, a: Vector3i, b: Vector3i) -> bool:
	var line: Array[Vector3i] = []
	return Senses.sight_line(s.grid, s.depth, a, b, line)


func _sight() -> void:
	# An open box in solid ground, with a view from one corner to the other three layers back.
	var s := Sim.new_game()
	s.grid.fill(Sim.Tile.DIRT)
	var a := Vector3i(10, 10, 0)
	var b := Vector3i(12, 12, 2)
	var way := [a, Vector3i(11, 10, 0), Vector3i(11, 11, 0), Vector3i(11, 11, 1), Vector3i(12, 11, 1), Vector3i(12, 12, 1), b]
	for p: Vector3i in way:
		s.grid[s.idx(p)] = Sim.Tile.OPEN
	ok(_sees(s, a, b) and _sees(s, b, a), "through corners in three directions, when there is a way round them")
	s.grid[s.idx(Vector3i(11, 11, 0))] = Sim.Tile.STONE
	ok(not _sees(s, a, b) and not _sees(s, b, a), "not when that way is closed")
	# Against the true line, sampled finely, over scattered stones.
	var disagree := 0
	var one_way := 0
	var seen := 0
	for i in s.grid.size():
		s.grid[i] = Sim.Tile.STONE if hash(i * 7919) % 8 == 0 else Sim.Tile.OPEN
	for n in 3000:
		var p := Vector3i(8 + hash(n) % 6, 8 + hash(n + 1000000) % 6, hash(n + 2000000) % 5)
		var q := Vector3i(8 + hash(n + 3000000) % 6, 8 + hash(n + 4000000) % 6, hash(n + 5000000) % 5)
		if s.tile(p) != Sim.Tile.OPEN or s.tile(q) != Sim.Tile.OPEN or (p - q).length_squared() > 36:
			continue
		var sees := _sees(s, p, q)
		if sees:
			seen += 1
		if sees != _sees(s, q, p):
			one_way += 1
		var solid_inside := false
		for k in 401:
			var at := Vector3(p).lerp(Vector3(q), k / 400.0) + Vector3(0.5, 0.5, 0.5)
			var tile := Vector3i(at.floor())
			var in_tile := at - Vector3(tile)
			const EDGE := 0.001
			var clear_of_edges := in_tile.x > EDGE and in_tile.y > EDGE and in_tile.z > EDGE and in_tile.x < 1.0 - EDGE and in_tile.y < 1.0 - EDGE and in_tile.z < 1.0 - EDGE
			if clear_of_edges and s.tile(tile) != Sim.Tile.OPEN:
				solid_inside = true
				break
		if sees and solid_inside:
			disagree += 1
	ok(seen > 200 and disagree == 0, "he never sees through anything solid (%d of %d)" % [disagree, seen])
	ok(one_way == 0, "if he can see you, you can see him")
	ok(not _sees(s, Vector3i(10, 3, 2), Vector3i(10, 10, 2)), "the lantern reaches six tiles")


func _smoke_and_air() -> void:
	ok(is_equal_approx(Sim.air_info(clay_room).minutes, 8.0) and not Sim.air_info(clay_room).vented, "two tiles hold 8 minutes")
	ok(Sim.air_info(big_room).tiles == 7 and Sim.air_info(big_room).minutes == 28.0, "seven tiles hold 28 minutes")
	ok(Sim.air_info(vent).vented and Sim.air_info(vent).minutes == INF, "a vent lets air in")
	ok(Sim.air_info(start).vented, "the well is open")
	for f in Sim.run_search(vent).frames:
		ok(f.air == -1.0, "no air is counted with a vent")
	for f in Sim.run_search(big_room).frames:
		ok(f.air >= 0.0 and f.air <= 1.0, "air runs from 1 to 0 without one")
	# Going back a layer thins smoke exactly as much as going sideways.
	var s := Sim.new_game()
	s.grid[s.idx(Vector3i(21, 11, 2))] = Sim.Tile.OPEN
	s.grid[s.idx(Vector3i(20, 11, 3))] = Sim.Tile.OPEN
	s.player = Vector3i(30, 15, 2) # Out of its way: it stops when the player coughs.
	var smoke := SmokeField.new(s, Vector3i(20, 11, 2))
	smoke.burn(200)
	var levels := smoke.levels()
	ok(levels[s.idx(Vector3i(21, 11, 2))] > 0.1 and levels[s.idx(Vector3i(21, 11, 2))] == levels[s.idx(Vector3i(20, 11, 3))],
		"depth counts as sideways for smoke")
	# Burning in small steps or all at once is the same.
	var slow := SmokeField.new(s, Vector3i(20, 11, 2))
	for i in 200:
		slow.burn(1)
	ok(slow.levels() == levels, "smoke does not depend on the frames")


func _building() -> void:
	var refused := [
		[start, DIG, Vector3i(25, 11, 2), "Too far to reach"],
		[start, DIG, Vector3i(20, 11, 5), "That is outside the yard"],
		[start, DIG, Vector3i(20, 11, -1), "That is outside the yard"],
		[start, DIG, Vector3i(20, 6, 2), "Not above ground"],
		[start, DIG, Vector3i(20, 11, 2), "Nothing to dig here"],
		[start, SCATTER, Vector3i.ZERO, "There is no dirt to scatter"],
		[start, BOARDS, Vector3i(20, 9, 2), "He would notice a blocked well"],
		[niche, CLAY, Vector3i(20, 11, 2), "He would notice a blocked well"],
		[niche, BOARDS, Vector3i(21, 11, 2), "You are standing there"],
		[niche, MOVE, Vector3i(21, 11, 2), "You are already there"],
		[niche, REMOVE, Vector3i(20, 11, 2), "No boards or clay here"],
		[niche, PIPE, Vector3i(20, 9, 2), "Pipe goes through dirt or stone"],
		[niche, PIPE, Vector3i(30, 9, 4), "Must connect to a space or a pipe"],
		[Sim.spend_minutes(start, 14.0), DIG, Vector3i(21, 11, 2), "Not enough time left"],
	]
	for c: Array in refused:
		var r := Sim.check(c[0], c[1], c[2])
		ok(not r.ok and r.reason == c[3], "%s at %s: %s" % [Sim.Job.find_key(c[1]), c[2], r.reason])
	for z in start.depth:
		for x in Sim.W:
			ok(not Sim.check(start, DIG, Vector3i(x, Sim.SURFACE, z)).ok, "no hole in the lawn")
			ok(not Sim.check(start, MOVE, Vector3i(x, Sim.SURFACE - 1, z)).ok, "nowhere to walk on the surface")
	ok(Sim.spend_minutes(start, 99.0).minutes_left == 0.0, "minutes stop at 0")
	ok(Sim.check(start, DIG, Vector3i(20, 11, 3)).ok, "digging back a layer")
	ok(Sim.check(clay_room, MOVE, Vector3i(20, 11, 2)).ok, "your own walls never lock you in")
	# Moving the player by hand must not leave an old answer behind.
	var s := vent.copy()
	ok(not Sim.check(s, MOVE, Vector3i(30, 15, 2)).ok, "cannot walk into the ground")
	s.grid[s.idx(Vector3i(30, 15, 2))] = Sim.Tile.OPEN
	s.player = Vector3i(30, 15, 2)
	ok(not Sim.check(s, MOVE, Vector3i(20, 11, 2)).ok, "reach follows the player")
	# Pipe mouths, in every layer.
	var rich := vent.copy()
	rich.minutes_left = 500.0
	for z in start.depth:
		var mouth := Vector3i(27, 7, z)
		var t := rich.copy()
		t.grid[t.idx(mouth)] = Sim.Tile.PIPE
		var r := Sim.run_search(t)
		ok(r.kind == "pipe" and r.at == mouth and r.path == ([mouth] as Array[Vector3i]), "a bare pipe in layer %d is found" % z)
		t.bushes.append(Vector2i(27, z))
		ok(not Sim.run_search(t).found, "a bush in the same layer hides it")
		t.bushes[-1] = Vector2i(27, (z + 1) % start.depth)
		ok(Sim.run_search(t).kind == "pipe", "a bush in another layer does not")
	var beside := build(on_night(rich_start(), 4), [[DIG, 21, 11, 2], [DIG, 22, 11, 2], [MOVE, 22, 11, 2],
		[CLAY, 21, 11, 2], [PIPE, 21, 10, 2], [PIPE, 22, 10, 2]])
	ok(Sim.run_search(beside).title == "The smoke came through your pipe", "a pipe beside the clay carries smoke")
	var single := build(on_night(rich_start(), 3), [[DIG, 21, 11, 2], [DIG, 22, 11, 2], [MOVE, 22, 11, 2], [CLAY, 21, 11, 2]])
	ok(Sim.run_search(single).kind == "air", "one sealed tile is too small for night 3")
	# A big heap keeps him longer.
	var heap := crack_dip.copy()
	heap.minutes_left = 200.0
	for x in range(21, 16, -1):
		heap = build(heap, [[DIG, x, 13, 4]])
	ok(heap.spoil == 12 and Sim.run_search(heap).kind == "smoke", "a big heap: he burns the pot for longer")
	ok(not Sim.run_search(build(heap, [[SCATTER, 0, 0, 0], [SCATTER, 0, 0, 0]])).found, "scattering it helps")


func rich_start() -> GameState:
	var s := start.copy()
	s.minutes_left = 500.0
	s.minutes_total = 500.0
	return s


func _snapshot(s: GameState) -> Array:
	return [s.night, s.minutes_left, s.minutes_total, s.depth, s.grid.duplicate(), s.player, s.spoil, s.bushes.duplicate(), s.well]


func _check_and_apply_agree() -> void:
	var bad := 0
	for s: GameState in [start, deep_well, one_board, clay_room, crack_dip, vent]:
		var before := _snapshot(s)
		for job: Sim.Job in Sim.Job.values():
			for z in range(-1, s.depth + 1):
				for y in range(5, Sim.H + 1):
					for x in range(9, 36):
						var at := Vector3i(x, y, z)
						var c := Sim.check(s, job, at)
						var n := Sim.apply(s, job, at)
						if c.ok != (n != null) or c.ok != (c.reason == ""):
							bad += 1
						elif n and (n == s or s.minutes_left - n.minutes_left != c.cost):
							bad += 1
		Sim.next_night(s)
		Sim.spend_minutes(s, 3.0)
		Sim.run_search(s)
		Sim.air_info(s)
		ok(_snapshot(s) == before, "no state is ever changed")
	ok(bad == 0, "check and apply agree everywhere (%d do not)" % bad)


func _searches() -> void:
	var paths := 0
	for s: GameState in [start, niche, back_niche, deep_well, one_board, back_corner, up_bend, false_floor, two_boards, clay_room,
			crack_dip, vent, big_room, deep_dip, swap_for_clay]:
		for night in range(1, Sim.NIGHT_COUNT + 1):
			var t := on_night(s, night)
			var r := Sim.run_search(t)
			var again := Sim.run_search(t)
			ok(r.frames == again.frames and r.title == again.title and r.path == again.path, "the same hideout, the same search")
			ok(r.frames.size() >= 80 and r.frames.size() <= 250, "a search lasts 8 to 25 seconds")
			ok((r.frames[-1].pose == "found") == r.found and r.found == (r.kind != "") and r.found == (r.closest == ""), "a clear ending")
			ok(r.frames[0].caption != "", "it opens with a caption")
			var minute := 0.0
			for f in r.frames:
				ok(f.minute >= minute and (f.smoke.is_empty() or f.smoke.size() == t.grid.size()), "time only goes forward")
				minute = f.minute
				for i: int in f.lit:
					if t.grid[i] > Sim.Tile.OPEN:
						ok(false, "light inside something solid")
			if r.kind != "smoke" and r.kind != "seen":
				continue
			paths += 1
			ok(r.path[-1] == t.player and r.path[0].x == t.well.x and r.path[0].z == t.well.y, "the path runs from the well to the player")
			for i in range(1, r.path.size()):
				var step := (r.path[i] - r.path[i - 1]).abs()
				ok(step.x + step.y + step.z == 1 if r.kind == "smoke" else maxi(step.x, maxi(step.y, step.z)) == 1, "the path is joined up")
				ok(t.tile(r.path[i]) in ([Sim.Tile.OPEN, Sim.Tile.BOARDS, Sim.Tile.PIPE] if r.kind == "smoke" else [Sim.Tile.OPEN, Sim.Tile.SKY]),
					"the path goes through nothing solid")
	ok(paths > 10, "enough paths to look at")
