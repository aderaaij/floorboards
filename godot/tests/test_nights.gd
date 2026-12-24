extends "res://tests/hideouts.gd"
## Every night has different answers, cheap ones do not last, and no trick beats the whole game.


func run() -> bool:
	_answers()
	_cheap_answers()
	_from_nothing()
	_nothing_from_night_one_lasts()
	_no_early_tunnel_ends_the_game()
	return true


func _answers() -> void:
	var cases := [
		["1: step sideways", niche, 1, 4],
		["1: step back", back_niche, 1, 4],
		["1: dig the well deeper", deep_well, 1, 8],
		["2: a side room behind boards", one_board, 2, 9],
		["2: round a corner in depth", back_corner, 2, 8],
		["2: a bend upwards", up_bend, 2, 8],
		["2: a false floor in the deep well", false_floor, 2, 5],
		["3: a second set of boards", two_boards, 3, 9],
		["3: clay, and room to breathe", clay_room, 3, 14],
		["3: down through the crack at the back", crack_dip, 3, 16],
		["4: clay and a vent to the bush at the back", vent, 4, 27],
		["4: clay and a big room", big_room, 4, 20],
		["4: a deeper dip under the crack", deep_dip, 4, 14],
		["4: boards swapped for clay, and a big room", swap_for_clay, 4, 32],
	]
	for c: Array in cases:
		var s: GameState = c[1]
		var r := Sim.run_search(s)
		ok(s.night == c[2] and not r.found and spent(s) == c[3],
			"%s: night %d, %d minutes, %s" % [c[0], s.night, spent(s), r.title])
	ok(Sim.next_night(vent).night == 5 and Sim.next_night(on_night(vent, 5)) == null, "there is nothing after the last night")


func _cheap_answers() -> void:
	var cases := [
		["nothing on night 1", start, "seen", "He saw you from the rim"],
		["the niche on night 2", survive(niche), "seen", "He could see you from the well"],
		["the back niche on night 2", survive(back_niche), "seen", "He could see you from the well"],
		["the deep well on night 2", survive(deep_well), "seen", "He climbed right down to you"],
		["one set of boards on night 3", survive(one_board), "smoke", "The smoke got through your boards"],
		["the false floor on night 3", survive(false_floor), "smoke", "The smoke got through your boards"],
		["the upward bend on night 3", survive(up_bend), "smoke", "The smoke drifted straight in"],
		["the corner in depth on night 3", survive(back_corner), "smoke", "The smoke drifted straight in"],
		["two sets of boards on night 4", survive(two_boards), "smoke", "The smoke got through your boards"],
		["the small clay room on night 4", survive(clay_room), "air", "You ran out of air"],
		["the shallow dip on night 4", survive(crack_dip), "smoke", "The smoke sank down to you"],
	]
	for c: Array in cases:
		var r := Sim.run_search(c[1])
		ok(r.kind == c[2] and r.title == c[3], "%s: %s, %s" % [c[0], r.kind, r.title])


## A poor start is not a dead end: night 4 can be solved from an untouched well.
func _from_nothing() -> void:
	var s := on_night(start, 4)
	s.minutes_left = 40.0
	s.minutes_total = 40.0
	s = build(s, [[DIG, 19, 11, 2], [DIG, 18, 11, 2], [MOVE, 18, 11, 2], [CLAY, 19, 11, 2],
		[PIPE, 17, 11, 2], [PIPE, 16, 11, 2], [PIPE, 16, 11, 1],
		[PIPE, 16, 10, 1], [PIPE, 16, 9, 1], [PIPE, 16, 8, 1], [PIPE, 16, 7, 1]])
	ok(not Sim.run_search(s).found and spent(s) == 37, "night 4 from an untouched well in 37 minutes")


## Every hideout that fits in night 1, with the player in every tile they could stand in: none survives night 3.
## Night 4 is night 3 with a longer burn. Left out: pipes, which never keep anything out and cannot reach a bush in
## time, and remove and scatter, which only undo work.
func _nothing_from_night_one_lasts() -> void:
	var seen: Dictionary[PackedByteArray, bool] = {start.grid: true}
	var builds: Array[GameState] = [start]
	var at := 0
	var hidden := 0
	var winners := 0
	while at < builds.size():
		var s := builds[at]
		at += 1
		var open: Array[Vector3i] = []
		for i in s.grid.size():
			if s.grid[i] == Sim.Tile.OPEN:
				open.append(Senses.pos_of(i))
		for p in open:
			for d: Vector3i in Senses.NEIGHBOURS + [Vector3i.ZERO]:
				for job: Sim.Job in [DIG] if d != Vector3i.ZERO else [BOARDS, CLAY]:
					# A door goes in from anywhere: the player can walk back through it.
					var n := Sim.apply(s, job, p + d)
					if n and not seen.has(n.grid):
						seen[n.grid] = true
						builds.append(n)
			var home := s.copy()
			home.player = p
			if _in_sight(home):
				continue
			hidden += 1
			home.night = 3
			if not Sim.run_search(home).found:
				winners += 1
	ok(builds.size() > 2000 and hidden > 100, "the hunt was wide: %d hideouts, %d hidden" % [builds.size(), hidden])
	ok(winners == 0, "%d hideouts from night 1 survive night 3" % winners)
	note("night 1: all %d hideouts tried, %d hide from the climb, %d survive the smoke" % [builds.size(), hidden, winners])


func _in_sight(s: GameState) -> bool:
	for y in range(Senses.shaft_bottom(s.grid, s.well), Sim.SURFACE - 1, -1):
		var line: Array[Vector3i] = []
		if Senses.sight_line(s.grid, s.depth, Vector3i(s.well.x, y, s.well.y), s.player, line):
			return true
	return false


## In the browser version a tunnel dug from the top of the well, 32 minutes in all, beat all four nights before the smoke
## had even been seen. Now no open tunnel that fits in nights 1 and 2 survives night 4.
func _no_early_tunnel_ends_the_game() -> void:
	var tried := 0
	var winners := 0
	const BUDGET := 32
	const STEPS_DOWN := 5 # With fewer, smoke is too thick after any tunnel this short: 0.8 ^ 4 * 0.97 ^ 4 > 0.3.
	ok(pow(SmokeField.KEEP_DOWN, STEPS_DOWN - 1) * pow(SmokeField.KEEP_SIDE, 4) > SmokeField.COUGH, "four steps down are not enough")
	var stack: Array[Dictionary] = []
	for y in range(Sim.SURFACE, Sim.WELL_BOTTOM + 1):
		stack.append({"path": [Vector3i(start.well.x, y, start.well.y)] as Array[Vector3i], "cost": 0, "down": 0})
	while not stack.is_empty():
		var t: Dictionary = stack.pop_back()
		var path: Array[Vector3i] = t.path
		if t.down >= STEPS_DOWN:
			tried += 1
			var s := on_night(start, 4)
			for p: Vector3i in path.slice(1):
				s.grid[s.idx(p)] = Sim.Tile.OPEN
			s.spoil = path.size() - 1
			s.player = path[-1]
			if not Sim.run_search(s).found:
				winners += 1
		for d in Senses.NEIGHBOURS:
			var q := path[-1] + d
			if not start.inside(q) or q.y <= Sim.SURFACE or path.has(q):
				continue
			var tile := start.tile(q)
			if tile != Sim.Tile.DIRT and tile != Sim.Tile.STONE:
				continue
			var cost: int = t.cost + (Sim.COST_DIG_STONE if tile == Sim.Tile.STONE else Sim.COST_DIG)
			var down: int = t.down + (1 if d == Senses.DOWN else 0)
			if cost + Sim.COST_DIG * maxi(0, STEPS_DOWN - down) <= BUDGET:
				var longer := path.duplicate()
				longer.append(q)
				stack.append({"path": longer, "cost": cost, "down": down})
	ok(tried > 0, "some tunnels go deep enough to try")
	ok(winners == 0, "%d tunnels from nights 1 and 2 survive night 4" % winners)
	note("nights 1 and 2: %d tunnels deep enough tried, %d survive night 4" % [tried, winners])
