class_name FarmSounds
extends Node
## What is heard in the kitchen, and under it. It only listens: to the Visit, and to how far the camera has sunk.
##
## Nearly everything exists twice, as it sounds in the room and as it comes through the boards, and both play together. below slides
## from one to the other. There is hardly any music: a clock, rain, a stove, and one low note that is there for a while before
## anybody notices. At the turn the clock stops, and then there is nothing.
##
##   begin(visit, creaky)   the visit starts. creaky: the boards that creak, from the left. Each has a voice of its own
##   below                  0 in the kitchen, 1 under the floor. ear: the board one lies under. Set them every frame
##   evening()              the kitchen before he comes, while the farmer works. job(id), point(board)
##   dawn()                 the morning after
##
## At the window he winds his watch, and from then on it ticks beside the clock. In the turn the clock stops first, and a little later
## one hears that he shuts the watch: by himself, or as the noise to breathe under, when he has no glass to put down.
##
## From the Visit come: boots, from where officer and farmer are; chairs and the watch, from the poses (POSES); the pen, from each
## note; breath, from the three; and with heard(kind, board, loud) everything that has a name in KINDS. Unknown names are silent.

const DIR := "res://assets/audio/farm/"
## "crack": his breath between the boards, heard from below only.
## How many there are of each, how loud, and where one hears it. "both": a file for above and one for below. "room": above, and dull
## from below. "folk": under the floor, by one of the three. "self": in one's own head, whatever else is taken away.
const KINDS := {
	"boot": [6, -3.0, "both"], "slipper": [4, -13.0, "both"], "creak": [2, -4.0, "both"], "chair": [2, -5.0, "both"],
	"glass": [2, -6.0, "both"], "key_ring": [1, -6.0, "both"], "key_roll": [1, -7.0, "both"], "knee": [1, -4.0, "both"], "table": [1, 0.0, "both"],
	"milk": [1, -9.0, "room"], "pen": [3, -5.0, "room"], "pen_down": [1, -8.0, "room"], "book_open": [1, -12.0, "room"],
	"book_shut": [1, -8.0, "room"], "wind": [1, -12.0, "room"], "watch_open": [1, -13.0, "room"], "watch_shut": [1, -4.0, "room"], "crack": [2, -5.0, "crack"], "pump": [2, -5.0, "room"], "poke": [1, -3.0, "room"],
	"wire": [1, -13.0, "both"], "key_soft": [1, -10.0, "room"], "key_up": [1, -10.0, "room"],
	"gloves": [1, -11.0, "room"],
	"swallow": [2, -14.0, "room"], "laugh": [2, -9.0, "room"], "coat": [1, -14.0, "room"], "mat": [1, -9.0, "room"],
	"door_knock": [1, -3.0, "room"], "door_open": [1, -8.0, "room"], "door_shut": [1, -4.0, "room"], "cup": [2, -11.0, "room"],
	"nail": [1, -5.0, "room"], "rug": [1, -8.0, "room"], "sweep": [1, -12.0, "room"], "blanket": [1, -12.0, "room"],
	"board_lift": [1, -4.0, "room"], "hum": [1, -13.0, "room"], "hum_slow": [1, -16.0, "room"], "hum_last": [1, -13.0, "room"],
	"clock_warns": [1, -9.0, "room"],
	"calm": [2, -20.0, "folk"], "short": [2, -17.0, "folk"], "tickle": [1, -10.0, "folk"], "cough": [1, -1.0, "folk"],
	"cough_swallowed": [1, -9.0, "folk"], "sob": [2, -9.0, "folk"], "hands": [2, -13.0, "folk"], "shift": [3, -13.0, "folk"], "key_ping": [1, -9.0, "folk"],
	"breath_in": [2, -10.0, "self"], "breath_out": [2, -13.0, "self"], "breath_burst": [1, -2.0, "self"], "dust": [3, -19.0, "self"],
	"light": [1, -5.0, "self"], "morning_after": [1, -9.0, "self"],
}
## What others may call them.
const ALSO := {"step": "boot", "glass_down": "glass", "chair_scrape": "chair", "gasp": "breath_burst", "breath": "short", "watch": "watch_shut", "key_rug": "key_soft", "key_falls": "key_ping", "glove": "gloves", "pour": "milk",
	"door": "door_open", "knock": "door_knock", "wipe": "mat", "kneel": "knee", "watch_close": "watch_shut", "table_move": "table", "write": "pen"}
## What somebody makes heard by beginning to do something: after so many seconds, that.
const POSES := {
	&"sit": [[0.0, "chair"], [0.35, "coat"]], &"enter": [[0.0, "door_open"], [1.3, "door_shut"]], &"outside": [[0.0, "door_open"], [1.1, "door_shut"]],
	&"bend": [[0.0, "coat"]], &"reach": [[0.4, "cup"]], &"kettle": [[0.5, "cup"]], &"wipe": [[0.0, "mat"]],
	&"watch": [[0.6, "watch_open"]], &"wind": [[0.0, "wind"]], &"kneel": [[0.0, "knee"]], &"gloves": [[0.0, "gloves"]], &"drink": [[0.4, "swallow"], [1.3, "swallow"]],
	&"notebook": [[0.0, "book_open"]], &"pour": [[0.0, "milk"]],
}
const LOOPS := {"rain": "Rain", "stove": "Stove", "clock": "Clock", "kettle": "Kettle", "kettle_sings": "Kettle Sings", "ears": "Ears", "watch": "Watch", "note": "Low Note"}
const JOBS := {"nail": "nail", "rug": "rug", "table": "table", "tidy": "cup", "sawdust": "sweep", "blanket": "blanket", "move": "shift"}
const THREE := ["Folk 1", "Folk 2", "Folk 3"]
const THROUGH_WOOD := 430.0
const IN_THE_HEAD := 330.0 ## What is left of the world while the breath is held.
const AGAIN := 0.25 ## The same within this time is one sound told twice.
const NOTE_FROM := 40.0 ## The low note begins here, so softly that nobody can say when.
const NOTE_WHOLE := 190.0
const LIFT := 2.0
const ROLLS_AFTER := 0.55 ## The key rings on the boards, and then it rolls.
const FALLS_FOR := 0.9 ## It has gone through the crack, and for so long there is nothing.
const WATCH_ALONE := 2.6
const PUMPS := 1.05 ## Seconds for one stroke of the milk can.

var below := 0.0
var ear := 7.0
var visit: Object
var silent := false ## The turn: no clock, no rain, nothing that is not him.
var _streams: Dictionary[String, Array] = {}
var _voices: Array[AudioStreamPlayer] = []
var _loops: Dictionary[String, AudioStreamPlayer] = {}
var _db: Dictionary[String, float] = {}
var _next: Dictionary[String, int] = {}
var _began: Dictionary[String, float] = {}
var _later: Array[Array] = [] ## [when, name, bus side, louder]
var _creaky: Array[int] = []
var _heart: AudioStreamPlayer
var _beat_in := 0.0
var _clock := 0.0
var _held := 0.0 ## For how long the breath has been held, 0 when it is not.
var _dulled := 0.0
var _boards := {"officer": -1, "farmer": -1}
var _poses := {"officer": &"", "farmer": &""}
var _breath_in: Array[float] = [0.4, 1.7, 2.6]
var _tickled: Array[bool] = [false, false, false]
var _was_cough: Array[float] = [0.0, 0.0, 0.0]
var _sing := 0.0
var _pours := false ## The rain, for a while.
var _pump_in := 0.0
var _seated := {"officer": false, "farmer": false}
var _hummed := false
var _ticking := false
var _crack_in := 0.0
var _clock_stops := -1.0
var _present := false
var _turned := false ## The low note has said what it had to say.


func _ready() -> void:
	AudioBuses.make()
	for key: String in KINDS:
		var how: Array = KINDS[key]
		if how[2] == "both":
			_load(key + "_up", _count(key, how[0]))
			_load(key + "_down", _count(key, how[0]))
		elif key in ["calm", "short", "tickle", "cough"]:
			for i in 3:
				_load("folk%d_%s" % [i + 1, key], how[0])
		else:
			_load(key, 3 if key == "cough_swallowed" else how[0])
	for i in 20:
		_voices.append(_player("Farm"))
	_heart = _player("Heart")
	_heart.stream = load("res://assets/audio/heart.ogg")
	for file: String in LOOPS:
		var p := _player(LOOPS[file])
		var s: AudioStreamOggVorbis = load(DIR + file + ".ogg")
		s.loop = true
		p.stream = s
		_loops[file] = p
	for bus: String in LOOPS.values() + THREE + ["Farm", "Farm Air", "Farm Room", "His Up", "His Down", "My Up", "My Down", "Heart"]:
		_db[bus] = AudioBuses.SILENT
		AudioBuses.fade(bus, AudioBuses.SILENT)


func _exit_tree() -> void:
	stop()


static func _count(key: String, n: int) -> int:
	return 6 if key == "creak" else n


func _load(key: String, n: int) -> void:
	var list: Array[AudioStream] = []
	for i in n:
		list.append(load(DIR + key + ("_%d" % (i + 1) if n > 1 else "") + ".ogg"))
	_streams[key] = list


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


# --- What happens ---------------------------------------------------------------------------------------------------

## The kitchen by itself: rain on the window, the stove, the clock.
func evening() -> void:
	_forget()
	_present = true
	for file: String in _loops:
		if file != "watch" and not _loops[file].playing:
			_loops[file].play()


func begin(visit_: Object, creaky: Array[int] = []) -> void:
	evening()
	visit = visit_
	_creaky = creaky
	visit.connect("spoke", _on_spoke)
	visit.connect("noted", _on_noted)
	visit.connect("heard", heard)
	visit.connect("beat_began", _on_beat)
	visit.connect("turned", _on_turned)
	visit.connect("ended", _on_ended)


func _forget() -> void:
	if visit:
		for pair: Array in [["spoke", _on_spoke], ["noted", _on_noted], ["heard", heard], ["beat_began", _on_beat], ["turned", _on_turned], ["ended", _on_ended]]:
			if visit.is_connected(pair[0], pair[1]):
				visit.disconnect(pair[0], pair[1])
	visit = null
	silent = false
	_turned = false
	_later.clear()
	_held = 0.0
	_hummed = false
	_ticking = false
	_sing = 0.0
	_pours = false
	_seated = {"officer": false, "farmer": false}
	_was_cough = [0.0, 0.0, 0.0]
	_clock_stops = -1.0
	_boards = {"officer": -1, "farmer": -1}
	_poses = {"officer": &"", "farmer": &""}
	_tickled = [false, false, false]


## Everything stops and is let go, before the game ends or another scene begins.
func stop() -> void:
	set_process(false)
	_forget()
	for p: AudioStreamPlayer in _voices + _loops.values() + [_heart]:
		p.stop()
		p.stream = null


## A job of the evening, by its name in FarmPlace.
func job(id: String, board: int = 7) -> void:
	if JOBS.has(id):
		heard(JOBS[id], board, 1.0)


## Somebody puts a foot on this board, to know it. A board that does not creak only gives a soft step.
func point(board: int, creaks: bool) -> void:
	if creaks:
		_creak(board, 0.5, "My")
	else:
		_two("slipper", "My", -6.0)


func dawn() -> void:
	silent = false
	if not _loops.clock.playing:
		_loops.clock.play()
	_say("board_lift", "Farm Room")
	_after(1.9, "morning_after")


## A sound by name, for whoever needs one: also the cue of a line of the talk.
func cue(name_: String) -> void:
	heard(name_, int(ear), 1.0)


func heard(kind: StringName, board: float, loud: float) -> void:
	var key: String = ALSO.get(String(kind), String(kind))
	match key:
		"kettle": # it sings for as long as the Visit says so
			_sing = 1.0
			return
		"rain":
			_pours = true
			return
		"scrape": # he takes his time over it
			for i in 3:
				_after(i * 0.95, "chair")
			return
		"key":
			_stop_humming() # in the middle of a note
			_two("key_ring", "His")
			_after(ROLLS_AFTER, "key_roll")
			return
		"key_ping":
			_after(FALLS_FOR, "key_lands")
			return
		"key_lands":
			_one_of_three("key_ping", _who(board))
			return
		"pump": # by its strokes, for as long as he pumps
			return
		"watch_shut":
			_ticking = false
			_say(key, "Effects") # while the breath is held too: this one is meant to be heard
			return
	if not KINDS.has(key) or key == "boot" or key == "slipper": # those come from where somebody walks
		return
	var db := linear_to_db(clampf(loud, 0.1, 1.0)) if key in ["cough", "short"] else 0.0 # the others are as loud as they are
	if key == "creak":
		_creak(int(board), loud / 0.6, "My" if _near_farmer(board) else "His")
	elif KINDS[key][2] == "both":
		_two(key, "My" if _near_farmer(board) else "His", db)
	elif KINDS[key][2] == "folk":
		_one_of_three(key, _who(board), db)
	elif KINDS[key][2] == "crack":
		_say(key, "His Down", db)
	else:
		_say(key, "Farm Room" if KINDS[key][2] == "room" else "Effects", db)


## Whether a kind of the Visit means anything here. For the tests.
static func knows(kind: String) -> bool:
	return KINDS.has(ALSO.get(kind, kind)) or kind in ["kettle", "rain", "scrape", "key"]


func _near_farmer(board: float) -> bool:
	return visit != null and absf(visit.farmer.board - board) < absf(visit.officer.board - board)


## Which of the three lies nearest to this board.
func _who(board: float) -> int:
	var best := 0
	var lie: Array = _beds()
	for i in lie.size():
		if absf(lie[i] - board) < absf(lie[best] - board):
			best = i
	return best


func _beds() -> Array:
	var state: Variant = visit.get("state") if visit else null
	return state.folk if state and state.get("folk") else [3, 6, 9]


## He says something, and one cannot do that and hum.
func _on_spoke(_id: StringName) -> void:
	if visit.said.get("who") == &"officer":
		_stop_humming()


func _stop_humming() -> void:
	for due: Array in _later.duplicate():
		if due[1] == "hum":
			_later.erase(due)
	for p in _voices:
		if p.playing and (p.stream in _streams["hum"] or p.stream in _streams["hum_slow"]):
			p.stop()


func _on_noted(_note: Dictionary) -> void:
	_after(0.25, "pen")


func _on_beat(id: StringName) -> void:
	if ("watch" in id or "window" in id) and not _hummed: # he is content, and it is the worst thing one can hear
		_hummed = true
		_after(1.0, "hum")
	elif "leave" in id:
		silent = false # but the clock does not begin again before the morning
	elif "turn" in id and _loops.clock.playing: # an old clock gives a creak before it strikes. This one does not strike
		_say("clock_warns", "Farm Room")


func _on_turned() -> void:
	if _clock_stops < 0.0:
		_clock_stops = _clock
	silent = true
	_turned = true
	_later.clear()
	_say("pen_down", "Farm Room", 2.0)
	if _ticking and (visit.get("glass") != false or visit.notes.size() >= 3): # else it is the one noise of the turn
		_after(WATCH_ALONE, "watch_shut")


func _on_ended(how: StringName) -> void:
	if how == &"found":
		silent = true
		_later.clear()
		_two("table", "His", 2.0)
		_after(1.4, "light")
		return
	silent = false
	if how == &"clean": # the last note of his tune, which he had kept back. From outside
		_after(4.0, "hum_last")


# --- Playing --------------------------------------------------------------------------------------------------------

func _after(seconds: float, key: String, louder: float = 0.0) -> void:
	_later.append([_clock + seconds, key, louder])


func _say(key: String, bus: String, louder: float = 0.0, file: String = "", nth: int = -1) -> void:
	if file == "":
		file = key
	if _clock - _began.get(file, -1.0) < AGAIN:
		return
	_began[file] = _clock
	var list := _streams[file]
	var n: int = _next.get(file, 0)
	_next[file] = n + 1
	var p := _free_voice()
	p.stop() # before the rest: see AudioBuses
	p.stream = list[(n if nth < 0 else nth) % list.size()]
	p.bus = bus
	p.volume_db = KINDS[key][1] + louder
	p.pitch_scale = 1.0 if key.begins_with("hum") or key == "morning_after" else randf_range(0.96, 1.04)
	p.play()


## One that is silent, or else the one that has played longest.
func _free_voice() -> AudioStreamPlayer:
	var oldest := _voices[0]
	for p in _voices:
		if not p.playing:
			return p
		if p.get_playback_position() > oldest.get_playback_position():
			oldest = p
	return oldest


## Above and below at once. whose: "His" or "My".
func _two(key: String, whose: String, louder: float = 0.0, nth: int = -1) -> void:
	var n: int = nth if nth >= 0 else randi() % _streams[key + "_up"].size()
	_say(key, whose + " Up", louder, key + "_up", n)
	_say(key, whose + " Down", louder, key + "_down", n)


func _creak(board: int, loud: float, whose: String) -> void:
	var voice := _creaky.find(board)
	if voice < 0:
		voice = board
	_two("creak", whose, linear_to_db(clampf(loud, 0.1, 1.0)), voice % 3 * 2 + randi() % 2)


func _one_of_three(key: String, i: int, louder: float = 0.0) -> void:
	if key in ["calm", "short", "tickle", "cough"]:
		_say(key, THREE[i], louder, "folk%d_%s" % [i + 1, key])
	else:
		_say(key, THREE[i], louder, "", i if key == "cough_swallowed" else -1)


# --- Every frame ----------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	_clock += dt
	for due: Array in _later.duplicate():
		if _clock >= due[0]:
			_later.erase(due)
			if due[1] == "dust":
				_say("dust", "Effects", due[2])
			else:
				heard(due[1], visit.officer.board if visit else ear, db_to_linear(due[2]))
	if visit:
		_follow("officer", "His", "boot")
		_follow("farmer", "My", "slipper")
		_breathe(dt)
	_levels(dt)
	_stop_clock()


## Boots on every board he comes to, and whatever he begins to do.
func _follow(who: String, whose: String, foot: String) -> void:
	var one: Dictionary = visit.get(who)
	var at: float = one.board
	AudioBuses.lean(clampf((at - lerpf(6.5, ear, below)) / 7.0, -1.0, 1.0) * lerpf(0.55, 0.8, below), whose + " Up")
	AudioBuses.lean(clampf((at - lerpf(6.5, ear, below)) / 7.0, -1.0, 1.0) * lerpf(0.55, 0.8, below), whose + " Down")
	var board := roundi(at)
	if board != _boards[who]:
		if _boards[who] >= 0:
			var over := clampf(1.0 - absf(at - ear) / 7.0, 0.0, 1.0) * below # right above, it is the whole world
			_two(foot, whose, over * 5.0 - 5.0 * below)
			if who == "officer" and over > 0.65 and randf() < 0.6:
				_after(0.09, "dust", over * 4.0 - 4.0)
		_boards[who] = board
	if one.pose != _poses[who]:
		if _poses[who] != &"":
			if one.pose == &"wind":
				_ticking = true
			elif one.pose == &"kneel":
				_crack_in = 1.6
			for part: Array in POSES.get(one.pose, []):
				if KINDS[part[1]][2] == "both":
					_two(part[1], whose, 0.0 if who == "officer" else -4.0)
				else:
					_after(part[0], part[1])
		if one.pose == &"walk" and _seated[who]:
			_two("chair", whose, -3.0)
			_after(0.15, "coat")
		if one.pose in [&"walk", &"sit"]:
			_seated[who] = one.pose == &"sit"
		if one.pose == &"write": # not yet a line: see _on_noted
			_after(0.4, "pen", -9.0)
		elif one.pose == &"turn_round":
			_stop_humming()
		elif one.pose == &"walk" and who == "officer" and visit.beat == &"leave":
			_after(1.2, "hum_slow")
		_poses[who] = one.pose
	if who == "farmer" and one.pose == &"pump":
		_pump_in -= get_process_delta_time()
		if _pump_in <= 0.0:
			_pump_in = PUMPS
			_say("pump", "Farm Room")


func _breathe(dt: float) -> void:
	if visit.officer.pose in [&"kneel", &"peer"]: # his face is at the crack
		_crack_in -= dt
		if _crack_in <= 0.0:
			_crack_in = randf_range(3.2, 3.8)
			_say("crack", "His Down")
	var holding: bool = visit.holding
	var folk: Array = visit.folk
	var beds := _beds()
	for i in mini(3, folk.size()):
		var f: Dictionary = folk[i]
		AudioBuses.lean(clampf((beds[i] + 0.5 - ear) / 6.0, -0.8, 0.8), THREE[i])
		_breath_in[i] -= dt
		var tickled: bool = f.cough >= 0.6 # from here on it is on its way, and one has three seconds
		if holding and _was_cough[i] > 0.85 and f.cough < 0.7:
			_one_of_three("cough_swallowed", i)
		_was_cough[i] = f.cough
		if holding:
			_breath_in[i] = 0.35 + 0.2 * i # they do not all begin again at once
		elif tickled and not _tickled[i]:
			_one_of_three("tickle", i)
			_breath_in[i] = 1.3
		elif _breath_in[i] <= 0.0:
			var short: bool = f.state != &"calm"
			_one_of_three("short" if short else "calm", i, lerpf(-5.0, 2.0, clampf(1.0 - f.breath, 0.0, 1.0)) if short else 0.0)
			_breath_in[i] = randf_range(1.5, 2.2) if short else randf_range(3.3, 4.1) - 0.5 * i
		_tickled[i] = tickled
	if holding and _held == 0.0:
		_loops.ears.play() # from the beginning, so that no breath is long enough to reach its end
		if _clock - _began.get("breath_in", -9.0) > 0.8: # a nervous finger is not a bellows
			_say("breath_in", "Effects")
			_one_of_three("hands", randi() % 3)
		_beat_in = 0.5
	elif not holding and _held > 0.0:
		if _held > 0.4 and _clock - _began.get("breath_burst", -9.0) > 0.4: # too late, and everybody has heard it
			_say("breath_out", "Effects")
	_held = _held + dt if holding else 0.0


func _levels(dt: float) -> void:
	_dulled = move_toward(_dulled, 1.0 if _held > 0.0 else 0.0, dt / (0.5 if _held > 0.0 else 0.25))
	var held := smoothstep(0.0, 1.0, _dulled)
	var through := AudioBuses.OPEN_AIR * (THROUGH_WOOD / AudioBuses.OPEN_AIR) ** smoothstep(0.0, 1.0, below)
	var away := AudioBuses.OPEN_AIR * (IN_THE_HEAD / AudioBuses.OPEN_AIR) ** held
	AudioBuses.dull("Farm Room", through)
	AudioBuses.dull("Farm Air", minf(through, away))
	AudioBuses.dull("Farm", away)
	_go("Farm", LIFT - 7.0 * held, dt)
	_go("Farm Air", LIFT - 8.0 * held - 3.0 * below, dt)
	_go("Farm Room", -4.0 * below, dt)
	for whose: String in ["His", "My"]:
		_go(whose + " Up", linear_to_db(maxf(0.0001, cos(below * PI / 2.0))), dt)
		_go(whose + " Down", linear_to_db(maxf(0.0001, sin(below * PI / 2.0))), dt)
	for n: String in THREE:
		_go(n, lerpf(-9.0, 0.0, below), dt)
	var there := _present and not silent
	_pours = _pours and visit != null and visit.cover > 0.05
	_go("Rain", (-1.0 + 5.0 * below if _pours else -11.0) if there else AudioBuses.SILENT, dt, 60.0)
	_go("Stove", -16.0 if there else AudioBuses.SILENT, dt, 60.0)
	_go("Clock", -7.0 if _present else AudioBuses.SILENT, dt)
	if visit == null or not visit.kettle:
		_sing = 0.0
	_go("Kettle", -13.0 if there else AudioBuses.SILENT, dt, 60.0)
	_go("Kettle Sings", -5.0 + 13.0 * below if there and _sing > 0.0 else AudioBuses.SILENT, dt, 45.0)
	_wind_watch()
	_go("Watch", (-13.0 if silent else -19.0) if _ticking else AudioBuses.SILENT, dt, 60.0 if _ticking else 900.0)
	_go("Ears", -17.0 if _held > 0.0 else AudioBuses.SILENT, dt, 120.0)
	var t: float = visit.t if visit else 0.0
	var deep := clampf((t - NOTE_FROM) / (NOTE_WHOLE - NOTE_FROM), 0.0, 1.0)
	_go("Low Note", lerpf(-46.0, -9.0, sqrt(deep)) if there and deep > 0.0 and not _turned else AudioBuses.SILENT, dt, 30.0 if there else 90.0)
	_go("Heart", 0.0 if _held > 0.0 else AudioBuses.SILENT, dt, 160.0 if _held > 0.0 else 40.0)
	if _held > 0.0:
		_beat_in -= dt
		if _beat_in <= 0.0: # faster the longer it lasts
			_beat_in = lerpf(0.95, 0.5, clampf(_held / 7.0, 0.0, 1.0))
			_heart.play()


## A fader goes there, so many decibels a second. What is silent starts from where one can hardly hear it.
func _go(bus: String, db: float, dt: float, speed: float = 240.0) -> void:
	var from: float = _db[bus]
	if db > -60.0 and from < -60.0:
		from = -60.0
	_db[bus] = move_toward(from, db, dt * speed)
	AudioBuses.fade(bus, _db[bus])


## The watch begins on a tick of the clock: for a while they go almost together, then they come apart.
func _wind_watch() -> void:
	var p := _loops.watch
	if not _ticking:
		if p.playing and _db["Watch"] <= AudioBuses.SILENT:
			p.stop()
	elif not p.playing:
		var since := fposmod(_loops.clock.get_playback_position() - 0.25, 1.0)
		if since < 0.05 or not _loops.clock.playing:
			p.play(since if _loops.clock.playing else 0.0)


## Between two ticks, so that nothing is cut: there is a tock, and then there is not another one.
func _stop_clock() -> void:
	if _clock_stops < 0.0 or _clock < _clock_stops:
		return
	var p := _loops.clock
	var since := fposmod(p.get_playback_position() - 0.25, 1.0)
	if (since > 0.6 and since < 0.93) or _clock > _clock_stops + 1.2:
		p.stop()
		_clock_stops = -1.0
