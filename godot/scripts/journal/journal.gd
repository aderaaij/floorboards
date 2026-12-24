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
	if not _parts.has(section):
		_parts[section] = {}
	return _parts[section]


static func put(section: String, key: String, value: Variant) -> void:
	part(section)[key] = value
	Progress.save_part(section, part(section))


## Reads the file again, for tests.
static func reread() -> void:
	_from = ""
