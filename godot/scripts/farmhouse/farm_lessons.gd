class_name FarmLessons
extends RefCounted
## The things to learn in the farmhouse, each in the moment it is first needed and never again: pointing at his list, holding
## the breath, and, when they have just happened, that a loud noise covers a cough and that a late breath is heard. Whoever shows
## them decides where; this only says what, and when. What was learned is kept with the lessons of the other places.

const PLAN := "farm_plan"
const HOLD := "farm_hold"
const LET_GO := "farm_let_go"
const COVERS := "farm_covers"
const TOO_LATE := "farm_too_late"

const COMING := 0.6 ## A cough that has grown this far is on its way, and there is still time to do something about it.
const LOW := 0.45 ## With so little breath left it is time to say that it does not last.
const SHORT := 0.12 ## Let go with less than this, and it is heard. As in the rules.
const LONG := 0.8 ## Seconds of holding that count as having understood.

var _held := 0.0
var _low := false
var _told: Dictionary = {} ## What has just happened, in words, for as long as it takes to read them.
var _told_for := 0.0


## While the kitchen is made ready: {key, words, at: "list"}, or empty.
static func preparing() -> Dictionary:
	return {} if _knows(PLAN) else _say(PLAN, "plan", "list")


## A line of his list was pointed at.
static func pointed() -> void:
	learn(PLAN)


## Something was heard, as the visit says it. covered: something from above is louder now.
func happened(kind: StringName, covered: bool) -> void:
	if kind == &"cough" and covered and not _knows(COVERS):
		_tell(COVERS, "covers")
	elif kind == &"gasp" and not covered and not _knows(TOO_LATE):
		_tell(TOO_LATE, "too_late")


func _tell(key: String, words: String) -> void:
	if _told.get("key") == key: # still being read
		return
	_told = _say(key, words, "folk")
	_told_for = FarmTalk.seconds(_told.words)


## During the visit, in every frame. What has to be done now goes before what has just happened. listens: he has gone still to
## listen, or does it now. cough: the largest of the three, 0 to 1. holding: the key is down. left: the breath that is still
## there, 1 is all of it. Returns {key, words, at: "folk"}, or empty.
func visiting(dt: float, listens: bool, cough: float, holding: bool, left: float, key_name: String) -> Dictionary:
	var out := _needed(dt, listens, cough, holding, left, key_name)
	if not out.is_empty() or _told.is_empty():
		return out
	_told_for -= dt
	out = _told
	if _told_for <= 0.0:
		learn(_told.key)
		_told = {}
	return out


func _needed(dt: float, listens: bool, cough: float, holding: bool, left: float, key_name: String) -> Dictionary:
	if holding:
		_held += dt
		if _held >= LONG:
			learn(HOLD)
		if left < LOW and not _knows(LET_GO):
			_low = true
			return _say(LET_GO, "let_go", "folk")
		return {}
	if _low:
		_low = false
		if left >= SHORT: # in time, so it was understood
			learn(LET_GO)
	_held = 0.0
	if (listens or cough >= COMING) and not _knows(HOLD):
		var out := _say(HOLD, "hold", "folk")
		out.words = (out.words as String).replace("{key}", key_name)
		return out
	return {}


static func learn(key: String) -> void:
	if not _knows(key):
		Journal.put("taught", key, true)


static func _knows(key: String) -> bool:
	return Journal.part("taught").has(key)


static func _say(key: String, words: String, at: String) -> Dictionary:
	return {"key": key, "words": FarmTalk.all().teach[words], "at": at}
