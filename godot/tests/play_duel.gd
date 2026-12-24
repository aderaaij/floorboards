extends SceneTree
## Plays a whole match for two at one computer, through its own screens and with the mouse, from the title to a second match and
## back to the title. Started by test_duel_play.gd, or by hand:
## Godot --headless --fixed-fps 30 --path godot --script res://tests/play_duel.gd -- --fresh

const J := Place.Job
const LIMIT := 900 ## Frames that anything may take.

var g: DuelGame
var passed := 0
var failed := 0


func _initialize() -> void:
	_run()


func ok(good: bool, what: String) -> bool:
	if good:
		passed += 1
	else:
		failed += 1
		print("FAILED ", what)
	return good


func frames(n: int) -> void:
	for i in n:
		await process_frame


func until(what: String, c: Callable) -> void:
	for i in LIMIT:
		if c.call():
			break
		await process_frame
	if not ok(c.call(), what): # nothing after this would make sense
		print("PLAYED %d passed, %d failed" % [passed, failed])
		quit(1)
		await create_timer(1000.0).timeout


func _run() -> void:
	await frames(1)
	if not Progress.off:
		print("FAILED only with --fresh")
		quit(1)
		return
	root.size = Vector2i(1440, 900)
	await _title()
	await _hide([[1, 8], [2, 8], [3, 8], [4, 8], [5, 8]], true)
	await until("the card comes at once", func() -> bool: return g.phase == "card" and g.view == null and g.yard == null)
	ok(g.hud.cover.kicker.text.begins_with("Now give"), "and asks for the other player")
	await _hide([[10, 1], [10, 2], [10, 3], [10, 4], [10, 5]], false)
	ok(g.hud.cover.kicker.text.begins_with("Keep"), "who hid last searches first")
	await _search([["stab", [0, 7]], ["stab", [0, 8]]])
	ok(g.me.book.found, "player 2 finds player 1")
	await click(g.hud.walk)
	await _search([["dog", null], ["stab", [16, 5]]])
	await click(g.hud.give_up)
	await click(g.hud.question_yes)
	await until("the search is over", func() -> bool: return g.phase == "searched")
	await click(g.hud.walk)
	await until("both look", func() -> bool: return g.phase == "card")
	await card("reveal")
	await frames(60)
	for i in 2: # both stories
		await click(g.hud.to_result)
	await until("the result", func() -> bool: return g.phase == "result" and g.hud.result.visible)
	ok(g.wins == [0, 1] and g.hud.result.stories.size() == 2 and not g.hud.result.awards.is_empty(), "player 2 won: %s" % [g.wins])
	await frames(150)
	await click(g.hud.onward)
	await until("a second match", func() -> bool: return g.phase == "card" and g.me.round_ == 2)
	await card("build")
	await _menu()
	var large: Array = GameTheme.SIGN.get_size_cache_list(0).filter(func(s: Vector2i) -> bool: return s.x > 200)
	ok(large.size() <= 2, "the count is written in letters of one size, for each size is kept for good: %s" % [large])
	print("PLAYED %d passed, %d failed" % [passed, failed])
	quit()


func _title() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await frames(5)
	m.open_title()
	await until("two players can be chosen", func() -> bool: return _named(m, "Two players") != null)
	await click(_named(m, "Two players"))
	await until("the duel opens", func() -> bool: return current_scene is DuelGame and current_scene.is_inside_tree())
	g = current_scene as DuelGame
	await until("with its start", func() -> bool: return g.phase == "start" and g.hud.start_go.is_visible_in_tree())
	key(KEY_F11)
	await frames(2)
	Settings.put("fullscreen", false)
	await click(g.hud.start_go)


func _hide(way: Array, looks: bool) -> void:
	await card("build")
	await click(g.hud.tabs[1])
	await until("at the haystack", func() -> bool: return g.yard.here == "haystack")
	await frames(20)
	for k in way.size():
		if k >= 2:
			await work(J.STUFF, way[k - 2])
		await work(J.PULL, way[k])
	await work(J.MOVE, way[-1])
	if looks: # what the labels say
		await until("the holes are known", func() -> bool: return g._weak_shown)
		ok(g._weak.found.has("stab") and not g.hud.cards._weak.is_empty(), "a fork would find them")
		var before := g.yard
		await _job(J.COMB)
		move(g.view.tile_rect(Vector3i(way[0][0], way[0][1], 0)).get_center())
		await frames(3)
		ok(g._comb_says.begins_with("It will"), "what combing does is said: %s" % g._comb_says)
		await work(J.COMB, way[0])
		key(KEY_Z, true)
		await frames(3)
		ok(Duel.encode_jobs(g.yard) == Duel.encode_jobs(before), "undo")
	await click(g.hud.come)
	ok(g.hud.question_text.text.contains("one go"), "the question names the holes")
	await click(g.hud.question_yes)


func _job(job: int) -> void:
	for b in g.hud.tools:
		if b.job == job and not b.button_pressed:
			await click(b)


func work(job: int, at: Array) -> void:
	await _job(job)
	var p := Vector3i(at[0], at[1], 0)
	var want := Duel.apply(g.yard, job, p)
	if not ok(want != null, "%s at %s is allowed" % [J.find_key(job), p]):
		return
	mouse(g.view.tile_rect(p).get_center())
	await frames(2)
	ok(Duel.encode_jobs(want) == Duel.encode_jobs(g.yard), "%s at %s with the mouse" % [J.find_key(job), p])


func _search(list: Array) -> void:
	await card("search")
	await click(g.hud.tabs[1])
	await frames(30)
	await click(g.hud.walk)
	await until("walked there", func() -> bool: return g.me.book.here == "haystack" and not g._busy)
	for a: Array in list:
		var n: int = g.me.book.history.size()
		for b in g.hud.method_buttons:
			if b.method == a[0] and not (b.needs_tile and b.button_pressed):
				await click(b)
		if a[1] != null:
			await frames(60)
			var at: Vector2 = await _aim(a[0], a[1])
			mouse(at)
		await until("an answer to %s" % a[0], func() -> bool: return g.me.book.history.size() > n and not g._busy)
		ok(g.me.book.history[-1].action.at == a[1], "%s went where it was aimed: %s" % [a[0], g.me.book.history[-1].action])


## Where in the picture this aim is.
func _aim(method: String, at: Array) -> Vector2:
	var room := g.hud.free_room()
	for x in range(int(room.x), 1436, 7):
		for y in range(100, 780, 7):
			if g.out.aim_under(Vector2(x, y), method) == at and g.out.aim_under(Vector2(x + 2, y + 2), method) == at:
				move(Vector2(x + 2, y + 2))
				await frames(3)
				return Vector2(x + 2, y + 2)
	ok(false, "%s at %s can be aimed at" % [method, at])
	return Vector2(-1, -1)


func _menu() -> void:
	key(KEY_ESCAPE)
	await frames(5)
	ok(g.hud.pause.visible, "the menu")
	await click(_named(g.hud.pause, "Settings"))
	ok(g.hud.settings.visible and g.hud.settings.ticks.calm.is_visible_in_tree(), "the settings")
	ok(not g.hud.settings.ticks.pressure.visible and not g.hud.settings.ticks.hints.visible, "without what does nothing here")
	key(KEY_ESCAPE)
	await frames(5)
	await click(_named(g.hud.pause, "Leave the match"))
	await click(g.hud.question_yes)
	await until("the start of the duel", func() -> bool: return g.phase == "start")
	key(KEY_ESCAPE)
	await until("back in the title", func() -> bool: return current_scene != null and not current_scene is DuelGame and current_scene.get("front") != null and current_scene.front.visible)


## Presses the button of the card, and waits until it is gone.
func card(to: String) -> void:
	await until("a card before %s" % to, func() -> bool: return g.hud.cover.visible and g.hud.cover.go.is_visible_in_tree())
	await click(g.hud.cover.go)
	await until("then %s" % to, func() -> bool: return g.phase == to and not g.hud.cover.visible)
	await frames(10)


func _named(from: Node, text: String) -> Button:
	for b: Button in from.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


func click(b: Control) -> void:
	await frames(2)
	if not ok(b != null and b.is_visible_in_tree(), "there is something to click: %s" % (b.get("text") if b else "nothing")):
		return
	mouse(b.get_global_rect().get_center())
	await frames(6)


func move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	root.push_input(e, true)


func mouse(at: Vector2) -> void:
	move(at)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)


func key(code: Key, cmd := false) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		e.meta_pressed = cmd
		root.push_input(e, true)
