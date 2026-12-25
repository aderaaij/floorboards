class_name NightAir
extends Node
## The night around the place: crickets and wind outside, still air in the cellar, and now and then something far away. An owl,
## a fox, a gust, a drop. Seldom, so that you look up when it comes. The village bell counts the quarters as the minutes run out.

const DIR := "res://assets/audio/"
## What may be heard where, how likely, and how loud.
const EVENTS := {
	"yard": [["owl_1", 3, -15.0], ["owl_2", 2, -17.0], ["fox", 1, -19.0], ["gust_1", 3, -10.0], ["gust_2", 3, -10.0], ["gust_3", 3, -12.0],
		["rustle_1", 2, -16.0], ["rustle_2", 2, -17.0], ["thunder_far", 1, -10.0]],
	"kitchen": [], # FarmSounds makes the night there: a sound that nobody made would be a lie
	"cellar": [["drip_1", 4, -15.0], ["drip_2", 4, -16.0], ["drip_3", 4, -18.0], ["drip_4", 4, -14.0], ["timber_1", 1, -17.0], ["timber_2", 1, -18.0],
		["gust_2", 1, -21.0]],
}
const STROKE_GAP := 2.3
const BELL := -12.0

var where := "yard"
var hushed := 0.0 ## 0 the night goes its way, 1 everything holds its breath.
var _crickets: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _vault: AudioStreamPlayer
var _far: Array[AudioStreamPlayer] = []
var _bell: AudioStreamPlayer
var _next_in := 9.0
var _strokes := 0
var _stroke_in := 0.0
var _last := ""
var _clock := 0.0
var _yard := 1.0
var _cellar := 0.0


func _ready() -> void:
	_crickets = _bed("crickets", "Crickets")
	_wind = _bed("wind", "Wind")
	_vault = _bed("vault", "Vault")
	for i in 3:
		_far.append(_player())
	_bell = _player()
	_bell.max_polyphony = 3 # one stroke rings on under the next
	_bell.stream = load(DIR + "bell.ogg")
	_bell.volume_db = BELL


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Ambience"
	add_child(p)
	return p


func _bed(file: String, fader: String) -> AudioStreamPlayer:
	var p := _player()
	p.bus = fader
	AudioBuses.fade(fader, AudioBuses.SILENT)
	var s: AudioStreamOggVorbis = load(DIR + file + ".ogg")
	s.loop = true
	p.stream = s
	p.play()
	return p


func ring(strokes: int) -> void:
	_strokes = strokes
	_stroke_in = 0.0


## Something now, by the name of its file.
func event(file: String, db: float) -> void:
	for p in _far:
		if not p.playing:
			p.stream = load(DIR + file + ".ogg")
			p.volume_db = db + randf_range(-2.0, 1.0)
			p.pitch_scale = randf_range(0.95, 1.04)
			p.play()
			return


func _process(dt: float) -> void:
	_clock += dt
	_yard = move_toward(_yard, 1.0 if where == "yard" else 0.0, dt / 1.5)
	_cellar = move_toward(_cellar, 1.0 if where == "cellar" else 0.0, dt / 1.5)
	var breeze := 0.5 + 0.28 * sin(_clock * 0.21) + 0.22 * sin(_clock * 0.083 + 1.0) # never the same for long
	AudioBuses.fade("Crickets", linear_to_db(maxf(0.0001, _yard * db_to_linear(lerpf(-12.5, -44.0, hushed)))))
	AudioBuses.fade("Wind", linear_to_db(maxf(0.0001, _yard * db_to_linear(lerpf(-22.0, -13.0, breeze) + hushed * 3.0))))
	AudioBuses.fade("Vault", linear_to_db(maxf(0.0001, _cellar * db_to_linear(-7.0 - hushed * 3.0))))
	if _strokes > 0:
		_stroke_in -= dt
		if _stroke_in <= 0.0:
			_strokes -= 1
			_stroke_in = STROKE_GAP
			_bell.play()
		return # the others let the bell speak
	_next_in -= dt
	if _next_in <= 0.0:
		_next_in = randf_range(16.0, 42.0) if where == "yard" else randf_range(6.0, 22.0)
		if hushed < 0.5:
			_something()


func _something() -> void:
	var list: Array = EVENTS[where]
	if list.is_empty():
		return
	var total := 0
	for e: Array in list:
		total += e[1]
	var n := randi() % total
	for e: Array in list:
		n -= e[1]
		if n < 0:
			if e[0] != _last: # twice the same is a machine, not a night
				_last = e[0]
				event(e[0], e[2])
				if e[0].begins_with("gust") and where == "yard" and randf() < 0.6:
					event("rustle_3", -18.0)
			return


func stop() -> void:
	set_process(false)
	for p: AudioStreamPlayer in _far + [_crickets, _wind, _vault, _bell]:
		p.stop()
		p.stream = null
