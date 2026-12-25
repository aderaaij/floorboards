extends SceneTree
## Plays the real game with nothing but fingers: the first night of all four places and an evening at the farmhouse. Wherever
## it comes it measures what can be pressed: 44 points at the least, inside the safe area, and with nothing over it. Started by
## test_play_touch.gd, or by hand:
## Godot --headless --path godot --script res://tests/play_touch.gd -- --save=user://test-touch.cfg --touch=iphone

const PATIENCE := 30000

var m: Node
var passed := 0
var failed := 0
var taps := 0
var last := "the start"
var _told: Dictionary[String, bool] = {}


func _initialize() -> void:
	Engine.time_scale = 5.0
	_run()


func ok(good: bool, what: String) -> bool:
	if good:
		passed += 1
	elif not _told.has(what):
		_told[what] = true
		failed += 1
		print("FAILED %s (after %s)" % [what, last])
	return good


func frames(n: int) -> void:
	for i in n:
		await process_frame


func until(what: String, done: Callable) -> bool:
	var from := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec() - from > PATIENCE:
			return ok(false, "waited for %s" % what)
		await process_frame
	return true


func curtain() -> void:
	await frames(2)
	await until("the shutters", func() -> bool: return not is_instance_valid(Shutters._running))
	await frames(4)
	look()


# --- Fingers -----------------------------------------------------------------------------------------------------

## A finger, and the mouse that Godot makes out of the first one. Without a window it has to be made here.
func finger(at: Vector2, down: bool, index := 0) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = down
	root.push_input(t, true)
	if index == 0:
		mouse_at(at)
		var b := InputEventMouseButton.new()
		b.device = InputEvent.DEVICE_ID_EMULATION
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		root.push_input(b, true)


func mouse_at(at: Vector2) -> void:
	var o := InputEventMouseMotion.new()
	o.device = InputEvent.DEVICE_ID_EMULATION
	o.position = at
	o.global_position = at
	root.push_input(o, true)


func slide(at: Vector2, index := 0) -> void:
	var d := InputEventScreenDrag.new()
	d.index = index
	d.position = at
	root.push_input(d, true)
	if index == 0:
		mouse_at(at)


func seconds(s: float) -> void: # of the clock on the wall: a timer also counts the long frame before it
	var end := Time.get_ticks_msec() + s * 1000.0
	while Time.get_ticks_msec() < end:
		await process_frame


func tap(c: Control, hold := 0.0) -> void:
	taps += 1
	last = "'%s'" % name_of(c)
	if not ok(c.is_visible_in_tree(), "%s can be seen" % last):
		return
	var at := c.get_global_rect().get_center()
	finger(at, true)
	await process_frame
	if hold > 0.0:
		await seconds(hold)
	finger(at, false)
	await frames(3)
	await seconds(0.12) # boards slide in
	look()


static func name_of(c: Control) -> String:
	for from in ["accessibility_name", "text", "label"]:
		var t := str(c.get(from)) if from in c else ""
		if t != "":
			return t.replace("\n", " ")
	return c.get_class()


## A button by what is written on it.
func named(what: String) -> Control:
	for b: BaseButton in root.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and name_of(b).begins_with(what):
			return b
	ok(false, "there is a button '%s'" % what)
	return null


func press(what: String, hold := 0.0) -> void:
	var b := named(what)
	if b:
		await tap(b, hold)


## Everything that can be pressed now.
func look() -> void:
	if m == null or not is_instance_valid(m) or not m.is_inside_tree() or is_instance_valid(Shutters._running):
		return
	var all := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var safe := all.grow_individual(-Touch.margins.x, -Touch.margins.y, -Touch.margins.z, -Touch.margins.w).grow(1.0)
	for b: BaseButton in root.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.disabled or b.mouse_filter == Control.MOUSE_FILTER_IGNORE or b.modulate.a < 0.5:
			continue
		var r := b.get_global_rect()
		var small := minf(r.size.x, r.size.y) * Touch.point
		ok(small >= Touch.FINGER - 1.0, "'%s' is large enough: %.0f points" % [name_of(b), small])
		if _scrolls(b) or b.get_parent() is Control and not all.intersects(r):
			continue
		ok(safe.encloses(r) or b.get_global_rect().size.x > safe.size.x, "'%s' lies in the safe area: %s in %s" % [name_of(b), r, safe])


func _scrolls(c: Node) -> bool:
	while c:
		if c is ScrollContainer:
			return true
		c = c.get_parent()
	return false


# --- Hiding ------------------------------------------------------------------------------------------------------

func to_layer(z: int) -> void:
	if not "layer" in m:
		return
	for i in 6:
		if m.layer == z:
			return
		await tap(m.hud.go_in if m.layer < z else m.hud.go_out)
	ok(m.layer == z, "layer %d is reached" % z)


func do(jobs: Array) -> void:
	for j: Array in jobs:
		for t in m.hud.tools:
			if t.job == j[0] and m.job != j[0]:
				await tap(t)
		if m.layer != j[1].z:
			await to_layer(j[1].z)
		var was: GameState = m.state
		var at: Vector2 = m.view.tile_rect(j[1]).get_center()
		taps += 1
		last = "%s at %s" % [Place.Job.find_key(j[0]), j[1]]
		if m.hud.touch.over(at): # what lies there folds up at a touch beside it
			if m.hud.touch.open and Touch.compact:
				await tap(m.hud.touch.tab)
				at = m.view.tile_rect(j[1]).get_center()
		if not ok(not m.hud.touch.over(at), "no button lies over the tile"):
			return
		var aside := Vector2(30, 0) if not m.hud.touch.over(at + Vector2(30, 0)) else Vector2(-30, 0) if not m.hud.touch.over(at - Vector2(30, 0)) else Vector2.ZERO
		if m.hand.tile_points(j[1]) < TouchHand.SMALL and not _told.has("quick"):
			_told["quick"] = true
			finger(at, true)
			finger(at, false)
			await process_frame
			ok(m.state == was and m._hover == j[1], "a quick tap on small tiles only shows which one it was")
		finger(at + aside, true)
		await process_frame
		slide(at)
		await seconds(0.3)
		if not ok(m._hover == j[1], "the finger points at it, not at %s" % str(m._hover)):
			finger(at, false)
			return
		finger(at, false)
		await frames(2)
		if not ok(m.state != was, "it is done, with %s in hand: %s" % [Place.Job.find_key(m.job), m.hud.note.text if "text" in m.hud.note else ""]):
			return
	ok(m._hover == null, "nothing stays pointed at")


func first_night(id: String, title: String) -> void:
	var sign_: Control
	for s: Control in m.find_children("*", "Control", true, false):
		if s is PlaceSign and s.place.title == title:
			sign_ = s
	if not ok(sign_ != null, "the sign of " + title):
		return
	ok(minf(sign_.size.x, sign_.size.y) * Touch.point >= Touch.FINGER, "the sign is large enough")
	await tap(sign_)
	await press("Begin")
	await curtain()
	ok(m.place.id() == id and m.hud.card.visible, "the card of %s" % title)
	await tap(m.hud.card_go)
	ok(m.phase == "build", "%s: to work" % title)
	await list()
	await view()
	var solver := Solver.of(m.place, m.state)
	solver.look_ahead = false
	while not solver.step():
		pass
	await do(solver.best.get("jobs", []))
	await tap(m.hud.come)
	ok(m.phase == "build", "%s: a tap lets nobody in" % title)
	await tap(m.hud.come, HoldButton.HOLD * 0.4 + 0.3)
	ok(m.phase in ["arriving", "search"], "%s: they come" % title)
	await interrupted(title)
	await until("the end of the search", func() -> bool:
		if m.phase in ["arriving", "search"] and not m.hud.covered():
			finger(root.get_visible_rect().get_center(), true)
			finger(root.get_visible_rect().get_center(), false)
		return m.phase in ["found", "survived"])
	await frames(4)
	look()
	ok(m.phase == "survived", "%s is survived: %s" % [title, m.result.title])
	await tap(m.hud.onward)
	await until("the next card", func() -> bool: return m.phase == "brief")
	await frames(3)
	look()
	ok(m.state.night == 2, "%s: the next night" % title)
	await tap(m.hud.card_go)
	await press("Menu")
	await press("Hide somewhere else")
	await curtain()


## A line of his list, held up against the hideout and let go.
func list() -> void:
	var row: CheckRow = m.hud.checks._rows[0]
	await tap(row)
	ok(m.hud.checks.pinned == row and row.held, "a line is held")
	if Touch.compact:
		ok(m.hud.checks._rows.all(func(r: CheckRow) -> bool: return r.visible == (r == row)), "and only that one is left")
	await tap(row)
	ok(m.hud.checks.pinned == null, "and let go")


## Two fingers move the picture and do no job.
func view() -> void:
	var c: Vector2 = m.hud.touch.clear_part().get_center() + Vector2(m.hud.touch.clear_part().size.x * 0.25, 0)
	if m.hud.touch.over(c - Vector2(40, 0)) or m.hud.touch.over(c + Vector2(40, 0)):
		c += Vector2(0, 60)
	last = "two fingers"
	var was: GameState = m.state
	var tile: float = m.view.tile_rect(Vector3i(m.state.player.x, m.state.player.y, m.layer)).size.x
	finger(c - Vector2(30, 0), true)
	finger(c + Vector2(30, 0), true, 1)
	await process_frame
	slide(c + Vector2(80, 0), 1)
	await seconds(0.4)
	finger(c + Vector2(80, 0), false, 1)
	finger(c - Vector2(30, 0), false)
	await frames(3)
	var now: float = m.view.tile_rect(Vector3i(m.state.player.x, m.state.player.y, m.layer)).size.x
	ok(now > tile * 1.1, "apart brings it closer: %.1f, was %.1f" % [now, tile])
	ok(m.state == was, "and nothing was done")
	await press("Reset view")
	await seconds(0.5)


## A call during the search.
func interrupted(title: String) -> void:
	await until("the search", func() -> bool: return m.phase == "search")
	root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await frames(2)
	ok(m.hud.pause.visible, "%s: a call stops the search" % title)
	ok(FileAccess.file_exists(Progress.path), "%s: and all is written down" % title)
	root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames(2)
	ok(m.hud.pause.visible, "%s: it waits until it is touched" % title)
	await press("Go on")
	ok(not m.hud.pause.visible, "%s: and goes on" % title)


# --- The farmhouse -----------------------------------------------------------------------------------------------

func farmhouse() -> void:
	for s: Control in m.find_children("*", "Control", true, false):
		if s is PlaceSign and s.place.title == "The farmhouse":
			await tap(s)
			break
	await until("the farmhouse", func() -> bool: return current_scene != null and current_scene != m)
	m = current_scene
	await curtain()
	await press("Get to work")
	ok(m.phase == &"build", "the evening")
	await tap(m.hud.lines[0])
	ok(m.hud.touch.held == 0, "a line of his is held")
	await tap(m.hud.lines[0])
	ok(m.hud.touch.held == -1, "and let go")
	if Touch.compact:
		await tap(m.hud.touch.tab)
	await tap(m.hud.jobs[0])
	var left: float = m.state.minutes_left
	var creaks := range(1, FarmState.BOARDS).filter(func(i: int) -> bool: return FarmPlace.check(m.state, FarmPlace.Job.NAIL, i).ok and not m.hud.touch.over(board(i)))
	if not ok(not creaks.is_empty(), "a board that creaks can be touched"):
		return
	var at := board(creaks[0])
	taps += 1
	last = "a nail"
	finger(at, true)
	await frames(2)
	ok(m.state.minutes_left == left and m._hover == creaks[0], "a finger on a board only points: %d" % m._hover)
	finger(at, false)
	await frames(2)
	ok(m.state.minutes_left < left, "lifted, it drives the nail")
	await tap(m.hud.undo)
	ok(m.state.minutes_left == left, "and that is undone")
	await tap(m.hud.come, HoldButton.HOLD * 0.4 + 0.3)
	ok(m.phase == &"visit", "he comes in")
	last = "the visit"
	at = root.get_visible_rect().size * Vector2(0.5, 0.4)
	finger(at, true)
	await frames(2)
	ok(m._mouse_breath, "a finger on the picture holds their breath")
	finger(at, false)
	await frames(2)
	ok(not m._mouse_breath, "and lets them breathe")
	if await until("a question", func() -> bool: return m.phase != &"visit" or not m.visit.answers.is_empty()) and m.phase == &"visit":
		await frames(3)
		look()
		var cards: Array[AnswerCard] = []
		cards.assign(m.hud.find_children("*", "AnswerCard", true, false).filter(func(c: Node) -> bool: return (c as Control).is_visible_in_tree()))
		ok(cards.size() > 1, "there are answers")
		for c in cards:
			ok(minf(c.size.x, c.size.y) * Touch.point >= Touch.FINGER, "an answer is large enough")
		await tap(cards[0])
		ok(m.visit.answers.is_empty() or m.phase != &"visit", "one is given")
	if m.phase == &"visit":
		root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
		await frames(2)
		ok(m.hud.pause.visible, "a call stops the visit")


func board(b: int) -> Vector2:
	var cam := root.get_camera_3d()
	return cam.unproject_position(Vector3(b + 0.5, 0.0, 0.0)) + Vector2(0, -2)


func _run() -> void:
	await frames(1)
	if not Progress.path.begins_with("user://test-") or Progress.off or not Touch.on:
		print("FAILED not with this file, or without --touch")
		quit(1)
		return
	root.size = Vector2i(Touch.shape() * 2.0)
	change_scene_to_file("res://scenes/main.tscn")
	await until("the title", func() -> bool: return current_scene != null and current_scene.is_node_ready())
	m = current_scene
	await frames(4)
	ok(root.size == Vector2i(Touch.shape() * 2.0), "the window keeps the shape of the phone: %s" % root.size)
	look()
	for b: BaseButton in m.front.find_children("*", "BaseButton", true, false):
		ok(not b.is_visible_in_tree() or not name_of(b) in ["Two players", "Quit"], "'%s' is not on a phone" % name_of(b))
	await press("Settings")
	await press("Done")
	await press("Where to hide")
	await curtain()
	for p: Array in [["well", "The well"], ["barrel", "The wine barrel"], ["haystack", "The haystack"], ["horse", "The wooden horse"]]:
		await first_night(p[0], p[1])
	await farmhouse()
	print("PLAYED %d passed, %d failed, %d taps" % [passed, failed, taps])
	m.quit() if m.has_method("quit") else quit()
