class_name AudioBuses
extends RefCounted
## The four buses, and the limiter at the end so that nothing clips. How loud each is comes from Settings and changes at once.
##
##   Ground -> Effects -> Master <- Ambience, Music
##
## Ground is what comes through earth, wine or hay: dull, and from the side where he is.

const NAMES: Array[String] = ["Music", "Effects", "Ambience", "Ground"]
const KEYS := {"music": "Music", "effects": "Effects", "ambience": "Ambience"}
## With this added, a bus is at 0 dB when its slider is where it stands in a new game.
const LIFT := {"music": 6.2, "effects": 1.8, "ambience": 3.9}

## What the world sounds like through each hiding place: how far up it can still be heard.
const THROUGH := {"well": 520.0, "barrel": 700.0, "haystack": 1700.0, "horse": 1300.0}
const OPEN_AIR := 18000.0


## Makes what is missing. Each scene calls this, the first one does the work.
static func make() -> void:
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
		if n == "Ground":
			AudioServer.add_bus_effect(i, AudioEffectPanner.new())
			AudioServer.set_bus_send(i, "Effects")
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, limit)
	for key: String in KEYS:
		set_volume(key)


static func set_volume(key: String) -> void:
	var i := AudioServer.get_bus_index(KEYS[key])
	var v := clampf(float(Settings.get_value(key)), 0.0, 1.0)
	AudioServer.set_bus_mute(i, v < 0.005)
	AudioServer.set_bus_volume_db(i, maxf(-60.0, linear_to_db(maxf(v, 0.001) ** 2) + LIFT[key]))


## Lets the world through as it is, or dulls it. bus is "Ambience" or "Ground".
static func dull(bus: String, hertz: float) -> void:
	var f := AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), 0) as AudioEffectLowPassFilter
	if absf(f.cutoff_hz - hertz) > 1.0:
		f.cutoff_hz = hertz


## -1 left, 1 right.
static func lean(side: float) -> void:
	(AudioServer.get_bus_effect(AudioServer.get_bus_index("Ground"), 1) as AudioEffectPanner).pan = side
