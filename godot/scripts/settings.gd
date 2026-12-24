class_name Settings
extends RefCounted
## What the player has set, for every scene. Read with Settings.get_value("music"), change with Settings.put("music", 0.5),
## and listen with Settings.bus.changed.connect(func(key: String) -> void: ...).
## Kept in the same file as the progress, in its [settings] section, so "-- --fresh" and "-- --save=" hold here too.

const DEFAULTS := {
	"sound": true, ## Everything on or off.
	"music": 0.7, "effects": 0.9, "ambience": 0.8, ## 0 to 1. The audio buses are "Music", "Effects" and "Ambience".
	"quality": "auto", ## auto, low, medium, high. See Graphics.
	"auto_level": -1, "auto_card": "", ## What auto found out, and for which graphics card.
	"window": Rect2i(), ## Where the window was when the game was closed.
	"fullscreen": false,
	"pressure": false,
	"calm": false, ## Less camera movement, no shaking and no flashes.
	"hints": true, ## Offer help after a night has gone wrong a few times.
	"name_1": "", "name_2": "", "name": "", ## The duel: two players at this computer, and the one here when there are two computers.
	"duel_taught": false, ## The searcher's methods were explained once.
}


class Bus extends RefCounted:
	signal changed(key: String)


static var bus := Bus.new()
static var _values: Dictionary = {}
static var _read := false
static var _late: Dictionary = {} ## Changed and not written yet.


static func get_value(key: String) -> Variant:
	if not _read:
		_read = true
		var kept: Dictionary = Progress.read().settings
		for k: String in DEFAULTS:
			var v: Variant = kept.get(k)
			if v is int and DEFAULTS[k] is float:
				v = float(v)
			if v is float:
				v = clampf(v, 0.0, 1.0) if is_finite(v) else DEFAULTS[k]
			if k == "quality" and not v in ["auto", "low", "medium", "high"]:
				continue
			if typeof(v) == typeof(DEFAULTS[k]):
				_values[k] = v
	return _values.get(key, DEFAULTS[key])


## All of them, for whoever writes the whole file.
static func all() -> Dictionary:
	var out := {}
	for k: String in DEFAULTS:
		out[k] = get_value(k)
	return out


## soon: it holds at once, and whoever says so calls write() when the hand comes to rest.
static func put(key: String, value: Variant, soon: bool = false) -> void:
	assert(DEFAULTS.has(key))
	if get_value(key) == value:
		return
	_values[key] = value
	_late[key] = value
	if not soon:
		write()
	bus.changed.emit(key)


## Writes what was changed with soon.
static func write() -> void:
	if not _late.is_empty():
		Progress.save_settings(_late)
		_late = {}
