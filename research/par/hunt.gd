extends SceneTree
## Every plan the solver can find for every night, from a spread of ways to have come through the nights before. Prints for
## each night how many minutes are left over with the best plan from each of those, and the best that also does the dare.
## Godot --headless --path godot --script <here>/hunt.gd -- --fresh well
const WAYS := 7 ## So many different hideouts go on to the next night.
func _initialize() -> void:
	for id in Place.all_ids():
		if id in OS.get_cmdline_user_args():
			_hunt(Place.by_id(id))
	quit()

func _hunt(place: Place) -> void:
	var from: Array = [{"state": place.new_game(), "how": []}]
	for night in range(1, place.night_count() + 1):
		if night > 1 and place.fresh_night(night):
			from.append({"state": place.fresh_night(night), "how": ["fresh"]})
		var next := []
		var tops := []
		var dares := []
		for f: Dictionary in from:
			var solver := Solver.of(place, f.state)
			solver.all = true
			solver.patience = 6000
			solver.look_ahead = false
			var t := Time.get_ticks_msec()
			while not solver.step() and Time.get_ticks_msec() - t < 60000:
				pass
			var plans: Array = solver.found
			plans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
			var whole := []
			for p: Dictionary in (plans if place.visit_count(night) == 1 else _spread(plans, 12)):
				var searched := [p.end]
				var jobs := [p.jobs]
				var g := place.next_visit(p.end)
				if g:
					var second := Solver.of(place, g)
					second.patience = 2000
					while not second.step(): pass
					if second.best.is_empty():
						continue
					searched.append(second.best.end)
					jobs.append(second.best.jobs)
				var results := searched.map(func(s: GameState) -> SearchResult: return place.run_search(s))
				var record := {"evening": f.state, "searched": searched, "results": results}
				var j := Par.judge(place, record)
				if not j.survived:
					print("NOT SURVIVED?")
				whole.append({"left": j.left, "dare": j.dare, "jobs": jobs, "end": searched[-1]})
			whole.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.left > b.left)
			var lefts := whole.map(func(w: Dictionary) -> int: return w.left)
			print("%s %d after %s: %d plans, left %s" % [place.id(), night, f.how, whole.size(), str(lefts.slice(0, 1) + lefts.slice(lefts.size() / 4, lefts.size() / 4 + 1) + lefts.slice(lefts.size() / 2, lefts.size() / 2 + 1))])
			if not whole.is_empty():
				tops.append(whole[0].left)
				print("    best: ", whole[0].jobs)
			for w: Dictionary in whole:
				if w.dare:
					dares.append(w.left)
					print("    dare with %d left: %s" % [w.left, w.jobs])
					break
			for w: Dictionary in _spread(whole, 4):
				next.append({"state": place.next_night(w.end), "how": f.how + [w.left]})
		print("== %s night %d: tops %s, dares %s" % [place.id(), night, tops, dares])
		if place.next_night(from[0].state) == null and night == place.night_count():
			break
		next.shuffle()
		from = next.slice(0, WAYS)

## Different ones: the cheapest, and then some at regular distances.
func _spread(list: Array, n: int) -> Array:
	var out := []
	for k in n:
		var i := k * list.size() / n
		if i < list.size() and not list[i] in out:
			out.append(list[i])
	return out
