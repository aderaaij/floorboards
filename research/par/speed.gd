extends SceneTree
## How long the solver takes to find a first plan and the cheapest, from the start of every night.
## Godot --headless --path godot --script ../research/par/speed.gd
func _initialize() -> void:
	for id in Place.all_ids():
		var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
		if not only.is_empty() and not id in only:
			continue
		var place := Place.by_id(id)
		var s := place.new_game()
		while s:
			var from := Time.get_ticks_msec()
			var solver := Solver.of(place, s)
			var longest := 0
			var first := -1
			while true:
				var t := Time.get_ticks_msec()
				var over := solver.step()
				longest = maxi(longest, Time.get_ticks_msec() - t)
				if first < 0 and not solver.best.is_empty():
					first = Time.get_ticks_msec() - from
				if over:
					break
			print("%s night %d visit %d: tried %d of %d, first %d ms, all %d ms, longest step %d ms, cost %s" % [id, s.night, s.visit, solver.tried,
				solver._todo.size(), first, Time.get_ticks_msec() - from, longest, solver.best.get("cost", "none")])
			if solver.best.is_empty():
				s = place.fresh_night(s.night) if s.visit == 0 and not s.has_meta("again") else null
				if s: s.set_meta("again", true)
				continue
			print("   ", show(place, solver.best.jobs), "  | ", place.run_search(solver.best.end).closest)
			var next := place.next_visit(solver.best.end)
			s = next if next else place.next_night(solver.best.end)
	quit()

static func show(_p: Place, jobs: Array) -> String:
	return ", ".join(jobs.map(func(j: Array) -> String: return "%s %d %d %d" % [Place.Job.find_key(j[0]), j[1].x, j[1].y, j[1].z]))
