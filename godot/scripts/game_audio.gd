class_name GameAudio
extends Node
## Everything that is heard. What happens above the player is heard through earth, wine or hay, from the side where he walks.
## The parts: AudioBuses (how loud, how dull), NightMusic (the music), NightAir (the night), and here the sounds themselves.
##
## A game calls follow() every frame with where it is, and nearness() during a search. The rest is play(key) and cue(key).

const DIR := "res://assets/audio/"
const SETS: Dictionary[String, Array] = {
	"dig": ["dig.ogg"], "stone": ["stone_1.ogg", "stone_2.ogg"], "boards": ["boards_1.ogg", "boards_2.ogg"], "clay": ["clay.ogg"],
	"pipe": ["pipe_1.ogg", "pipe_2.ogg"], "remove": ["remove.ogg"], "move": ["move_1.ogg", "move_2.ogg"], "scatter": ["scatter.ogg"],
	"undo": ["undo.ogg"], "no": ["refuse.wav"], "click": ["click.ogg"], "layer": ["move_2.ogg"],
	"step": ["step_L1.ogg", "step_R1.ogg", "step_L2.ogg", "step_R2.ogg", "step_L3.ogg", "step_R3.ogg"],
	"creak": ["creak_1.ogg", "creak_2.ogg", "creak_3.ogg"], "heart": ["heart.ogg"],
	"pot": ["light_pot.wav"], "cough": ["cough.wav"],
	"wall": ["wall_1.wav", "wall_2.wav"], "bail": ["bail_1.wav", "bail_2.wav"], "hose": ["hose_1.wav", "hose_2.wav"],
	"knock": ["knock_1.wav", "knock_2.wav"], "rod": ["rod_1.wav", "rod_2.wav"],
	"hay": ["hay_1.wav", "hay_2.wav", "hay_3.wav"], "comb": ["comb_1.wav", "comb_2.wav"], "stab": ["stab_1.wav", "stab_2.wav", "stab_3.wav"],
	"sniff": ["sniff_1.wav", "sniff_2.wav", "sniff_3.wav"], "bark": ["bark.wav"], "sag": ["sag.wav"], "pitch": ["pitch_1.wav", "pitch_2.wav"],
	"tap_wine": ["tap_wine_1.wav", "tap_wine_2.wav"], "tap_hollow": ["tap_hollow_1.wav", "tap_hollow_2.wav"], "tap_wood": ["tap_wood_1.wav", "tap_wood_2.wav"],
	"axe": ["axe_1.wav", "axe_2.wav"], "prise": ["prise.wav"], "gurgle": ["gurgle.wav"], "give": ["give_1.wav", "give_2.wav"], "chalk": ["chalk.wav"],
	"step_earth": ["step_earth_1.ogg", "step_earth_2.ogg", "step_earth_3.ogg", "step_earth_4.ogg", "step_earth_5.ogg", "step_earth_6.ogg"],
	"step_stone": ["step_stone_1.ogg", "step_stone_2.ogg", "step_stone_3.ogg", "step_stone_4.ogg", "step_stone_5.ogg", "step_stone_6.ogg"],
	"step_straw": ["step_straw_1.ogg", "step_straw_2.ogg", "step_straw_3.ogg", "step_straw_4.ogg", "step_straw_5.ogg", "step_straw_6.ogg"],
	"step_wood": ["step_wood_1.ogg", "step_wood_2.ogg", "step_wood_3.ogg", "step_wood_4.ogg"], "crumbs": ["crumbs_1.ogg", "crumbs_2.ogg", "crumbs_3.ogg"],
}
const LEVEL: Dictionary[String, float] = {
	"dig": -9.0, "stone": -5.0, "boards": -8.0, "clay": -9.0, "pipe": -14.0, "remove": -9.0, "move": -8.0, "scatter": -4.0, "undo": -12.0,
	"no": -6.0, "click": -10.0, "layer": -16.0, "step": -2.0, "creak": -5.0, "heart": 1.0, "pot": -9.0, "cough": -7.0,
	"wall": -7.0, "bail": -9.0, "hose": -9.0, "knock": -1.0, "rod": -5.0,
	"hay": -9.0, "comb": -11.0, "stab": -4.0, "sniff": -12.0, "bark": -10.0, "sag": -7.0, "pitch": -9.0,
	"tap_wine": -2.0, "tap_hollow": -3.0, "tap_wood": -4.0, "axe": -4.0, "prise": -7.0, "gurgle": -8.0, "give": -6.0, "chalk": -20.0,
	"step_earth": 2.0, "step_stone": 2.0, "step_straw": 0.0, "step_wood": 1.0, "crumbs": -11.0,
}
## The sounds that research/audio/effects.ts makes, all equally loud as files: how many of each there are, and how loud they are here.
const MADE: Dictionary[String, Array] = {
	"menu_move": [1, -16.0], "menu_open": [1, -9.0], "menu_close": [1, -9.0], "card_open": [1, -8.0], "page": [2, -8.0], "cloth": [3, -10.0],
	"coin": [1, -10.0], "stamp": [1, -5.0], "whoosh_soft": [1, -10.0], "match_strike": [1, -10.0], "hint": [1, -8.0], "medal": [1, -4.0], "unlock": [1, -4.0],
	"title_open": [1, -9.0], "night_begins": [1, -5.0], "near_miss": [1, -4.0], "lantern_near": [1, -11.0],
	"soldier_grumble": [3, -8.0], "soldier_yawn": [2, -8.0], "soldier_hum": [2, -10.0], "soldier_laugh": [2, -9.0], "soldier_startle": [2, -6.0],
	"whistle": [1, -12.0], "soldier_sneeze": [1, -6.0], "soldier_hiccup": [1, -9.0], "dog_whine": [2, -11.0], "dog_pant": [2, -11.0], "hider_gasp": [2, -5.0], "hider_breath": [3, -12.0], "hider_sigh": [2, -8.0],
	"owl": [2, -15.0], "fox": [1, -17.0], "bell": [1, -12.0], "thunder_far": [1, -10.0], "drip": [4, -14.0],
	"reveal_step": [1, -7.0], "reveal_found": [1, -3.0], "win": [1, -3.0], "lose": [1, -3.0], "duel_ready": [1, -4.0],
	"horse_creak": [3, -8.0], "horse_wheels": [2, -4.0], "horse_rope": [2, -9.0], "horse_knock_hollow": [2, 1.0], "horse_knock_full": [2, 1.0],
	"horse_spear": [2, 0.0], "horse_gate": [1, -3.0], "horse_saw": [1, -8.0], "horse_hatch": [1, -7.0], "horse_cheer_far": [1, -8.0],
	"horse_snore": [2, -9.0], "horse_rattle": [2, -12.0], "birds": [3, -15.0], "rooster": [1, -17.0],
}
const ON_AIR: Array[String] = ["owl", "fox", "bell", "thunder_far", "drip", "birds", "rooster"] ## These belong to the night, not to anybody's hands.
## What the patrol does. From inside a hiding place it always comes through the ground, whether it was asked for or not.
const HIS: Array[String] = ["step", "creak", "sniff", "bark", "pitch", "lantern_near", "soldier_grumble", "soldier_yawn", "soldier_hum", "soldier_laugh",
	"soldier_startle", "soldier_sneeze", "soldier_hiccup", "whistle", "dog_whine", "dog_pant", "match_strike", "coin", "horse_gate", "horse_cheer_far", "horse_snore", "horse_rattle"]
const UNDER_HIM := {"well": "step_earth", "barrel": "step_stone", "haystack": "step_straw", "horse": "step_stone"}
const CLOSEST := {"well": 0.68, "barrel": 0.92, "haystack": 0.84, "horse": 0.95} ## About the nearest he ever comes in each place, as nearness() has it.
const SAME_PITCH: Array[String] = ["heart", "medal", "unlock", "hint", "title_open", "night_begins", "near_miss", "reveal_step", "reveal_found", "win", "lose",
	"duel_ready", "bell", "soldier_hum", "whistle"] ## They have a tune, and it has to fit the music.
const QUARTERS: Array[float] = [0.75, 0.5, 0.25, 0.0] ## The bell strikes once more at each: so much of the time is left.

var on := true
var music: NightMusic
var air: NightAir
var _streams: Dictionary[String, Array] = {}
var _level: Dictionary[String, float] = {}
var _next: Dictionary[String, int] = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _pour: AudioStreamPlayer
var _roll: AudioStreamPlayer
var _pouring := 0.0
var _pour_db := -60.0
var _roll_db := -60.0
var _rolling := 0.0
var _hush := 0.0
var _hush_to := 0.0
var _inside := "" ## The place whose walls are around us while they search it, or "" in the open.
var _open := 1.0 ## 1 in the open air, 0 inside.
var _near := 0.0
var _side := 0.0
var _phase := ""
var _place := ""
var _night := 0
var _quarter := 0
var _title := false
var _title_from := ""
var _now := ""
var _clock := 0.0
var _ended := -9.0
var _began: Dictionary[String, float] = {}


func _ready() -> void:
	AudioBuses.make()
	Settings.bus.changed.connect(_on_setting)
	for key in SETS:
		var list: Array[AudioStream] = []
		for f: String in SETS[key]:
			list.append(load(DIR + f))
		_streams[key] = list
		_level[key] = LEVEL[key]
	for key in MADE:
		var list: Array[AudioStream] = []
		for i: int in MADE[key][0]:
			list.append(load(DIR + key + ("_%d" % (i + 1) if MADE[key][0] > 1 else "") + ".ogg"))
		_streams[key] = list
		_level[key] = MADE[key][1]
	for i in 18:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_voices.append(p)
	_pour = _loop(_endless("pour.wav"), "Pour")
	var wheels: AudioStreamOggVorbis = load(DIR + "wheels_loop.ogg")
	wheels.loop = true
	_roll = _loop(wheels, "Wheels")
	air = NightAir.new()
	add_child(air)
	music = NightMusic.new()
	add_child(music)


func _exit_tree() -> void:
	if Settings.bus.changed.is_connected(_on_setting):
		Settings.bus.changed.disconnect(_on_setting)
	stop()


static func _endless(file: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(DIR + file)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _loop(s: AudioStream, fader: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = fader
	add_child(p)
	AudioBuses.fade(fader, -60.0)
	return p


## Everything stops and is let go, before the game ends or another scene begins.
func stop() -> void:
	set_process(false)
	for p: AudioStreamPlayer in _voices + [_pour, _roll]:
		p.stop()
		p.stream = null
	air.stop()
	music.stop()


func set_on(value: bool) -> void:
	on = value
	AudioServer.set_bus_mute(0, not value)
	Settings.put("sound", value)


func _on_setting(key: String) -> void:
	if AudioBuses.KEYS.has(key):
		AudioBuses.set_volume(key)
	elif key == "sound" and bool(Settings.get_value("sound")) != on:
		set_on(bool(Settings.get_value("sound")))


# --- Where the game is ----------------------------------------------------------------------------------------------

## Called every frame with what goes on. phase as in main.gd, or "duel_" and the phase of the duel. where: the id of the place.
## left: how much of the minutes is left, 0 to 1. The music, the bell and the walls around us follow from it.
func follow(phase: String, where: String, night_: int = 0, left: float = 1.0) -> void:
	var now := phase + where + str(night_)
	if _title:
		if _title_from == "": # the title stands in front of the game as it was
			_title_from = now
			_now = now
		elif now == _title_from:
			return
	if now != _now:
		_now = now
		_arrive(phase, where, night_)
	if phase == "build":
		var gone := 0
		for q in QUARTERS:
			if left <= q:
				gone += 1
		if gone > _quarter: # undoing a job does not unring a bell
			_quarter = gone
			air.ring(gone)
		# a round with the tune, one that thins out, one of only the ground, one of nothing but the night
		var turn := music.round_of(where) % 4
		var late := smoothstep(0.1, 0.55, left)
		music.want(where, [[1.0, 0.9, 0.7, 0.0][turn] * lerpf(0.5, 1.0, late), [1.0, 0.6, 0.0, 0.0][turn] * late])


func _arrive(phase: String, where: String, night_: int) -> void:
	var before := _phase
	var same := where == _place and night_ == _night
	if not same or (phase == "build" and before in ["found", "survived"]):
		_quarter = 0
	_phase = phase
	_place = where
	_night = night_
	_title = false
	_inside = where if phase in ["arriving", "search", "found"] and not phase.begins_with("duel") else ""
	_near = 0.0 if phase != "search" and phase != "found" else _near
	if phase.begins_with("duel"):
		music.go("duel", 2.5, 0.6)
		var quiet := phase in ["duel_search", "duel_searched"]
		music.want("duel", [0.5, 0.0] if quiet else [0.7, 0.45] if phase in ["duel_build", "duel_built", "duel_guard"] else [1.0, 1.0])
		return
	match phase:
		"brief", "build":
			var new_night := phase == "brief" and before == "survived" and not same
			if new_night:
				music.say("morning", "Music")
			music.go(where, 4.0, 9.0 if new_night else 1.5)
			if phase == "brief":
				music.want(where, [0.8, 0.5])
		"arriving", "search":
			music.go("search", 1.5, 0.3)
		"found", "survived":
			music.go("", 0.5 if phase == "found" else 2.0) # after that, only the night
		"end":
			music.go("dawn", 0.3, 2.0)


## How near he is to us, 0 to 1, and on which side, -1 to 1. Every frame of a search. The music draws together as he comes,
## and when he stands right over us it stops breathing too.
func nearness(value: float, side: float = 0.0) -> void:
	_near = value
	_side = side
	var v := value / float(CLOSEST.get(_place, 0.85))
	var over := 1.0 - 0.93 * smoothstep(0.9, 1.0, v)
	music.want("search", [lerpf(0.75, 1.0, v) * maxf(over, 0.3), smoothstep(0.14, 0.42, v) * over, smoothstep(0.4, 0.66, v) * over, smoothstep(0.6, 0.84, v) * over])


## The title theme. It ends with title(false), or by itself when follow() tells of something new or a card opens.
func title(value: bool = true) -> void:
	if value == _title:
		return
	_title = value
	_title_from = ""
	if value:
		_inside = ""
		music.go("title", 0.8, 0.3)
	else:
		_now = "" # look again where we are


# --- The night ------------------------------------------------------------------------------------------------------

## "yard", "cellar", or "kitchen", where FarmSounds makes the night.
func night(where: String) -> void:
	air.where = where if NightAir.EVENTS.has(where) else "yard"
	_pouring = 0.0
	_rolling = 0.0


## Wine running from the tap, 0 to 1.
func pour(flow: float) -> void:
	_pouring = flow


## Wheels under us, 0 standing still to 1 at full speed.
func roll(speed: float) -> void:
	_rolling = speed


## The crickets stop when somebody walks by.
func hush(value: float) -> void:
	_hush_to = value


# --- Sounds ---------------------------------------------------------------------------------------------------------

func play(key: String, louder: float = 0.0, muffled: bool = false) -> void:
	if key in ["found", "safe", "win", "lose"]:
		if not _phase.begins_with("duel"):
			_end_phrase("found" if key in ["found", "lose"] else "survived")
			return
		if key == "found" or key == "safe": # there it is the searcher who hears it, and he is glad
			key = "reveal_found" if key == "found" else "win"
		if key != "reveal_found":
			if _clock - _ended < 2.0: # one ending is enough
				return
			_ended = _clock
	var ground := muffled or (_inside != "" and key in HIS)
	if _inside != "" and ground:
		if key == "step":
			key = UNDER_HIM.get(_inside, key)
			if _inside == "well" and _near > 0.55 and randf() < 0.3:
				_sound("crumbs", (_near - 1.0) * 14.0, "Effects") # a little of the ceiling comes down
		elif key == "creak":
			key = "step_wood"
	_sound(key, louder, "Ambience" if key in ON_AIR else "Ground" if ground else "Effects")


## How a search ended. It may be told twice, by the result and by the director, but it is said once.
func _end_phrase(phrase: String) -> void:
	if _clock - _ended > 4.0:
		_ended = _clock
		music.say(phrase)


func _sound(key: String, louder: float, bus: String) -> void:
	if _clock - _began.get(key, -1.0) < 0.05: # twice at once is only louder
		return
	_began[key] = _clock
	var list := _streams[key]
	var n: int = _next.get(key, 0)
	_next[key] = (n + 1) % list.size()
	for i in _voices.size(): # one that is silent, or else the one that began first
		_voice = (_voice + 1) % _voices.size()
		if not _voices[_voice].playing:
			break
	var p := _voices[_voice]
	p.stop() # before the rest: see AudioBuses
	p.stream = list[n]
	p.volume_db = _level[key] + louder
	p.pitch_scale = 1.0 if key in SAME_PITCH else 1.22 if key == "cough" else randf_range(0.93, 1.08)
	p.bus = bus
	p.play()


## A sound by name that may not exist yet. Unknown names are silent.
func cue(key: String, louder: float = 0.0, muffled: bool = false) -> void:
	if key == "title_open":
		title()
	elif key in ["card_open", "night_begins"]:
		title(false)
	elif key in ["win", "lose", "medal", "unlock"]:
		music.duck(0.3, 2.5)
	if _streams.has(key):
		play(key, louder, muffled)


func _process(dt: float) -> void:
	_clock += dt
	_hush = lerpf(_hush, _hush_to, 1.0 - exp(-dt * 1.2))
	air.hushed = _hush
	_open = move_toward(_open, 0.0 if _inside != "" else 1.0, dt / 1.2)
	var through: float = AudioBuses.THROUGH.get(_place, 900.0)
	AudioBuses.dull("Ambience", through * (AudioBuses.OPEN_AIR / through) ** _open)
	AudioBuses.dull("Ground", through)
	AudioBuses.lean(clampf(_side, -1.0, 1.0) * 0.7 if _inside != "" else 0.0)
	_pour_db = _flow(_pour, "Pour", _pour_db, _pouring, -7.0, dt)
	_roll_db = _flow(_roll, "Wheels", _roll_db, _rolling, -3.0, dt)


func _flow(p: AudioStreamPlayer, fader: String, db: float, much: float, top: float, dt: float) -> float:
	if much > 0.0 and not p.playing:
		p.play()
	db = move_toward(db, lerpf(-60.0, top, sqrt(clampf(much, 0.0, 1.0))), dt * 160.0)
	AudioBuses.fade(fader, db)
	if p.playing and db <= -59.0:
		p.stop()
	return db
