class_name NightMusic
extends Node
## The music. A track is one to four layers of the same length that start in the same instant and stay together. Which layers
## are heard follows the minutes that are left, or how near he is. Between two rounds there are long silences on purpose.
## The files are made by research/audio/make.ts.

const DIR := "res://assets/audio/music/"
const TRACKS := {
	"title": ["title"], "dawn": ["dawn"], "duel": ["duel_ground", "duel_tune"],
	"well": ["well_ground", "well_tune"], "barrel": ["cellar_ground", "cellar_tune"], "haystack": ["farmyard_ground", "farmyard_tune"],
	"horse": ["horse_ground", "horse_tune"],
	"search": ["search_far", "search_steps", "search_pulse", "search_close"],
}
const ONCE: Array[String] = ["dawn"] ## Tracks that do not go round.
const PHRASES: Array[String] = ["found", "survived", "morning"]
const OTHER := "haystack" ## For a place that has no music of its own yet.


class Track extends RefCounted:
	var players: Array[AudioStreamPlayer] = []
	var wants: Array[float] = [] ## How loud each layer should be, 0 to 1.
	var gains: Array[float] = []
	var fade := 0.0
	var fade_to := 0.0
	var slow := 2.0 ## Seconds that the fade takes.
	var wait := 0.0
	var played := 0.0
	var length := 0.0


var playing := "" ## The track that is on, or coming.
var _tracks: Dictionary[String, Track] = {}
var _phrase: AudioStreamPlayer
var _duck := 1.0
var _duck_for := 0.0
var _streams: Dictionary[String, AudioStream] = {}


func _ready() -> void:
	_phrase = AudioStreamPlayer.new()
	add_child(_phrase)


## Goes over to another track, or to silence with "". wait: seconds of silence before it.
func go(track: String, slow: float = 3.0, wait: float = 0.0) -> void:
	if track != "" and not TRACKS.has(track):
		track = OTHER
	if track == playing:
		return
	if _tracks.has(playing):
		_tracks[playing].fade_to = 0.0
		_tracks[playing].slow = minf(slow, 2.5)
	playing = track
	if track == "":
		return
	var t: Track = _tracks.get(track)
	if t == null:
		t = Track.new()
		for file: String in TRACKS[track]:
			var p := AudioStreamPlayer.new()
			p.stream = _stream(file, not track in ONCE)
			p.bus = "Music"
			add_child(p)
			t.players.append(p)
			t.wants.append(1.0)
			t.gains.append(1.0)
		t.length = t.players[0].stream.get_length()
		_tracks[track] = t
	t.fade_to = 1.0
	t.slow = slow
	if not t.players[0].playing:
		t.wait = maxf(wait, 0.001)
		t.fade = 0.0


## How loud the layers of a track should be. They get there by themselves.
func want(track: String, layers: Array) -> void:
	var t: Track = _tracks.get(track if TRACKS.has(track) else OTHER)
	if t:
		for i in mini(layers.size(), t.wants.size()):
			t.wants[i] = layers[i]


## Seconds that a track has been on.
func on_for(track: String) -> float:
	var t: Track = _tracks.get(track if TRACKS.has(track) else OTHER)
	return t.played if t else 0.0


func round_of(track: String) -> int:
	var t: Track = _tracks.get(track if TRACKS.has(track) else OTHER)
	return int(t.played / t.length) if t else 0


## A short phrase over everything else, which steps back for it.
func say(phrase: String, bus: String = "Effects", db: float = 0.0) -> void:
	_phrase.stream = _stream(phrase, false)
	_phrase.bus = bus
	_phrase.volume_db = db
	_phrase.play()
	duck(0.25, minf(6.0, _phrase.stream.get_length() * 0.6))


func duck(to: float, seconds: float) -> void:
	_duck = minf(_duck, to) if _duck_for > 0.0 else to
	_duck_for = maxf(_duck_for, seconds)


func hush_phrase() -> void:
	_phrase.stop()


func _stream(file: String, loop: bool) -> AudioStream:
	if not _streams.has(file):
		var s: AudioStreamOggVorbis = load(DIR + file + ".ogg")
		s.loop = loop
		_streams[file] = s
	return _streams[file]


func _process(dt: float) -> void:
	_duck_for -= dt
	for name_ in _tracks:
		var t := _tracks[name_]
		if t.wait > 0.0:
			t.wait -= dt
			if t.fade_to == 0.0:
				t.wait = 0.0
			elif t.wait <= 0.0:
				_start(t)
			continue
		if not t.players[0].playing:
			continue
		t.played += dt
		t.fade = move_toward(t.fade, t.fade_to, dt / maxf(0.05, t.slow))
		if t.fade == 0.0 and t.fade_to == 0.0:
			for p in t.players:
				p.stop()
			continue
		var stepped := _duck if _duck_for > 0.0 else 1.0
		for i in t.players.size():
			t.gains[i] = lerpf(t.gains[i], t.wants[i] * stepped, 1.0 - exp(-dt * (2.6 if t.wants[i] * stepped < t.gains[i] else 1.1)))
			t.players[i].volume_db = linear_to_db(maxf(0.0001, t.gains[i] * sin(t.fade * PI / 2.0)))


## All layers in the same instant: the sound thread waits until every one of them has begun.
func _start(t: Track) -> void:
	t.played = 0.0
	AudioServer.lock()
	for i in t.players.size():
		t.gains[i] = t.wants[i]
		t.players[i].volume_db = -80.0
		t.players[i].play()
	AudioServer.unlock()


func stop() -> void:
	playing = ""
	for name_ in _tracks:
		for p in _tracks[name_].players:
			p.stop()
			p.stream = null
			p.queue_free()
	_tracks.clear()
	_phrase.stop()
	_phrase.stream = null
	_streams.clear()
