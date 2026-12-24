class_name NightBook
extends RefCounted
## Which nights were reached, and with what: the hideout somebody had on the evening of each night, so that a night can be
## played again. Kept beside the progress, in the same file, in sections of its own that Progress leaves alone:
## book.<place>.<night>.evening, and .now and .start for work that was left for another night.

static var _nights: Dictionary = {} ## place -> night -> {evening, and perhaps now and start}
static var _finished: Dictionary = {}
static var _from := "-" ## The file this was read from.
static var _journal: GDScript
static var _asked := false


static func _load() -> void:
	var from := "" if Progress.off else Progress.path
	if from == _from:
		return
	_from = from
	_finished = {}
	_nights = {}
	var f := ConfigFile.new()
	var there := not Progress.off and f.load(Progress.path) == OK
	for id in Place.all_ids():
		_nights[id] = {}
		if not there:
			continue
		_finished[id] = bool(f.get_value("book", "finished_" + id, false))
		for night in range(1, Place.by_id(id).night_count() + 1):
			var page := {}
			for what: String in ["evening", "now", "start"]:
				var s := Progress._take(f, "book.%s.%d.%s" % [id, night, what], id)
				if s and s.night == night:
					page[what] = s
			if page.has("evening"):
				_nights[id][night] = page


static func _write(id: String, night: int) -> void:
	if Progress.off:
		return
	var f := ConfigFile.new()
	if f.load(Progress.path) == OK and int(f.get_value("game", "version", 0)) != Progress.VERSION:
		return # Progress converts it first
	f.set_value("game", "version", Progress.VERSION)
	f.set_value("book", "finished_" + id, _finished.get(id, false))
	var page: Dictionary = _nights[id].get(night, {})
	for what: String in ["evening", "now", "start"]:
		var part := "book.%s.%d.%s" % [id, night, what]
		if page.has(what):
			Progress._put(f, part, page[what])
		elif f.has_section(part):
			f.erase_section(part)
	f.save(Progress.path)


## A night begins. What was left lying of the night before is over with.
static func begin(id: String, evening: GameState) -> void:
	_load()
	var night := evening.night
	var before: Dictionary = _nights[id].get(night - 1, {})
	if before.has("now"):
		before.erase("now")
		before.erase("start")
		_write(id, night - 1)
	var page: Dictionary = _nights[id].get(night, {})
	if page.has("evening") and Progress.same(page.evening, evening):
		return
	_nights[id][night] = {"evening": evening}
	_write(id, night)


## Leaves a night that is not over for another one. was: as in Main.kept.
static func put_aside(id: String, was: Dictionary) -> void:
	_load()
	_nights[id][was.now.night] = {"evening": was.evening, "now": was.now, "start": was.start}
	_write(id, was.now.night)


static func finish(id: String) -> void:
	_load()
	if not _finished.get(id, false):
		_finished[id] = true
		_write(id, Place.by_id(id).night_count())


static func is_finished(id: String) -> bool:
	_load()
	return _finished.get(id, false)


## The last night that was reached. now: the one the place is at.
static func reached(id: String, now: int) -> int:
	_load()
	var most := now
	for night: int in _nights[id]:
		most = maxi(most, night)
	return Place.by_id(id).night_count() if _finished.get(id, false) else most


## {now, start, evening, phase} to take up a night with, or empty when the hideout of then was never kept: files from
## before this book know only the night they were at.
static func open(id: String, night: int) -> Dictionary:
	_load()
	var page: Dictionary = _nights[id].get(night, {})
	var place := Place.by_id(id)
	var evening: GameState = page.get("evening")
	if evening == null:
		evening = place.new_game() if night == 1 else place.fresh_night(night)
	if evening == null:
		return {}
	return {"now": page.get("now", evening), "start": page.get("start", evening), "evening": evening, "phase": "build"}


## What a night earned, 0 to 3, when there is a journal that knows.
static func medal(id: String, night: int) -> int:
	if not _asked:
		_asked = true
		for c in ProjectSettings.get_global_class_list():
			if c["class"] == "Journal":
				var s: GDScript = load(c["path"])
				if s.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "medal"):
					_journal = s
	return clampi(int(_journal.call("medal", id, night)), 0, 3) if _journal else 0
