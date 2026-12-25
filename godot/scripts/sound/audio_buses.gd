class_name AudioBuses
extends RefCounted
## The four buses, and the limiter at the end so that nothing clips. How loud each is comes from Settings and changes at once.
##
##   Ground -> Effects -> Master <- Ambience, Music
##
## Ground is what comes through earth, wine or hay: dull, and from the side where he is.
##
## A player that is playing never gets another volume or another bus. Godot 4.8 gives it a new record of its buses for that and
## frees the old one two frames later, and a sound thread that is held up for longer than that reads freed memory and the game
## is gone (godotengine/godot#124217). So whatever swells or fades has a bus of its own, a fader, which is made once, before
## anything plays, and is never taken away. Its level is one number, and it moves without steps, as that of a player would.

const NAMES: Array[String] = ["Music", "Effects", "Ambience", "Ground"]
const KEYS := {"music": "Music", "effects": "Effects", "ambience": "Ambience"}
## With this added, a bus is at 0 dB when its slider is where it stands in a new game.
const LIFT := {"music": 6.2, "effects": 1.8, "ambience": 3.9}

## What the world sounds like through each hiding place: how far up it can still be heard.
const THROUGH := {"well": 520.0, "barrel": 700.0, "haystack": 1700.0, "horse": 1300.0}
const OPEN_AIR := 18000.0
const DECKS := 3 ## So many tracks can fade over each other, of up to LAYERS layers.
const LAYERS := 4
const SILENT := -80.0

static var _faders: Dictionary[String, AudioEffectAmplify] = {}
static var _filters: Dictionary[String, AudioEffectLowPassFilter] = {}
static var _sides: Dictionary[String, AudioEffectPanner] = {}


## Makes what is missing. Each scene calls this, the first one does the work.
static func make() -> void:
	if _faders.is_empty():
		AudioServer.lock() # not while the sound thread goes through the list; nothing plays yet, so nobody hears it
		_make()
		AudioServer.unlock()
	for key: String in KEYS:
		set_volume(key)


static func deck(i: int, layer: int) -> String:
	return "Music %d.%d" % [i + 1, layer + 1]


## Lets a fader go to this many decibels.
static func fade(fader: String, db: float) -> void:
	_faders[fader].volume_db = maxf(db, SILENT)


static func _fader(name_: String, into: String) -> void:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name_)
	AudioServer.set_bus_send(i, into)
	var level := AudioEffectAmplify.new()
	level.volume_db = SILENT
	AudioServer.add_bus_effect(i, level)
	_faders[name_] = level


static func _make() -> void:
	for n in NAMES:
		if AudioServer.get_bus_index(n) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		if n in ["Ambience", "Ground"]:
			var dull := AudioEffectLowPassFilter.new()
			dull.cutoff_hz = 900.0 if n == "Ground" else OPEN_AIR
			dull.db = AudioEffectFilter.FILTER_12DB
			AudioServer.add_bus_effect(i, dull)
			_filters[n] = dull
		if n == "Ground":
			_sides[n] = AudioEffectPanner.new()
			AudioServer.add_bus_effect(i, _sides[n])
			AudioServer.set_bus_send(i, "Effects")
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, limit)
	for i in DECKS:
		for k in LAYERS:
			_fader(deck(i, k), "Music")
	for n: String in ["Crickets", "Wind", "Vault"]:
		_fader(n, "Ambience")
	for n: String in ["Pour", "Wheels"]:
		_fader(n, "Effects")
	_farmhouse()


## The kitchen and what lies under it, see FarmSounds. Farm and Farm Air are the world, which a held breath takes away; what one
## hears of oneself goes past them.
static func _farmhouse() -> void:
	_fader("Farm", "Effects")
	_fader("Farm Air", "Ambience")
	_fader("Farm Room", "Farm")
	for n: String in ["Farm", "Farm Air", "Farm Room"]:
		_filters[n] = AudioEffectLowPassFilter.new()
		_filters[n].cutoff_hz = OPEN_AIR
		_filters[n].db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(AudioServer.get_bus_index(n), _filters[n])
	for n: String in ["His Up", "His Down", "My Up", "My Down", "Folk 1", "Folk 2", "Folk 3"]:
		_fader(n, "Farm")
		_sides[n] = AudioEffectPanner.new()
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, _sides[n])
	for n: String in ["Rain", "Stove", "Clock", "Kettle", "Kettle Sings"]:
		_fader(n, "Farm Air")
	_fader("Watch", "Farm") # small and high, but he carries it right over their heads
	for n: String in ["Ears", "Heart"]:
		_fader(n, "Effects")
	_fader("Low Note", "Music")


static func set_volume(key: String) -> void:
	var i := AudioServer.get_bus_index(KEYS[key])
	var v := clampf(float(Settings.get_value(key)), 0.0, 1.0)
	AudioServer.set_bus_mute(i, v < 0.005)
	AudioServer.set_bus_volume_db(i, maxf(-60.0, linear_to_db(maxf(v, 0.001) ** 2) + LIFT[key]))


## Lets the world through as it is, or dulls it. bus is "Ambience", "Ground", "Farm", "Farm Air" or "Farm Room".
static func dull(bus: String, hertz: float) -> void:
	var f := _filters[bus]
	if absf(f.cutoff_hz - hertz) > 1.0:
		f.cutoff_hz = hertz


## -1 left, 1 right.
static func lean(side: float, bus: String = "Ground") -> void:
	_sides[bus].pan = side
