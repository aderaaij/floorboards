extends SceneTree
## Plays the real game with nothing but keys: the first night of all four places, a night with a second patrol and its dawn,
## the choice of a place, the journal, the settings and a duel on one computer. After every key it looks where the keyboard
## is. Started by test_play_keys.gd, or by hand, with --watch to read along and with a window to look at:
## Godot --headless --path godot --script res://tests/play_keys.gd -- --save=user://test-keys.cfg

const PATIENCE := 25000 ## Milliseconds for anything that takes its time.
const NUMBERS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

var m: Node ## The game, or the duel.
var hay: Object
var passed := 0
var failed := 0
var keys := 0
var trail: Array[String] = []
var watch := false


func _initialize() -> void:
	Engine.time_scale = 5.0
	watch = "--watch" in OS.get_cmdline_user_args()
	_run()


func ok(good: bool, what: String) -> void:
	if good:
		passed += 1
	else:
		failed += 1
		print("FAILED %s (at %s, after %s)" % [what, where(), ", ".join(trail.slice(-6))])


func frames(n: int) -> void:
	for i in n:
		await process_frame


func until(what: String, done: Callable) -> bool:
	var from := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec() - from > PATIENCE:
			ok(false, "waited for %s" % what)
			return false
		await process_frame
	return true


# --- Keys and where they go --------------------------------------------------------------------------------------

func event(code: Key, down: bool, shift := false) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = down
	k.shift_pressed = shift
	root.push_input(k, true)


func press(code: Key, shift := false) -> void:
	keys += 1
	trail.append(OS.get_keycode_string(code))
	event(code, true, shift)
	await process_frame
	event(code, false, shift)
	await frames(2)
	look()


func hold(code: Key, seconds: float) -> void:
	keys += 1
	trail.append("hold " + OS.get_keycode_string(code))
	event(code, true)
	await create_timer(seconds).timeout
	event(code, false)
	await frames(2)
	look()


static func name_of(c: Control) -> String:
	if c == null:
		return ""
	for from in ["accessibility_name", "text", "label"]:
		var t := str(c.get(from)) if from in c else ""
		if t != "":
			return t
	return c.get_class()


func focus() -> Control:
	return root.gui_get_focus_owner()


## What the next key goes to, in words.
func where() -> String:
	var f := focus()
	if f:
		return "'%s'" % name_of(f)
	if m and m.phase in ["build", "search"] and not m.hud.covered():
		return "the ground, %s" % (str(m._hover) if m._hover != null else "at the hider")
	return "nowhere"


## With anything open the keyboard has a place in it, and that can be seen. No words lie over other words.
func look() -> void:
	if watch and not trail.is_empty():
		print("%-10s %s" % [trail[-1], where()])
	if m == null or not is_instance_valid(m) or not m.is_inside_tree() or is_instance_valid(Shutters._running):
		return
	for keeper: TopLayer in m.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is TopLayer and n.get_parent().is_visible_in_tree()):
		var top := keeper.now()
		if top == null or (top is DuelCover and (top as DuelCover).counting()):
			continue
		var f := focus()
		if f == null or not (f == top or top.is_ancestor_of(f)):
			ok(false, "the keyboard has a place in what is open")
		elif not f.is_visible_in_tree():
			ok(false, "what has the focus can be seen")
	for b: KeyButton in m.find_children("*", "KeyButton", true, false):
		if b.text != "":
			ok(false, "'%s' lies over '%s'" % [b.text, b.label])


## Goes on with a key until the keyboard is at something with this name.
func go_to(what: String, with := KEY_TAB) -> bool:
	for i in 45:
		if focus() and name_of(focus()).begins_with(what):
			return true
		await press(with)
	ok(false, "'%s' can be reached" % what)
	return false


func choose(what: String, with := KEY_TAB) -> void:
	if await go_to(what, with):
		passed += 1
		await press(KEY_ENTER)


func curtain() -> void:
	await frames(2)
	await until("the shutters", func() -> bool: return not is_instance_valid(Shutters._running))
	await frames(3)
	look()


# --- Working -----------------------------------------------------------------------------------------------------

func tile_state() -> GameState:
	return m.yard.place() if "yard" in m else m.state


## Arrows to a tile, round whatever cannot be pointed at.
func aim(at: Vector3i) -> bool:
	if "layer" in m:
		while m.layer != at.z:
			await press(KEY_E if m.layer < at.z else KEY_Q)
	var s := tile_state()
	var from: Vector3i = m._hover if m._hover != null else Vector3i(s.player.x, s.player.y, at.z)
	from.z = at.z
	var step: Dictionary[Key, Vector3i] = {KEY_LEFT: Vector3i(-1, 0, 0), KEY_RIGHT: Vector3i(1, 0, 0), KEY_UP: Vector3i(0, -1, 0), KEY_DOWN: Vector3i(0, 1, 0)}
	var came: Dictionary[Vector3i, Array] = {at: []}
	var todo: Array[Vector3i] = [at]
	while not todo.is_empty() and not came.has(from):
		var p: Vector3i = todo.pop_front()
		for k in step:
			var q := p - step[k]
			if not came.has(q) and s.inside(q) and (m.view.can_point(q) or q == from):
				came[q] = [k, p]
				todo.append(q)
	if not came.has(from):
		ok(false, "%s can be reached from %s" % [at, from])
		return false
	if from == at and m._hover != at: # there already, but not pointing yet
		for k in step:
			if s.inside(at + step[k]) and m.view.can_point(at + step[k]):
				await press(k)
				return await aim(at)
	while from != at:
		await press(came[from][0])
		from = came[from][1]
		if m._hover != from:
			ok(false, "the arrows go to %s, not %s" % [from, m._hover])
			return false
	return true


func do(jobs: Array) -> void:
	for given: Array in jobs:
		var j := given if given.size() == 2 else [given[0], Vector3i(given[1], given[2], 0)] # as in haystacks.gd
		var n := -1
		for i in m.hud.tools.size():
			if m.hud.tools[i].job == j[0]:
				n = i
		var was := tile_state()
		await press(NUMBERS[n])
		if m.hud.tools[n].needs_tile:
			if not await aim(j[1]):
				return
			await press(KEY_ENTER)
		if tile_state() == was:
			ok(false, "%s at %s is done" % [Place.Job.find_key(j[0]), j[1]])
			return
	passed += 1


## The search, to its end.
func searched(what: String) -> void:
	ok(m.phase == "arriving", "%s: they come" % what)
	await press(KEY_SPACE)
	if await until("the search", func() -> bool: return m.phase != "arriving"):
		ok(focus() == m.hud.fast, "%s: the film has the keyboard at %s" % [what, name_of(m.hud.fast)])
		await press(KEY_F)
	if m.phase == "search":
		await there_and_back("%s, in the search" % what, m.hud.fast)
	await until("the end of the search", func() -> bool:
		m._hurry()
		return m.phase in ["found", "survived"])
	await frames(2)
	look()
	ok(m.phase == "survived", "%s is survived: %s" % [what, m.result.title])
	ok(focus() == m.hud.onward, "%s: the keyboard is at the way on" % what)
	await there_and_back("%s, at the result" % what, m.hud.onward)


## The menu, the journal and the title, and back again: the keyboard is where it was.
func there_and_back(what: String, home: Control) -> void:
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	ok(focus() == home, "%s: back from the menu" % what)
	await press(KEY_ESCAPE)
	await choose("Read the journal", KEY_DOWN)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	ok(focus() == home, "%s: back from the journal" % what)
	await press(KEY_ESCAPE)
	await choose("To the title", KEY_DOWN)
	await curtain()
	await choose("Continue", KEY_UP)
	await curtain()
	ok(focus() == home, "%s: back from the title" % what)


func first_night(id: String, title: String) -> void:
	await choose(title)
	await curtain()
	ok(m.place.id() == id and m.hud.card.visible, "the card of %s" % title)
	await press(KEY_ENTER)
	ok(m.phase == "build", "%s: to work" % title)
	var solver := Solver.of(m.place, m.state)
	solver.look_ahead = false
	while not solver.step():
		pass
	await do(solver.best.get("jobs", []))
	await press(KEY_TAB)
	ok(focus() == m.hud.come, "%s: Tab goes to the lit button" % title)
	await press(KEY_RIGHT)
	ok(focus() == null and m._hover != null, "%s: and the arrows go back to the ground" % title)
	await hold(HoldButton.KEY, 0.2)
	ok(m.phase == "build", "%s: a touch of the key does nothing" % title)
	await hold(HoldButton.KEY, HoldButton.HOLD + 0.4)
	await searched(title)
	await press(KEY_ENTER)
	await until("the next card", func() -> bool: return m.phase == "brief")
	await frames(2)
	look()
	ok(m.state.night == 2 and focus() == m.hud.card_go, "%s: the next night" % title)
	await press(KEY_ESCAPE)
	await choose("Hide somewhere else")
	await curtain()


# --- The whole evening -------------------------------------------------------------------------------------------

func _run() -> void:
	await frames(1)
	if not Progress.path.begins_with("user://test-") or Progress.off:
		print("FAILED not with this file")
		quit(1)
		return
	hay = load("res://tests/haystacks.gd").new()
	change_scene_to_file("res://scenes/main.tscn")
	await until("the title", func() -> bool: return current_scene != null and current_scene.is_node_ready())
	m = current_scene
	await frames(4)
	look()
	ok(m.front.visible and focus() != null, "the title has the keyboard")
	await choose("Where to hide", KEY_DOWN)
	await curtain()
	for p: Array in [["well", "The well"], ["barrel", "The wine barrel"], ["haystack", "The haystack"], ["horse", "The wooden horse"]]:
		await first_night(p[0], p[1])
	await second_patrol()
	await menus()
	await duel()
	print("PLAYED %d passed, %d failed, %d keys" % [passed, failed, keys])
	m.quit()


## The last night of the haystack. Only getting there is not done by keys: that would take three nights more.
func second_patrol() -> void:
	m._choose_place("haystack")
	m._begin_night(m.place.fresh_night(4))
	m._brief()
	await curtain()
	await press(KEY_ENTER)
	await do(hay.tunnel(hay.line(13, 4, 10, 4) + hay.line(10, 5, 10, 8)))
	await hold(HoldButton.KEY, HoldButton.HOLD + 0.4)
	await searched("the first patrol")
	await press(KEY_ENTER)
	await until("the card of the gap", func() -> bool: return m.phase == "brief")
	ok(m.state.visit == 1, "a second patrol")
	await frames(2)
	await press(KEY_ENTER)
	await do(hay.onward([10, 8], [10, 7], [[11, 7], [12, 7]]) + [[Place.Job.STUFF, Vector3i(5, 9, 0)]])
	await hold(HoldButton.KEY, HoldButton.HOLD + 0.4)
	await searched("the second patrol")
	await press(KEY_ENTER)
	await until("the dawn", func() -> bool: return m.phase == "dawn")
	await create_timer(1.5).timeout
	look()
	ok(focus() == m.hud.fast and m.hud.fast.label == "Go on", "the dawn can be ended")
	await there_and_back("the dawn", m.hud.fast)
	await press(KEY_F)
	await until("the end", func() -> bool: return m.phase == "end")
	await frames(2)
	look()
	ok(focus() == m.hud.card_go, "the end has the keyboard")
	await press(KEY_ENTER)
	await curtain()
	ok(m.front.places.visible, "and leads to the choice of a place")


func menus() -> void:
	await choose("Night 1")
	await curtain()
	ok(m.hud.card.visible or m.phase == "build", "a night from the board")
	if m.hud.card.visible:
		await press(KEY_ENTER)
	await press(KEY_ESCAPE)
	await choose("Read the journal", KEY_DOWN)
	ok(m.hud.journal.visible, "the journal")
	await press(KEY_LEFT)
	await press(KEY_RIGHT)
	await press(KEY_ESCAPE)
	ok(m.hud.pause.visible and name_of(focus()) == "Read the journal", "back where it was opened")
	await choose("Settings")
	ok(m.hud.settings.visible, "the settings")
	await go_to("Music", KEY_DOWN)
	var loud := float(Settings.get_value("music"))
	await press(KEY_LEFT)
	ok(float(Settings.get_value("music")) < loud, "the music goes down")
	await go_to("Calm", KEY_DOWN)
	var calm := bool(Settings.get_value("calm"))
	await press(KEY_SPACE)
	ok(bool(Settings.get_value("calm")) != calm, "calm changes")
	await choose("Done", KEY_DOWN)
	ok(m.hud.pause.visible and name_of(focus()) == "Settings", "back in the menu")
	await press(KEY_ESCAPE)
	ok(m.phase == "build" and focus() == null, "back to the ground")
	await press(KEY_ESCAPE)
	await choose("To the title", KEY_DOWN)
	await curtain()
	ok(m.front.title.visible, "the title")


# --- Two players -------------------------------------------------------------------------------------------------

func duel() -> void:
	await choose("Two players", KEY_DOWN)
	await until("the duel", func() -> bool: return current_scene != null and current_scene != m and current_scene is DuelGame)
	m = current_scene
	await curtain()
	ok(m.phase == "start" and focus() == m.hud.start_go, "the duel")
	await press(KEY_ENTER)
	for i in 2:
		await take_turn("build")
		await press(KEY_ESCAPE)
		await press(KEY_ESCAPE)
		ok(not m.hud.pause.visible, "the menu of the duel opens and closes")
		await choose("The haystack")
		ok(m.yard.here == "haystack", "walked to the haystack")
		await do(hay.tunnel(hay.line(1, 8, 6, 8)))
		await hold(HoldButton.KEY, HoldButton.HOLD + 0.4)
		ok(m.hud.question.visible and focus() == m.hud.question_no, "it asks first, and no is nearest")
		ok(m.hud.question_text.text != "", "and says something about the hideout")
		await choose("Stay here", KEY_UP)
		await frames(3)
		ok(m.hud.question_text.text == "", "which is gone when the other one comes")
	for i in 2:
		await take_turn("search")
		await hunt()
	await until("the yards", func() -> bool: return m.phase == "card")
	await frames(3)
	look()
	await press(KEY_ENTER)
	await until("the story", func() -> bool: return m.phase in ["reveal", "result"])
	if m.phase == "reveal":
		await frames(3)
		await choose("The other search")
		await frames(3)
		await choose("To the result")
	await until("the result", func() -> bool: return m.phase == "result")
	await frames(3)
	look()
	ok(focus() == m.hud.onward, "the result has the keyboard")
	await choose("Leave")
	await until("the start of a duel", func() -> bool: return m.phase == "start")
	await curtain()
	await choose("Back")
	await until("the title again", func() -> bool: return current_scene != null and current_scene != m and not current_scene is DuelGame)
	m = current_scene
	await curtain()
	ok(m.front.visible and focus() != null, "back at the title")


func take_turn(phase: String) -> void:
	await until("a card", func() -> bool: return m.phase == "card" and m.hud.cover.visible)
	await frames(3)
	look()
	ok(focus() == m.hud.cover.go, "the card has the keyboard")
	await press(KEY_ENTER)
	await until("a turn to " + phase, func() -> bool: return m.phase == phase)
	await frames(3)


func hunt() -> void:
	await choose("The haystack")
	ok(m.out.id == "haystack", "a look at the haystack")
	await hold(HoldButton.KEY, HoldButton.HOLD + 0.4)
	await until("the walk", func() -> bool: return not m._busy)
	ok(m.me.book.here == "haystack", "walked there")
	for n in m.hud.method_buttons.size():
		if m.phase != "search":
			break
		var b: MethodButton = m.hud.method_buttons[n]
		if b.disabled or b.short_of_time:
			continue
		var before: int = m.me.book.history.size()
		await press(NUMBERS[n])
		if b.needs_tile:
			await press(KEY_RIGHT)
			ok(m._hover != null, "an aim for '%s'" % name_of(b))
			await press(KEY_ENTER)
		await until("the answer", func() -> bool: return not m._busy and m.me.pending.is_empty())
		ok(m.me.book.history.size() == before + 1, "'%s' was done" % name_of(b))
	if m.phase == "search":
		await choose("Give up")
		ok(m.hud.question.visible, "it asks before giving up")
		await choose("Give up", KEY_UP)
		await until("the end of the hunt", func() -> bool: return m.phase == "searched")
	await frames(3)
	await hold(HoldButton.KEY, HoldButton.HOLD + 0.4)
