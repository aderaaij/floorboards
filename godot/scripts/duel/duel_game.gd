class_name DuelGame
extends Node
## Runs the duel: who plays, who may see what, building, searching, the reveal and the result. The rules are in Duel, the
## talking between the two players in DuelSeat, the pictures in PlaceView and OutsideView, the words in DuelHud.
##
## On one computer both players have a seat here and take turns at the screen. Between them comes a card that hides everything,
## and before it opens every picture and sound of the last player is gone.

## How long the steps of the reveal last, in seconds.
const STEP := {"bait": 3.4, "hide": 3.4, "walk": 1.3, "act": 2.4, "slow": 5.6, "end": 4.2}
const MET := 1.5 ## In the lobby, from seeing each other to the first card.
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
static var _boards: Dictionary[String, Array] = {} ## Two names at this computer to [wins, wins, draws], for as long as the game runs.

var phase := "start" ## start, online, met, card, build, built, search, searched, home, reveal, result
var local := true
var seats: Array[DuelSeat] = []
var me: DuelSeat ## Whose turn it is at this screen.
var line: SocketLink
var people: Array[DuelWho] = [] ## By seat. On two computers we are the first.
var wins: Array[int] = [0, 0]
var draws := 0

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
var _beats: Array[Dictionary] = [] ## The steps of the story that is told now.
var _pulse := 0.0 ## Until the next heartbeat.
var _met_for := 0.0
var _silent := false ## The last call was not answered.
var _lesson := "" ## The method whose reach is shown while building.
var _lesson_for := 0.0
var _lesson_at := -1
var _lesson_book: SearchBook
var _comb_for := [] ## The yard and the tile that _comb_says is about.
var _comb_says := ""
var _weak: DuelWeak ## The holes in the hideout that is being built.
var _weak_shown := false
var _warned := ""
var _sitting := 0.0 ## Seconds of waiting in the own hideout.
var _sat := 0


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
	audio.set_on(bool(Settings.get_value("sound")))
	hud.sound.set_pressed_no_signal(audio.on)
	SettingsPanel.apply_fullscreen()
	Settings.bus.changed.connect(_on_setting) # after the audio did, see there
	_to_start()


func _connect() -> void:
	hud.job_picked.connect(choose)
	hud.cover_opening.connect(_cover_opening)
	hud.reach_wanted.connect(_teach)
	hud.methods_folded.connect(func(_on: bool) -> void: audio.play("layer"))
	hud.view_folded.connect(func() -> void:
		audio.play("layer")
		_fit_pixels())
	hud.sign_wanted.connect(_make_noise)
	hud.home_wanted.connect(_home_or_notes)
	hud.copied.connect(func() -> void: audio.play("click", -4.0))
	hud.result.landed.connect(func(_n: int) -> void: audio.cue("stamp"))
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
	hud.sound_toggled.connect(func(on: bool) -> void: Settings.put("sound", on))
	hud.view_reset.connect(reset_view)
	hud.tile_pointed.connect(func(_t: Variant) -> void: _note_tile())
	hud.pause_wanted.connect(func() -> void: set_paused(true))
	hud.resumed.connect(func() -> void: set_paused(false))
	hud.quit_wanted.connect(quit)


func _fit_pixels() -> void:
	if not is_inside_tree(): # the window may still change after we were taken away
		return
	Graphics.fit()
	if out and phase in ["search", "searched"]:
		out.room = hud.free_room()
		out.settle()


## Everything of the last player goes: pictures, sounds, words, and the way back.
func _wipe() -> void:
	_film += 1
	_busy = false
	job = -1 # nor what they had in their hands
	method = ""
	_approach = 0.0
	_keys_hover = false
	_mouse = Vector2.INF
	hud.notes_folded = false
	hud._minutes_shown = -1.0 # or the number would count from theirs
	yard = null
	past.clear()
	stories.clear()
	_hover = null
	_done = null
	_at_once = ""
	_beats.clear()
	_lesson = ""
	_lesson_book = null
	_weak = null
	_comb_for = []
	_warned = ""
	hud.cards.show_weak({})
	hud.question_title.text = ""
	hud.question_text.text = "" # it told where their hideout is weak
	_sitting = 0.0
	_end_stroke()
	_drag = 0
	hud.stage.clear()
	hud.result.close()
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
	hud.set_story("", [] as Array[Dictionary])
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
	draws = 0
	people = DuelWho.pair("", "")
	hud.cover.close()
	hud.question.visible = false
	hud.pause.visible = false
	hud.say_banner("")
	_listen()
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
	if phase in ["online", "met"]:
		_drop_seats()
		if hud.online_wait.visible:
			_open_online()
		else:
			phase = "start"
			hud.open_start()
		return
	_drop_seats()
	audio.stop()
	SceneSwap.swap(self, "res://scenes/main.tscn")


func _who(seat: DuelSeat) -> DuelWho:
	return people[seats.find(seat) if local else 0 if seat == me else 1]


func _calm() -> bool:
	return bool(Settings.get_value("calm"))


# --- One computer ------------------------------------------------------------------------------------------------

func begin_local() -> void:
	audio.play("click", -4.0)
	local = true
	_drop_seats()
	people = DuelWho.pair(hud.name_a.text, hud.name_b.text)
	var kept: Array = _boards.get(_pair_key(), [0, 0, 0])
	wins = [kept[0], kept[1]]
	draws = kept[2]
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


func _pair_key() -> String:
	return "%s|%s" % [people[0].title, people[1].title]


## Who goes first changes with every match.
func _first() -> int:
	return (seats[0].round_ - 1) % 2


## Which of people is at the screen.
func _me_index() -> int:
	return maxi(0, seats.find(me)) if local else 0


## The card between two players. First everything goes, then the card says who is next.
func _guard() -> void:
	_wipe()
	phase = "card"
	_listen(false)
	var a := _first()
	var who: int = [a, 1 - a, 1 - a, a, 0][_turn]
	me = seats[who]
	var they := people[1 - who].title
	if _turn < 2:
		_go = _begin_build
		hud.open_guard(people, who, _turn == 0, "You hide", "%s for the whole yard. Hide in the barrel or in the haystack, and leave something in the other one to keep %s busy." % [DuelWords.minutes(Duel.BUILD_MINUTES), they])
	elif _turn < 4:
		_go = _begin_search
		hud.open_guard(people, who, false, "You search", "%s is somewhere in the yard. You have %s, and you see it only from outside." % [they, DuelWords.minutes(Duel.SEARCH_MINUTES)], _turn == 2) # whoever hid last searches first
	else:
		_go = _begin_reveal
		hud.open_guard(people, -1, false, "", "Sit down together. Everything is cut open now, and you see what the other one did.")
	refresh()


## The button on the card was pressed. Everything of the last player has been gone since the card came, so there may be sound.
func _cover_opening() -> void:
	_listen()
	audio.play("click", -4.0)
	if hud.cover.counting() or local:
		audio.cue("match_strike")


func _card_done() -> void:
	_listen()
	hud.release_focus_now()
	var next := _go
	_go = Callable()
	if next.is_valid():
		next.call()


# --- Two computers -----------------------------------------------------------------------------------------------

func _open_online(says: String = "") -> void:
	phase = "online"
	local = false
	people = DuelWho.across("")
	Settings.put("name", DuelGuard.name_of(hud.name_me.text))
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
	s.my_name = DuelGuard.name_of(Settings.get_value("name"))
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
	s.signed.connect(_hear_noise)
	_silent = false
	hud.online_says.text = "Calling…"
	if code == "":
		line.start(tidy)
	else:
		line.join(tidy, code)


func _room_open(code: String) -> void:
	if phase == "online" and not me.here:
		audio.cue("page")
		hud.open_online(SocketLink.address() != "", code, "")


## Keeps the picture beside the words of the lobby true, and goes on once both have said hello.
func _run_lobby(dt: float) -> void:
	if not phase in ["online", "met"]:
		return
	var l := hud.lobby
	var mine := DuelGuard.name_of(Settings.get_value("name"))
	l.you = mine if mine else "You"
	l.met = phase == "met"
	l.them = people[1].title
	l.here = line != null and line.state in [SocketLink.TOGETHER, SocketLink.AWAY]
	l.waiting = line != null and line.state == SocketLink.ALONE
	l.relay = ("silent" if _silent else "") if line == null else "calling" if line.state in [SocketLink.IDLE, SocketLink.DIALING] else "lost" if line.state == SocketLink.BROKEN else "there"
	hud.copy.visible = not l.met
	if phase == "met" and not hud.question.visible:
		_met_for += dt
		if _met_for > MET:
			_new_round()


func _seat_changed() -> void:
	if phase == "online" and me and me.known: # a moment to see who it is
		people = DuelWho.across(me.their_name)
		phase = "met"
		_met_for = 0.0
		audio.cue("duel_ready")
		hud.online_says.text = "%s is here." % people[1].title
		hud.copy.visible = false
	elif phase == "built" and me.playing():
		_to_search()
	elif phase in ["build", "built", "search", "searched", "home", "result"]:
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
	hud.open_news(people, "Match %d" % me.round_ if me.round_ > 1 else "%s and you" % people[1].title if people[1].known else "", "You hide",
		"You both have the same yard, and %s to work in it. Hide in the barrel or in the haystack, and leave something in the other one to keep them busy." % DuelWords.minutes(Duel.BUILD_MINUTES), "Get to work", [0] as Array[int])
	refresh()


func _to_search() -> void:
	_wipe()
	phase = "card"
	_go = _begin_search
	_look_from_outside("haystack")
	hud.open_news(people, "Both are hidden", "Now find them", "You have %s for the whole yard, and you see it only from outside. %s is searching yours." % [DuelWords.minutes(Duel.SEARCH_MINUTES), people[1].title],
		"Start searching", [0] as Array[int], "lantern")
	refresh()


## The other player is gone. What is known already stays.
func _ended(reason: String) -> void:
	if phase in ["online", "met"]:
		_drop_seats()
		_silent = reason in ["unreachable", "silence"]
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
	hud.open_news(people, "", why[0].replace("They", people[1].title) if people[1].known else why[0], why[1].replace("The other player", people[1].title), "To the start", [1] as Array[int], "shape")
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
		rig.settle(f[0], f[1], f[2], f[3], f[4], f[5], f[6])
		audio.night("cellar" if id == "barrel" else "yard")
	else:
		view = BarrelView.new() if id == "barrel" else HaystackView.new()
		add_child(view)
		view.open(Place.by_id(id), rig, audio)
		_views[id] = view
		_framed[id] = [rig.home, rig.home_half, rig.home_yaw, rig.home_pitch, rig.bounds, rig.closest, rig.widest]
	rig.standard(0)
	rig.snap()


func _begin_build() -> void:
	phase = "build"
	yard = Duel.new_yard()
	past.clear()
	_approach = 0.0
	hud.cards.fold = bool(Settings.get_value("duel_taught"))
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
	hud.cards.show_place(yard.here)
	hud.show_panel("methods")
	_show(true)


func _show(at_once: bool = false) -> void:
	view.show_state(yard.place(), 0, false, true)
	view.hider.visible = true
	DuelHat.dress(view.hider, _me_index())
	view.seat_player(yard.place(), at_once)


func _change(next: YardState) -> void:
	var elsewhere := next.here != yard.here
	yard = next
	_teach("")
	_look_for_weak()
	_hover = null if elsewhere else _hover
	if elsewhere:
		_done = null
		_enter_yard()
	else:
		_show()
	refresh()


## What would find the hider at once is looked for again after every job. It stays in the panel on this screen.
func _look_for_weak() -> void:
	_weak = DuelWeak.new(yard)
	_weak_shown = false


func _run_weak() -> void:
	if _weak == null or _weak_shown or not _weak.step(2500):
		return
	_weak_shown = true
	hud.cards.show_weak(_weak.found)
	var says := _weak.warning()
	if says and _warned == "" and not hud.covered():
		hud.say(says)
	_warned = says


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
	_end_stroke()
	past.append(yard)
	audio.play("step")
	_change(Duel.walk(yard, id))


func undo() -> void:
	if phase != "build" or past.is_empty():
		return
	_end_stroke() # a mouse that is still down begins nothing new
	audio.play("undo")
	_change(past.pop_back())


func restart() -> void:
	if phase != "build" or yard.jobs.is_empty():
		return
	_end_stroke()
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
	else:
		if _weak == null:
			_look_for_weak()
		_weak.step(1 << 40)
		text += "\n\n" + _weak.summary(yard.here)
	hud.ask("Stay here?", text, "Stay here", "Not yet", func(yes: bool) -> void:
		if yes and phase == "build":
			_be_ready())


func _be_ready() -> void:
	audio.play("click", -4.0)
	var y := yard
	if not local or _turn == 1: # both have seen the pictures
		Settings.put("duel_taught", true)
	if local:
		me.be_ready(y)
		_turn += 1
		_guard()
		return
	phase = "built"
	_end_stroke()
	_hover = null
	_teach("")
	hud.show_panel("tabs")
	me.be_ready(y)
	if phase == "built":
		if me.playing():
			_to_search()
		else:
			_sit_down()
			refresh()


# --- Waiting in the own hideout ----------------------------------------------------------------------------------
# Nothing here may follow from what the other one does in our yard: the yard is shown as it was built, and the noises and the
# words come by a clock of their own.

const SIT: Dictionary[String, Array] = {
	"barrel": ["You are hidden. Sit still.", "It smells of last year's wine, and of your socks.", "You count the staves. You lose count, and start again.", "Something drips. It is not you, you think.",
		"Your left foot has gone to sleep. You envy it.", "You try to remember if you closed the henhouse."],
	"haystack": ["You are hidden. Sit still.", "There is a stalk in your collar. There is always a stalk.", "Something small lives here too. You agree to share.", "Do not sneeze. Do not think about sneezing.",
		"Hay is warm. Nobody ever says that hay is also loud.", "You try to remember if you closed the henhouse."]}


func _sit_down() -> void:
	_sitting = 0.0
	_sat = -1
	if not _calm():
		_close_up(DuelStory.seats(yard), 3.4, 1.4)


func _sit(dt: float) -> void:
	_sitting += dt
	var n := int(_sitting / 8.0)
	if n == _sat:
		return
	_sat = n
	var here := "barrel" if view is BarrelView else "haystack"
	if here == yard.here:
		hud.say_clue(SIT[here][n % SIT[here].size()])
	else:
		hud.say_clue("Nobody is in here. That was the idea." if yard.jobs.size() > 1 else "")
	audio.cue(["hider_breath", "drip" if here == "barrel" else "owl", "hider_sigh", "cloth"][n % 4], -6.0)


## Between the notebook and the own hideout, while the other one still searches.
func _home_or_notes() -> void:
	audio.play("click", -4.0)
	hud.stage.clear() # a "Found" from our own search would look as if it was about us
	_marks.clear()
	if phase == "searched" and not local:
		phase = "home"
		yard = me.yard # as it was built, never as it is by now
		hud.show_panel("tabs")
		_open_place(yard.here)
		_show_own(yard.here)
		_sit_down()
	elif phase == "home":
		phase = "searched"
		yard = null
		hud.show_panel("notes")
		_look_at(me.book.here if me.book.here else Duel.PLACES[0])
		hud.show_log(me.book.history)
		hud.say_clue("")
	refresh()


func _show_own(id: String) -> void:
	var s := yard.places[id]
	view.begin_night(s)
	view.set_clock(_approach if phase == "built" else 1.0, -1.0, phase == "built") # the soldiers are on their way, or here
	view.show_state(s, 0, false, true)
	view.hider.visible = id == yard.here
	DuelHat.dress(view.hider, _me_index())
	view.seat_player(s, true)


# --- Small noises ------------------------------------------------------------------------------------------------

func _make_noise(what: String) -> void:
	if local or me == null or not me.send_sign(what):
		return
	hud.stage.noise(people[0], what)
	_sound_of(what)


func _hear_noise(what: String) -> void:
	hud.stage.noise(people[1], what)
	_sound_of(what)


func _sound_of(what: String) -> void:
	match what:
		"knock":
			audio.play("knock")
		"whistle":
			audio.cue("whistle")
		"laugh":
			audio.cue("soldier_laugh")


# --- What they bring ---------------------------------------------------------------------------------------------

## Shows what a method reaches, from one side after another. Only the shape of it: what it would find is not for the hider.
func _teach(what: String) -> void:
	if what != "" and phase != "build":
		return
	_lesson = what
	_lesson_for = 0.0
	_lesson_at = -1
	_lesson_book = null
	_marks.clear()


func _run_lesson(dt: float) -> void:
	if _lesson == "" or yard == null:
		return
	if _lesson_book == null:
		_lesson_book = Duel.begin_search(yard).book
	_lesson_for += dt
	var n := int(_lesson_for / 0.8)
	if n == _lesson_at:
		return
	_lesson_at = n
	var p := Duel.place(yard.here)
	var aims := p.aims(_lesson).filter(func(at: Variant) -> bool: return p.aim_problem(_lesson_book.outsides[yard.here], _lesson, at) == "")
	if _weak and _weak.found.has(_lesson): # these first
		aims = _weak.found[_lesson]
	if aims.is_empty():
		return
	_marks.show_reach(_lesson, _lesson_book.outsides[yard.here], aims[(n * maxi(1, int(aims.size() * 0.38)) + 2) % aims.size()])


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
	out.who = 1 - _me_index()
	add_child(out)
	out.open(id, rig, audio)
	out.breath.connect(_hold_breath)
	if me and me.book and phase in ["search", "searched"]:
		out.show_book(me.book)


## The crickets stop, a heart beats, the dark comes nearer. The same for every action, whatever the answer will be.
func _hold_breath(on: bool) -> void:
	hud.stage.calm = _calm()
	hud.stage.hold(on)
	audio.hush(1.0 if on else 0.0)
	if on:
		audio.play("heart", -5.0)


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
		"built", "home":
			audio.play("layer")
			_open_place(id)
			_show_own(id)
			_sat = -1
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
	hud.say_clue("%s…" % DuelWords.action(action) if not action.method in ["walk", "give_up"] else "")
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
	hud.notebook.freshen(reply.clues)
	hud.show_log(me.book.history, true)
	audio.play("chalk", 4.0)
	if reply.cough != "":
		audio.play("cough")
	hud.say_clue(reply.text, DuelWords.sign_of(me.book.history[-1]), true)
	if reply.found:
		hud.stage.stamp("Found")
	if me.done:
		_searched()
	refresh()


func _searched() -> void:
	phase = "searched"
	if me.book.found:
		audio.play("found")
		audio.cue("hider_gasp")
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
	elif phase in ["searched", "home"] and not me.verdict.is_empty():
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
		for i in 2:
			stories.append(DuelStory.new(people[i], people[1 - i], seats[1 - i].yard, seats[i].book.history))
		if _first() == 0: # the search that was done first is told first
			stories.reverse()
	else:
		if me.verdict.yard and me.verdict.ok:
			stories.append(DuelStory.new(people[0], people[1], me.verdict.yard, me.book.history))
		stories.append(DuelStory.new(people[1], people[0], me.yard, me.search.book.history))
	if stories.size() == 2:
		var w := DuelStory.compare(stories[0], stories[1])
		if w:
			wins[stories[0 if w > 0 else 1].searcher.index] += 1
		else:
			draws += 1
		if local:
			_boards[_pair_key()] = [wins[0], wins[1], draws]
	_tell_story(0)


## What a story is told in: first the bait, then the hideout, then every step of the searcher, and how it ended.
func _make_beats(s: DuelStory) -> void:
	_beats.clear()
	if s.work_at[s.other] > 0:
		_beats.append({"kind": "bait", "k": 0, "place": s.other, "number": "", "line": "%s, for show" % DuelWords.PLACE[s.other], "note": "", "hot": false})
	_beats.append({"kind": "hide", "k": 0, "place": s.hideout(), "number": "", "line": "The hideout", "note": DuelWords.minutes(s.built_in()), "hot": false})
	for k in s.history.size():
		var h := s.history[k]
		var close: bool = k == s.nearest and s.near[k] >= 0 and s.near[k] <= DuelStory.CLOSE
		var kind := "slow" if h.reply.found or close else "walk" if h.action.method == "walk" else "act"
		_beats.append({"kind": kind, "k": k, "place": s.place(k + 1), "number": str(k + 1), "line": DuelWords.action(h.action),
			"note": "found" if h.reply.found else ("%d tile%s" % [s.near[k], "" if s.near[k] == 1 else "s"] if s.near[k] > 0 else "a stave") if close else "%d min" % s.price[k] if s.price[k] else "",
			"hot": h.reply.found or close})
	if not s.found or s.history.is_empty():
		_beats.append({"kind": "end", "k": s.history.size(), "place": s.hideout(), "number": "", "line": "In plain sight" if s.found else "Never found", "note": "", "hot": false})


func _tell_story(which: int) -> void:
	phase = "reveal"
	story = which
	var s := stories[story]
	hud.result.close()
	hud.stage.calm = _calm()
	_make_beats(s)
	hud.show_panel("story")
	hud.set_story(s.title(), _beats)
	hud.to_result.text = "To the result" if story == stories.size() - 1 else "The other search"
	audio.cue("card_open")
	_set_hold(false)
	_to_step(0)
	refresh()


func _to_step(i: int) -> void:
	var s := stories[story]
	step = clampi(i, 0, _beats.size() - 1)
	var b := _beats[step]
	_step_for = 0.0
	_acted = false
	_pulse = 0.0
	_marks.clear()
	hud.stage.clear()
	hud.follow_story(step)
	audio.hush(0.0)
	var where: String = DuelWords.THE[b.place]
	match b.kind:
		"bait":
			_draw_yard(s, 0, b.place)
			_wide(9.0)
			hud.step_title.text = "%s worked here" % s.owner.subject()
			hud.step_text.text = "%s in %s, and nobody inside. It was bait." % [DuelWords.minutes(s.work_at[b.place]), where]
			audio.cue("reveal_step")
		"hide":
			_draw_yard(s, 0, b.place)
			if _calm():
				_wide(9.0)
			else:
				_close_up(DuelStory.seats(s.yards[0]), 3.0, 9.0)
				rig.snap()
			hud.step_title.text = s.owner.say("was in %s" % where, "were in %s" % where)
			hud.step_text.text = "After %s of work." % DuelWords.minutes(s.built_in())
			audio.cue("hider_breath")
		"end":
			_draw_yard(s, b.k, b.place)
			if not _calm():
				_close_up(DuelStory.seats(s.yards[b.k]), 3.6, 2.0)
			hud.step_title.text = "In plain sight" if s.found else "%s never found" % s.owner.say("was", "were")
			hud.step_text.text = s.closest()
			if s.bait_worked():
				hud.step_text.text += " %s kept %s busy for %s." % [DuelWords.PLACE[s.other], s.searcher.object(), DuelWords.minutes(s.minutes_at[s.other])]
			hud.stage.stamp("In plain sight" if s.found else "Never found", s.found)
			audio.play("found" if s.found else "safe")
		_:
			var h := s.history[b.k]
			_draw_yard(s, b.k, b.place)
			_marks.show_step(s, b.k)
			if b.kind == "slow" and not _calm():
				var p := s.path(b.k)
				var tiles := DuelStory.seats(s.yards[b.k])
				if not p.is_empty():
					tiles.append_array(p.went)
				_close_up(tiles, 2.6, 2.6)
			else:
				_wide(2.6)
			hud.step_title.text = DuelWords.action(h.action)
			hud.step_text.text = "%s left. " % DuelWords.minutes(h.reply.minutes_left + s.price[b.k])
			if h.action.method in SOUND:
				audio.play(SOUND[h.action.method], -4.0)
			if b.kind == "slow":
				audio.hush(1.0)


const SOUND: Dictionary[String, String] = {"knock": "knock", "rod": "rod", "stab": "stab", "dog": "sniff", "dig": "pitch", "cart": "pitch", "walk": "step",
	"prise": "boards", "chop": "boards", "pour": "bail"}


## What came of it, once the picture shows it.
func _after_step(s: DuelStory, b: Dictionary) -> void:
	var h := s.history[b.k]
	_draw_yard(s, b.k + 1, b.place)
	hud.step_text.text = "%s  %s left." % [h.reply.text, DuelWords.minutes(h.reply.minutes_left)]
	if h.reply.found:
		hud.stage.stamp("Found")
		audio.play("found")
		audio.cue("reveal_found")
	elif b.kind == "slow":
		var d := s.near[b.k]
		_marks.show_gap(s.links[b.k], "a stave" if d == 0 else "1 tile" if d == 1 else "%d tiles" % d)
		hud.step_title.text = "So close"
		hud.step_text.text = "%s: %s from %s." % [DuelWords.action(h.action), DuelStory.distance(d).replace(" away", ""), s.owner.object()] if d > 0 \
			else "%s, and %s right behind the stave." % [DuelWords.action(h.action), s.owner.object()]
		audio.cue("near_miss")
	elif b.place == s.other and not h.action.method in ["walk", "give_up"]:
		var gone := 0
		var first := true
		for i in b.k + 1:
			if s.history[i].action.place == s.other:
				gone += s.price[i]
				first = first and (i == b.k or s.history[i].action.method == "walk")
		hud.step_text.text = "%s  Nobody is in there. %s gone on it so far." % [h.reply.text, DuelWords.minutes(gone)]
		if first and s.work_at[s.other] > 0:
			hud.stage.stamp("Bait", false)
			audio.cue("coin")


func _draw_yard(s: DuelStory, k: int, id: String) -> void:
	var fresh: bool = view == null or view != _views.get(id)
	_open_place(id)
	var state := s.yards[k].places[id]
	if fresh or k == 0:
		view.begin_night(state)
		view.set_clock(1.0, -1.0, false)
	view.show_state(state, 0, false, true)
	view.hider.visible = s.yards[k].here == id
	DuelHat.dress(view.hider, s.owner.index)
	view.seat_player(state, true)


func _wide(pace: float) -> void:
	rig.standard(0)
	rig.pace = pace
	if pace > 8.0:
		rig.snap()


## Goes near these tiles, in the part of the window beside the panel.
func _close_up(tiles: Array[Vector2i], margin: float, pace: float) -> void:
	if tiles.is_empty():
		return
	var low := Vector3(INF, INF, 0)
	var high := Vector3(-INF, -INF, 0)
	for t in tiles:
		low = low.min(Vector3(t.x, 6.0 - t.y, 0))
		high = high.max(Vector3(t.x + 1.0, 7.0 - t.y, 0))
	rig.frame(low, high, margin, rig.home_yaw * 0.6, rig.home_pitch * 0.7)
	var win := get_viewport().get_visible_rect().size
	if hud.panel.visible:
		rig.to_focus.x -= rig.to_distance * tan(deg_to_rad(CameraRig.FOV_V / 2)) * win.x / win.y * (DuelHud.EDGE + hud.panel_width()) / win.x
	rig.pace = pace


func _set_hold(on: bool) -> void:
	_hold = on
	hud.hold.text = "Go on" if on else "Hold"


func _pick_step(k: int) -> void:
	if phase == "reveal":
		_set_hold(true)
		_to_step(k)


## How far the searcher's way is drawn after t seconds of a step. The last bit of a slow one takes its time.
static func way_in(t: float, slow: bool) -> float:
	if not slow:
		return smoothstep(0.0, 1.0, clampf((t - 0.25) / 0.6, 0.0, 1.0))
	if t < 1.1:
		return 0.5 * smoothstep(0.0, 1.0, clampf((t - 0.5) / 0.6, 0.0, 1.0))
	return minf(1.0, 0.5 + 0.5 * (t - 1.1) / 2.3)


func _run_story(dt: float) -> void:
	_step_for += dt
	var s := stories[story]
	var b := _beats[step]
	var slow: bool = b.kind == "slow"
	if b.kind in ["act", "slow", "walk"]:
		var part := way_in(_step_for, slow)
		_marks.go_to(part)
		if slow and part < 1.0:
			view.hider.act(dt, 1.0, 0.0, 0.0, "", 0.0, 0.3)
			_pulse -= dt
			if _pulse <= 0.0:
				_pulse = lerpf(0.8, 0.42, part)
				audio.play("heart", lerpf(-6.0, 1.0, part))
		if not _acted and part >= 1.0:
			_acted = true
			_after_step(s, b)
	elif b.kind == "hide" and not _acted and _step_for > 1.5:
		_acted = true
		_wide(1.7)
	if not _hold and step < _beats.size() - 1 and _step_for > STEP[b.kind]:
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
	_marks.clear()
	hud.stage.clear()
	audio.hush(0.0)
	hud.show_panel("")
	_wide(2.0)
	var title := ""
	var note := ""
	var counts: bool = stories.size() == 2 and (local or me.verdict.ok)
	if not counts:
		title = "No result"
		note = "%s. This match does not count." % me.verdict.reason
	else:
		var w := DuelStory.compare(stories[0], stories[1])
		if w == 0:
			title = "A draw"
			note = "Both found, with as much time left." if stories[0].found else "Two good hideouts, or two bad searchers."
		else:
			var won := stories[0 if w > 0 else 1]
			var lost := stories[1 if w > 0 else 0]
			title = won.searcher.say("wins", "win")
			note = "%s found %s, and %s found nobody." % [won.searcher.title, won.owner.object(), lost.searcher.object()] if not lost.found \
				else "Both were found. %s had %s left, %s only %s." % [won.searcher.title, DuelWords.minutes(won.left), lost.searcher.object(), DuelWords.minutes(lost.left)]
		if draws:
			note += " %s so far." % ("One draw" if draws == 1 else "%d draws" % draws)
	var r := hud.result
	r.title = title
	r.note = note
	r.people = people
	r.stories = stories.duplicate()
	r.awards = DuelAwards.give(stories) if counts else ([] as Array[Dictionary])
	r.wins = wins
	r.draws = draws
	r.open(_calm())
	hud._lay_out() # the noises make room for the score
	hud.result_title.text = "Another one?"
	hud.result_hint.text = "%s hides first next time." % people[seats[0].round_ % 2].title if local else "The yard is as good as new."
	hud.onward.text = "Another match"
	hud.replay.text = "Watch again"
	hud.fresh.text = "Leave"
	audio.play("safe")
	audio.cue("win" if title != "A draw" and title != "No result" else "lose")
	refresh()
	if not hud.cover.held:
		hud.onward.grab_focus(true)


func _another() -> void:
	if phase != "result":
		return
	audio.play("click", -4.0)
	for s in seats:
		s.play_again()
	if local:
		_guesses = [{}, {}]
		for i in 2: # the two seats tell each other
			await get_tree().process_frame
			if not is_inside_tree() or phase != "result":
				return
		_turn = 0
		_guard()
	else:
		refresh()


# --- Words -------------------------------------------------------------------------------------------------------

func refresh() -> void:
	var building := phase == "build"
	var hunting := phase in ["search", "searched"]
	hud.dock_build.visible = building
	hud.dock_hunt.visible = hunting or phase == "home"
	hud.method_row.modulate.a = 1.0 if hunting else 0.0
	hud.home.visible = not local and phase in ["searched", "home"] and me != null and me.verdict.is_empty()
	hud.home.text = "Back to the notebook" if phase == "home" else "Back to your hideout"
	hud.dock_story.visible = phase == "reveal"
	hud.dock_result.visible = phase == "result"
	hud.dock_search.visible = false
	hud.layers.visible = false
	hud.fresh.visible = phase == "result"
	hud.evening.visible = false
	hud.air_info.visible = building
	hud.clock.visible = building or hunting
	if not phase in ["build", "built", "search", "searched", "home"]:
		hud.night_title.text = ""
		hud.night_brief.text = ""
	elif hunting:
		_refresh_search()
	else:
		_refresh_build()
	if phase == "home":
		hud.give_up.visible = false
		hud.walk.visible = not me.verdict.is_empty()
		hud.walk.disabled = false
		hud.walk.text = "Open the yards"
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
	hud.night_title.text = _who(me).say("hides", "hide")
	hud.night_brief.text = "You hide where you are when you say so." if phase == "build" else "This is your yard as you built it."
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
	hud.night_title.text = _who(me).say("searches", "search")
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
	if local or me == null or phase in ["start", "online", "met"]:
		return
	var they := people[1].title
	var text := ""
	match line.state:
		SocketLink.BROKEN, SocketLink.DIALING:
			text = "The connection is lost. Trying to get it back."
		SocketLink.AWAY, SocketLink.ALONE:
			text = "%s lost the connection. Their place is kept for a while." % they
		SocketLink.OVER:
			if phase in ["reveal", "result"]:
				text = "%s has left." % they
	var leave := text != ""
	if text == "":
		if me.waiting > 2.5 and not me.pending.is_empty():
			text = "No answer yet."
			leave = true
		elif phase == "build" and me.they_ready:
			text = "%s is hidden, and waits." % they
			leave = false
		elif phase == "built":
			text = "%s is still building." % they
			leave = true
		elif phase in ["searched", "home"] and me.verdict.is_empty():
			text = "%s is still searching." % they
			leave = true
		elif phase == "result" and me.want_again:
			text = "Waiting for %s." % people[1].object()
		elif phase == "result" and me.they_want_again:
			text = "%s wants another match." % they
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
		var says := name_ + (", %d min" % c.cost if c.cost else ", free") if c.ok else view.refusal(job, p, str(c.reason))
		if c.ok and job == Place.Job.COMB:
			if _comb_for != [yard, p]:
				_comb_for = [yard, p]
				_comb_says = DuelWeak.combing(yard, p)
			says += ". " + _comb_says
		hud.show_tip(says, c.ok, view.tile_rect(p))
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
	if phase in ["build", "search"]:
		hud.arrows_back(k)
	if KeyPlaces.fullscreen(k):
		Settings.put("fullscreen", not Graphics.fullscreen())
		SettingsPanel.apply_fullscreen()
		get_viewport().set_input_as_handled()
	elif not k.echo and k.keycode == KEY_ESCAPE:
		if hud.question.visible:
			hud._answered(false)
		elif phase in ["start", "online", "met"]:
			_back()
		else:
			set_paused(not hud.pause.visible)
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif KeyPlaces.undo(k) and not hud.covered():
		undo()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if not k.pressed or hud.covered() or k.meta_pressed or k.ctrl_pressed or k.alt_pressed:
		return
	var code := KeyPlaces.of(k)
	if code == KEY_TAB and hud.tab_in():
		get_viewport().set_input_as_handled()
		return
	if code == KEY_V:
		reset_view()
	elif k.keycode == KEY_N and hud.note_tab.is_visible_in_tree() and not k.echo:
		hud.fold_notes(not hud.notes_folded)
	elif k.keycode == KEY_SPACE and phase == "reveal" and not k.echo:
		_set_hold(not _hold)
		get_viewport().set_input_as_handled()
	var n := code - KEY_1
	var step_: Dictionary[int, Vector3i] = {KEY_LEFT: Vector3i(-1, 0, 0), KEY_RIGHT: Vector3i(1, 0, 0), KEY_UP: Vector3i(0, -1, 0), KEY_DOWN: Vector3i(0, 1, 0)}
	var enter := (code == KEY_ENTER or code == KEY_SPACE) and not k.echo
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


## The card between two players is silent, whatever is set meanwhile.
func _listen(on := true) -> void:
	AudioServer.set_bus_mute(0, not on or not bool(Settings.get_value("sound")))


func _on_setting(key: String) -> void:
	if key == "sound":
		_listen(not (local and phase == "card" and hud.cover.visible and not hud.cover.counting()))
		hud.sound.set_pressed_no_signal(bool(Settings.get_value("sound")))
		hud.sound.queue_redraw()


func set_paused(on: bool) -> void:
	if on == hud.pause.visible:
		return
	hud.open_pause(on)
	_end_stroke()
	_drag = 0
	if not on and not hud.cover.visible:
		hud.release_focus_now()


func quit() -> void:
	if not Shutters.leave(get_tree()): # the goodbye goes out in the meantime
		return
	Settings.write()
	set_process(false) # nobody sits anywhere any more
	set_process_input(false)
	hud.process_mode = PROCESS_MODE_DISABLED
	_drop_seats()
	audio.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and audio:
		quit()
	elif what == NOTIFICATION_EXIT_TREE:
		if Settings.bus.changed.is_connected(_on_setting):
			Settings.bus.changed.disconnect(_on_setting)
	elif what == NOTIFICATION_PREDELETE:
		for id in _views: # the place that is not on the screen belongs to nobody else
			if is_instance_valid(_views[id]) and _views[id].get_parent() == null:
				_views[id].free()


func _process(dt: float) -> void:
	dt = minf(dt, 0.25)
	if not local:
		_tell() # the connection changes by itself
		_run_lobby(dt)
		var may: bool = me != null and me.known and not me.their_signs.is_empty() and not phase in ["start", "online", "met"]
		hud.signs.visible = may and not hud.covered()
		if may:
			hud.signs.refresh(me.here, me.signs_left)
	else:
		hud.signs.visible = false
	audio.follow("duel_" + phase, "duel")
	match phase:
		"build":
			_approach += (1.0 - yard.minutes_left / yard.minutes_total - _approach) * (1.0 - exp(-dt / 0.16))
			view.idle(dt)
			_point_build()
			_run_lesson(dt)
			_run_weak()
		"built", "home":
			view.idle(dt)
			_sit(dt)
			view.hover(job, null, false)
			hud.show_tip("", true, Rect2())
		"search", "searched":
			_point_search()
		"reveal":
			view.idle(dt)
			if not hud.covered():
				_run_story(dt)
		"result":
			view.idle(dt)
	_light_tile()
