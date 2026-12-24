class_name Journal
extends RefCounted
## What the hider has to show for it: the buttons earned on each night, and a page of handwriting after every night survived.
## Kept beside the progress in the same file, in the sections [medals], [journal] and [taught]. Old files simply lack them.
##
## A night has three buttons, and each is kept once it is earned, in whatever attempt: hiding till morning, doing it with
## minutes to spare, and the dare. Which numbers and which dares: Par.

const SECTIONS: Array[String] = ["medals", "journal", "taught"]

const MOST := 200 ## Pages kept.

static var _parts: Dictionary = {} ## Section to its values, as read from _from.
static var _from := ""


## How many buttons this night has brought so far, 0 to 3.
static func medal(place: String, night: int) -> int:
	var b := best(place, night)
	return int(b.get("survived", false)) + int(b.get("quick", false)) + int(b.get("dare", false))


## Which ones, as kinds of CoatButton.
static func buttons(place: String, night: int) -> Array[int]:
	var b := best(place, night)
	var out: Array[int] = []
	for k: Array in [["survived", CoatButton.MORNING], ["quick", CoatButton.MINUTES], ["dare", CoatButton.DARE]]:
		if b.get(k[0], false):
			out.append(k[1])
	return out


## Every button there is, of all the nights.
static func all_buttons() -> Array[int]:
	var out: Array[int] = []
	for id in Place.all_ids():
		for n in range(1, Place.by_id(id).night_count() + 1):
			out.append_array(buttons(id, n))
	return out


## {survived, quick, dare: bool, left: the most minutes left over}. Empty while the night was never survived.
static func best(place: String, night: int) -> Dictionary:
	var b: Variant = part("medals").get("%s_%d" % [place, night])
	return b if b is Dictionary else {}


## Every page, the oldest first: {place, night, text, left, medals}.
static func entries() -> Array:
	var list: Variant = part("journal").get("pages")
	return list if list is Array else []


static func add(page: Dictionary) -> void:
	var list := entries().duplicate()
	list.append(page)
	put("journal", "pages", list.slice(maxi(0, list.size() - MOST)))


## One section as it is now. Change it with put.
static func part(section: String) -> Dictionary:
	if _from != Progress.path:
		_from = Progress.path
		_parts = Progress.read_parts(SECTIONS)
		_tidy()
	if not _parts.has(section):
		_parts[section] = {}
	return _parts[section]


## Only what is of the right kind: somebody may have changed the file.
static func _tidy() -> void:
	var medals := {}
	var had: Dictionary = _parts.get("medals", {})
	for k: String in had:
		if had[k] is Dictionary:
			medals[k] = {"left": _whole(had[k].get("left"))}
			for what: String in ["survived", "quick", "dare"]:
				medals[k][what] = had[k].get(what) is bool and had[k][what]
	_parts["medals"] = medals
	var notes: Dictionary = _parts.get("journal", {})
	var pages: Variant = notes.get("pages")
	notes["pages"] = (pages as Array).filter(_is_page) if pages is Array else []
	var said: Variant = notes.get("said")
	notes["said"] = (said as Array).filter(func(l: Variant) -> bool: return l is String) if said is Array else []
	var tonight := {}
	if notes.get("tonight") is Dictionary:
		for id: Variant in notes.tonight:
			var t: Variant = notes.tonight[id]
			if id is String and t is Dictionary and t.get("night") is int and t.get("first") is Dictionary:
				tonight[id] = t
	notes["tonight"] = tonight
	_parts["journal"] = notes
	var taught: Dictionary = _parts.get("taught", {})
	for k: String in taught.keys():
		if k.begins_with("tries_"):
			taught[k] = _whole(taught[k])
	_parts["taught"] = taught


static func _is_page(p: Variant) -> bool:
	if not p is Dictionary or not p.get("text") is String or not p.get("place", "") is String or not p.get("night", 1) is int:
		return false
	var had: Variant = p.get("medals", {})
	return had is Dictionary and had.values().all(func(v: Variant) -> bool: return v is bool)


static func _whole(v: Variant) -> int:
	return maxi(0, v if v is int else int(v) if v is float and is_finite(v) else 0)


static func put(section: String, key: String, value: Variant) -> void:
	part(section)[key] = value
	Progress.save_part(section, part(section))


## Reads the file again, for tests.
static func reread() -> void:
	_from = ""
