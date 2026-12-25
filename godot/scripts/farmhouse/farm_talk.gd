class_name FarmTalk
extends RefCounted
## Everything that is said and written in the farmhouse, from data/farmhouse_talk.json. The rules only know the ids; here an
## id becomes words.
##
## lines: what the officer says: {who, text, cue}, in several wordings, id_1, id_2 and so on. After an answer there may be a line
## for him under "to_" and the id of the answer. answers: {text: what the farmer says, does: what that means in the room}.

const FILE := "res://data/farmhouse_talk.json"
const PLACE := "farmhouse" ## The page in the journal is kept under this.
const A_WORD := 0.34 ## Seconds to read one word while looking at something else.

static var _all: Dictionary = {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = (load(FILE) as JSON).data
	return _all


## What is said, by him or by the farmer. Empty for an id that is not there.
static func line(id: StringName) -> String:
	var l: Variant = all().lines.get(String(id), all().answers.get(String(id)))
	return l.text if l is Dictionary else ""


## What an answer means in the room.
static func does(id: StringName) -> String:
	return all().answers.get(String(id), {}).get("does", "")


## Of one of the other lists: plan, shows, clues, folk. Of notes the first wording, without the place; better is note().
static func of(list: String, id: StringName) -> String:
	var words: Variant = all()[list].get(String(id), "")
	return (str(words[0]) if words is Array else str(words)).replace(" {where}", "")


## How many wordings there are of one of his lines: greet_1, greet_2, ...
static func ways(id: String) -> int:
	var n := 0
	while all().lines.has("%s_%d" % [id, n + 1]):
		n += 1
	return n


## A line in his notebook. note: {id, cause, board} as the visit gives it. n: the next number gives the next wording.
static func note(what: Dictionary, n: int = 0) -> String:
	return _placed(pick(_of("notes", what), n), what)


## What did it, for whoever has to try again.
static func why(what: Dictionary) -> String:
	return _placed(_of("why", what), what)


## The words for this cause, or for the kind of thing when there are none.
static func _of(part: String, what: Dictionary) -> Variant:
	var from: Dictionary = all()[part]
	return from.get("%s_%s" % [what.id, what.get("cause", "")], from.get(str(what.id), ""))


static func _placed(text: String, what: Dictionary) -> String:
	return text.replace("{where}", where(int(what.get("board", 0))))


static func where(board: int) -> String:
	for w: Array in all().where:
		if board >= int(w[1]) and board <= int(w[2]):
			return w[0]
	return "in the kitchen"


## [title, text]. how: clean, suspicious or found. glass: he had his milk.
static func ending(how: String, glass: bool) -> Array:
	return all().ends.get(how + "_glass" if glass else how, all().ends[how])


## The morning after it, [title, text].
static func morning(how: String) -> Array:
	return all().get("morning_" + how, all().morning)


## The page in the hider's journal after clean or suspicious. n: how often it was tried, so that it is not always the same.
## key: how he got his key back, see key_of(), or nothing when it never fell.
static func page(how: String, glass: bool, n: int = 0, key: String = "") -> String:
	var from: Array = all().page[how].duplicate()
	if glass:
		from = all().page.get(how + "_glass", []) + from
	return (pick(from, n) + " " + str(all().page_key.get(key, ""))).strip_edges()


## What became of the key of his watch, one of page_key. log: Visit.log_, key: Visit.key.
static func key_of(log: Array, key: StringName) -> String:
	if key == &"his":
		return ""
	for l: Array in log:
		if l[1] == "answer" and all().page_key.has(str(l[2])):
			return "gone" if str(l[2]) == "look_there" and key != &"back" else str(l[2])
	return "rug" if key == &"back" else "gone"


static func pick(from: Array, n: int) -> String:
	return from[posmod(n, from.size())]


## The same for a line of his or of the farmer, by its id.
static func time_of(id: StringName) -> float:
	return seconds(line(id))


## Seconds to read these answers and what each of them does, for somebody who sees them for the first time.
static func reading(ids: Array) -> float:
	var words := 0
	for id: StringName in ids:
		words += (line(id) + " " + does(id)).split(" ", false).size()
	return 1.5 + words / 3.5


## How long words have to stay, for somebody who is watching something else.
static func seconds(text: String) -> float:
	return 1.0 + A_WORD * text.split(" ", false).size()
