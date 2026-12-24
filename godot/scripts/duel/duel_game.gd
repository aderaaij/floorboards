class_name DuelGame
extends Node
## Runs the duel: who plays, who may see what, building, searching, the reveal and the result. The rules are in Duel, the
## talking between the two players in DuelSeat, the pictures in PlaceView and OutsideView, the words in DuelHud.
##
## On one computer both players have a seat here and take turns at the screen. Between them comes a card that hides everything,
## and before it opens every picture and sound of the last player is gone.

const STEP_SECONDS := 2.4 ## At the reveal, for one action.
const STEP_ACT := 0.9 ## Of these, before the yard shows what it did.
const PLAYER: Array[String] = ["Player 1", "Player 2"]
const WHY: Dictionary[String, Array] = {
	"left": ["They left", "The other player has left the match."],
	"time": ["The room is closed", "One of you was away for too long, or the relay has stopped."],
	"strange": ["That made no sense", "The other game sent something this one does not understand. To be on the safe side it hung up."],
	"version": ["Two different games", "The other player has another version of the game. You both need the same one."],
	"unreachable": ["Nobody there", "Nobody answers at that address. Is it right, and is the relay running?"],
	"silence": ["Nobody there", "The relay does not say anything."],
	"code": ["No such room", "There is no room with that code. Codes have no 0, O, 1, I or L."],
	"full": ["A full room", "Two players are in that room already."],
	"busy": ["The relay is full", "The relay has no room left. Try again later."],
}

static var _typed := "" ## The relay's address, for as long as the game runs.
static var _window := -1 ## How the window was before.

var phase := "start" ## start, online, card, build, built, search, searched, reveal, result
var local := true
var seats: Array[DuelSeat] = []
var me: DuelSeat ## Whose turn it is at this screen.
var line: SocketLink
var wins: Array[int] = [0, 0]

var yard: YardState ## While building.
var past: Array[YardState] = []
var job := 0
var method := ""
var stories: Array[DuelStory] = []
var story := 0
var step := 0

var view: PlaceView ## The cut open picture: building and the reveal.
var out: OutsideView ## The picture from outside: searching.
var rig: CameraRig
var hud: DuelHud
var audio: GameAudio

var _views: Dictionary[String, PlaceView] = {}
var _framed: Dictionary[String, Array] = {} ## The camera's limits of each view.
var _light: TileLight
var _marks: RevealMarks
var _turn := 0 ## On one computer: which step of the match.
var _go: Callable ## What the card leads to.
var _busy := false ## A film runs.
var _film := 0
var _guesses: Array[Dictionary] = [{}, {}]
var _hover: Variant = null
var _keys_hover := false
var _at_once := "" ## The method under the mouse that needs no aim.
var _done: Variant = null
var _stroke := false
var _struck := false
var _last_tile := Vector3i.ZERO
var _drag := 0
var _approach := 0.0
var _hold := false
var _step_for := 0.0
var _acted := false
var _fullscreen := false
var _sound := true


## The tile of the notebook under the mouse, in the picture.
class TileLight extends Control:
	var corners := PackedVector2Array()

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func show_tile(points: PackedVector2Array) -> void:
		if points != corners:
			corners = points
			queue_redraw()

	func _draw() -> void:
		if corners.size() == 4:
			draw_colored_polygon(corners, Color(GameTheme.LANTERN, 0.16))
			draw_polyline(corners + PackedVector2Array([corners[0]]), GameTheme.LANTERN, 2.0, true)


# --- Coming and going --------------------------------------------------------------------------------------------

func _ready() -> void:
	Progress.start()
	if _window < 0:
		_window = DisplayServer.window_get_mode()
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(1024, 640)
	get_window().size_changed.connect(_fit_pixels)
	rig = CameraRig.new()
	add_child(rig)
	audio = GameAudio.new()
	add_child(audio)
	_marks = RevealMarks.new()
	add_child(_marks)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	_light = TileLight.new()
	canvas.add_child(_light)
	hud = DuelHud.new()
	canvas.add_child(hud)
	_connect()
	_fit_pixels()
	_set_sound(bool(Progress.read().settings.get("sound", true)))
	_fullscreen = DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
	hud.pause_full.set_pressed_no_signal(_fullscreen)
	_to_start()


func _connect() -> void:
	hud.job_picked.connect(choose)
	hud.undo_pressed.connect(undo)
	hud.restart_pressed.connect(restart)
	hud.come_pressed.connect(_ask_ready)
	hud.place_wanted.connect(_on_tab)
	hud.method_picked.connect(choose_method)
	hud.method_hovered.connect(func(m: String) -> void: _at_once = m)
	hud.walk_wanted.connect(_on_main_button)
	hud.give_up_pressed.connect(_ask_give_up)
	hud.card_done.connect(_card_done)
	hud.local_wanted.connect(begin_local)
	hud.online_wanted.connect(_open_online)
	hud.back_wanted.connect(_back)
	hud.room_wanted.connect(func(url: String) -> void: connect_to(url, ""))
	hud.join_wanted.connect(_join)
	hud.leave_wanted.connect(_ask_leave)
	hud.fresh_wanted.connect(_leave) # "Leave" beside the result
	hud.step_picked.connect(_pick_step)
	hud.hold_toggled.connect(func() -> void: _set_hold(not _hold))
	hud.result_wanted.connect(_story_done)
	hud.replay_pressed.connect(func() -> void: _tell_story(0))
	hud.onward_pressed.connect(_another)
	hud.sound_toggled.connect(_set_sound)
	hud.view_reset.connect(reset_view)
	hud.tile_pointed.connect(func(_t: Variant) -> void: _note_tile())
	hud.pause_wanted.connect(func() -> void: set_paused(true))
	hud.resumed.connect(func() -> void: set_paused(false))
	hud.fullscreen_toggled.connect(func() -> void: _set_fullscreen(not _fullscreen))
	hud.quit_wanted.connect(quit)


func _fit_pixels() -> void:
	get_viewport().scaling_3d_scale = clampf(1600.0 / maxf(1.0, get_window().size.y), 0.5, 1.0)
	if out and phase in ["search", "searched"]:
		out.room = hud.free_room()
		out.settle()


## Everything of the last player goes: pictures, sounds, words, and the way back.
func _wipe() -> void:
	_film += 1
	_busy = false
	yard = null
	past.clear()
	stories.clear()
	_hover = null
	_done = null
	_at_once = ""
	_end_stroke()
	_drag = 0
	_marks.clear()
	_light.show_tile([])
	_drop_pictures()
	for p: AudioStreamPlayer in audio._voices:
		p.stop()
	audio.pour(0.0)
	audio.night("yard")
	audio.hush(0.0)
	hud.notebook.book = null
	hud.notebook.guesses = {}
	hud.notebook.under = null
	hud.show_log([] as Array[Dictionary])
	hud.tile_words.text = ""
	hud.set_story("", [] as Array[String])
	hud.show_panel("")
	hud.hush()
	hud.say_clue("")
	hud.show_tip("", true, Rect2())


func _drop_pictures() -> void:
	if out:
		out.close()
		remove_child(out)
		out.queue_free()
		out = null
	for id in _views:
		if _views[id].get_parent():
			remove_child(_views[id])
		_views[id].queue_free()
	_views.clear()
	_framed.clear()
	view = null


func _to_start() -> void:
	_drop_seats()
	_wipe()
	phase = "start"
	wins = [0, 0]
	hud.card.visible = false
	hud.question.visible = false
	hud.pause.visible = false
	hud.say_banner("")
	audio.set_on(_sound)
	_look_from_outside("haystack") # an untouched one, behind the words
	hud.open_start()
	refresh()


func _drop_seats() -> void:
	for s in seats:
		s.leave()
		s.queue_free()
	seats.clear()
	me = null
	line = null


func _back() -> void:
	audio.play("click", -4.0)
	if phase == "online":
		_drop_seats()
		if hud.online_wait.visible:
			_open_online()
		else:
			phase = "start"
			hud.open_start()
		return
	_drop_seats()
	audio.stop()
	if DisplayServer.window_get_mode() != _window:
		DisplayServer.window_set_mode(_window as DisplayServer.WindowMode)
	SceneSwap.swap(self, "res://scenes/main.tscn")


func _name(seat: DuelSeat) -> String:
	return PLAYER[seats.find(seat)] if local else "You" if seat == me else "The other player"


# --- One computer ------------------------------------------------------------------------------------------------

func begin_local() -> void:
	audio.play("click", -4.0)
	local = true
	_drop_seats()
	hud.start_sheet.visible = false
	var links := LocalLink.pair()
	for l in links:
		var s := DuelSeat.new()
		add_child(s)
		add_child(l)
		s.sit(l)
		s.answered.connect(func(a: Dictionary, r: Dictionary) -> void: _answer(a, r, s))
		seats.append(s)
	links[0].open()
	_turn = 0
	_guard()


## Who goes first changes with every match.
func _first() -> int:
	return (seats[0].round_ - 1) % 2


## The card between two players. First everything goes, then the card says who is next.
func _guard() -> void:
	_wipe()
	phase = "card"
	AudioServer.set_bus_mute(0, true)
	var a := _first()
	var who: int = [a, 1 - a, 1 - a, a, 0][_turn]
	me = seats[who]
	var you := PLAYER[who]
	var they := PLAYER[1 - who]
	if _turn < 2:
		_go = _begin_build
		hud.open_guard("%s hides" % you, "Only %s should look at the screen now. %s, look away.\n\nYou have %s for the whole yard. Hide in the barrel or in the haystack, and leave something in the other one to keep them busy." % [you, they, DuelWords.minutes(Duel.BUILD_MINUTES)],
			"I am %s" % you)
	elif _turn < 4:
		_go = _begin_search
		hud.open_guard("%s searches" % you, "Only %s should look at the screen now. %s, look away.\n\n%s hides somewhere in the yard. You have %s, and you see it only from outside." % [you, they, they, DuelWords.minutes(Duel.SEARCH_MINUTES)],
			"I am %s" % you)
	else:
		_go = _begin_reveal
		hud.open_guard("Both look", "Everybody has searched. Now everything is cut open, and you see what the other one did.", "Open the yards")
	refresh()


func _card_done() -> void:
	audio.set_on(_sound)
	audio.play("click", -4.0)
	hud.card.visible = false
	hud.release_focus_now()
	var next := _go
	_go = Callable()
	if next.is_valid():
		next.call()


# --- Two computers -----------------------------------------------------------------------------------------------

func _open_online(says: String = "") -> void:
	phase = "online"
	local = false
	var given := SocketLink.address()
	hud.address.text = given if given else _typed
	hud.open_online(given != "", "", says)
	if given == "" and _typed == "":
		hud.address.grab_focus()
	refresh()


func _join(url: String, code: String) -> void:
	var tidy := SocketLink.tidy_code(code)
	if tidy == "":
		hud.online_says.text = "A code has six letters or digits. There is no 0, O, 1, I or L in it."
		audio.play("no")
		return
	connect_to(url, tidy)


## With a code into that room, without one into a new room.
func connect_to(url: String, code: String) -> void:
	var tidy := SocketLink.tidy(url)
	if tidy == "":
		hud.online_says.text = "That is not an address. It looks like wss://relay.example.com"
		audio.play("no")
		return
	audio.play("click", -4.0)
	if SocketLink.address() == "":
		_typed = tidy
	_drop_seats()
	line = SocketLink.new()
	var s := DuelSeat.new()
	add_child(line)
	add_child(s)
	s.sit(line)
	seats.append(s)
	me = s
	line.room.connect(_room_open)
	s.answered.connect(func(a: Dictionary, r: Dictionary) -> void: _answer(a, r, s))
	s.changed.connect(_seat_changed)
	s.revealed.connect(refresh)
	s.again.connect(_new_round)
	s.ended.connect(_ended)
	hud.online_says.text = "Calling…"
	if code == "":
		line.start(tidy)
	else:
		line.join(tidy, code)


func _room_open(code: String) -> void:
	if phase == "online" and not me.here:
		hud.open_online(SocketLink.address() != "", code, "Waiting for the other player…")


func _seat_changed() -> void:
	if phase == "online" and me and me.known:
		_new_round()
	elif phase == "built" and me.playing():
		_to_search()
	elif phase in ["build", "built", "search", "searched", "result"]:
		refresh()


func _new_round() -> void:
	if local:
		return
	_guesses[0] = {}
	_wipe()
	hud.online.visible = false
	hud.question.visible = false
	hud.pause.visible = false
	phase = "card"
	_go = _begin_build
	_look_from_outside("haystack")
	hud.open_news("You hide", "You both have the same yard, and %s to work in it. Hide in the barrel or in the haystack, and leave something in the other one to keep them busy." % DuelWords.minutes(Duel.BUILD_MINUTES), "Get to work")
	refresh()


func _to_search() -> void:
	_wipe()
	phase = "card"
	_go = _begin_search
	_look_from_outside("haystack")
	hud.open_news("Both are hidden", "Now find them. You have %s for the whole yard, and you see it only from outside. They are searching yours." % DuelWords.minutes(Duel.SEARCH_MINUTES), "Start searching")
	refresh()


## The other player is gone. What is known already stays.
func _ended(reason: String) -> void:
	if phase == "online":
		_drop_seats()
		_open_online(WHY.get(reason, WHY.strange)[1])
		audio.play("no")
		return
	if not me.verdict.is_empty():
		refresh()
		return
	_wipe()
	hud.pause.visible = false
	hud.question.visible = false
	hud.say_banner("")
	phase = "card"
	_go = _to_start
	_look_from_outside("haystack")
	var why: Array = WHY.get(reason, WHY.strange)
	hud.open_news(why[0], why[1], "To the start")
	refresh()


func _ask_leave() -> void:
	if seats.is_empty():
		_to_start()
		return
	hud.pause.visible = false
	hud.ask("Leave the match?", "It ends here for both of you." if phase != "result" else "There will be no other match.", "Leave", "Go on", func(yes: bool) -> void:
		if yes:
			_leave())


func _leave() -> void:
	audio.set_on(_sound)
	_to_start()


# --- Building ----------------------------------------------------------------------------------------------------

## The picture of a place, cut open. Made once, and kept until the screen changes hands.
func _open_place(id: String) -> void:
	if view and view == _views.get(id):
		return
	if out:
		out.close()
		remove_child(out)
		out.queue_free()
		out = null
	if view:
		remove_child(view)
	if _views.has(id):
		view = _views[id]
		add_child(view)
		var f := _framed[id]
		rig.settle(f[0], f[1], f[2], f[3], f[4], f[5])
		audio.night("cellar" if id == "barrel" else "yard")
	else:
		view = BarrelView.new() if id == "barrel" else HaystackView.new()
		add_child(view)
		view.open(Place.by_id(id), rig, audio)
		_views[id] = view
		_framed[id] = [rig.home, rig.home_half, rig.home_yaw, rig.home_pitch, rig.bounds, rig.closest]
	rig.standard(0)
	rig.snap()


func _begin_build() -> void:
	phase = "build"
	yard = Duel.new_yard()
	past.clear()
	_approach = 0.0
	hud.list_methods(Duel.SEARCH_MINUTES)
	hud.show_panel("methods")
	_enter_yard()
	refresh()


## Shows the place where the hider is now.
func _enter_yard() -> void:
	_open_place(yard.here)
	var s := yard.place()
	view.begin_night(s)
	var jobs := view.place.jobs()
	if not jobs.any(func(j: Dictionary) -> bool: return j.job == job):
		job = jobs[0].job
	hud.set_place(jobs, 1, view)
	_show(true)


func _show(at_once: bool = false) -> void:
	view.show_state(yard.place(), 0, false, true)
	view.hider.visible = true
	view.seat_player(yard.place(), at_once)


func _change(next: YardState) -> void:
	var elsewhere := next.here != yard.here
	yard = next
	_hover = null if elsewhere else _hover
	if elsewhere:
		_done = null
		_enter_yard()
	else:
		_show()
	refresh()


func choose(j: int) -> void:
	if phase != "build":
		return
	job = j
	audio.play("click", -8.0)
	refresh()


func walk_to(id: String) -> void:
	var c := Duel.walk_check(yard, id)
	if not c.ok:
		hud.say(c.reason)
		audio.play("no")
		return
	past.append(yard)
	audio.play("step")
	_change(Duel.walk(yard, id))


func undo() -> void:
	if phase != "build" or past.is_empty():
		return
	audio.play("undo")
	_change(past.pop_back())


func restart() -> void:
	if phase != "build" or yard.jobs.is_empty():
		return
	past.append(yard)
	audio.play("undo")
	hud.say("The yard is untouched again. Undo brings your work back.")
	_change(Duel.new_yard())


func _ask_ready() -> void:
	if phase != "build":
		return
	var h := Duel.hidden(yard)
	var text := "You hide in %s, and nothing can be changed after this." % DuelWords.THE[yard.here]
	if not h.ok:
		text = "You can be seen from outside here. They will find you at once."
	hud.ask("Stay here?", text, "Stay here", "Not yet", func(yes: bool) -> void:
		if yes and phase == "build":
			_be_ready())


func _be_ready() -> void:
	audio.play("click", -4.0)
	var y := yard
	if local:
		me.be_ready(y)
		_turn += 1
		_guard()
		return
	phase = "built"
	_end_stroke()
	_hover = null
	hud.say_clue("You are hidden.")
	me.be_ready(y)
	if phase == "built":
		if me.playing():
			_to_search()
		else:
			refresh()


# --- Searching ---------------------------------------------------------------------------------------------------

func _look_from_outside(id: String) -> void:
	if view:
		remove_child(view)
		view = null
	if out:
		out.close()
		remove_child(out)
		out.queue_free()
	out = OutsideView.make(id)
	out.room = hud.free_room()
	add_child(out)
	out.open(id, rig, audio)
	if me and me.book and phase in ["search", "searched"]:
		out.show_book(me.book)


func _begin_search() -> void:
	phase = "search"
	_busy = false
	var mine := seats.find(me)
	hud.show_panel("notes")
	hud.show_log(me.book.history)
	_look_at(me.book.here if me.book.here else Duel.PLACES[0], mine)
	if me.done:
		_searched()
		hud.say_clue("There they are, in plain sight.")
	elif me.book.history.is_empty():
		hud.say_clue("Look at both places. Where do you begin?")
	refresh()


## Turns the screen and the notebook to a place, without going there.
func _look_at(id: String, mine: int = -1) -> void:
	if out == null or out.id != id:
		_look_from_outside(id)
	out.show_book(me.book)
	hud.notebook.show_place(me.book, id, _guesses[mine if mine >= 0 else seats.find(me)])
	hud.set_methods(Duel.methods(id))
	if not Duel.methods(id).any(func(m: Dictionary) -> bool: return m.method == method and m.aim != "none"):
		method = Duel.methods(id)[0].method
	_hover = null
	_keys_hover = false
	_at_once = ""


func _on_tab(id: String) -> void:
	match phase:
		"build":
			walk_to(id)
		"built":
			audio.play("layer")
			_open_place(id)
			var s := yard.places[id]
			view.begin_night(s)
			view.show_state(s, 0, false, true)
			view.hider.visible = id == yard.here
			view.seat_player(s, true)
			refresh()
		"search", "searched":
			if not _busy and id != out.id:
				audio.play("layer")
				_look_at(id)
				refresh()


func _aim_of(m: String) -> String:
	for d in Duel.methods(out.id):
		if d.method == m:
			return d.aim
	return "none"


func choose_method(m: String) -> void:
	if phase != "search" or _busy:
		return
	if _aim_of(m) == "none":
		act(m, null)
	else:
		method = m
		_hover = null
		audio.play("click", -8.0)
	refresh()


func act(m: String, at: Variant) -> void:
	if phase != "search" or _busy or not me.pending.is_empty():
		return
	var action := {"method": m, "place": "" if m == "give_up" else out.id, "at": at}
	var c := me.can_act(action)
	if not c.ok:
		hud.say(c.reason)
		audio.play("no")
		return
	me.act(action)
	_hover = null
	refresh()


## The other's yard has answered. The film first, then what it means.
func _answer(action: Dictionary, reply: Dictionary, seat: DuelSeat) -> void:
	if phase != "search" or seat != me:
		return
	_busy = true
	_film += 1
	var film := _film
	hud.say_clue("")
	refresh()
	if action.method == "walk":
		var from: String = me.book.history[-2].action.place if me.book.history.size() > 1 else ""
		if from != "" and out.id != from:
			_look_from_outside(from)
		if from != "":
			await out.leave()
			if film != _film:
				return
		_look_at(action.place)
		refresh()
		await out.arrive()
	elif action.method != "give_up":
		await out.play_action(action, reply)
	if film != _film:
		return
	_busy = false
	out.show_book(me.book)
	hud.notebook.show_place(me.book, out.id, _guesses[seats.find(me)])
	hud.show_log(me.book.history)
	if reply.cough != "":
		audio.play("cough")
	hud.say_clue(reply.text)
	if me.done:
		_searched()
	refresh()


func _searched() -> void:
	phase = "searched"
	if me.book.found:
		audio.play("found")
	elif me.book.history[-1].action.method != "give_up":
		hud.say_clue(me.book.history[-1].reply.text + " And that was all the time you had.")


## The large button of the search: walk, or go on when it is over.
func _on_main_button() -> void:
	if phase == "search" and not _busy:
		act("walk", null)
	elif phase == "searched" and local:
		audio.play("click", -4.0)
		_turn += 1
		_guard()
	elif phase == "searched" and not me.verdict.is_empty():
		_begin_reveal()


func _ask_give_up() -> void:
	if phase != "search" or _busy:
		return
	hud.ask("Give up?", "You have %s left. This ends your search, and they were not found." % DuelWords.minutes(me.book.minutes_left), "Give up", "Search on", func(yes: bool) -> void:
		if yes:
			act("give_up", null))


# --- The reveal --------------------------------------------------------------------------------------------------

func _begin_reveal() -> void:
	_wipe()
	hud.say_banner("")
	if local:
		for s in seats:
			stories.append(DuelStory.new(_name(s), _name(seats[1 - seats.find(s)]), seats[1 - seats.find(s)].yard, s.book.history))
		if _first() == 0: # the search that was done first is told first
			stories.reverse()
	else:
		if me.verdict.yard and me.verdict.ok:
			stories.append(DuelStory.new("You", "the other player", me.verdict.yard, me.book.history))
		stories.append(DuelStory.new("The other player", "you", me.yard, me.search.book.history))
		stories[-1].searcher = "The other player"
	if local:
		var w := DuelStory.compare(stories[0], stories[1])
		if w:
			wins[PLAYER.find(stories[0 if w > 0 else 1].searcher)] += 1
	elif stories.size() == 2:
		var w := DuelStory.compare(stories[0], stories[1])
		if w:
			wins[0 if w > 0 else 1] += 1
	_tell_story(0)


func _tell_story(which: int) -> void:
	phase = "reveal"
	story = which
	var s := stories[story]
	hud.show_panel("story")
	hud.set_story(s.title(), s.lines())
	hud.to_result.text = "To the result" if story == stories.size() - 1 else "The other search"
	_set_hold(false)
	_to_step(0)
	refresh()


func _to_step(k: int) -> void:
	var s := stories[story]
	step = clampi(k, 0, s.history.size())
	_step_for = 0.0
	_acted = step == 0
	_draw_yard(s, maxi(0, step - 1), s.place(step))
	hud.follow_story(step, s.found)
	if step == 0:
		_marks.clear()
		hud.step_title.text = "This is where %s hid" % ("you" if s.owner == "you" else s.owner)
		hud.step_text.text = "In %s, after %s of work." % [DuelWords.THE[s.yards[0].here], DuelWords.minutes(s.yards[0].minutes_total - s.yards[0].minutes_left)]
	else:
		var h := s.history[step - 1]
		_marks.show_action(s.outsides[step - 1].get(h.action.place, {}), h.action, h.reply)
		hud.step_title.text = DuelWords.action(h.action)
		hud.step_text.text = "%s  %s left." % [h.reply.text, DuelWords.minutes(h.reply.minutes_left)]
		if h.action.method in SOUND:
			audio.play(SOUND[h.action.method], -4.0)
	if not s.found and step == s.history.size():
		hud.step_text.text += "  " + s.closest


const SOUND: Dictionary[String, String] = {"knock": "knock", "rod": "rod", "stab": "stab", "dog": "sniff", "dig": "pitch", "cart": "pitch", "walk": "step",
	"prise": "boards", "chop": "boards", "pour": "bail"}


func _draw_yard(s: DuelStory, k: int, id: String) -> void:
	var fresh: bool = view == null or view != _views.get(id)
	_open_place(id)
	var state := s.yards[k].places[id]
	if fresh or step == 0:
		view.begin_night(state)
		view.set_clock(1.0, -1.0, false)
	view.show_state(state, 0, false, true)
	view.hider.visible = s.yards[k].here == id
	view.seat_player(state, true)


func _set_hold(on: bool) -> void:
	_hold = on
	hud.hold.text = "Go on" if on else "Hold"


func _pick_step(k: int) -> void:
	if phase in ["reveal", "result"]:
		_set_hold(true)
		_to_step(k)


func _run_story(dt: float) -> void:
	_step_for += dt
	var s := stories[story]
	if not _acted and _step_for > STEP_ACT:
		_acted = true
		_draw_yard(s, step, s.place(step))
		if s.found and step == s.history.size():
			audio.play("found")
	if not _hold and step < s.history.size() and _step_for > STEP_SECONDS * (1.3 if step == 0 else 1.0):
		_to_step(step + 1)


func _story_done() -> void:
	audio.play("click", -4.0)
	if story < stories.size() - 1:
		_tell_story(story + 1)
	else:
		_result()


func _result() -> void:
	phase = "result"
	_set_hold(true)
	_to_step(stories[story].history.size())
	var title := ""
	var lines := PackedStringArray()
	for s in stories:
		var who := s.searcher
		lines.append("%s found %s with %s left." % [who, "you" if s.owner == "you" else s.owner, DuelWords.minutes(s.left)] if s.found
			else "%s found nobody. %s" % [who, s.closest])
	if stories.size() < 2 or (not local and not me.verdict.ok):
		title = "No result"
		lines = ["%s. This match does not count." % me.verdict.reason]
	else:
		var w := DuelStory.compare(stories[0], stories[1])
		if w == 0:
			title = "A draw"
		else:
			var winner := stories[0 if w > 0 else 1].searcher
			title = "You win" if winner == "You" else "%s wins" % winner
		if wins[0] + wins[1] > 1:
			title += ", %d to %d" % ([wins[0], wins[1]] if local or w >= 0 else [wins[1], wins[0]])
	hud.result_title.text = title
	hud.result_hint.text = "\n".join(lines)
	hud.onward.text = "Another match"
	hud.replay.text = "Watch again"
	hud.fresh.text = "Leave"
	audio.play("safe")
	refresh()
	hud.onward.grab_focus(true)


func _another() -> void:
	if phase != "result":
		return
	audio.play("click", -4.0)
	for s in seats:
		s.play_again()
	if local:
		_guesses = [{}, {}]
		await get_tree().process_frame # the two seats tell each other
		await get_tree().process_frame
		_turn = 0
		_guard()
	else:
		refresh()


# --- Words -------------------------------------------------------------------------------------------------------

func refresh() -> void:
	var building := phase == "build"
	var hunting := phase in ["search", "searched"]
	hud.dock_build.visible = building
	hud.dock_hunt.visible = hunting
	hud.dock_story.visible = phase == "reveal"
	hud.dock_result.visible = phase == "result"
	hud.dock_search.visible = false
	hud.layers.visible = false
	hud.fresh.visible = phase == "result"
	hud.evening.visible = false
	hud.air_info.visible = building
	hud.clock.visible = building or hunting
	if not phase in ["build", "built", "search", "searched"]:
		hud.night_title.text = ""
		hud.night_brief.text = ""
	elif hunting:
		_refresh_search()
	else:
		_refresh_build()
	if phase == "result":
		hud.onward.disabled = not local and (me.want_again or line.state == SocketLink.OVER)
	_tell()


func _heat(left: float, total: float) -> void:
	hud.minutes.text = str(ceili(left))
	hud.minutes.add_theme_color_override("font_color", GameTheme.MOON.lerp(GameTheme.LANTERN, maxf(0.0, 1.0 - left / (total * 0.4))))


func _refresh_build() -> void:
	var s := yard.place()
	_heat(yard.minutes_left, yard.minutes_total)
	hud.minutes_label.text = "minutes left\nto build"
	hud.air_info.visible = _views.get(yard.here) == view # nobody breathes in the other place
	if hud.air_info.visible:
		var air := view.place.air_info(s)
		hud.air_number.visible = not air.vented
		hud.air_number.text = str(int(air.minutes + 0.001)) if not air.vented else ""
		hud.air_text.text = view.vented_words if air.vented else "minutes of air\nThey search for %d" % roundi(Duel.SEARCH_MINUTES)
	hud.night_title.text = "%s hides" % _name(me) if local else "You hide"
	hud.night_brief.text = "You hide where you are when you say so." if phase == "build" else "Look around in your yard while you wait."
	hud.undo.disabled = past.is_empty()
	hud.restart.text = "Start over"
	hud.restart.disabled = yard.jobs.is_empty()
	for i in hud.tabs.size():
		var id := Duel.PLACES[i]
		var t := hud.tabs[i]
		var c := Duel.walk_check(yard, id)
		t.here = id == yard.here
		t.shown = _views.get(id) == view
		t.note = "you are here" if t.here else "your work there" if phase != "build" else "walk, %s" % ("free" if c.cost == 0 else "%d min" % c.cost)
		t.tooltip_text = "" if t.here or phase != "build" else c.reason
	for b in hud.tools:
		b.set_pressed_no_signal(b.job == job)
		b.short_of_time = Duel.check(yard, b.job, Vector3i.ZERO).cost > yard.minutes_left
		b.tooltip_text = view.job_hint(b.job)
		b.queue_redraw()


func _refresh_search() -> void:
	var book := me.book
	_heat(book.minutes_left, book.minutes_total)
	hud.minutes_label.text = "minutes left\nto search"
	hud.night_title.text = "%s searches" % _name(me) if local else "You search"
	hud.night_brief.text = "Click in the notebook for your own marks."
	for i in hud.tabs.size():
		var id := Duel.PLACES[i]
		var t := hud.tabs[i]
		t.here = id == book.here
		t.shown = out.id == id
		t.note = "you are here" if t.here else "have a look" if not t.shown else "seen from here"
		t.disabled = _busy
		t.tooltip_text = ""
	var there := book.here == out.id and phase == "search"
	var free := phase == "search" and not _busy and me.pending.is_empty()
	for b in hud.method_buttons:
		b.set_pressed_no_signal(b.method == method and there)
		b.disabled = not there or not free
		b.short_of_time = me.can_act({"method": b.method, "place": out.id, "at": null}).cost > book.minutes_left if there else false
		b.queue_redraw()
	hud.give_up.visible = phase == "search"
	hud.give_up.disabled = not free
	hud.walk.disabled = false
	if phase == "searched":
		hud.walk.visible = local or not me.verdict.is_empty()
		hud.walk.text = "Hand over" if local and _turn == 2 else "Go on" if local else "Open the yards"
	else:
		hud.walk.visible = book.here != out.id
		var c := Duel.search_check(book, {"method": "walk", "place": out.id})
		hud.walk.text = ("Begin here" if book.here == "" else "Walk here, %d min" % c.cost)
		hud.walk.disabled = not free or not c.ok
	_note_tile()


## The line about the other player, on two computers.
func _tell() -> void:
	if local or me == null or phase in ["start", "online"]:
		return
	var text := ""
	match line.state:
		SocketLink.BROKEN, SocketLink.DIALING:
			text = "The connection is lost. Trying to get it back."
		SocketLink.AWAY, SocketLink.ALONE:
			text = "The other player lost the connection. Their place is kept for a while."
		SocketLink.OVER:
			if phase in ["reveal", "result"]:
				text = "The other player has left."
	var leave := text != ""
	if text == "":
		if me.waiting > 2.5 and not me.pending.is_empty():
			text = "No answer yet."
			leave = true
		elif phase == "build" and me.they_ready:
			text = "The other player is hidden, and waits."
			leave = false
		elif phase == "built":
			text = "The other player is still building."
			leave = true
		elif phase == "searched" and me.verdict.is_empty():
			text = "The other player is still searching."
			leave = true
		elif phase == "result" and me.want_again:
			text = "Waiting for the other player."
		elif phase == "result" and me.they_want_again:
			text = "The other player wants another match."
	if text != hud.banner_text.text or hud.banner.visible != (text != ""):
		hud.say_banner(text, leave and phase != "result")


# --- Pointing ----------------------------------------------------------------------------------------------------

func _point_build() -> void:
	if _done != null and _hover != _done:
		_done = null
	var p: Variant = _hover
	var c := {}
	if p != null:
		c = Duel.check(yard, job, p)
		if _done != null and not c.ok:
			p = null
	view.hover(job, p, p != null and bool(c.ok))
	if p == null:
		hud.show_tip("", true, Rect2())
	else:
		var name_ := view.job_name(job, p, hud.job_name(job))
		hud.show_tip(name_ + (", %d min" % c.cost if c.cost else ", free") if c.ok else str(c.reason), c.ok, view.tile_rect(p))
	var ghost := -1.0
	if not c.is_empty() and c.ok and c.cost > 0:
		ghost = 1.0 - (yard.minutes_left - c.cost) / yard.minutes_total
	view.set_clock(_approach, ghost, true)


func _point_search() -> void:
	var free := phase == "search" and not _busy and me.pending.is_empty() and me.book.here == out.id and not hud.covered()
	var m := _at_once if _at_once else method
	var at: Variant = _hover if _at_once == "" else null
	var tile: Variant = hud.notebook.under
	if tile != null and free and _at_once == "":
		at = DuelWords.aim_at(me.book.outsides[out.id], method, tile, Duel.aims(me.book, out.id, method))
	if not free or (at == null and _at_once == ""):
		if not _busy:
			out.hover(method, null, false)
		hud.notebook.lit = [] as Array[Vector2i]
		hud.show_tip("", true, Rect2())
		return
	var c := me.can_act({"method": m, "place": out.id, "at": at})
	out.hover(m, at, c.ok)
	var over: Array[Vector2i] = []
	if at != null:
		over = DuelWords.reach(me.book.outsides[out.id], m, at)
	hud.notebook.lit = over
	if tile == null and _at_once == "" and not _keys_hover:
		var mouse := get_viewport().get_mouse_position() if _mouse == Vector2.INF else _mouse
		hud.show_tip("%s, %d min" % [DuelWords.action({"method": m, "place": out.id, "at": at}), c.cost] if c.ok else str(c.reason), c.ok, Rect2(mouse + Vector2(8, 0), Vector2(8, 0)))
	elif _keys_hover:
		hud.show_tip("%s, %d min" % [DuelWords.action({"method": m, "place": out.id, "at": at}), c.cost] if c.ok else str(c.reason), c.ok,
			Rect2(Vector2(hud.free_room().x + 20, 120), Vector2.ZERO))
	else:
		hud.show_tip("", true, Rect2())


var _mouse := Vector2.INF


func _note_tile() -> void:
	var t: Variant = hud.notebook.under
	hud.tile_words.text = hud.notebook.words(t) if t != null and hud.notebook.book else ""


## Lights the tile under the mouse in the notebook in the picture too.
func _light_tile() -> void:
	var t: Variant = hud.notebook.under
	var points := PackedVector2Array()
	if t != null and phase in ["search", "searched"] and not hud.covered() and not _busy:
		for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var at := Vector2(t) + corner
			var p: Vector3 = OutsideBarrel.point(at, 0.05) if out is BarrelOutside else (out as HaystackOutside).hay.point(at, 0.05)
			points.append(rig.unproject_position(p))
	_light.show_tile(points)


# --- Input -------------------------------------------------------------------------------------------------------

func _try_tile(p: Vector3i, first: bool) -> void:
	var next := Duel.apply(yard, job, p)
	if next == null:
		if first:
			audio.play("no")
		return
	if not _struck: # one stroke is one undo
		past.append(yard)
		_struck = true
	var before := yard.place()
	view.worked(job, p, before, next.place())
	if next.minutes_left <= 0.0 and yard.minutes_left > 0.0:
		hud.say("No minutes left. You can still move, undo, or stay.")
	_change(next)
	_done = p


func _end_stroke() -> void:
	_stroke = false
	_struck = false


func _follow_mouse(mouse: Vector2) -> void:
	_mouse = mouse
	_keys_hover = false
	if phase == "search":
		_hover = out.aim_under(mouse, method) if not _busy and me.book.here == out.id else null
		return
	var p: Variant = view.tile_under(mouse, 0)
	_hover = p
	if _stroke and p != null and p != _last_tile:
		var to: Vector3i = p
		var at := _last_tile
		while at != to: # fill in what a fast drag skipped
			if absi(to.x - at.x) >= absi(to.y - at.y):
				at.x += signi(to.x - at.x)
			else:
				at.y += signi(to.y - at.y)
			_try_tile(at, false)
		_last_tile = to


func _unhandled_input(e: InputEvent) -> void:
	if hud.covered():
		return
	if e is InputEventMouseButton:
		_mouse_button(e)
	elif e is InputEventMouseMotion:
		var m := e as InputEventMouseMotion
		if _drag == MOUSE_BUTTON_RIGHT:
			rig.turn(m.relative * 0.0048)
		elif _drag == MOUSE_BUTTON_MIDDLE:
			rig.slide(m.relative)
		elif phase in ["build", "search"]:
			_follow_mouse(m.position)
	elif e is InputEventMagnifyGesture:
		rig.zoom(1.0 / clampf((e as InputEventMagnifyGesture).factor, 0.5, 2.0), (e as InputEventMagnifyGesture).position)
	elif e is InputEventPanGesture:
		var g := e as InputEventPanGesture
		rig.turn(Vector2(-g.delta.x, g.delta.y) * 0.028)


func _mouse_button(b: InputEventMouseButton) -> void:
	match b.button_index:
		MOUSE_BUTTON_LEFT:
			if not b.pressed:
				_end_stroke()
			elif phase == "build":
				hud.release_focus_now()
				var p: Variant = view.tile_under(b.position, 0)
				if p == null:
					return
				_stroke = true
				_struck = false
				_last_tile = p
				_hover = p
				_try_tile(p, true)
			elif phase == "search" and not _busy:
				hud.release_focus_now()
				_follow_mouse(b.position)
				if _hover != null:
					act(method, _hover)
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if b.pressed and _drag == 0:
				_drag = b.button_index
				_end_stroke()
			elif not b.pressed and _drag == b.button_index:
				_drag = 0
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if b.pressed:
				rig.zoom(pow(0.9 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.9, maxf(0.2, b.factor)), b.position)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not (e as InputEventMouseButton).pressed:
		if (e as InputEventMouseButton).button_index == _drag:
			_drag = 0
		if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_end_stroke()
			if phase in ["build", "search"] and not hud.covered():
				hud.release_focus_now.call_deferred()
	var k := e as InputEventKey
	if k == null or not k.pressed:
		return
	if not k.echo and (k.keycode == KEY_F11 or (k.keycode == KEY_F and k.meta_pressed and k.ctrl_pressed)):
		_set_fullscreen(not _fullscreen)
		get_viewport().set_input_as_handled()
	elif not k.echo and k.keycode == KEY_ESCAPE:
		if hud.question.visible:
			hud._answered(false)
		elif phase in ["start", "online"]:
			_back()
		else:
			set_paused(not hud.pause.visible)
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif k.keycode == KEY_Z and (k.meta_pressed or k.ctrl_pressed) and not k.shift_pressed and not hud.covered():
		undo()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if not k.pressed or hud.covered() or k.meta_pressed or k.ctrl_pressed or k.alt_pressed:
		return
	if k.keycode == KEY_V:
		reset_view()
	elif k.keycode == KEY_SPACE and phase == "reveal" and not k.echo:
		_set_hold(not _hold)
		get_viewport().set_input_as_handled()
	var n := k.keycode - KEY_1
	var step_: Dictionary[int, Vector3i] = {KEY_LEFT: Vector3i(-1, 0, 0), KEY_RIGHT: Vector3i(1, 0, 0), KEY_UP: Vector3i(0, -1, 0), KEY_DOWN: Vector3i(0, 1, 0)}
	var enter := (k.keycode == KEY_ENTER or k.keycode == KEY_SPACE) and not k.echo
	if phase == "build":
		if n >= 0 and n < hud.tools.size() and not k.echo:
			choose(hud.tools[n].job)
		elif step_.has(k.keycode):
			var from: Vector3i = _hover if _hover != null else yard.place().player
			var to := from + step_[k.keycode]
			_hover = to if yard.place().inside(to) and view.can_point(to) else from
			get_viewport().set_input_as_handled()
		elif enter and _hover != null:
			_struck = false
			_try_tile(_hover, true)
			_struck = false
			get_viewport().set_input_as_handled()
	elif phase == "search" and not _busy:
		if n >= 0 and n < hud.method_buttons.size() and not k.echo:
			if not hud.method_buttons[n].disabled:
				choose_method(hud.method_buttons[n].method)
		elif step_.has(k.keycode) and me.book.here == out.id:
			var aims := Duel.aims(me.book, out.id, method)
			if not aims.is_empty():
				var by := 1 if k.keycode in [KEY_RIGHT, KEY_DOWN] else -1
				_hover = aims[0] if _hover == null else aims[posmod(aims.find(_hover) + by, aims.size())]
				_keys_hover = true
			get_viewport().set_input_as_handled()
		elif enter and _hover != null:
			act(method, _hover)
			get_viewport().set_input_as_handled()


# --- The app -----------------------------------------------------------------------------------------------------

func reset_view() -> void:
	rig.standard(0)


func _set_sound(on: bool) -> void:
	_sound = on
	if phase != "card" or hud.pause.visible == false or not local:
		audio.set_on(on)
	for b: SwitchButton in [hud.sound, hud.pause_sound]:
		b.set_pressed_no_signal(on)
		b.queue_redraw()


func _set_fullscreen(on: bool) -> void:
	_fullscreen = on
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	hud.pause_full.set_pressed_no_signal(on)
	hud.pause_full.queue_redraw()


func set_paused(on: bool) -> void:
	if on == hud.pause.visible:
		return
	hud.open_pause(on)
	_end_stroke()
	_drag = 0
	if not on:
		if hud.card.visible:
			hud.card_go.grab_focus(true)
		else:
			hud.release_focus_now()


func quit() -> void:
	_drop_seats()
	audio.stop()
	await get_tree().create_timer(0.25).timeout # the goodbye goes out, and the sound thread lets go
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and audio:
		quit()


func _process(dt: float) -> void:
	dt = minf(dt, 0.25)
	if not local:
		_tell() # the connection changes by itself
	audio.follow("duel_" + phase, "duel")
	match phase:
		"build":
			_approach += (1.0 - yard.minutes_left / yard.minutes_total - _approach) * (1.0 - exp(-dt / 0.16))
			view.idle(dt)
			_point_build()
		"built":
			view.idle(dt)
			view.hover(job, null, false)
			hud.show_tip("", true, Rect2())
		"search", "searched":
			_point_search()
		"reveal", "result":
			view.idle(dt)
			if not hud.covered():
				_run_story(dt)
	_light_tile()
