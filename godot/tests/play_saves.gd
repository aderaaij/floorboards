extends SceneTree
## Plays the real game without a window, and closes and opens it in between. Started by test_play_saves.gd, or by hand:
## Godot --headless --path godot --script res://tests/play_saves.gd -- --no-title --save=user://test-play.cfg
## With --hammer it only saves, over and over, until somebody stops it, and notes each save that is finished in a file beside it.
## --die=n: it kills itself before the n-th change on the disk, so without any luck involved.
## --beside: as another run of the tests would do it at the same time, with the file that such a run takes.

var m: Node
var passed := 0
var failed := 0
var steps := 0


func _initialize() -> void:
	_run()


func ok(good: bool, what: String) -> void:
	if good:
		passed += 1
	else:
		failed += 1
		print("FAILED ", what)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await frames(1)
	if not Progress.path.begins_with("user://test-") or Progress.off:
		print("FAILED not with this file")
		quit(1)
		return
	if "--beside" in OS.get_cmdline_user_args():
		Progress.path = load("res://tests/test_play_saves.gd").FILE
		load("res://tests/test_case.gd").throw_away(Progress.path)
	if "--hammer" in OS.get_cmdline_user_args():
		_hammer()
	await _nothing()
	await _nights()
	await _aside()
	await _over()
	print("PLAYED %d passed, %d failed" % [passed, failed])
	quit()


func _hammer() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--die="):
			var die := a.trim_prefix("--die=").to_int()
			Progress.step = func() -> bool:
				steps += 1
				if steps == die:
					OS.kill(OS.get_process_id())
				return true
	var n := int(Journal.best("well", 1).get("left", 0))
	var done := FileAccess.open(Progress.path.get_basename() + "-done", FileAccess.WRITE)
	while true:
		n += 1
		Progress.together(func() -> void:
			Journal.put("medals", "well_1", {"survived": true, "left": n})
			Journal.add({"place": "well", "night": 1, "text": "x".repeat(300), "left": n, "medals": {}}))
		if Progress._unsaved == null:
			done.seek(0)
			done.store_32(n)
			done.flush()


func open() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await frames(3)


## Closes it the way a crash does, with nothing saved on the way out, and forgets everything.
func reopen() -> void:
	root.remove_child(m)
	m.free()
	NightBook._from = "-"
	Journal.reread()
	Settings._read = false
	Settings._values = {}
	await open()


func to_work() -> void:
	if m.hud.card.visible:
		m._card_done()
	await frames(1)


func do(jobs: Array) -> void:
	for j: Array in jobs:
		m.choose(j[0])
		m._try_tile(j[1], true)
		m._end_stroke()


func survive() -> void:
	await to_work()
	var solver := Solver.of(m.place, m.state)
	solver.look_ahead = false
	while not solver.step():
		pass
	do(solver.best.get("jobs", []))
	m.let_him_come()
	while not m.phase in ["found", "survived"]:
		await process_frame
		m._arrive_for = 99.0
		if m.phase == "search":
			m.feel.cinema.held = false
			m.playhead = maxf(m.playhead, m.result.frames.size() - 1.5)
	ok(m.phase == "survived", "night %d is survived: %s" % [m.state.night, m.result.title])


func _nothing() -> void:
	await open()
	m._leave_front()
	m.open_places()
	await frames(2)
	m._leave_front()
	m.open_title()
	await frames(2)
	m._leave_front()
	m._save()
	ok(not FileAccess.file_exists(Progress.path), "looking around writes nothing")
	await reopen()
	ok(m.kept.is_empty(), "and it is still the first night")


func _count() -> bool:
	steps += 1
	return true


func _nights() -> void:
	for night: int in [1, 2, 3]:
		ok(m.state.night == night, "at night %d" % night)
		await survive()
		ok(Journal.medal("well", night) > 0 and Journal.entries().size() == night, "night %d has its button and its page" % night)
		if night == 2: # the crash comes before the button is pressed
			await reopen()
			ok(m.state.night == 3 and Journal.medal("well", 2) > 0 and Journal.entries().size() == 2, "all of night 2 is there after a crash")
		else:
			m.onward()
			await frames(2)
	ok(m.state.night == 4, "at night 4")
	await reopen()
	ok(m.state.night == 4 and NightBook.reached("well", 1) == 4, "and there again after a crash")
	for n in range(1, 5):
		ok(not NightBook.open("well", n).is_empty() and NightBook.open("well", n).evening.night == n, "night %d can be opened" % n)
	m.open_places()
	await frames(2)
	for s: Dictionary in m.front.signs.map(func(p: PlaceSign) -> Dictionary: return p.place):
		if s.id == "well":
			ok(s.open.slice(0, 4) == [true, true, true, true] and s.survived.slice(0, 4) == [true, true, true, false], "and the board says so: %s %s" % [s.open, s.survived])
	m._leave_front()


## Work on night 4, back to night 3 with another hideout, on to 4 again: both are there, whenever it is closed.
func _aside() -> void:
	await to_work()
	for x in range(1, 30):
		if m.place.check(m.state, Place.Job.DIG, m.state.player + Vector3i(0, 1, 0)).ok:
			do([[Place.Job.DIG, m.state.player + Vector3i(0, 1, 0)]])
			break
		do([[Place.Job.DIG, Vector3i(x, 12, 2)]])
	ok(not m._untouched(), "there is work on night 4")
	var mine: GameState = m.state
	steps = 0
	Progress.step = _count
	m.go_to_night("well", 3)
	Progress.step = Callable()
	ok(steps == 3, "going back is one write: %d steps" % steps)
	await reopen()
	ok(m.state.night == 3 and Progress.same(NightBook.open("well", 4).now, mine), "back at night 3, and the work on 4 is kept")
	await to_work()
	var first: GameState = m.state
	for i in m.state.grid.size(): # something else than last time
		var p := Vector3i(i % Sim.W, i / Sim.W % Sim.H, i / (Sim.W * Sim.H))
		if m.place.check(m.state, Place.Job.DIG, p).ok:
			do([[Place.Job.DIG, p]])
			break
	m._stroke = true
	m._struck = true
	m.undo()
	ok(not m._stroke and not m._struck and Progress.same(m.state, first), "undo ends the stroke")
	for i in range(m.state.grid.size() - 1, 0, -1):
		var p := Vector3i(i % Sim.W, i / Sim.W % Sim.H, i / (Sim.W * Sim.H))
		if m.place.check(m.state, Place.Job.DIG, p).ok:
			do([[Place.Job.DIG, p]])
			break
	await survive()
	m.onward()
	await frames(2)
	ok(m.state.night == 4 and not Progress.same(m.state, mine), "night 4 with the new hideout")
	ok(m.hud.card_other.visible, "and the other one is offered")
	var new: GameState = m.state
	await reopen()
	ok(NightBook.others("well", 4) == 1, "also after a crash")
	m._other_hideout()
	ok(Progress.same(m.state, mine) and m.evening.night == 4, "the old work is back")
	await reopen()
	ok(Progress.same(m.state, mine) and NightBook.others("well", 4) == 1, "and stays")
	m.refresh()
	ok(m.hud.pause_other.visible, "the menu has the other one")
	m._other_hideout()
	ok(Progress.same(m.state, new), "and that is still there too")
	m._other_hideout()
	m.go_to_night("well", 2)
	m.go_to_night("well", 4)
	ok(Progress.same(m.state, mine) and NightBook.others("well", 4) == 1, "to night 2 and back changes nothing")


func _over() -> void:
	var mine: GameState = m.state
	var pages := Journal.entries().size()
	m.set_paused(true)
	m.hud._ask_over()
	ok(m.state == mine and m.hud._sure.visible, "it asks before it starts over")
	m.set_paused(false)
	ok(not m.hud._sure.visible, "and no is no")
	m.hud.start_over.emit()
	await frames(2)
	await reopen()
	ok(m.state.night == 1 and NightBook.reached("well", 1) == 4 and Journal.entries().size() == pages and Journal.medal("well", 3) > 0, "started over, and nothing earned is gone")
	ok(Progress.same(NightBook.open("well", 4).now, mine), "nor the work on night 4")
	m.go_to_night("well", 4)
	ok(Progress.same(m.state, mine), "which can be taken up")
