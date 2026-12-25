extends SceneTree
## Plays the farmhouse with nothing but keys: the card, every job of the evening, the visit, how it ended, the morning after and the
## way back to the places. Started by test_farm_keys.gd, or by hand:
## Godot --headless --path godot --script res://tests/play_farm_keys.gd -- --fresh

const PATIENCE := 90000 ## Milliseconds for the whole visit.

var m: Node
var passed := 0
var failed := 0


func _initialize() -> void:
	_run()


func ok(good: bool, what: String) -> void:
	if good:
		passed += 1
	else:
		failed += 1
		print("FAILED " + what)


func event(code: Key, down: bool, command := false) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = down
	k.meta_pressed = command and OS.has_feature("macos")
	k.ctrl_pressed = command and not OS.has_feature("macos")
	root.push_input(k, true)


func press(code: Key, times := 1, command := false) -> void:
	for i in times:
		event(code, true, command)
		await process_frame
		event(code, false, command)
		await process_frame


func wait(what: String, done: Callable, most := 20000) -> bool:
	var from := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec() - from > most:
			ok(false, "waited for " + what)
			return false
		await process_frame
	return true


## A job by its number, then with the arrows to where it goes.
func work(number: Key, board: int) -> void:
	await press(number)
	while m._at != board:
		await press(KEY_RIGHT if m._at < board else KEY_LEFT)
	await press(KEY_ENTER)


func _run() -> void:
	m = load("res://scenes/farmhouse.tscn").instantiate()
	root.add_child(m)
	await wait("the card", func() -> bool: return m.hud != null and m.hud.card.visible)
	for i in 5:
		await process_frame
	await press(KEY_ENTER)
	ok(m.phase == &"build", "Enter begins the evening")
	await work(KEY_1, 7)
	ok(m.state.has(7, FarmState.Flag.NAILED), "nailed")
	await press(KEY_Z, 1, true)
	ok(not m.state.has(7, FarmState.Flag.NAILED), "undone")
	await work(KEY_1, 7)
	await work(KEY_1, 11)
	await work(KEY_2, 11)
	ok(m.state.rug() == 10, "the rug lies at the window: %d" % m.state.rug())
	for at: int in [10, 3, 5, 8]:
		await work(KEY_4, at)
	ok(m.state.clues.is_empty(), "all put away, but %s" % [m.state.clues])
	await press(KEY_5)
	while m._who != 1:
		await press(KEY_DOWN)
	await press(KEY_ENTER)
	ok(m.state.blankets[1], "the old one has a blanket")
	await press(KEY_6)
	for to: Array in [[2, 11], [0, 9], [1, 5], [2, 3]]: # one after another: nobody can lie down on somebody
		while m._who != to[0]:
			await press(KEY_DOWN)
		for i in 12:
			if m.state.folk[to[0]] != to[1]:
				await press(KEY_RIGHT if m.state.folk[to[0]] < to[1] else KEY_LEFT)
	print("they lie at ", m.state.folk, ", minutes left ", m.state.minutes_left)
	var reached := false
	for i in 40: # Tab goes round everything, also the list of what he will do
		await press(KEY_TAB)
		reached = reached or m.hud.lines.any(func(b: Button) -> bool: return b.has_focus())
	ok(reached, "Tab reaches the list")
	event(KEY_C, true)
	await wait("the door", func() -> bool: return m.phase == &"visit", 6000)
	event(KEY_C, false)
	if m.phase != &"visit":
		return _done()
	await _visit()
	await wait("how it ended", func() -> bool: return m.hud.card.visible)
	for i in 5:
		await process_frame
	ok(m.hud.card_go.has_focus(), "the keyboard is on the card")
	if m.visit.over != &"found":
		await press(KEY_ENTER)
		ok(m.phase == &"dawn", "the morning after")
		for i in 5:
			await process_frame
		await press(KEY_ENTER)
		await wait("the places", func() -> bool: return not is_instance_valid(m) or not m.is_inside_tree())
	_done()


func _visit() -> void:
	Engine.time_scale = 12.0
	Engine.max_fps = 0
	var bot := FarmBot.new()
	bot.visit = m.visit
	bot.late = 0.1
	bot.plan = {&"alone": &"alone", &"milk": &"one_glass", &"dresser": &"bring", &"kettle": &"take_off", &"floor": &"old_house"}
	var v: Visit = m.visit
	var from := Time.get_ticks_msec()
	var arrows := true
	var paused := false
	while v.over == &"" and Time.get_ticks_msec() - from < PATIENCE:
		await process_frame
		var held := bot._holds()
		if held != m._breath:
			event(KEY_SPACE, held)
		if v.answers.is_empty() or v.answer_left > 0.95:
			continue
		if not paused:
			paused = true
			await press(KEY_ESCAPE)
			var at := v.t
			for i in 5:
				await process_frame
			ok(m.hud.pause.visible and v.t == at, "Esc stops the time")
			await press(KEY_ESCAPE)
			ok(not m.hud.pause.visible, "and lets it go on")
			continue
		var asked := v.question
		var pick := bot._choose()
		if arrows:
			await press(KEY_RIGHT, pick)
			await press(KEY_ENTER)
		else:
			await press((KEY_1 + pick) as Key)
		arrows = not arrows
		ok(v.question != asked, "%s is answered by a key" % asked)
	Engine.time_scale = 1.0
	event(KEY_SPACE, false)
	ok(v.over != &"", "he goes home, or finds them")
	print("ended ", v.over, " ", v.notes, " after ", roundi(v.t), " s")


func _done() -> void:
	print("PLAYED %d %d" % [passed, failed])
	quit()
