class_name Progress
extends RefCounted
## What is kept between sessions, in user://progress.cfg: how far each place is, and the settings.
## Started with "-- --fresh" the game neither reads nor writes it; "-- --save=user://other.cfg" uses another file.
##
## A place that was finished before it got another night opens on that night, with the hideout as it was.
##
## Version 1 knew only the well, in the sections [now] and [start]. It is read as the well's progress, and the old file is
## left beside the new one as progress-v1.cfg the first time version 2 is written.
##
## One file holds everything, so it is never written over. A change goes to progress.cfg.tmp, is read back, and only then takes
## the name of the old file, which stays beside it as progress.cfg.bak. The first line holds the length and the sum of the
## rest: a file that was cut short is known as such. Then the backup is used, and the broken file is kept under another name.

const PATH := "user://progress.cfg"
const VERSION := 2
const HEAD := "; hiding-save "
const HEAD_END := " Take this line away before changing anything by hand."

<<<<<<< HEAD
static var off := false
static var read_only := false ## A second copy of the game reads the file, but only the first one writes it. See Keeper.
static var path := PATH
=======
enum Found { NOTHING, WHOLE, BROKEN }

## Whoever asks for one of these two has the arguments of the program read first, so --fresh and --save= always hold.
static var off: bool:
	get:
		start()
		return _off
	set(v):
		start()
		_off = v
static var path: String:
	get:
		start()
		return _path
	set(v):
		start()
		_path = v

## For the tests: asked before every change on the disk. False, and it is left at that, as if the game was killed.
static var step := Callable()

static var _off := false
static var _path := PATH
static var _started := false
static var _batch: ConfigFile ## What together() has gathered so far.
static var _touched := false
static var _unsaved: ConfigFile ## What could not be written. The next change goes on from here.
static var _unsaved_for := ""
>>>>>>> main


static func start() -> void:
	if _started:
		return
	_started = true
	for a in OS.get_cmdline_user_args():
		if a == "--fresh":
			_off = true
		elif a.begins_with("--save="):
			_path = a.trim_prefix("--save=")


# --- The file ----------------------------------------------------------------------------------------------------

## Everything that what() saves is written at once: after a crash there is all of it, or nothing.
static func together(what: Callable) -> void:
	if off or _batch:
		what.call()
		return
	_batch = current()
	_touched = false
	what.call()
	var f := _batch
	_batch = null
	if _touched:
		_write(f)


## The file as it is now, or what is left of it. To be read only; change() writes.
static func current() -> ConfigFile:
	if _batch:
		return _batch
	if off:
		return ConfigFile.new()
	if _unsaved and _unsaved_for == path:
		return _unsaved
	var main := _look(path)
	if main.found == Found.WHOLE:
		return main.file
	if main.found == Found.NOTHING:
		var next := _look(path + ".tmp") # stopped between taking the old file away and putting the new one there
		if next.found == Found.WHOLE:
			return next.file
		if next.found == Found.NOTHING:
			return ConfigFile.new()
	var bak := _look(path + ".bak")
	return bak.file if bak.found == Found.WHOLE else main.file


## what: func(f: ConfigFile) -> void. A file from version 1 is left for save() to convert.
static func change(what: Callable) -> void:
	if off:
		return
	var f := current()
	var v := _version(f)
	if v != 0 and v != VERSION:
		return
	f.set_value("game", "version", VERSION)
	what.call(f)
	_put_down(f)


static func _put_down(f: ConfigFile) -> void:
	if _batch:
		_touched = true
	else:
		_write(f)


static func _version(f: ConfigFile) -> int:
	var v: Variant = f.get_value("game", "version", 0)
	return v if v is int else int(v) if v is float and is_finite(v) else 0


## {found, file}. The file holds what could be read, also when it is broken.
static func _look(where: String) -> Dictionary:
	var f := ConfigFile.new()
	if not FileAccess.file_exists(where):
		return {"found": Found.NOTHING, "file": f}
	var bytes := FileAccess.get_file_as_bytes(where)
	var sealed := bytes.slice(0, HEAD.length()).get_string_from_ascii() == HEAD
	var whole := not bytes.is_empty() and bytes[-1] == 10
	if sealed and whole:
		var end := bytes.find(10)
		var head := bytes.slice(0, end).get_string_from_ascii().trim_prefix(HEAD).split(" ")
		bytes = bytes.slice(end + 1)
		whole = head.size() > 1 and head[0] == str(bytes.size()) and head[1] == _sum(bytes)
	var loud := Engine.print_error_messages # the player cannot do anything about a broken line
	Engine.print_error_messages = false
	var read_ := f.parse(bytes.get_string_from_utf8()) == OK
	Engine.print_error_messages = loud
	whole = whole and read_ and _version(f) > 0 and (sealed or _all_there(f))
	if not whole and _version(f) == 0 and (f.has_section_key("game", "place") or f.has_section("medals")):
		f.set_value("game", "version", VERSION)
	return {"found": Found.WHOLE if whole else Found.BROKEN, "file": f}


static func _sum(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		h.update(bytes)
	return h.finish().hex_encode()


## Files from before they had a sum: every place that is mentioned has its hideout.
static func _all_there(f: ConfigFile) -> bool:
	if _version(f) != VERSION:
		return true
	for id in Place.all_ids():
		if f.has_section_key("game", "phase_" + id) and not (f.has_section_key(id + ".now", "grid") and f.has_section_key(id + ".now", "player")):
			return false
	return true


static func _write(f: ConfigFile) -> bool:
	_unsaved = f
	_unsaved_for = path
	var tmp := path + ".tmp"
	var main: int = _look(path).found
	if main == Found.NOTHING and _look(tmp).found == Found.WHOLE:
		if not _move(tmp, path):
			return false
		main = Found.WHOLE
	if not _go_on():
		return false
	var bytes := f.encode_to_text().to_utf8_buffer()
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if out == null:
		return false
	out.store_buffer((HEAD + "%d %s" % [bytes.size(), _sum(bytes)] + HEAD_END + "\n").to_utf8_buffer())
	out.store_buffer(bytes)
	out.close()
	if _look(tmp).found != Found.WHOLE:
		return false
	# The new file is whole now, and whatever happens from here on, either it or the old one is found.
	if main == Found.WHOLE and not _move(path, path + ".bak"):
		return false
	if main == Found.BROKEN and not _move(path, _free_name("damaged")):
		return false
	if not _move(tmp, path):
		return false
	_unsaved = null
	return true


static func _go_on() -> bool:
	return step.is_null() or step.call()


## Windows does not always rename over a file that is there, and a virus scanner can hold one for a moment.
static func _move(from: String, to: String) -> bool:
	if not _go_on():
		return false
	for n in 5:
		if DirAccess.rename_absolute(from, to) == OK:
			return true
		if FileAccess.file_exists(from) and FileAccess.file_exists(to):
			DirAccess.remove_absolute(to)
		OS.delay_msec(10 * n)
	return false


## progress-v1.cfg, and if there is one already progress-v1-2.cfg.
static func _free_name(what: String) -> String:
	var n := 1
	var to := ""
	while to == "" or FileAccess.file_exists(to):
		to = "%s-%s%s.%s" % [path.get_basename(), what, "" if n == 1 else "-%d" % n, path.get_extension()]
		n += 1
	return to


# --- What is in it -----------------------------------------------------------------------------------------------

## kept: for each place {now, start, evening, phase}. A place in the file that this version does not know is left alone.
static func save(place: String, kept: Dictionary, settings: Dictionary) -> void:
	if off or read_only:
		return
	var f := current()
	var v := _version(f)
	if v != 0 and v != VERSION:
		if FileAccess.file_exists(path) and DirAccess.copy_absolute(path, _free_name("v%d" % v)) != OK:
			return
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
	_put_down(f)


static func save_settings(settings: Dictionary) -> void:
<<<<<<< HEAD
	if off or read_only:
		return
	var f := ConfigFile.new()
	if f.load(path) == OK and int(f.get_value("game", "version", 0)) != VERSION:
		return
	f.set_value("game", "version", VERSION)
	for k: String in settings:
		f.set_value("settings", k, settings[k])
	f.save(path)
=======
	change(func(f: ConfigFile) -> void:
		for k: String in settings:
			f.set_value("settings", k, settings[k]))


## Writes one section that is not about the places: the medals, the journal, what was taught. The rest of the file is left as
## it is.
static func save_part(section: String, values: Dictionary) -> void:
	change(func(f: ConfigFile) -> void:
		if f.has_section(section):
			f.erase_section(section)
		for k: String in values:
			f.set_value(section, k, values[k]))


## {section: {key: value}} for the sections that are there.
static func read_parts(sections: Array[String]) -> Dictionary:
	var out := {}
	if off:
		return out
	var f := current()
	for s in sections:
		if f.has_section(s):
			out[s] = {}
			for k in f.get_section_keys(s):
				out[s][k] = f.get_value(s, k)
	return out
>>>>>>> main


## {places: {id: {now, start, evening, phase}}, place, settings}. start is where the building time now running began, and
## evening where the night did: the same thing until the first patrol has gone. What cannot be used is left out.
static func read() -> Dictionary:
	var out := {"settings": {}, "places": {}, "place": "well"}
	if off:
		return out
	var f := current()
	if f.has_section("settings"):
		for k in f.get_section_keys("settings"):
			out.settings[k] = f.get_value("settings", k)
	var version := _version(f)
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
		if not _fits(v, was, s):
			return null
		if v is Array:
			(s.get(k) as Array).assign(v)
		elif typeof(v) >= TYPE_PACKED_BYTE_ARRAY and v.size() != was.size():
			return null
		else:
			s.set(k, v)
	for k: String in ["width", "height", "hatch", "tap"]:
		if s.get(k) != fresh.get(k):
			return null
	if not s.inside(s.player) or s.depth != fresh.depth or s.well != fresh.well:
		return null
	s.night = clampi(s.night, 1, place.night_count())
	s.visit = clampi(s.visit, 0, place.visit_count(s.night) - 1)
	s.minutes_total = clampf(s.minutes_total, 1.0, 999.0)
	s.minutes_left = clampf(s.minutes_left, 0.0, s.minutes_total)
	s.spoil = clampi(s.spoil, 0, s.grid.size())
	if s.get("carried") != null:
		s.set("carried", clampi(s.get("carried"), 0, s.grid.size()))
	return s


## Can v stand where was does? The right type all the way down, no number that is none, and nothing outside the place.
static func _fits(v: Variant, was: Variant, s: GameState) -> bool:
	if typeof(v) != typeof(was):
		return false
	if v is float:
		return is_finite(v)
	if v is PackedFloat32Array:
		for n: float in v:
			if not (n >= 0.0 and n <= 1.0):
				return false
	if v is Array:
		for e: Variant in v:
			if typeof(e) != (was as Array).get_typed_builtin():
				return false
			if e is Vector3i and not s.inside(e):
				return false
			if e is Dictionary and not (e.get("from") is Vector3i and s.inside(e.from) and e.get("dir") is Vector3i and e.get("length") is int):
				return false
		return not v.is_empty() or was.is_empty() or v.get_typed_builtin() == TYPE_VECTOR2I
	if v is Dictionary: # used air
		for i: Variant in v:
			if not (i is int and i >= 0 and i < s.grid.size() and v[i] is float and v[i] >= 0.0 and v[i] <= 1.0):
				return false
	return true
