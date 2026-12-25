class_name FarmTalk
extends RefCounted
## The words of the farmhouse. The rules only know ids.

const FILE := "res://data/farmhouse_talk.json"

static var _all: Dictionary = {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = (load(FILE) as JSON).data
	return _all


static func line(id: StringName) -> String:
	var l: Variant = all().lines.get(String(id), all().answers.get(String(id)))
	return l.text if l is Dictionary else ""


static func does(id: StringName) -> String:
	return all().answers.get(String(id), {}).get("does", "")


## Of one of the other lists: notes, plan, clues, folk.
static func of(list: String, id: StringName) -> String:
	return all()[list].get(String(id), "")
