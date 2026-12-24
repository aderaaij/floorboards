class_name GameAudio
extends Node
## Sound effects and the night. What happens above the player is heard through earth, or through wine and wood.

const DIR := "res://assets/audio/"
const SETS: Dictionary[String, Array] = {
	"dig": ["dig.ogg"], "stone": ["stone_1.ogg", "stone_2.ogg"], "boards": ["boards_1.ogg", "boards_2.ogg"], "clay": ["clay.ogg"],
	"pipe": ["pipe_1.ogg", "pipe_2.ogg"], "remove": ["remove.ogg"], "move": ["move_1.ogg", "move_2.ogg"], "scatter": ["scatter.ogg"],
	"undo": ["undo.ogg"], "no": ["refuse.wav"], "click": ["click.ogg"], "layer": ["move_2.ogg"],
	"step": ["step_L1.ogg", "step_R1.ogg", "step_L2.ogg", "step_R2.ogg", "step_L3.ogg", "step_R3.ogg"],
	"creak": ["creak_1.ogg", "creak_2.ogg", "creak_3.ogg"], "heart": ["heart.wav"], "found": ["found.wav"], "safe": ["safe.wav"],
	"pot": ["light_pot.wav"], "cough": ["cough.wav"],
	"wall": ["wall_1.wav", "wall_2.wav"], "bail": ["bail_1.wav", "bail_2.wav"], "hose": ["hose_1.wav", "hose_2.wav"],
	"knock": ["knock_1.wav", "knock_2.wav"], "rod": ["rod_1.wav", "rod_2.wav"],
	"hay": ["hay_1.wav", "hay_2.wav", "hay_3.wav"], "comb": ["comb_1.wav", "comb_2.wav"], "stab": ["stab_1.wav", "stab_2.wav", "stab_3.wav"],
	"sniff": ["sniff_1.wav", "sniff_2.wav", "sniff_3.wav"], "bark": ["bark.wav"], "sag": ["sag.wav"], "pitch": ["pitch_1.wav", "pitch_2.wav"],
	"tap_wine": ["tap_wine_1.wav", "tap_wine_2.wav"], "tap_hollow": ["tap_hollow_1.wav", "tap_hollow_2.wav"], "tap_wood": ["tap_wood_1.wav", "tap_wood_2.wav"],
	"axe": ["axe_1.wav", "axe_2.wav"], "prise": ["prise.wav"], "gurgle": ["gurgle.wav"], "give": ["give_1.wav", "give_2.wav"], "chalk": ["chalk.wav"],
}
const LEVEL: Dictionary[String, float] = {
	"dig": -9.0, "stone": -5.0, "boards": -8.0, "clay": -9.0, "pipe": -14.0, "remove": -9.0, "move": -8.0, "scatter": -4.0, "undo": -12.0,
	"no": -6.0, "click": -10.0, "layer": -16.0, "step": -2.0, "creak": -5.0, "heart": -3.0, "found": -4.0, "safe": -9.0, "pot": -9.0, "cough": -7.0,
	"wall": -7.0, "bail": -9.0, "hose": -9.0, "knock": -1.0, "rod": -5.0,
	"hay": -9.0, "comb": -11.0, "stab": -4.0, "sniff": -12.0, "bark": -6.0, "sag": -7.0, "pitch": -9.0,
	"tap_wine": -2.0, "tap_hollow": -3.0, "tap_wood": -4.0, "axe": -4.0, "prise": -7.0, "gurgle": -8.0, "give": -6.0, "chalk": -20.0,
}

var on := true
var _streams: Dictionary[String, Array] = {}
var _next: Dictionary[String, int] = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _crickets: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _cellar: AudioStreamPlayer
var _pour: AudioStreamPlayer
var _outside := true
var _pouring := 0.0
var _hush := 0.0
var _hush_to := 0.0


func _ready() -> void:
	AudioServer.add_bus()
	var ground := AudioServer.bus_count - 1
	AudioServer.set_bus_name(ground, "Ground")
	var muffle := AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = 900.0
	AudioServer.add_bus_effect(ground, muffle)
	for key in SETS:
		var list: Array[AudioStream] = []
		for f: String in SETS[key]:
			list.append(load(DIR + f))
		_streams[key] = list
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	var crickets: AudioStreamMP3 = load(DIR + "crickets.mp3")
	crickets.loop = true
	_crickets = _loop(crickets)
	_wind = _loop(_endless("wind.wav"))
	_cellar = _loop(_endless("cellar.wav"))
	_pour = _loop(_endless("pour.wav"))


static func _endless(file: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(DIR + file)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _loop(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p


func stop() -> void:
	for p: AudioStreamPlayer in _voices + [_crickets, _wind, _cellar, _pour]:
		p.stop()
		p.stream = null


func set_on(value: bool) -> void:
	on = value
	AudioServer.set_bus_mute(0, not value)


## "yard" or "cellar".
func night(where: String) -> void:
	_outside = where == "yard"
	_pouring = 0.0


## Wine running from the tap, 0 to 1.
func pour(flow: float) -> void:
	_pouring = flow


## The crickets stop when somebody walks by.
func hush(value: float) -> void:
	_hush_to = value


func play(key: String, louder: float = 0.0, muffled: bool = false) -> void:
	var list := _streams[key]
	var n: int = _next.get(key, 0)
	_next[key] = (n + 1) % list.size()
	var p := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	p.stream = list[n]
	p.volume_db = LEVEL[key] + louder
	p.pitch_scale = 1.0 if key in ["heart", "found", "safe"] else 1.22 if key == "cough" else randf_range(0.93, 1.08)
	p.bus = "Ground" if muffled else "Master"
	p.play()


## A sound by name that may not exist yet. Unknown names are silent.
func cue(key: String, louder: float = 0.0, muffled: bool = false) -> void:
	if _streams.has(key):
		play(key, louder, muffled)


func _process(dt: float) -> void:
	_hush = lerpf(_hush, _hush_to, 1.0 - exp(-dt * 1.2))
	_crickets.volume_db = lerpf(-9.0, -40.0, _hush) if _outside else -60.0
	_wind.volume_db = lerpf(-23.0, -17.0, _hush) if _outside else -60.0
	_cellar.volume_db = -60.0 if _outside else lerpf(-7.0, -11.0, _hush)
	_pour.volume_db = move_toward(_pour.volume_db, lerpf(-60.0, -7.0, sqrt(_pouring)), dt * 160.0)
