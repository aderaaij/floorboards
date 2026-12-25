class_name FarmSounds
extends Node
## Everything that is heard in the farmhouse. A stub that uses what there is: the real one follows this contract.

const LIKE: Dictionary[StringName, String] = {&"step": "step_wood", &"creak": "creak", &"cough": "cough", &"gasp": "hider_gasp", &"breath": "hider_breath", &"knock": "knock",
	&"laugh": "soldier_laugh", &"match": "match_strike", &"glass": "coin", &"chair": "sag", &"scrape": "sag", &"poke": "tap_wood", &"pump": "gurgle", &"wipe": "hay"}

var audio: GameAudio
var _tick := 0.0


func open(audio_: GameAudio) -> void:
	audio = audio_


## A visit begins.
func attach(v: Visit) -> void:
	v.heard.connect(func(kind: StringName, _board: int, loud: float) -> void:
		if LIKE.has(kind):
			_make(LIKE[kind], linear_to_db(clampf(loud, 0.1, 1.0))))
	v.noted.connect(func(_n: Dictionary) -> void: _make("chalk", 10.0))


## Every frame. phase: card, build, visit, result, dawn. v is null outside the visit and its result.
func follow(phase: StringName, v: Visit, dt: float) -> void:
	if v and phase == &"visit":
		audio.hush(1.0 if v.holding else 0.0)
		_tick -= dt
		if _tick <= 0.0 and v.beat != &"turn":
			_tick = 1.0
			_make("tap_wood", -16.0)


func _make(key: String, louder: float) -> void:
	if GameAudio.SETS.has(key):
		audio.play(key, louder)
	else:
		audio.cue(key, louder)


func stop() -> void:
	audio.stop()
