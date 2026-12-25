class_name FarmHouse
extends Node
## Runs the farmhouse: a card, the evening, the visit, how it ended, the morning after. The rules are in FarmPlace and Visit, the picture
## in FarmRoom, FarmPeople and FarmLens, the sound in FarmSounds, the words in FarmHud and FarmTalk.

const ID := "farmhouse"

static var known: Dictionary = {} ## His lines that were heard already: he says them faster. For as long as the game runs.
static var kept: FarmState ## The room as it was left, when somebody comes back in the same session.

var phase: StringName = &"card" ## card, build, visit, result, dawn
var state: FarmState
var history: Array[FarmState] = []
var job := 0
var visit: Visit
var tries := 0

var room: FarmRoom
var people: FarmPeople
var lens: FarmLens
var sounds: FarmSounds
var audio: GameAudio
var hud: FarmHud

var _at := 7 ## The board that the keyboard points at.
var _who := 0
var _hover := -1
var _breath := false
var _mouse_breath := false
var _aims := false ## A finger is on the picture and has not chosen one of the three.
var _pick := 0
var _over_for := 0.0
var _says := ""
var _mouse_was := Vector2.INF ## Only a mouse that moves takes the aim from the keys.
var _ear := -1 ## The board from which he is shown to listen, or -1.
var _lesson := FarmLessons.new()


func _enter_tree() -> void:
	Graphics.sharp_lamp(true)


func _exit_tree() -> void:
	Graphics.sharp_lamp(false)


func _ready() -> void:
	Progress.start()
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(1024, 640) if not Touch.on else Vector2i(Touch.shape() * 0.5)
	get_window().size_changed.connect(_fit_pixels)
	Touch.settle(get_window())
	audio = GameAudio.new()
	add_child(audio)
	state = kept if kept else FarmPlace.new_game()
	room = FarmRoom.new()
	add_child(room)
	room.build(state)
	people = FarmPeople.new()
	add_child(people)
	people.open(room)
	lens = FarmLens.new()
	add_child(lens)
	lens.board = 1.0
	lens.hollow = FarmRoom.DEEP
	lens.ceiling = FarmRoom.TALL
	lens.stands = 1.75 * 1.9
	lens.sits = 1.22 * 1.9
	lens.also = []
	lens.key = people.officer.key
	lens.rest()
	lens.snap()
	sounds = FarmSounds.new()
	add_child(sounds)
	people.cued.connect(func(id: StringName, _where: Vector3) -> void: sounds.cue(String(id).trim_prefix("farm_")))
	lens.cut.connect(func() -> void: sounds.cue("shift")) # only cloth: the light has a sound, but not in that silence
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = FarmHud.new()
	canvas.add_child(hud)
	if Touch.on:
		hud.touch.breath.connect(func(on: bool) -> void: _mouse_breath = on and phase == &"visit" and not hud.covered())
	hud.marks.where = func(i: int) -> Vector2: return lens.on_screen(room.spot(StringName("folk_%d" % i)) + Vector3(0, 0.62, 0)) * hud.size
	hud.marks.him = func() -> Vector2: return lens.on_screen(room.on_board(visit.officer.board) + Vector3(0, 2.8, 0)) * hud.size
	_connect()
	_fit_pixels()
	audio.set_on(bool(Settings.get_value("sound")))
	SettingsPanel.apply_fullscreen()
	Settings.bus.changed.connect(_on_setting)
	_open_evening()


func _connect() -> void:
	hud.job_picked.connect(choose)
	hud.undo_pressed.connect(undo)
	hud.restart_pressed.connect(restart)
	hud.come_pressed.connect(begin_visit)
	hud.line_pointed.connect(point)
	hud.answer_pointed.connect(func(i: int) -> void: _pick = i)
	hud.answer_picked.connect(answer)
	hud.go_pressed.connect(_on_go)
	hud.other_pressed.connect(_on_other)
	hud.menu_pressed.connect(set_paused.bind(true))
	hud.pause_closed.connect(set_paused.bind(false))
	hud.again_pressed.connect(func() -> void:
		set_paused(false)
		begin_visit() if phase in [&"visit", &"result"] else _begin_build())
	hud.places_pressed.connect(leave)


func _calm() -> bool:
	return bool(Settings.get_value("calm"))


func _on_setting(key: String) -> void:
	if key == "calm" and visit:
		visit.calm = _calm()


func _fit_pixels() -> void:
	if is_inside_tree():
		Graphics.fit()
		Touch.fit(get_window())


# --- The evening -----------------------------------------------------------------------------------------------------------

func _open_evening() -> void:
	Graphics.unseen()
	phase = &"card"
	hud.build.visible = false
	hud.talk.visible = false
	lens.rest()
	sounds.evening()
	hud.open_card(FarmTalk.all().evening[0], FarmTalk.all().evening[1], "Get to work")


func _begin_build() -> void:
	phase = &"build"
	visit = null
	hud.card.visible = false
	hud.dim(0.0)
	_as_evening()
	room.show_state(state)
	lens.rest()
	sounds.evening()
	refresh()
	hud.jobs[job].grab_focus(true)


func choose(index: int) -> void:
	if phase != &"build":
		return
	job = index
	_says = ""
	audio.play("click", -8.0)
	refresh()


## What the job in hand would be done to, with the board under the mouse or the one the keyboard is at.
func aim() -> Variant:
	var b := _hover if _hover >= 0 else _at
	match FarmPlace.jobs()[job].job:
		FarmPlace.Job.NAIL:
			return b
		FarmPlace.Job.RUG:
			return clampi(b - 1, 1, FarmState.BOARDS - FarmPlace.RUG_WIDE)
		FarmPlace.Job.TABLE:
			return clampi(b - 1, FarmPlace.TABLE_FROM, FarmPlace.TABLE_TO)
		FarmPlace.Job.TIDY:
			var best := &""
			for c in state.clues:
				if best == &"" or absi(state.clue_at(c) - b) < absi(state.clue_at(best) - b):
					best = c
			return best
		FarmPlace.Job.BLANKET:
			return _nearest(b) if _hover >= 0 else _who
	return Vector2i(_who, clampi(b, FarmState.HOLLOW.x, FarmState.HOLLOW.y - 1))


## The boards that this job would change, or under which somebody lies.
func _aimed(what: int, at: Variant) -> Array:
	match what:
		FarmPlace.Job.RUG:
			return range(at, at + FarmPlace.RUG_WIDE)
		FarmPlace.Job.TABLE:
			return range(at, at + 3)
		FarmPlace.Job.TIDY:
			return [state.clue_at(at)] if state.clues.has(at) else []
		FarmPlace.Job.BLANKET:
			return [state.folk[at], state.folk[at] + 1]
		FarmPlace.Job.MOVE:
			var from: int = at.y if _hover >= 0 and FarmPlace.check(state, what, at).ok else state.folk[_who]
			return [from, from + 1]
	return [at]


func _nearest(board: int) -> int:
	var best := 0
	for i in state.folk.size():
		if state.far(i, board) < state.far(best, board):
			best = i
	return best


func work(at: Variant) -> void:
	if phase != &"build":
		return
	var j: int = FarmPlace.jobs()[job].job
	var c := FarmPlace.check(state, j, at)
	if not c.ok:
		_says = c.reason
		audio.play("no")
		refresh()
		return
	history.append(state)
	state = FarmPlace.apply(state, j, at)
	_says = ""
	sounds.job("sawdust" if str(at) == "sawdust" else String(FarmPlace.jobs()[job].id), at if at is int else at.y if at is Vector2i else state.clue_at(at) if history[-1].clues.has(at) else 7)
	room.show_state(state)
	refresh()


func undo() -> void:
	if phase == &"build" and not history.is_empty():
		state = history.pop_back()
		audio.play("undo")
		room.show_state(state)
		refresh()


func restart() -> void:
	if phase == &"build" and not history.is_empty():
		history.append(state) # undo brings the work back
		state = FarmPlace.new_game()
		room.show_state(state)
		audio.play("undo")
		refresh()


func point(index: int) -> void:
	if phase == &"build":
		room.point(FarmPlace.plan(state)[index] if index >= 0 else {})
		if index >= 0:
			FarmLessons.pointed()
			hud.tell(FarmTalk.of("shows", FarmPlace.plan(state)[index].id))
		else:
			refresh()


func refresh() -> void:
	if phase != &"build":
		return
	var j := FarmPlace.jobs()[job]
	var at: Variant = aim()
	var c := FarmPlace.check(state, j.job, at)
	var what := ""
	match j.job:
		FarmPlace.Job.TIDY:
			what = FarmTalk.of("clues", at) + ". " if at != &"" else ""
		FarmPlace.Job.BLANKET:
			what = FarmTalk.of("folk", FarmPlace.FOLK[at].id) + ". "
		FarmPlace.Job.MOVE:
			what = FarmTalk.of("folk", FarmPlace.FOLK[_who].id) + ". "
		_:
			what = "Board %d. " % (at + 1)
	var tells: String = _says if _says else what + (FarmTalk.all().jobs[String(j.id)][1] if c.ok else c.reason)
	room.show_aim(_aimed(j.job, at), j.job in [FarmPlace.Job.BLANKET, FarmPlace.Job.MOVE], c.ok or j.job == FarmPlace.Job.MOVE)
	hud.show_build(state, job, tells, not history.is_empty(), FarmLessons.preparing().get("words", ""))


# --- The visit --------------------------------------------------------------------------------------------------------------

func begin_visit() -> void:
	if hud.covered() and phase == &"build":
		return
	kept = state
	phase = &"visit"
	tries += 1
	_breath = false
	_mouse_breath = false
	_over_for = 0.0
	hud.card.visible = false
	hud.dim(0.0)
	room.point({})
	visit = Visit.new(state, tries)
	visit.calm = _calm()
	visit.known = known.duplicate()
	visit.times = FarmTalk.time_of
	visit.reads = FarmTalk.reading
	visit.spoke.connect(func(id: StringName) -> void: known[id] = true)
	visit.noted.connect(func(_n: Dictionary) -> void: hud.show_notes(visit))
	visit.ended.connect(_on_ended)
	_lesson = FarmLessons.new()
	visit.heard.connect(func(kind: StringName, _board: int, _loud: float) -> void: _lesson.happened(kind, visit.cover >= Visit.COVERS))
	room.show_state(state)
	_as_evening()
	lens.begin(visit)
	lens.leave_room(hud.size, _notebook())
	lens.snap()
	sounds.begin(visit, FarmPlace.CREAKING)
	hud.begin_talk(visit)
	hud.get_viewport().gui_release_focus()


func answer(index: int) -> void:
	if phase == &"visit" and not hud.covered() and not visit.answers.is_empty() and index <= visit.answers.size():
		audio.play("click", -8.0)
		if index == visit.answers.size(): # the last card is always to say nothing
			visit.say_nothing()
		else:
			visit.answer(index)
		_pick = 0


func _on_ended(how: StringName) -> void:
	phase = &"result"
	_over_for = 0.0
	Progress.change(func(f: ConfigFile) -> void:
		var best: String = f.get_value(ID, "best", "")
		if best != "clean" and how != &"found":
			f.set_value(ID, "best", String(how)))
	if how != &"found":
		Journal.add({"place": ID, "night": 1, "text": FarmTalk.page(how, visit.glass, tries, FarmTalk.key_of(visit.log_, visit.key)), "left": int(state.minutes_left), "medals": 0})


func _open_result() -> void:
	var e := FarmTalk.ending(visit.over, visit.glass)
	var words: String = e[1]
	var told: Array[String] = []
	for n in visit.notes: # what did it, in the order in which he wrote it down, and each reason once
		var why := FarmTalk.why(n)
		if not told.has(why):
			told.append(why)
			words += "\n\n" + why
	hud.talk.visible = false
	if visit.over == &"found":
		hud.open_card(e[0], words, "Back to the evening", "The same visit again", true)
	else:
		hud.open_card(e[0], words, "Lift the board", "Back to the evening", true)


func _on_go() -> void:
	match phase:
		&"card":
			_begin_build()
		&"result":
			if visit.over == &"found":
				_begin_build()
			else:
				phase = &"dawn"
				_over_for = 0.0
				lens.rest()
				sounds.dawn()
				var words := FarmTalk.morning(visit.over)
				hud.open_card(words[0], words[1], "Where to hide", "The evening once more", true)
		&"dawn":
			leave()


func _on_other() -> void:
	if phase == &"result" and visit.over == &"found":
		begin_visit()
	else:
		_begin_build()


func leave() -> void:
	kept = state
	audio.play("click", -4.0)
	Shutters.through(self, func() -> void:
		sounds.stop()
		SceneSwap.swap(self, "res://scenes/main.tscn"))


func quit() -> void:
	if not Shutters.leave(get_tree()):
		return
	Settings.write()
	process_mode = PROCESS_MODE_DISABLED
	sounds.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and hud:
		quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_breath = false # the key comes up elsewhere
		_mouse_breath = false
		if Touch.on and hud and what == NOTIFICATION_APPLICATION_FOCUS_OUT:
			_put_down()
	elif what == NOTIFICATION_APPLICATION_PAUSED and hud:
		_put_down()
	elif what == NOTIFICATION_EXIT_TREE and Settings.bus.changed.is_connected(_on_setting):
		Settings.bus.changed.disconnect(_on_setting)


## A call, or another app: the visit waits.
func _put_down() -> void:
	kept = state
	Settings.write()
	if phase == &"visit" and not hud.covered():
		set_paused(true)


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	Touch.keep_awake(phase == &"visit" and not hud.pause.visible)
	if not hud.pause.visible and not hud.settings.visible:
		match phase:
			&"visit":
				var by := dt * lens.pace
				visit.step(by, _breath or _mouse_breath)
				if phase == &"visit":
					hud.refresh_talk(visit, _pick, by)
					hud.teach(_lesson.visiting(by, visit.listening != &"", visit.folk.reduce(func(most: float, f: Dictionary) -> float: return maxf(most, f.cough), 0.0),
						visit.holding, visit.hold, "Space").get("words", ""))
			&"result":
				_over_for += dt
				if visit.over == &"found":
					hud.dim(smoothstep(0.4, 1.8, _over_for) * 0.92)
				if _over_for > 2.0 and not hud.card.visible:
					_open_result()
			&"build":
				var mouse := get_viewport().get_mouse_position()
				var b := _hover if mouse == _mouse_was or Touch.on else room.board_at(mouse) if get_viewport().gui_get_hovered_control() == null else -1
				_mouse_was = mouse
				if b != _hover:
					_hover = b
					_says = ""
					refresh()
		_show(dt)


## The picture and the sound of this moment.
func _show(dt: float) -> void:
	match phase:
		&"visit", &"result":
			people.play(visit, dt * lens.pace)
			lens.leave_room(hud.size, _notebook())
			lens.watch(visit, dt)
			room.watch(visit, dt * lens.pace)
			room.kettle_boils = move_toward(room.kettle_boils, 1.0 if visit.kettle else 0.4, dt * 0.4)
			room.still = 0.0 if visit.clock_runs else 1.0
			room.key = visit.key
			var ear := roundi(visit.officer.board) if visit.listening != &"" and visit.reach < FarmState.BOARDS and phase == &"visit" else -1
			if ear != _ear:
				_ear = ear
				room.show_ear(ear, visit.reach)
			_lit(1.0 if visit.beat in [&"turn", &"table"] else float(visit.officer.mood) * 0.5)
			sounds.below = clampf(inverse_lerp(1.6, -0.5, lens.camera.position.y), 0.0, 1.0)
			sounds.ear = visit.officer.board
		&"dawn":
			_over_for += dt
			room.wake(_over_for)
			people.morning(state, _over_for, dt)
			lens.beside(minf(0.42, hud.card.get_rect().end.x / hud.size.x))
			lens.idle(dt)
		_:
			people.idle(state, dt)
			lens.idle(dt)


func _notebook() -> Rect2:
	return hud.notebook.get_rect() if hud.notebook.visible else Rect2()


func _lit(cold: float) -> void:
	room.cold = lerpf(room.cold, cold, 0.03) if cold > 0.0 else 0.0


## Not in _lit: a man without any doubts is no reason for the clock to start again.
func _as_evening() -> void:
	_lit(0.0)
	room.still = 0.0
	room.kettle_boils = 0.4
	room.key = &"his"
	room.evening()


# --- Keys and mouse ------------------------------------------------------------------------------------------------------------

func set_paused(on: bool) -> void:
	if on == hud.pause.visible:
		return
	hud.pause.visible = on
	_breath = false
	audio.cue("menu_open" if on else "menu_close")
	if not on and phase == &"visit":
		hud.get_viewport().gui_release_focus()


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null:
		return
	if KeyPlaces.fullscreen(k):
		Settings.put("fullscreen", DisplayServer.window_get_mode() < DisplayServer.WINDOW_MODE_FULLSCREEN)
		SettingsPanel.apply_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_ESCAPE and k.pressed and not k.echo and not hud.settings.visible:
		set_paused(not hud.pause.visible)
		get_viewport().set_input_as_handled()
		return
	if phase == &"visit" and k.keycode == KEY_SPACE and not (k.pressed and hud.covered()):
		_breath = k.pressed
		get_viewport().set_input_as_handled()
		return
	if not k.pressed or hud.covered():
		return
	if phase == &"visit":
		_visit_key(k)
	elif phase == &"build":
		_build_key(k)


func _visit_key(k: InputEventKey) -> void:
	var n := visit.answers.size()
	if n == 0 or k.echo:
		return
	var key := KeyPlaces.of(k)
	if key >= KEY_1 and key <= KEY_1 + n:
		answer(key - KEY_1)
	elif key == KEY_LEFT or key == KEY_RIGHT:
		_pick = posmod(_pick + (1 if key == KEY_RIGHT else -1), n + 1)
	elif key == KEY_ENTER:
		answer(_pick)
	else:
		return
	get_viewport().set_input_as_handled()


## Numbers take a job, left and right point at a board, up and down at one of the three, Enter does it. Tab goes round the rest.
func _build_key(k: InputEventKey) -> void:
	var key := KeyPlaces.of(k)
	var on_list := hud.lines.any(func(b: Button) -> bool: return b.has_focus())
	if KeyPlaces.undo(k):
		undo()
	elif key >= KEY_1 and key < KEY_1 + hud.jobs.size() and not k.echo:
		choose(key - KEY_1)
		hud.jobs[job].grab_focus(true)
	elif on_list:
		return
	elif key == KEY_LEFT or key == KEY_RIGHT:
		var by := 1 if key == KEY_RIGHT else -1
		_hover = -1
		_says = ""
		if FarmPlace.jobs()[job].job == FarmPlace.Job.MOVE:
			var to := state.folk[_who] + by
			while to >= FarmState.HOLLOW.x and to < FarmState.HOLLOW.y and not FarmPlace.check(state, FarmPlace.Job.MOVE, Vector2i(_who, to)).ok:
				to += by
			if to >= FarmState.HOLLOW.x and to < FarmState.HOLLOW.y:
				work(Vector2i(_who, to))
		else:
			_at = clampi(_at + by, 0, FarmState.BOARDS - 1)
		refresh()
	elif key == KEY_UP or key == KEY_DOWN:
		_who = posmod(_who + (1 if key == KEY_DOWN else -1), state.folk.size())
		_says = ""
		refresh()
	elif key == KEY_ENTER or key == KEY_SPACE:
		if not hud.jobs.any(func(b: Button) -> bool: return b.has_focus()) and get_viewport().gui_get_focus_owner():
			return # Undo, or the door
		if FarmPlace.jobs()[job].job != FarmPlace.Job.MOVE and not k.echo:
			work(aim())
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if Touch.on and e is InputEventMouseMotion and _aims and phase == &"build":
		_point_at((e as InputEventMouseMotion).position)
		return
	var b := e as InputEventMouseButton
	if b == null or b.button_index != MOUSE_BUTTON_LEFT or hud.covered():
		return
	if Touch.on and b.pressed and hud.touch.over(b.position): # a line of his list passes on what it gets
		return
	if phase == &"visit":
		_mouse_breath = b.pressed
	elif phase == &"build" and Touch.on:
		_finger(b)
	elif phase == &"build" and b.pressed and _hover >= 0:
		if FarmPlace.jobs()[job].job == FarmPlace.Job.MOVE:
			var who := room.folk_at(get_viewport().get_mouse_position())
			if who >= 0: # first who, then where
				_who = who
				refresh()
				return
		work(aim())


## The finger points while it is down, and does the job when it is lifted. Somebody under the floor is chosen by touching them.
func _finger(b: InputEventMouseButton) -> void:
	if b.pressed:
		hud.touch.unpin()
		_aims = true
		if FarmPlace.jobs()[job].job == FarmPlace.Job.MOVE:
			var who := room.folk_at(b.position)
			if who >= 0:
				_who = who
				_aims = false
				refresh()
		if _aims:
			_point_at(b.position)
		return
	var at := room.board_at(b.position)
	if _aims and at >= 0:
		_hover = at
		work(aim())
	_aims = false


## What the finger points at stays marked when it is gone.
func _point_at(where: Vector2) -> void:
	var at := room.board_at(where)
	if at >= 0 and at != _hover:
		_hover = at
		_says = ""
		refresh()
