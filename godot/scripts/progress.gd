class_name Progress
extends RefCounted
## What is kept between sessions, in user://progress.cfg: how far each place is, and the settings.
## Started with "-- --fresh" the game neither reads nor writes it; "-- --save=user://other.cfg" uses another file.
##
## A place that was finished before it got another night opens on that night, with the hideout as it was.
##
## Version 1 knew only the well, in the sections [now] and [start]. It is read as the well's progress, and the old file is
## left beside the new one as progress-v1.cfg the first time version 2 is written.

const PATH := "user://progress.cfg"
const VERSION := 2

static var off := false
static var path := PATH


static func start() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--fresh":
			off = true
		elif a.begins_with("--save="):
			path = a.trim_prefix("--save=")


## kept: for each place {now, start, evening, phase}. A place in the file that this version does not know is left alone.
static func save(place: String, kept: Dictionary, settings: Dictionary) -> void:
	if off:
		return
	var f := ConfigFile.new()
	if f.load(path) == OK and int(f.get_value("game", "version", 0)) != VERSION:
		DirAccess.copy_absolute(path, path.get_basename() + "-v1.cfg")
		f.clear()
	f.set_value("game", "version", VERSION)
	f.set_value("game", "place", place)
	for id: String in kept:
		f.set_value("game", "phase_" + id, kept[id].phase)
		_put(f, id + ".now", kept[id].now)
		_put(f, id + ".start", kept[id].start)
		_put(f, id + ".evening", kept[id].evening)
	for k: String in settings:
		f.set_value("settings", k, settings[k])
	f.save(path)


## Writes settings only. A file from version 1 is left for save() to convert.
static func save_settings(settings: Dictionary) -> void:
	if off:
		return
	var f := ConfigFile.new()
	if f.load(path) == OK and int(f.get_value("game", "version", 0)) != VERSION:
		return
	f.set_value("game", "version", VERSION)
	for k: String in settings:
		f.set_value("settings", k, settings[k])
	f.save(path)


## Writes one section that is not about the places: the medals, the journal, what was taught. The rest of the file is left as
## it is. A file from version 1 is left for save() to convert.
static func save_part(section: String, values: Dictionary) -> void:
	if off:
		return
	var f := ConfigFile.new()
	if f.load(path) == OK and int(f.get_value("game", "version", VERSION)) != VERSION:
		return
	f.set_value("game", "version", VERSION)
	if f.has_section(section):
		f.erase_section(section)
	for k: String in values:
		f.set_value(section, k, values[k])
	f.save(path)


## {section: {key: value}} for the sections that are there.
static func read_parts(sections: Array[String]) -> Dictionary:
	var out := {}
	if off:
		return out
	var f := ConfigFile.new()
	if f.load(path) != OK:
		return out
	for s in sections:
		if f.has_section(s):
			out[s] = {}
			for k in f.get_section_keys(s):
				out[s][k] = f.get_value(s, k)
	return out


## {places: {id: {now, start, evening, phase}}, place, settings}. start is where the building time now running began, and
## evening where the night did: the same thing until the first patrol has gone. What cannot be used is left out.
static func read() -> Dictionary:
	var out := {"settings": {}, "places": {}, "place": "well"}
	if off:
		return out
	var f := ConfigFile.new()
	if f.load(path) != OK:
		return out
	if f.has_section("settings"):
		for k in f.get_section_keys("settings"):
			out.settings[k] = f.get_value("settings", k)
	var version := int(f.get_value("game", "version", 0))
	if version == 1:
		_read_place(f, out, "well", "now", "start", "phase")
	elif version == VERSION:
		for id in Place.all_ids():
			_read_place(f, out, id, id + ".now", id + ".start", "phase_" + id)
		var place := str(f.get_value("game", "place", "well"))
		if place in Place.all_ids():
			out.place = place
	return out


static func _read_place(f: ConfigFile, out: Dictionary, id: String, now_part: String, start_part: String, phase: String) -> void:
	var now := _take(f, now_part, id)
	var start_ := _take(f, start_part, id)
	if now and start_:
		var how := str(f.get_value("game", phase, "build"))
		if start_.night != now.night or start_.visit != now.visit:
			start_ = now
		var next := Place.by_id(id).next_night(now) if how == "end" else null
		if next:
			now = next
			start_ = next
			how = "build"
		var evening := _take(f, id + ".evening", id) if start_.visit > 0 else null
		if evening == null or evening.visit > 0 or evening.night != start_.night:
			evening = start_
		out.places[id] = {"now": now, "start": start_, "evening": evening, "phase": how}


## What a state is made of: every variable its script declares, save the private ones.
static func parts(s: GameState) -> Array[String]:
	var out: Array[String] = []
	for p in s.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not (p.name as String).begins_with("_"):
			out.append(p.name)
	return out


## A state as plain values, to keep one that is not among a place's three; and back. Null when it does not fit.
static func pack(s: GameState) -> Dictionary:
	var out := {}
	for k in parts(s):
		out[k] = s.get(k)
	return out


static func unpack(place: Place, values: Dictionary) -> GameState:
	var f := ConfigFile.new()
	for k: String in values:
		f.set_value("state", k, values[k])
	return _take(f, "state", place.id())


static func same(a: GameState, b: GameState) -> bool:
	for k in parts(a):
		if a.get(k) != b.get(k):
			return false
	return true


static func _put(f: ConfigFile, part: String, s: GameState) -> void:
	for k in parts(s):
		f.set_value(part, k, s.get(k))


## Null when a part is missing or does not fit the place as it is now.
static func _take(f: ConfigFile, part: String, id: String) -> GameState:
	if not f.has_section(part):
		return null
	var place := Place.by_id(id)
	var fresh := place.new_game()
	var s := fresh.copy()
	for k in parts(fresh):
		var v: Variant = f.get_value(part, k) if f.has_section_key(part, k) else null
		var was: Variant = fresh.get(k)
		if v == null and k != "grid" and k != "player": # added since the file was written
			continue
		if v is int and was is float:
			v = float(v)
		if typeof(v) != typeof(was):
			return null
		if v is Array:
			(s.get(k) as Array).assign(v)
		elif typeof(v) >= TYPE_PACKED_BYTE_ARRAY and v.size() != was.size():
			return null
		else:
			s.set(k, v)
	if not s.inside(s.player) or s.depth != fresh.depth or s.well != fresh.well:
		return null
	s.night = clampi(s.night, 1, place.night_count())
	s.visit = clampi(s.visit, 0, place.visit_count(s.night) - 1)
	s.minutes_total = maxf(1.0, s.minutes_total)
	return s
