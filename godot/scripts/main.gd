extends Node
## Runs the game: building, the search, the result, and which place it happens in. The rules are in Place, the picture and
## the staging in a PlaceView, the words in Hud. Nothing here knows whether it is about a well or a barrel.

const PRESSURE_SECONDS := 4.0 ## Real time per minute, in pressure mode.
const FPS := 10.0
const FAST := 4.0

var place: Place
var kept: Dictionary = {} ## For each place that was played: {now, start, evening, phase}.
var state: GameState
var night_start: GameState ## Where undo and restart end: the evening, or the gap between two patrols.
var evening: GameState ## Where the whole night began.
var phase := "brief" ## brief, build, arriving, search, found, survived, dawn, end
var job := 0
var layer := 0
var history: Array[Dictionary] = [] ## {state, spent}
var pressure := false
var spent := 0.0 ## Minutes that pressure has taken, ever.
var result: SearchResult
var playhead := 0.0
var fast := false

var view: PlaceView
var rig: CameraRig
var hud: Hud
var audio: GameAudio
var feel: Director
var coach: Coach ## Lessons, hints, medals and the journal.

var _outcome := "" ## How this search ended, kept while it is shown again.
var _many := false ## Several tiles of one stroke at once: draw them all together.
var _air_asked := []
var _air_told := ""
var _tick := 0.0
var _zero_for := 0.0
var _hover: Variant = null
var _keys_hover := false
var _sure_over := false ## The ending card is asking whether to start over.
var _at_once := -1 ## The job under the mouse that needs no tile, or -1.
var _done: Variant = null ## The tile just worked on: do not greet it with "Nothing to dig here".
var _stroke := false
var _struck := false
var _last_tile := Vector3i.ZERO
var _approach := 0.0
var _arrive_from := 0.0
var _arrive_for := 0.0
var _said := -1
var _heart_in := 0.0
var _step_in := 0.0
var _over_for := 0.0
var _checked := -1 ## The last check he began.
var _drag := 0 ## The mouse button that is moving the view.
var _swipe := 0.0
var _save_in := -1.0
var _own_view := false ## The player chose a layer during the search.
var _tip_time := 0.0
var _coming: GameState ## What follows when this patrol is survived, and the state it was worked out for.
var _coming_after: GameState
var front: FrontScreen
var hand: TouchHand ## Only for fingers.


func _ready() -> void:
	Progress.start()
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(1024, 640) if not Touch.on else Vector2i(Touch.shape() * 0.5)
	get_window().size_changed.connect(_fit_pixels)
	Touch.settle(get_window())
	rig = CameraRig.new()
	add_child(rig)
	audio = GameAudio.new()
	add_child(audio)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = Hud.new()
	canvas.add_child(hud)
	if Touch.on:
		hand = TouchHand.new(self)
		hud.add_child(hand)
		hud.move_child(hand, hud.card.get_index())
		rig.off_centre = hud.touch.off_centre
	front = FrontScreen.new()
	front.audio = audio
	canvas.add_child(front)
	hud.front = front
	hud.places = front.places
	hud.sound.visible = false # it is among the settings
	feel = Director.new(rig, audio, hud)
	add_child(feel)
	_connect()
	_connect_film()
	coach = Coach.new()
	coach.open(self)
	_fit_pixels()

	var saved := Progress.read()
	kept = saved.places
	audio.set_on(bool(Settings.get_value("sound")))
	pressure = bool(Settings.get_value("pressure"))
	hud.pressure.set_pressed_no_signal(pressure)
	SettingsPanel.apply_fullscreen()
	Settings.bus.changed.connect(_on_setting)
	_enter(saved.place)
	if not "--no-title" in OS.get_cmdline_user_args():
		open_title()


# --- The title and the choice of a place -------------------------------------------------------------------------

## While the front screen is there the place behind it does not draw and does not move.
func _show_front() -> void:
	_end_stroke()
	_drag = 0
	get_viewport().disable_3d = true
	view.process_mode = PROCESS_MODE_DISABLED
	hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	hud.visible = false
	audio.night("yard")
	audio.hush(0.0)
	audio.title(true)


func open_title() -> void:
	var first := kept.is_empty()
	if not first: # nothing is written before something was played
		_save()
	hud.pause.visible = false
	_show_front()
	var n := place.night_info(state.night, state.visit)
	front.open_title("%s, night %d: %s" % [place.title(), state.night, n.title] if not phase in ["dawn", "end"] else "%s, survived" % place.title(), first)


## Back to the game, wherever it was.
func _leave_front() -> void:
	if not front.visible:
		return
	front.close()
	get_viewport().disable_3d = false
	view.process_mode = PROCESS_MODE_INHERIT
	hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	hud.visible = true
	audio.title(false)
	audio.night("cellar" if place.id() == "barrel" else "yard")
	if hud.pause.visible:
		hud.pause_go.grab_focus(true)
	elif hud.card.visible:
		hud.card_go.grab_focus(true)
	else:
		_focus_back()


## After something that lay over the game: to the button of the moment, or to the ground.
func _focus_back() -> void:
	if phase in ["search", "dawn"]:
		hud.fast.grab_focus(true)
	elif phase in ["found", "survived"]:
		hud.onward.grab_focus(true)
	else:
		hud.release_focus_now()


func _on_places_wanted() -> void:
	if front.visible:
		open_places()
	else:
		Shutters.through(self, open_places)


func _on_night_wanted(id: String, night: int) -> void:
	audio.cue("menu_open")
	if id == Village.FARM:
		_open_scene(Village.FARM_SCENE)
		return
	Shutters.through(self, func() -> void:
		if night == 0:
			_choose_place(id)
		else:
			go_to_night(id, night))


## To a night that was reached before, with the hideout of then. Work on another night is put aside, not thrown away.
func go_to_night(id: String, night: int) -> void:
	Progress.together(_go_to_night.bind(id, night))


func _go_to_night(id: String, night: int) -> void:
	_save()
	var was: Dictionary = kept.get(id, {})
	if was.has("now") and was.phase != "end" and was.now.night == night:
		_choose_place(id)
		return
	var page := NightBook.open(id, night)
	if was.has("now") and was.phase != "end":
		NightBook.put_aside(id, was)
	NightBook.taken(id, night)
	kept[id] = page
	_leave_front()
	hud.pause.visible = false
	hud.card.visible = false
	_enter(id)
	_save()


## Somebody came to this night twice, with two hideouts. The one is put away and the other taken up.
func _other_hideout() -> void:
	if phase in ["brief", "build", "found"] and NightBook.others(place.id(), state.night) > 0:
		Progress.together(func() -> void:
			_save()
			kept[place.id()] = NightBook.swap(place.id(), kept[place.id()])
			set_paused(false)
			hud.card.visible = false
			_enter(place.id())
			_save())
		hud.say("This is the other hideout you have for this night. The first one is kept.")


# --- Places ------------------------------------------------------------------------------------------------------

static func view_for(id: String) -> PlaceView:
	return BarrelView.new() if id == "barrel" else HaystackView.new() if id == "haystack" else HorseView.new() if id == "horse" else WellView.new()


## Goes to a place and takes up where it was left.
func _enter(id: String) -> void:
	if view:
		remove_child(view)
		view.queue_free()
	place = Place.by_id(id)
	view = view_for(id)
	add_child(view)
	view.open(place, rig, audio)
	feel.set_view(view)
	feel.leave()
	var jobs := place.jobs()
	job = jobs[0].job
	_at_once = -1
	var was: Dictionary = kept.get(id, {})
	if was.has("now"):
		_begin_night(was.start)
		evening = was.evening
		state = was.now
		layer = state.player.z
	else:
		_begin_night(place.new_game())
	if evening.visit == 0:
		NightBook.begin(id, evening)
	hud.set_place(jobs, state.depth, view)
	hud.checks.they = view.they
	if was.get("phase", "") == "end":
		view.begin_dawn(true)
		_ending()
	elif not _untouched():
		phase = "build"
		hud.card.visible = false
	else:
		_brief()
	_show()
	refresh()
	rig.standard(layer)
	rig.snap()


func open_places() -> void:
	_save()
	_show_front()
	var list: Array[Dictionary] = []
	for id in Place.all_ids():
		var p := Place.by_id(id)
		var was: Dictionary = kept.get(id, {})
		var now: int = was.now.night if was.has("now") else 1
		var most := NightBook.reached(id, now)
		var done: bool = was.get("phase", "") == "end"
		var titles: Array[String] = []
		var open_: Array[bool] = []
		var has: Array[bool] = []
		var survived: Array[bool] = []
		var buttons: Array[Array] = []
		for n in range(1, p.night_count() + 1):
			titles.append(p.night_info(n).title)
			open_.append((n == now and not done) or n <= most)
			has.append((n == now and not done) or NightBook.is_kept(id, n))
			survived.append(n < most or done or NightBook.is_finished(id))
			buttons.append(Journal.buttons(id, n))
			survived[-1] = survived[-1] or Journal.medal(id, n) > 0
		list.append({"id": id, "title": p.title(), "nights": p.night_count(), "night": now, "done": done, "begun": was.has("now"),
			"here": id == place.id(), "titles": titles, "open": open_, "kept": has, "survived": survived, "buttons": buttons})
	if Village.has_farm():
		var best := String(Progress.current().get_value(FarmHouse.ID, "best", "")) # a scene of its own, and one visit long
		list.append({"id": FarmHouse.ID, "title": "The farmhouse", "nights": 1, "night": 1, "done": best != "", "begun": false, "here": false, "titles": ["The visit"], "open": [true],
			"kept": [true], "survived": [best != ""], "buttons": [[] as Array[int]], "line": {"": "You are the farmer", "clean": "He liked the milk"}.get(best, "He will come again")})
	front.open_places(list)


func _choose_place(id: String) -> void:
	_leave_front()
	hud.pause.visible = false
	audio.play("click", -4.0)
	if id != place.id():
		_enter(id)
		_save()
	elif hud.card.visible:
		hud.card_go.grab_focus(true)


func _open_duel() -> void:
	_open_scene("res://scenes/duel.tscn")


## What is not one of the nights here has a scene of its own.
func _open_scene(path: String) -> void:
	_save()
	Shutters.through(self, func() -> void:
		audio.stop()
		get_viewport().disable_3d = false
		if not Touch.on:
			get_window().content_scale_factor = 1.0
		SceneSwap.swap(self, path))


func _connect() -> void:
	hud.job_picked.connect(choose)
	hud.job_hovered.connect(func(j: int) -> void: _at_once = j)
	hud.check_hovered.connect(_point_check)
	hud.places_wanted.connect(_on_places_wanted)
	hud.title_wanted.connect(func() -> void: Shutters.through(self, open_title))
	front.continue_wanted.connect(func() -> void: Shutters.through(self, _leave_front))
	front.places_wanted.connect(_on_places_wanted)
	front.night_wanted.connect(_on_night_wanted)
	front.back_wanted.connect(func() -> void: Shutters.through(self, _leave_front))
	front.duel_wanted.connect(_open_duel)
	front.quit_wanted.connect(quit)
	hud.card_other.pressed.connect(func() -> void:
		if phase == "end" and not _sure_over:
			_ask_over()
		elif phase == "end":
			_start_over()
		else:
			_other_hideout())
	hud.other_wanted.connect(_other_hideout)
	hud.undo_pressed.connect(undo)
	hud.restart_pressed.connect(restart)
	hud.come_pressed.connect(let_him_come)
	hud.pressure_toggled.connect(func(on: bool) -> void: Settings.put("pressure", on))
	hud.sound_toggled.connect(func(on: bool) -> void: Settings.put("sound", on))
	hud.layer_picked.connect(set_layer)
	hud.layer_stepped.connect(func(by: int) -> void: set_layer(layer + by))
	hud.view_reset.connect(reset_view)
	hud.fast_toggled.connect(func() -> void: set_fast(not fast))
	hud.replay_pressed.connect(watch)
	hud.onward_pressed.connect(onward)
	hud.card_done.connect(_card_done)
	hud.pause_wanted.connect(func() -> void: set_paused(true))
	hud.resumed.connect(func() -> void: set_paused(false))
	hud.fullscreen_toggled.connect(_toggle_fullscreen)
	hud.start_over.connect(_start_over)
	hud.fresh_wanted.connect(_start_fresh)
	hud.evening_wanted.connect(_start_evening)
	hud.quit_wanted.connect(quit)


## Very large windows are drawn at about 1600 lines and scaled up. The interface stays sharp.
func _fit_pixels() -> void:
	Graphics.fit()
	if Touch.on:
		Touch.fit(get_window())
		return
	get_window().content_scale_factor = 1.1 if get_window().size.x < 1200 else 1.0 # the small words stay readable


# --- Building ----------------------------------------------------------------------------------------------------

## What a job costs at the least, asked of the rules: the cost comes back even when the job is refused.
func price(j: int) -> int:
	return place.check(state, j, Vector3i.ZERO).cost


func needs_tile(j: int) -> bool:
	for b in hud.tools:
		if b.job == j:
			return b.needs_tile
	return true


func choose(j: int) -> void:
	if phase != "build":
		return
	if not needs_tile(j):
		var c := place.check(state, j, Vector3i.ZERO)
		if c.ok:
			_remember()
			_perform(j, Vector3i.ZERO)
		else:
			hud.say(c.reason)
			audio.play("no")
			feel.refused(_button_of(j))
	else:
		if Touch.on and job == j and view.job_hint(j) != "": # what a tooltip says elsewhere
			hud.say(view.job_hint(j))
		job = j
		audio.play("click", -8.0)
		coach.chose(j)
	refresh()


## Shows on the hideout what one of his checks is about.
func _point_check(c: Dictionary) -> void:
	if phase == "build" and not c.is_empty():
		_hover = null
	view.show_check(c if phase == "build" else {})


func _button_of(j: int) -> Control:
	for b in hud.tools:
		if b.job == j:
			return b
	return null


func _remember() -> void:
	history.append({"state": state, "spent": spent})


func _perform(j: int, at: Vector3i, n: int = 0) -> void:
	var was := state
	state = place.apply(state, j, at)
	if n < 3: # a long stroke is not a hundred spades
		view.worked(j, at, was, state)
	feel.did(j, at, was, state, n)
	coach.worked(j, at, was)
	if state.minutes_left <= 0.0 and not pressure:
		hud.say("No minutes left. You can still move, undo, or let him come.")
	if not _many:
		_show()
		refresh()
	_save_soon()


func undo() -> void:
	if phase != "build" or history.is_empty():
		return
	_end_stroke() # dragging on would be new work that no undo knows of
	var h: Dictionary = history.pop_back()
	_struck = false # what is still being drawn gets a way back of its own
	var was := state
	state = place.spend_minutes(h.state, spent - float(h.spent))
	audio.play("undo")
	feel.undone(was, state)
	_show()
	view.seat_player(state, false) # they go back the way they came
	refresh()
	_save_soon()


func restart() -> void:
	if phase != "build" or _untouched():
		return
	_end_stroke()
	_remember()
	_struck = false
	feel.undone(state, night_start)
	state = night_start
	_tick = 0.0
	audio.play("undo")
	hud.say("The night starts over. Undo brings your work back." if state.visit == 0 else "Back to when the last patrol left. Undo brings your work back.")
	_show()
	refresh()
	_save_soon()


func _untouched() -> bool:
	return Progress.same(state, night_start)


func _begin_night(s: GameState) -> void:
	state = s
	night_start = s
	if s.visit == 0:
		evening = s
		NightBook.begin(place.id(), s)
	history.clear()
	_tick = 0.0
	_zero_for = 0.0
	_approach = 0.0
	result = null
	_outcome = ""
	_hover = null
	layer = s.player.z
	feel.leave()
	view.end_search()
	view.begin_night(s)
	audio.hush(0.0)
	coach.began()


func _brief() -> void:
	Graphics.unseen()
	phase = "brief"
	var n := place.night_info(state.night, state.visit)
	var other := "Take the other hideout you have for this night" if NightBook.others(place.id(), state.night) > 0 else ""
	var text: String = n.briefing
	if state.night > 1 and state.visit == 0:
		text += " Your old hideout is gone. You begin again from here." if Progress.same(evening, NightBook.scratch(place, state.night)) \
			else " Your hideout is still here. The search has changed."
	hud.open_card(n.title, text, "Back to work" if state.visit > 0 else view.start_words if state.night == 1 else "Get to work", other,
		{"night": state.night, "nights": place.night_count(), "men": 3 if "friends" in str(n.title) else view.men, "checks": n.checks}.merged(
		{"takes": Timetable.minutes(n, Timetable.longer(place, state))} if Timetable.counts(n) else {}))
	_seat_card.call_deferred()
	audio.cue("card_open")
	coach.brief()
	refresh()


## The sheet lies on the side where there is less to see, and the camera steps aside until the hider, and as much of their work
## as fits, is beside it.
func _seat_card() -> void:
	if not hud.card.visible:
		return
	rig.standard(layer)
	if Touch.compact: # there the sheet lies over nearly everything
		return
	var wide := hud.size.x
	var you := rig.lands_at(view.me()).x
	var right := you < wide * 0.5
	hud.lay_card(right)
	var sheet := hud.card_paper.size.x + wide * 0.055 + 34.0
	var from := 34.0 if right else sheet
	var to := wide - sheet if right else wide - 34.0
	var low := you - 45.0
	var high := you + 45.0
	for p in _work():
		var x := rig.lands_at(MeshKit.at(p)).x
		if maxf(high, x + 24.0) - minf(low, x - 24.0) <= to - from: # what does not fit is left out
			low = minf(low, x - 24.0)
			high = maxf(high, x + 24.0)
	rig.aside(maxf(0.0, from - low) - maxf(0.0, high - to))


## The tiles that are not as they were before the first night.
func _work() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var untouched := place.new_game().grid
	var w: int = state.get("width") if "width" in state else Sim.W
	var h: int = state.get("height") if "height" in state else Sim.H
	if untouched.size() == state.grid.size():
		for i in untouched.size():
			if untouched[i] != state.grid[i]:
				@warning_ignore("integer_division")
				out.append(Vector3i(i % w, (i / w) % h, i / (w * h)))
	return out


## What becomes of the player after the last night. It counts as finished from here, whoever looks at it to the end.
func _dawn() -> void:
	view.end_search()
	feel.leave()
	if not view.has_dawn:
		_show()
		_ending()
		return
	phase = "dawn"
	_over_for = 0.0
	_own_view = false
	NightBook.finish(place.id())
	_show()
	view.begin_dawn(false)
	hud.caption.text = ""
	hud.fast.rename("Go on")
	refresh()
	hud.fast.grab_focus(true)
	_save()


func _ending() -> void:
	Progress.together(func() -> void:
		phase = "end"
		_sure_over = false
		_seat_card.call_deferred()
		NightBook.finish(place.id())
		hud.open_card(view.ending_title, view.ending_text, "Choose where to hide next", "Start over from the first night")
		refresh()
		_save())


## The ending goes nowhere before this was answered.
func _ask_over() -> void:
	_sure_over = true
	audio.play("click", -4.0)
	hud.open_card("Start over?", Hud.OVER, "No, go back", "Start over")


func _card_done() -> void:
	audio.play("click", -4.0)
	if phase == "end" and _sure_over:
		_ending()
		return
	if phase == "end":
		_on_places_wanted()
		return
	_leave_front()
	hud.card.visible = false
	rig.standard(layer)
	phase = "build"
	var opening := coach.opening()
	if opening:
		hud.say(opening)
	refresh()


## Whatever begins now, the hideout of this night can be found again.
func _put_aside() -> void:
	_save()
	if kept.has(place.id()) and kept[place.id()].phase != "end":
		NightBook.put_aside(place.id(), kept[place.id()])


func _start_over() -> void:
	_sure_over = false
	Progress.together(func() -> void:
		_put_aside()
		set_paused(false)
		_begin_night(place.new_game())
		_show()
		rig.standard(layer)
		_brief()
		_save())


## The same night in an untouched place, for a hideout that has gone wrong beyond repair.
func _start_fresh() -> void:
	Progress.together(func() -> void:
		_put_aside()
		hud.card.visible = false
		set_paused(false)
		_begin_night(place.fresh_night(state.night))
		phase = "build"
		audio.play("undo")
		_leave_search())


## The whole night again, for when the gap is too short to put things right.
func _start_evening() -> void:
	Progress.together(func() -> void:
		hud.card.visible = false
		set_paused(false)
		_begin_night(evening)
		phase = "build"
		audio.play("undo")
		_leave_search())


## What follows when this patrol is survived: the gap before the next, or the next night. Null after the last night.
func _following() -> GameState:
	if _coming_after != state:
		_coming_after = state
		_coming = place.next_visit(state)
		if _coming == null:
			_coming = place.next_night(state)
	return _coming


## Draws the tiles as they are now, for building or for the search.
func _show() -> void:
	var morning := phase == "dawn" or (phase == "end" and view.has_dawn)
	var open_view := (phase in ["search", "found", "survived"] and not _own_view) or morning
	view.show_state(state, layer, open_view, phase in ["build", "brief", "arriving", "end"] and not morning)
	view.seat_player(state, history.is_empty() or phase == "search")


func set_layer(z: int) -> void:
	z = clampi(z, 0, state.depth - 1)
	if state.depth == 1 or not phase in ["build", "search", "found", "survived"] or hud.pause.visible:
		return
	var searching := phase != "build"
	if z == layer and not (searching and not _own_view):
		return
	layer = z
	_own_view = searching
	_end_stroke()
	_hover = null
	audio.play("layer")
	rig.follow_layer(layer)
	_show()
	refresh()


func reset_view() -> void:
	if phase in ["search", "found", "survived"]:
		_own_view = false
		layer = state.player.z
		rig.guided = true
		_show()
		refresh()
		view.covered = hud.checks.get_global_rect().end.x
		view.guide(0.0, fast)
		if phase != "search":
			view.frame_result()
	else:
		rig.standard(layer)


# --- The search --------------------------------------------------------------------------------------------------

func let_him_come() -> void:
	if phase != "build":
		return
	result = place.run_search(state)
	_outcome = ""
	view.show_check({})
	phase = "arriving"
	_arrive_from = _approach
	_arrive_for = 0.0
	_hover = null
	_end_stroke()
	_save()
	audio.hush(1.0)
	rig.standard(layer)
	feel.arrive(state.visit > 0)
	hud.caption.text = ""
	refresh()


func watch() -> void:
	var again := _outcome != ""
	phase = "search"
	playhead = 0.0
	_said = -1
	_heart_in = 0.0
	_step_in = 0.0
	_own_view = false
	layer = state.player.z
	set_fast(false)
	hud.caption.text = ""
	_checked = -1
	view.end_search()
	view.start_search(result)
	feel.begin(place, state, result, again)
	coach.watching(again)
	rig.guided = true
	audio.hush(1.0)
	_show()
	refresh()
	hud.fast.grab_focus(true)


func set_fast(on: bool) -> void:
	if phase == "dawn": # the same button, for whoever has seen enough
		if _over_for > 0.8:
			view.begin_dawn(true)
			_ending()
		return
	fast = on
	hud.fast.rename("Normal speed" if on else "Fast-forward")


# --- The film: pausing, skipping, going back ---------------------------------------------------------------------

func _connect_film() -> void:
	hud.checks.chosen.connect(_seek_check)
	feel.cinema.wanted.connect(_film_key)


## Lets go of whatever makes the player wait. False when nothing does.
func _hurry() -> bool:
	if phase == "arriving":
		_arrive_for = 99.0
		return true
	if phase == "search" and feel.cinema.held:
		feel.cinema.held = false
		return true
	if phase == "dawn":
		set_fast(true)
		return true
	return phase == "search" and feel.hurry(playhead)


## A check in the list, for someone who has seen how it ends.
func _seek_check(n: int) -> void:
	if result == null or _outcome == "" or not phase in ["search", "found", "survived"] or feel.film == null:
		return
	if n < feel.film.starts.size() and feel.film.starts[n] >= 0:
		_seek(feel.film.starts[n])


func _seek(frame: int) -> void:
	if phase != "search":
		watch()
	view.end_search()
	view.start_search(result)
	rig.guided = true
	playhead = frame
	_said = frame
	_checked = feel.film.check_at(frame)
	hud.caption.text = feel.film.caption_at(frame)
	feel.moved(playhead)
	for i in 4: # he is there at once, not on his way
		view.play(0.25, playhead, "seek", true)
	view.guide(playhead, false)
	rig.snap()


func _film_key(what: String) -> void:
	if phase != "search" or _outcome == "":
		return
	var film := feel.film
	var now := film.check_at(int(playhead))
	match what:
		"hold":
			feel.cinema.held = not feel.cinema.held
		"back":
			var to := 0
			for s in film.starts:
				if s >= 0 and s < playhead - 8.0:
					to = s
			_seek(to)
		"on":
			for n in range(now + 1, film.starts.size()):
				if film.starts[n] > playhead:
					_seek(film.starts[n])
					return
			if film.leaves > playhead:
				_seek(film.leaves)
			else:
				_film_key("end")
		"end":
			feel.cinema.held = false
			playhead = result.frames.size() - 1.0


func _finish() -> void:
	phase = "found" if result.found else "survived"
	_outcome = phase
	_over_for = 0.0
	hud.result_title.text = result.title if result.found else "They did not find you" if view.they else "He did not find you"
	hud.result_hint.text = result.hint if result.found else view.near_words(result)
	if result.found and result.kind == "air":
		var takes := Timetable.minutes(place.night_info(state.night, state.visit), Timetable.longer(place, state))
		if not takes.is_empty():
			hud.result_hint.text = Timetable.lost(int(result.frames[feel.film.caught].minute), Timetable.stays(takes), view.they) + " " \
				+ result.hint.trim_prefix("He stayed longer than your air did. ")
	if result.found:
		hud.onward.text = "Try this night again" if state.visit == 0 else "Try the second patrol again"
	else:
		var next := _following()
		hud.onward.text = "Wait for morning" if next == null else "They are coming back" if next.visit > 0 else "On to the next night"
	audio.play("found" if result.found else "safe")
	feel.finished(result.found)
	if not result.found:
		audio.hush(0.0)
	refresh()
	if rig.guided:
		view.frame_result()
	hud.onward.grab_focus(true)
	Progress.together(func() -> void: # the night, its buttons and its page belong together
		_save()
		coach.finished())


func onward() -> void:
	Progress.together(_onward)


func _onward() -> void:
	if phase == "found":
		var s := night_start
		_begin_night(s)
		phase = "build"
		_leave_search()
	elif phase == "survived":
		var next := _following()
		if next:
			_begin_night(next)
			_brief()
			_leave_search()
		else:
			_dawn()


func _leave_search() -> void:
	_leave_front()
	_own_view = false
	hud.release_focus_now()
	_show()
	rig.standard(layer)
	refresh()
	_save()


func _play(dt: float) -> void:
	var frames := result.frames
	var again := phase == "search" and not fast and feel.film.is_known(playhead)
	var quick := fast or again # what he did last time goes by quickly
	var speed := FAST if fast else Film.KNOWN_SPEED if again else 1.0
	feel.cinema.same_again(again)
	if phase == "search":
		playhead = minf(frames.size() - 1.0, feel.advance(dt, playhead, dt * FPS * speed * view.tempo(playhead), quick))
	var i := int(playhead)
	var a := frames[i]
	for n in range(_said + 1, i + 1):
		if frames[n].caption != "":
			hud.caption.text = frames[n].caption
			if result.found and n > frames.size() - 25 and result.kind in ["smoke", "air"]:
				audio.play("cough")
	if i > _said:
		feel.passed(_said, i, frames, result)
		coach.passed(_said, i)
	_said = maxi(_said, i)
	hud.set_air_left(a.air)

	var near := view.play(0.0 if feel.cinema.held else dt, playhead, phase, quick)
	audio.nearness(near, (view.soldier.global_position.x - view.hider.global_position.x) / 7.0)
	feel.watch(dt, playhead, near, a, phase != "search")
	var check := feel.film.check_at(i)
	if check > _checked:
		_checked = check
	hud.checks.follow(check if phase == "search" else -1, _checked, feel.film.failed() if phase == "found" else -1, phase)
	if phase == "search" and not feel.cinema.held:
		_heart_in -= dt
		if _heart_in <= 0.0:
			audio.play("heart", lerpf(-16.0, 0.0, near))
			feel.beat(near)
			_heart_in = 1.15 - near * 0.55
		_step_in -= dt * speed
		if _step_in <= 0.0 and a.pose in ["walk", "yard", "climb"]:
			var climb: bool = a.pose == "climb"
			audio.play("creak" if climb else "step", lerpf(-14.0, 0.0, near), view.muffled)
			_step_in = 0.65 if climb else 0.43
		if rig.guided:
			view.covered = hud.checks.get_global_rect().end.x
			view.guide(playhead, quick)
			feel.direct(playhead, near, quick)
		if playhead >= frames.size() - 1:
			_finish()


# --- Words -------------------------------------------------------------------------------------------------------

func refresh() -> void:
	var n := place.night_info(state.night, state.visit)
	var building := phase in ["build", "brief", "end"]
	hud.show_minutes(ceili(state.minutes_left))
	hud.minutes_label.text = ("minute" if state.minutes_left == 1.0 else "minutes") + (view.clock_words if state.visit == 0 else " until\nthe next patrol")
	hud.clock.visible = building
	var heat := maxf(0.0, 1.0 - state.minutes_left / (state.minutes_total * 0.4))
	hud.minutes.add_theme_color_override("font_color", GameTheme.MOON.lerp(GameTheme.LANTERN, heat))
	var air := place.air_info(state)
	hud.air_info.visible = building
	hud.air_number.visible = not air.vented
	hud.air_number.text = str(int(air.minutes + 0.001)) if not air.vented else ""
	hud.air_text.text = view.vented_words if air.vented else view.air_words(state, n)
	var takes := Timetable.minutes(n, Timetable.longer(place, state))
	var ends := Timetable.runs_out(takes, air) if building else -1
	if ends >= 0:
		hud.air_text.text = Timetable.short(int(air.minutes + 0.001), ends, Timetable.stays(takes), view.they)
	if hud.air_number.text == "1":
		hud.air_text.text = hud.air_text.text.replace("minutes of air", "minute of air")
	hud.air_number.add_theme_color_override("font_color", GameTheme.LANTERN if ends >= 0 else GameTheme.MOON)
	hud.night_title.text = "Night %d: %s" % [state.night, n.title]
	hud.night_brief.text = n.briefing
	hud.night_brief.visible = building
	hud.pressure.visible = building
	hud.dock_build.visible = building
	var patrols: Array[Dictionary] = []
	for v in place.visit_count(state.night):
		patrols.append(place.night_info(state.night, v))
	hud.checks.show_patrols(patrols, state.visit)
	hud.checks.show_times(takes, ends)
	hud.checks.visible = not phase in ["brief", "dawn", "end"]
	if building or phase == "arriving":
		hud.checks.follow(-1, -1, -1, phase)
	hud.dock_search.visible = phase in ["arriving", "search", "dawn"]
	hud.air_box.visible = hud.air_box.visible and phase == "search"
	hud.fast.visible = phase in ["search", "dawn"]
	hud.alone = phase == "dawn"
	hud.dock_result.visible = phase in ["found", "survived"]
	var fresh := state.night > 1 and place.fresh_night(state.night) != null
	hud.fresh.text = view.fresh_words
	hud.fresh.visible = fresh and phase == "found" and state.visit == 0
	var again := state.visit > 0 and evening.visit == 0 and not phase in ["dawn", "end"]
	hud.evening.visible = again and phase == "found"
	hud.pause_evening.visible = again
	hud.pause_other.visible = phase in ["brief", "build", "found"] and NightBook.others(place.id(), state.night) > 0
	hud.pause_fresh.text = view.fresh_words
	hud.pause_fresh.visible = fresh and not phase in ["dawn", "end"]
	hud.undo.disabled = history.is_empty()
	hud.restart.disabled = _untouched()
	hud.restart.text = "Restart night" if state.visit == 0 else "Undo everything"
	hud.layers.visible = not phase in ["brief", "dawn", "end"] and state.depth > 1
	hud.picker.layer = -1 if phase in ["search", "found", "survived"] and not _own_view else layer
	hud.go_in.disabled = layer >= state.depth - 1 and hud.picker.layer >= 0
	hud.go_out.disabled = layer <= 0 and hud.picker.layer >= 0
	hud.picker.well_layer = state.well.y
	hud.picker.you = state.player.z
	hud.picker.depth = state.depth
	hud.layer_name.text = "All layers" if phase in ["search", "found", "survived"] and not _own_view else "Layer %d of %d" % [layer + 1, state.depth]
	for c: CanvasItem in hud.layers.get_children(): # the row itself fades with the rest of the hud
		c.modulate.a = 0.4 if building and layer == state.player.z and coach.first_ever() else 1.0
	if not building:
		hud.hush()
	for b in hud.tools:
		b.set_pressed_no_signal(b.job == job)
		b.short_of_time = price(b.job) > state.minutes_left
		b.spoil = state.spoil
		b.quiet = coach.is_quiet(b.job)
		b.tooltip_text = view.job_hint(b.job) if not Touch.on else ""
		b.queue_redraw()


func _point(dt: float) -> void:
	if phase != "build":
		view.hover(job, null, false)
		feel.hovering(job, null)
		hud.show_tip("", true, Rect2())
		return
	if _done != null and _hover != _done:
		_done = null
	var p: Variant = _hover
	var c := {}
	if p != null:
		c = place.check(state, job, p)
		if _done != null and not c.ok:
			p = null
	view.hover(job, p if _at_once < 0 else null, p != null and bool(c.ok))
	feel.hovering(job, p if _at_once < 0 and p != null and c.ok else null)
	if p == null or _at_once >= 0:
		_tip_time = 0.0
		hud.show_tip("", true, Rect2())
	else:
		_tip_time += dt
		var name_ := view.job_name(job, p, hud.job_name(job))
		var there := Foretell.there(place, state, p) if not c.ok else ""
		hud.show_tip(name_ + (", %d min" % c.cost if c.cost else ", free") + _air_change(p) if c.ok else view.refusal(job, p, str(c.reason)) + ("\n" + there if there else ""), c.ok, view.tile_rect(p))
	# the clock, and where the hovered job would put him
	if _at_once >= 0:
		c = place.check(state, _at_once, Vector3i.ZERO)
	var ghost := -1.0
	if not c.is_empty() and c.ok and c.cost > 0:
		ghost = 1.0 - (state.minutes_left - c.cost) / state.minutes_total
	view.set_clock(_approach, ghost, true)


## What the job at this tile would do to the minutes of air, when it does anything.
func _air_change(p: Vector3i) -> String:
	var ask := [state, job, p]
	if ask != _air_asked:
		_air_asked = ask
		_air_told = ""
		var next := place.apply(state, job, p)
		if next:
			var now := place.air_info(state)
			var then := place.air_info(next)
			if now.has("lean"): # no air is counted here, Foretell says what changes
				pass
			elif now.vented != then.vented:
				_air_told = "\nLets air in" if then.vented else "\nShuts the air out"
			elif not now.vented and absi(int(then.minutes + 0.001) - int(now.minutes + 0.001)) >= 1:
				_air_told = "\n" + Timetable.change(int(now.minutes + 0.001), int(then.minutes + 0.001),
					Timetable.stays(Timetable.minutes(place.night_info(next.night, next.visit), Timetable.longer(place, next))), view.they)
			var warning := Foretell.words(place, state, next, job, p)
			if warning != "":
				_air_told += "\n" + warning
	return _air_told


# --- Input -------------------------------------------------------------------------------------------------------

func _try_tile(p: Vector3i, first: bool, n: int = 0) -> void:
	if not place.check(state, job, p).ok:
		if first:
			audio.play("no")
			feel.refused()
		return
	if not _struck: # one stroke is one undo
		_remember()
		_struck = true
	_perform(job, p, n)
	_done = p


## With Shift in the hay: pull, crawl in, and stuff the way shut behind you. Each is a job like any other, and all of it is one
## undo.
func _crawl(p: Vector3i, first: bool, n: int = 0) -> void:
	var steps := HayCrawl.steps(place, state, p)
	if steps.is_empty():
		_try_tile(p, first, n)
		return
	var was := _many
	if not _struck:
		_remember()
		_struck = true
	_many = true
	for s in steps:
		_perform(s[0], s[1], n)
	_many = was
	if not _many:
		_show()
		refresh()
	_done = p


func _end_stroke() -> void:
	_stroke = false
	_struck = false


func _follow_mouse(mouse: Vector2, crawl: bool) -> void:
	var p: Variant = view.tile_under(mouse, layer)
	_hover = p
	_keys_hover = false
	if _stroke and p != null and p != _last_tile:
		# fill in the tiles a fast drag skipped, one side step at a time so that a tunnel stays connected
		var to: Vector3i = p
		var at := _last_tile
		var n := 0
		var was := state
		_many = true
		while at != to:
			if absi(to.x - at.x) >= absi(to.y - at.y):
				at.x += signi(to.x - at.x)
			else:
				at.y += signi(to.y - at.y)
			if crawl and HayCrawl.can(place, job):
				_crawl(at, false, n)
			else:
				_try_tile(at, false, n)
			n += 1
		_many = false
		_last_tile = to
		if state != was:
			_show()
			refresh()


func _unhandled_input(e: InputEvent) -> void:
	if hud.covered():
		return
	if hand and hand.takes(e):
		return
	if e is InputEventMouseButton:
		_mouse_button(e)
	elif e is InputEventMouseMotion:
		var m := e as InputEventMouseMotion
		if _drag == MOUSE_BUTTON_RIGHT:
			rig.turn(m.relative * 0.0048)
		elif _drag == MOUSE_BUTTON_MIDDLE:
			rig.slide(m.relative)
		elif phase == "build":
			_follow_mouse(m.position, m.shift_pressed)
	elif e is InputEventMagnifyGesture:
		rig.zoom(1.0 / clampf((e as InputEventMagnifyGesture).factor, 0.5, 2.0), (e as InputEventMagnifyGesture).position)
	elif e is InputEventPanGesture:
		var g := e as InputEventPanGesture
		if _modified(g):
			_swipe += g.delta.y + g.delta.x
			if absf(_swipe) > 3.0:
				set_layer(layer + (1 if _swipe < 0.0 else -1))
				_swipe = 0.0
		else:
			rig.turn(Vector2(-g.delta.x, g.delta.y) * 0.028)


static func _modified(e: InputEventWithModifiers) -> bool:
	return e.alt_pressed or e.shift_pressed or e.is_command_or_control_pressed() or e.ctrl_pressed


func _mouse_button(b: InputEventMouseButton) -> void:
	match b.button_index:
		MOUSE_BUTTON_LEFT:
			if not b.pressed:
				_end_stroke()
			elif phase != "build":
				_hurry()
			else:
				hud.release_focus_now()
				var p: Variant = view.tile_under(b.position, layer)
				if p == null:
					return
				_stroke = true
				_struck = false
				_last_tile = p
				_hover = p
				if b.shift_pressed and HayCrawl.can(place, job):
					_crawl(p, true)
				else:
					_try_tile(p, true)
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if b.pressed and _drag == 0:
				_drag = b.button_index
				_end_stroke()
			elif not b.pressed and _drag == b.button_index:
				_drag = 0
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
			if not b.pressed:
				return
			var up := b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_LEFT
			if _modified(b): # some systems turn a wheel with shift into a sideways one
				_swipe += (1.0 if up else -1.0) * maxf(0.05, b.factor) # a touchpad sends many small steps, and a pinch comes in as Ctrl and a wheel
				if absf(_swipe) > 0.99:
					set_layer(layer + (1 if _swipe > 0.0 else -1))
					_swipe = 0.0
			elif b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				rig.zoom(pow(0.9 if up else 1.0 / 0.9, maxf(0.2, b.factor)), b.position)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not (e as InputEventMouseButton).pressed:
		# a release over the interface still ends a stroke or a turn
		if (e as InputEventMouseButton).button_index == _drag:
			_drag = 0
		if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_end_stroke()
			if phase == "build" and not hud.covered():
				hud.release_focus_now.call_deferred()
	var k := e as InputEventKey
	if k == null or not k.pressed:
		return
	if phase == "build":
		hud.arrows_back(k)
	if KeyPlaces.fullscreen(k):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif not k.echo and k.keycode == KEY_ESCAPE:
		if hud.journal.visible:
			coach.screen.close()
		elif not front.visible:
			set_paused(not hud.pause.visible)
		get_viewport().set_input_as_handled()
	elif phase in ["arriving", "search", "dawn"] and not hud.covered() and _film_input(k):
		get_viewport().set_input_as_handled()
	elif KeyPlaces.undo(k) and not hud.covered():
		undo()
		get_viewport().set_input_as_handled()


## Keys that belong to the film. Space goes on to the button that has the focus when there is nothing to hurry.
func _film_input(k: InputEventKey) -> bool:
	if k.echo or k.meta_pressed or k.ctrl_pressed or k.alt_pressed:
		return false
	if k.keycode == KEY_SPACE:
		return _hurry()
	if k.keycode == KEY_F and phase in ["search", "dawn"]:
		set_fast(not fast)
		return true
	var film_keys: Dictionary[int, String] = {KEY_LEFT: "back", KEY_RIGHT: "on", KEY_P: "hold", KEY_END: "end"}
	if _outcome != "" and phase == "search" and film_keys.has(k.keycode):
		_film_key(film_keys[k.keycode])
		return true
	return false


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if not k.pressed or hud.covered() or k.meta_pressed or k.ctrl_pressed or k.alt_pressed:
		return
	var code := KeyPlaces.of(k)
	if code == KEY_TAB and hud.tab_in():
		get_viewport().set_input_as_handled()
		return
	match code:
		KEY_E:
			set_layer(layer + 1)
		KEY_Q:
			set_layer(layer - 1)
		KEY_V:
			reset_view()
	if phase != "build":
		return
	var n := code - KEY_1
	if n >= 0 and n < hud.tools.size() and not k.echo:
		choose(hud.tools[n].job)
		return
	var step: Dictionary[int, Vector3i] = {KEY_LEFT: Vector3i(-1, 0, 0), KEY_RIGHT: Vector3i(1, 0, 0), KEY_UP: Vector3i(0, -1, 0), KEY_DOWN: Vector3i(0, 1, 0)}
	if step.has(code):
		var from: Vector3i = _hover if _hover != null else Vector3i(state.player.x, state.player.y, layer)
		var to := from + step[code]
		if state.inside(to) and view.can_point(to):
			from = to
		_hover = from
		_keys_hover = true
		get_viewport().set_input_as_handled()
	elif (code == KEY_ENTER or code == KEY_SPACE) and _hover != null and not k.echo:
		_struck = false
		if k.shift_pressed and HayCrawl.can(place, job):
			_crawl(_hover, true)
		else:
			_try_tile(_hover, true)
		_struck = false
		get_viewport().set_input_as_handled()


# --- The app -----------------------------------------------------------------------------------------------------

func _on_pressure(on: bool) -> void:
	pressure = on
	_tick = 0.0
	_zero_for = 0.0
	hud.pressure.set_pressed_no_signal(on)
	hud.pressure.queue_redraw()
	if phase == "build" and not hud.covered():
		hud.say("The clock runs while you think. A minute every four seconds." if on else "The clock waits for you again.")


func _on_setting(key: String) -> void:
	if key == "sound":
		audio.set_on(bool(Settings.get_value("sound")))
	elif key == "pressure":
		_on_pressure(bool(Settings.get_value("pressure")))


func _toggle_fullscreen() -> void:
	Settings.put("fullscreen", DisplayServer.window_get_mode() < DisplayServer.WINDOW_MODE_FULLSCREEN)
	SettingsPanel.apply_fullscreen()


func set_paused(on: bool) -> void:
	if on == hud.pause.visible:
		return
	hud.open_pause(on)
	audio.cue("menu_open" if on else "menu_close")
	_end_stroke()
	_drag = 0
	if not on:
		if hud.card.visible:
			hud.card_go.grab_focus(true)
		else:
			_focus_back()


func quit() -> void:
	if not Shutters.leave(get_tree()):
		return
	_save()
	Settings.write()
	process_mode = PROCESS_MODE_DISABLED # or the search goes on and makes new sounds
	audio.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state:
		quit()
	elif Touch.on and state and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_put_down()


## A call comes in, or somebody goes to another app: it may be the last that is heard of this one. Nothing goes on without them.
func _put_down() -> void:
	if hand:
		hand.let_go()
	if not front.visible:
		_save()
		if (phase in ["arriving", "search", "dawn"] or (phase == "build" and pressure)) and not hud.covered():
			set_paused(true)
	Settings.write()


func _save_soon() -> void:
	_save_in = 0.8


func _save() -> void:
	_save_in = -1.0
	if state == null or (kept.is_empty() and state.night == 1 and state.visit == 0 and _untouched()):
		return # nothing was played yet
	var now := state
	var start := night_start
	var how := _outcome if phase == "search" and _outcome else phase # what happened stays so while it is shown again
	if how == "found": # caught is caught, also after quitting
		now = night_start
	elif how == "survived" and _following():
		now = _following()
		start = now
	var done := how in ["dawn", "end"] or (how == "survived" and _following() == null)
	kept[place.id()] = {"now": now, "start": start, "evening": evening if start.visit > 0 else start, "phase": "end" if done else "build"}
	Progress.save(place.id(), kept, Settings.all())


func _process(dt: float) -> void:
	dt = minf(dt, 0.25)
	Touch.keep_awake(phase in ["arriving", "search", "dawn"] and not hud.covered())
	if _save_in > 0.0:
		_save_in -= dt
		if _save_in <= 0.0:
			_save()
	if not front.visible:
		audio.follow(phase if phase != "dawn" else "end", place.id(), state.night, state.minutes_left / state.minutes_total)
	if hud.halted() or front.visible:
		return
	match phase:
		"build":
			_run_clock(dt)
			var left := maxf(0.0, state.minutes_left - (_tick / PRESSURE_SECONDS if pressure else 0.0))
			_approach += (1.0 - left / state.minutes_total - _approach) * (1.0 - exp(-dt / 0.16))
			feel.building(dt, left / state.minutes_total, pressure)
		"arriving":
			_arrive_for += dt
			var k := minf(1.0, _arrive_for / (0.5 + Film.ARRIVING + 1.1 * (1.0 - _arrive_from)))
			_approach = lerpf(_arrive_from, 1.0, k * k * (3.0 - 2.0 * k))
			if k >= 1.0:
				watch()
		"found", "survived", "dawn":
			_over_for += dt
	if phase in ["search", "found", "survived"]:
		_play(dt)
		if phase == "survived": # he goes back the way he came
			view.set_clock(1.0 - smoothstep(0.0, 7.0, _over_for), -1.0, true)
			if _following() == null or _following().visit == 0:
				view.first_light(smoothstep(1.5, 10.0, _over_for))
		else:
			view.set_clock(1.0, -1.0, false)
	elif phase in ["dawn", "end"] and view.has_dawn: # nobody is on the road any more
		view.set_clock(0.0, -1.0, false)
		if view.dawn(dt) and phase == "dawn":
			_ending()
	else:
		view.set_clock(_approach, -1.0, true)
		view.idle(dt)
	_point(dt)


func _run_clock(dt: float) -> void:
	if not pressure:
		return
	_tick += dt
	while _tick >= PRESSURE_SECONDS and state.minutes_left > 0.0:
		_tick -= PRESSURE_SECONDS
		var before := state.minutes_left
		state = place.spend_minutes(state, 1.0)
		spent += before - state.minutes_left
		refresh()
	if state.minutes_left > 0.0:
		_zero_for = 0.0
	else:
		_tick = 0.0
		_zero_for += dt
		if _zero_for > 1.2:
			let_him_come()
