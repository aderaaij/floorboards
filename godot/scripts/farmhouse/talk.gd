class_name FarmTalk
extends RefCounted
## Everything that is said and written in the farmhouse, from data/farmhouse_talk.json. The rules only know the ids; here an
## id becomes words.
##
## lines: what is said, by id. Those of the officer come in several wordings, id_1, id_2 and so on. After an answer there may be a
## line for him under "to_" and the id of the answer. answers: what is on the button, and what it means in the room.

const FILE := "res://data/farmhouse_talk.json"
const PLACE := "farmhouse" ## The page in the journal is kept under this.
const A_WORD := 0.34 ## Seconds to read one word while looking at something else.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = (load(FILE) as JSON).data
	return _data


## {who: "officer" or "farmer", text, cue: what the figure does with it}. Empty for an id that is not there.
static func line(id: String) -> Dictionary:
	return data().lines.get(id, {})


## How many wordings there are of one of his lines: greet_1, greet_2, ...
static func ways(id: String) -> int:
	var n := 0
	while data().lines.has("%s_%d" % [id, n + 1]):
		n += 1
	return n


## {text: what is on the button, does, price: what that means in the room}. Empty for an id that is not there.
static func answer(id: String) -> Dictionary:
	return data().answers.get(id, {})


## A line in his notebook. note: {id, cause, board} as the visit gives it. n: the next number gives the next wording.
static func note(what: Dictionary, n: int = 0) -> String:
	return _placed(pick(_of("notes", what), n), what)


## What did it, for whoever has to try again.
static func why(what: Dictionary) -> String:
	return _placed(_of("why", what), what)


## The words for this cause, or for the kind of thing when there are none.
static func _of(part: String, what: Dictionary) -> Variant:
	var from: Dictionary = data()[part]
	return from.get("%s_%s" % [what.id, what.get("cause", "")], from.get(str(what.id), ""))


static func _placed(text: String, what: Dictionary) -> String:
	return text.replace("{where}", where(int(what.get("board", 0))))


static func where(board: int) -> String:
	for w: Array in data().where:
		if board >= int(w[1]) and board <= int(w[2]):
			return w[0]
	return "in the kitchen"


## {title, text, go: what is on the button}. how: clean, suspicious or found. glass: he had his milk.
static func ending(how: String, glass: bool) -> Dictionary:
	var e: Dictionary = data().endings[how]
	return {"title": e.title, "text": e.glass if glass else e.text, "go": e.go}


## The page in the hider's journal after clean or suspicious. n: how often it was tried, so that it is not always the same.
static func page(how: String, glass: bool, n: int = 0) -> String:
	var from: Array = data().page[how].duplicate()
	if glass:
		from = data().page.get(how + "_glass", []) + from
	return pick(from, n)


static func pick(from: Array, n: int) -> String:
	return from[posmod(n, from.size())]


## How long words have to stay, for somebody who is watching something else.
static func seconds(text: String) -> float:
	return 1.0 + A_WORD * text.split(" ", false).size()
