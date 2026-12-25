class_name Coach
extends Control
## Everything that helps and rewards the player, on top of the game and under its cards: the first lessons, the hints, the
## buttons and the journal. main.gd tells it what happened; it only looks at the game and never changes a night.

const AFTER := 2 ## So many failures on a night before a hint is offered.
const NOTE_SECONDS := 9.0

var game: Node ## main.gd.
var pointer: Pointer
var slip: NightSlip
var goals: Goals ## On the card before a night.
var screen: JournalScreen
var hints := Hints.new()

var _offer: Button
var _strip: PaperSheet
var _strip_text: Label
var _more: Button
var _enough: Button
var _step := 0 ## How far the hints went for this hideout: 0 none, 1 what he notices, 2 what helps, 3 and on the jobs.
var _asked: GameState ## The hideout the hints are about.
var _plan: Dictionary = {}
var _next := 0 ## The job of the plan that is next.
var _still := 0.0 ## Seconds since the last job.
var _note := {} ## A line that is shown for a while: {key, words, button or tool}.
var _note_for := 0.0
var _seen_result: SearchResult
var _page := {} ## What the slip shows, for a replay.
var _glow: OmniLight3D
var _dots := 0.0
var _offered := false ## The hider spoke up this evening.
var _declined := "" ## The night they were told to keep it to themselves. The button is still there.
var _for := [] ## What _lesson and _new were worked out for.
var _lesson := {}
var _new := {}
var _thought := {} ## Whether he stops on his way out, this time.


## Called once by main.gd, when the hud is there.
func open(game_: Node) -> void:
	game = game_
	mouse_filter = MOUSE_FILTER_IGNORE
	var hud: Hud = game.hud
	hud.add_child(self)
	hud.move_child(self, hud.card.get_index())
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_make_strip()
	slip = NightSlip.new()
	add_child(slip)
	slip.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	slip.grow_horizontal = GROW_DIRECTION_BEGIN
	slip.offset_right = -26
	slip.offset_left = -26 - NightSlip.WIDE
	slip.offset_top = 92
	if Touch.on:
		Touch.bus.changed.connect(_seat)
		_seat()
	pointer = Pointer.new()
	add_child(pointer)
	goals = Goals.new()
	hud.card_list.add_sibling(goals)
	goals.visible = false
	screen = JournalScreen.new()
	hud.add_child(screen)
	hud.journal = screen
	screen.closed.connect(func() -> void: game.audio.cue("page"))
	hud.journal_wanted.connect(open_journal)
	hud.check_hovered.connect(_pointed)
	hud.come_pressed.connect(func() -> void: _learn("come"))
	_glow = OmniLight3D.new()
	_glow.light_color = GameTheme.MOON
	_glow.omni_range = 2.6
	_glow.light_energy = 0.0
	game.add_child(_glow)


func _exit_tree() -> void:
	hints.cancel()


func open_journal() -> void:
	game.audio.cue("page")
	screen.open()


# --- What main.gd tells ------------------------------------------------------------------------------------------

## A night, or a gap, begins or begins again.
func began() -> void:
	slip.visible = false
	_note = {}
	_still = 0.0
	_offered = false
	_forget()


## The card for the night is open. On the very first night of all there is one thing to do, and that is to hide. The buttons
## are shown from the moment one was earned anywhere, so that later nobody is told only afterwards what they missed.
func brief() -> void:
	var s: GameState = game.state
	var par := Par.of(game.place.id(), s.night)
	var best := Journal.best(game.place.id(), s.night)
	goals.visible = game.phase == "brief" and s.visit == 0 and not par.is_empty() and (s.night > 1 or not Journal.part("medals").is_empty())
	if goals.visible:
		goals.fill(best, par)


## The first night of all, before anything was ever survived.
func first_ever() -> bool:
	var s: GameState = game.state
	return s.night == 1 and s.visit == 0 and Journal.part("medals").is_empty()


## Is this a job that the first night does not need?
func is_quiet(job: int) -> bool:
	var needed: Array = Lessons.FIRST.get(game.place.id(), [])
	return not needed.is_empty() and not needed.has(job) and first_ever()


## Said when the evening begins. The layers of the well are only spoken of when there is a reason to leave the first one.
func opening() -> String:
	var s: GameState = game.state
	var words: String = game.view.first_words
	if words == "" or s.visit > 0 or not game.history.is_empty():
		return ""
	if s.depth == 1:
		return words if s.night == 1 else ""
	if first_ever() or s.night > 2 or _taught().has("layers"):
		return ""
	Journal.put("taught", "layers", true)
	return words


## A search is about to be shown, for the first time or again.
func watching(again: bool) -> void:
	_thought = {}
	if not again and not bool(Settings.get_value("calm")):
		_thought = SecondThought.of(game.feel.film, game.result.frames.size(), game.place.id(), game.state)
	if not _thought.is_empty():
		game.feel.film.wait_at(_thought.frame, SecondThought.HOLDS)


## The search went on from one frame to another.
func passed(from: int, to: int) -> void:
	if _thought.is_empty():
		return
	var lines := SecondThought.lines(game.result.frames[game.feel.film.leaves].caption)
	if from < _thought.frame and to >= _thought.frame:
		game.feel.cinema.say(lines[1], true)
	elif from < _thought.frame + 2 and to >= _thought.frame + 2:
		game.feel.cinema.say(lines[2], true)


func chose(job: int) -> void:
	var key := "job_%d" % job
	if Lessons.JOBS.has(job) and not _taught().has(key):
		_say({"key": key, "words": Lessons.JOBS[job], "tool": job})


func worked(job: int, at: Vector3i, before: GameState) -> void:
	_still = 0.0
	var lesson := Lessons.first_night(game.place, before, _taught()) if before.night == 1 and before.visit == 0 else {}
	if lesson.get("job", -1) == job and Lessons.first_night(game.place, game.state, _taught()).get("key", "") != lesson.key:
		_learn(lesson.key)
	if _step >= 3 and _next < _plan.jobs.size() and _plan.jobs[_next][0] == job and _plan.jobs[_next][1] == at and Progress.same(before, _asked):
		_asked = game.state # Right along the plan, so it still holds.
		_next += 1
		if _next >= _plan.jobs.size():
			_strip_text.text = "That is everything I had in mind. I feel ready." if _plan.get("whole", true) \
				else "That is everything for the first patrol. I have not thought any further yet."
			_more.visible = false
		else:
			_show_job()
	elif _step > 0 and not Progress.same(game.state, _asked):
		_forget()


## A search has played to its end, perhaps again.
func finished() -> void:
	var r: SearchResult = game.result
	if r == _seen_result:
		if not _page.is_empty():
			_show_page(false)
		return
	_seen_result = r
	_page = {}
	var s: GameState = game.state
	var place: Place = game.place
	var key := "tries_%s_%d" % [place.id(), s.night]
	if r.found:
		Journal.put("taught", key, int(_taught().get(key, 0)) + 1)
		return
	var tonight: Dictionary = Journal.part("journal").get("tonight", {})
	if s.visit + 1 < place.visit_count(s.night):
		tonight[place.id()] = {"night": s.night, "first": Progress.pack(s)}
		Journal.put("journal", "tonight", tonight)
		return
	var searched: Array[GameState] = [s]
	var results: Array[SearchResult] = [r]
	if s.visit > 0:
		var was: Dictionary = tonight.get(place.id(), {})
		var first: GameState = Progress.unpack(place, was.get("first", {})) if was.get("night", 0) == s.night else null
		if first:
			searched.push_front(first)
			results.push_front(place.run_search(first))
	var judged := Par.judge(place, {"evening": game.evening, "searched": searched, "results": results})
	judged.survived = true # He did not find them. Only what the first patrol saw can be missing.
	var had := Journal.best(place.id(), s.night)
	var best := {"survived": true, "quick": had.get("quick", false) or judged.quick, "dare": had.get("dare", false) or judged.dare,
		"left": maxi(int(had.get("left", 0)), judged.left)}
	var fresh := {}
	for k: String in ["survived", "quick", "dare"]:
		fresh[k] = best[k] and not had.get(k, false)
	Journal.put("medals", "%s_%d" % [place.id(), s.night], best)
	var said: Array = Journal.part("journal").get("said", [])
	var text := Pages.write({"place": place.id(), "night": s.night, "closest": game.view.near_words(r), "used": Pages.used(place, game.evening, s),
		"left": judged.left, "tries": int(_taught().get(key, 0)) + 1, "dare": fresh.dare,
		"last": s.night == place.night_count()}, said)
	Journal.put("journal", "said", said)
	Journal.add({"place": place.id(), "night": s.night, "text": text, "left": judged.left, "medals": {"quick": judged.quick, "dare": judged.dare}})
	Journal.put("taught", key, 0)
	_page = {"best": best, "par": Par.of(place.id(), s.night), "fresh": fresh, "left": judged.left, "text": text}
	_show_page(true)


func _show_page(first: bool) -> void:
	slip.show_night(_page.best, _page.par, _page.fresh if first else {}, _page.left, _page.text, first)
	if first:
		game.audio.cue("medal" if _page.fresh.values().has(true) else "page")


# --- Remembering --------------------------------------------------------------------------------------------------

func _taught() -> Dictionary:
	return Journal.part("taught")


func _learn(key: String) -> void:
	if key == "come":
		key = Lessons.first_night(game.place, game.state, _taught()).get("key", "") if game.state.night == 1 else ""
		if not key.ends_with("_come"):
			return
	if key != "" and not _taught().has(key):
		Journal.put("taught", key, true)


func _pointed(c: Dictionary) -> void:
	if c.is_empty() or game.phase != "build":
		return
	var lesson := Lessons.first_night(game.place, game.state, _taught()) if game.state.night == 1 else {}
	if lesson.get("button") is int and _check(lesson.button) == c:
		_learn(lesson.key)
	if _note.get("key", "") == "check_" + str(c.get("kind", "")):
		_note_for = minf(_note_for, 3.0)


func _check(n: int) -> Dictionary:
	var list: Array = game.place.night_info(game.state.night, game.state.visit).get("checks", [])
	return list[n] if n >= 0 and n < list.size() else {}


# --- Pointing ----------------------------------------------------------------------------------------------------

func _say(note: Dictionary) -> void:
	_note = note
	_note_for = NOTE_SECONDS


## What the scrap of words must not lie on: the label beside the mouse and where it is going to be, the tile that is worked
## on, whoever hides, and the list.
func _keep_clear(target: Dictionary) -> void:
	var out: Array[Rect2] = []
	if game.hud.tip.visible:
		out.append(game.hud.tip.get_global_rect())
	var over: Variant = game._hover if game._hover != null else game._done
	if over != null:
		out.append(game.view.tile_rect(over))
	if target.has("tile") and target.tile.z == game.layer and game.needs_tile(target.job):
		var r: Rect2 = game.view.tile_rect(target.tile)
		out.append(Rect2(r.end.x, r.get_center().y - 24.0, 190.0, 48.0))
	for p: Vector3i in target.get("room", []):
		out.append(game.view.tile_rect(p))
	for p: Vector3i in target.get("walls", []):
		out.append(game.view.tile_rect(p))
	var hider: Vector3 = game.view.hider.global_position
	var feet: Vector2 = game.rig.unproject_position(hider)
	var head: Vector2 = game.rig.unproject_position(hider + Vector3(0, 0.95, 0))
	var tall := absf(feet.y - head.y)
	out.append(Rect2(feet.x - tall * 0.5, head.y, tall, tall))
	if game.hud.checks.is_visible_in_tree():
		out.append(game.hud.checks.get_global_rect().grow(8.0))
	if Touch.compact and game.hud.dock_build.is_visible_in_tree() and game.hud.tools.size() > 0: # the jobs on the right
		out.append((game.hud.tools[0].get_parent() as Control).get_global_rect())
		out.append(game.hud.touch.tab.get_global_rect())
	if _strip.visible:
		out.append(_strip.get_global_rect())
	pointer.avoid = out


func _process(dt: float) -> void:
	hints.tick()
	var busy: bool = game.phase != "build" or game.hud.covered()
	goals.visible = goals.visible and game.phase == "brief"
	var night := "%s_%d" % [game.place.id(), game.state.night]
	var wanted: bool = not busy and _step == 0 and _wanted()
	var speaks := wanted and _declined != night and _still > 0.8
	if speaks and (not _offered or not _strip.visible):
		_strip_text.text = "I have an idea, if you want to hear it."
		_more.text = "Tell me"
		_enough.text = "Not now"
		_more.visible = true
		if not _offered:
			game.audio.cue("hint")
		_offered = true
	_strip.visible = _step > 0 and not busy or speaks
	_offer.visible = wanted and _declined == night
	if slip.visible and game.phase != "survived":
		slip.visible = false
	if _step > 0 and not busy and game.state != _asked:
		_changed()
	if _step > 0 and not busy:
		_think(dt)
	if busy:
		_ghost({})
		pointer.leave()
		_shine(null, dt)
		return
	_still += dt
	var target := {}
	if _step >= 3 and _next < _plan.jobs.size():
		target = {"key": "hint", "job": _plan.jobs[_next][0], "tile": _plan.jobs[_next][1], "words": "-"}
		_strip_text.text = _where_to(target)
	elif game.state.night == 1 and game.state.visit == 0 and _step == 0:
		_look_up()
		target = _lesson
		if _still < 0.9:
			target = {}
	if target.is_empty() and _note.is_empty() and _step == 0:
		_look_up()
		var new := _new
		if not new.is_empty() and _still > 0.6:
			_say({"key": new.key, "words": new.words, "button": new.number})
	if not target.is_empty() or not _note.is_empty():
		_keep_clear(target)
	_ghost(target)
	if not target.is_empty():
		_point_at(target, dt)
	elif not _note.is_empty():
		_shine(null, dt)
		_note_for -= dt
		var at := _tool_rect(_note.tool) if _note.has("tool") else _check_rect(_note.button)
		if _note_for <= 0.0 or not at.has_area():
			_learn(_note.key)
			_note = {}
			pointer.leave()
		else:
			pointer.point(at, _note.words, false)
	else:
		pointer.leave()
		_shine(null, dt)


## What there is to point at changes with the hideout and with what was learned, not with every frame.
func _look_up() -> void:
	var now := [game.place, game.state, _taught().size()]
	if _for.size() == 3 and is_same(_for[0], now[0]) and is_same(_for[1], now[1]) and _for[2] == now[2]:
		return
	_for = now
	_lesson = Lessons.first_night(game.place, game.state, _taught()) if game.state.night == 1 and game.state.visit == 0 else {}
	_new = Lessons.new_check(game.place, game.state.night, game.state.visit, _taught())


## A room that is still to be built, drawn in chalk where it will be.
func _ghost(t: Dictionary) -> void:
	pointer.room.clear()
	pointer.walls.clear()
	for p: Vector3i in t.get("room", []):
		pointer.room.append(game.view.tile_rect(p))
	var label: Rect2 = game.hud.tip.get_global_rect() if game.hud.tip.visible else Rect2()
	for p: Vector3i in t.get("walls", []):
		var r: Rect2 = game.view.tile_rect(p)
		if not r.intersects(label):
			pointer.walls.append(r)


func _point_at(t: Dictionary, dt: float) -> void:
	if t.has("tile"):
		var tile: Vector3i = t.tile
		if not game.needs_tile(t.job):
			pointer.point(_tool_rect(t.job), t.words)
			_shine(null, dt)
		elif game.job != t.job:
			pointer.point(_tool_rect(t.job), t.words)
			_shine(null, dt)
		elif tile.z != game.layer:
			pointer.point((game.hud.go_in if tile.z > game.layer else game.hud.go_out).get_global_rect(), t.words if t.words == "-" else "%s, on layer %d" % [t.words, tile.z + 1])
			_shine(null, dt)
		else:
			pointer.point(game.view.tile_rect(tile), t.words)
			_shine(tile, dt)
		return
	_shine(null, dt)
	var button: Control = game.hud.undo if str(t.button) == "undo" else game.hud.air_info if str(t.button) == "air" else game.hud.come
	var at: Rect2 = button.get_global_rect() if t.button is String else _check_rect(t.button)
	if at.has_area():
		pointer.point(at, t.words)
	else:
		pointer.leave()


func _tool_rect(job: int) -> Rect2:
	for b: Control in game.hud.tools:
		if b.job == job and b.is_visible_in_tree():
			return b.get_global_rect()
	return Rect2()


## The line of a check in his list, or for -1 the whole list.
func _check_rect(n: int) -> Rect2:
	var list: Control = game.hud.checks
	if not list.is_visible_in_tree():
		return Rect2()
	var rows: Variant = list.get("_rows")
	if Touch.compact and game.hud.touch.tab.visible and not game.hud.touch.open: # his list is folded up
		return game.hud.touch.tab.get_global_rect()
	return (rows[n] as Control).get_global_rect() if n >= 0 and rows is Array and n < rows.size() else list.get_global_rect()


## A little moonlight on the tile that is meant.
func _shine(tile: Variant, dt: float) -> void:
	if tile != null:
		_glow.position = MeshKit.at(tile) + Vector3(0, 0.1, 0.95)
	var to := 0.0 if tile == null else 1.6 + 0.7 * sin(Time.get_ticks_msec() * 0.0034)
	_glow.light_energy = move_toward(_glow.light_energy, to, dt * 5.0)
	_glow.visible = _glow.light_energy > 0.01


# --- Hints --------------------------------------------------------------------------------------------------------

func _wanted() -> bool:
	return bool(Settings.get_value("hints")) and int(_taught().get("tries_%s_%d" % [game.place.id(), game.state.night], 0)) >= AFTER


## With touch everything keeps out of the notch, on whichever side that comes to be.
func _seat() -> void:
	var m := Touch.inset(26.0)
	slip.offset_right = -m.z
	slip.offset_left = -m.z - NightSlip.WIDE
	slip.offset_top = 10.0 + Touch.finger() + Touch.margins.y
	_offer.offset_left = Touch.inset(24.0).x + 10
	_offer.offset_bottom = -Touch.dock() - 16
	_strip.offset_left = Touch.inset(24.0).x
	_strip.offset_bottom = -Touch.dock() - 14


func _make_strip() -> void:
	_offer = Button.new()
	_offer.text = "Hint"
	_offer.theme_type_variation = "PlainButton"
	_offer.tooltip_text = "One step at a time, never the whole answer at once"
	_offer.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_offer.pressed.connect(ask)
	add_child(_offer)
	_offer.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_offer.grow_vertical = GROW_DIRECTION_BEGIN
	_offer.offset_left = 34
	_offer.offset_bottom = -Touch.dock() - 16
	_offer.visible = false
	_strip = PaperSheet.new(Vector4(18, 16, 18, 10), PaperSheet.TORN)
	add_child(_strip)
	_strip.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_strip.grow_vertical = GROW_DIRECTION_BEGIN
	_strip.offset_left = 24
	_strip.offset_bottom = -Touch.dock() - 14
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	_strip.add_child(box)
	_strip_text = Label.new()
	_strip_text.mouse_filter = MOUSE_FILTER_IGNORE
	_strip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip_text.custom_minimum_size.x = 292
	_strip_text.add_theme_color_override("font_color", PaperSheet.INK)
	_strip_text.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	_strip_text.add_theme_font_size_override("font_size", 16)
	box.add_child(_strip_text)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	_more = _ink_button(row, "Another hint", more)
	_enough = _ink_button(row, "Enough", _hush)
	_strip.visible = false


func _ink_button(parent: Node, text: String, done: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "PlainButton"
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, PaperSheet.INK)
	b.add_theme_color_override("font_disabled_color", PaperSheet.FAINT)
	b.pressed.connect(done)
	parent.add_child(b)
	return b


func ask() -> void:
	game.audio.cue("hint")
	_asked = game.state
	_step = 1
	_plan = {}
	_next = 0
	var earlier := []
	if not Progress.same(game.state, game.night_start):
		earlier.append([game.night_start, "From how the evening began" if game.state.visit == 0 else "From how the last patrol left it"])
	if game.state.visit > 0:
		earlier.append([game.evening, "If you take the whole night again, for the first patrol"])
	var fresh: GameState = game.place.fresh_night(game.state.night)
	if fresh and game.state.night > 1:
		earlier.append([fresh, "Starting this night afresh"])
	hints.begin(game.place, _asked, earlier)
	_strip_text.text = "Let me think."
	_more.text = "Another hint"
	_enough.text = "Enough"
	_more.visible = false


func more() -> void:
	if _step == 0:
		ask()
		return
	game.audio.cue("hint")
	_step += 1
	_think(0.0)
	if _step == 3 and not _plan.is_empty():
		_show_job()


## Enough for this night. The button stays for who thinks again.
func _hush() -> void:
	_declined = "%s_%d" % [game.place.id(), game.state.night]
	_forget()


func _forget() -> void:
	_step = 0
	_plan = {}
	_asked = null
	hints.cancel()


## The hideout is not the one that was asked about: work was undone, or pressure took minutes. What was said goes with it,
## unless only the time is different and there is still enough of it.
func _changed() -> void:
	if not Par.same_work(game.state, _asked) or not _fits():
		_forget()
	else:
		_asked = game.state


## Can the rest of the plan still be done?
func _fits() -> bool:
	var s: GameState = game.state
	for i in range(_next, _plan.get("jobs", []).size()):
		s = game.place.apply(s, _plan.jobs[i][0], _plan.jobs[i][1])
		if s == null:
			return false
	return true


## Shows as much as is known of the step that was asked for.
func _think(dt: float) -> void:
	var w := hints.work
	if w == null or not w.looked or _step >= 3:
		return
	_dots += dt
	var minutes: int = floori(game.state.minutes_left)
	if _step == 1:
		_strip_text.text = Hints.idea(w.now, game.view.they)
		_more.visible = w.now.found
		return
	if not w.over:
		_strip_text.text = "Let me think" + ".".repeat(1 + int(_dots * 2.0) % 3)
		_more.visible = false
		return
	if w.plan.is_empty() or w.plan_from != "":
		_strip_text.text = Hints.stuck(w, minutes)
		_more.visible = false
		return
	_plan = w.plan
	if not _fits():
		_forget()
		return
	_plan["whole"] = game.place.visit_count(_asked.night) <= _asked.visit + 1 or not _plan.gap.is_empty()
	_strip_text.text = Hints.way(_plan, game.place)
	_more.visible = true


## The next job of the plan, and where to find it.
func _where_to(t: Dictionary) -> String:
	var where := "Where the light is."
	if not game.needs_tile(t.job) or game.job != t.job:
		where = "It is down here." if not Touch.compact else "It is on the right."
	elif t.tile.z != game.layer:
		where = "On layer %d." % (t.tile.z + 1)
	return "%s. %s" % [Hints.next_job(_plan, _next, game.place, game.view), where]


func _show_job() -> void:
	_more.visible = false
	_note = {}
