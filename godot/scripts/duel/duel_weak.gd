class_name DuelWeak
extends RefCounted
## What would find the hider at once: every single check that the searcher could buy as the first one, tried on the hider's own
## yard. It is worked out here from what the hider built, a little in every frame, and never leaves this screen.

## Why, for the ones that cost little and that a hider can do something about.
const WHY: Dictionary[String, String] = {"stab": "Loose hay does not stop a fork.", "rod": "A rod only stops at wood.", "prise": "An arm goes three tiles in, through walls.",
	"pour": "The wine sinks, and the light gets in."}

var found: Dictionary[String, Array] = {} ## Method to the aims that find you.
var ready := false

var _s: SearchState
var _left: Array[Dictionary] = []


func _init(yard: YardState) -> void:
	if not Duel.hidden(yard).ok: # in plain sight: nobody has to check anything
		ready = true
		return
	_s = Duel.act(Duel.begin_search(yard), {"method": "walk", "place": yard.here, "at": null}).state
	for m in Duel.methods(yard.here):
		for at: Variant in Duel.aims(_s.book, yard.here, m.method):
			_left.append({"method": m.method, "place": yard.here, "at": at})


## True when it is done. usec: how long it may take now.
func step(usec: int) -> bool:
	var from := Time.get_ticks_usec()
	while not ready:
		if _left.is_empty():
			ready = true
			break
		if Time.get_ticks_usec() - from > usec:
			return false
		var a: Dictionary = _left.pop_back()
		if Duel.act(_s, a).reply.found:
			found.get_or_add(a.method, []).push_front(a.at)
	return true


## What combing this tile will do, for beside the mouse, before it is paid for. The rules let the hider comb whatever is loose, but
## the hay left over from their arms and a hollow close behind show through all the same: then the searcher sees what this says.
static func combing(yard: YardState, at: Vector3i) -> String:
	var after := Duel.apply(yard, Place.Job.COMB, at)
	if after == null:
		return ""
	var left := shows(after, at)
	if left == 0:
		return "It will look untouched"
	var start := "It will still show" if left < shows(yard, at) else "It will not help"
	var h := after.place() as HaystackState
	if h.carried > 0:
		var bare := after.copy()
		var hay := h.copy() as HaystackState
		hay.carried = 0
		bare.places["haystack"] = hay
		if shows(bare, at) < left:
			return start + ": your spare hay lies in front of it"
	return start + ": there is a hollow close behind it"


## How disturbed the searcher sees this tile: 0 not, 1 a little, 2 clearly.
static func shows(yard: YardState, at: Vector3i) -> int:
	for t: Array in Duel.outside(Duel.begin_search(yard), "haystack").hay:
		if t[0] == at.x and t[1] == at.y:
			return t[2]
	return 0


## The cheap ones, as something to say while there is time to mend it. "" when there are none.
func warning() -> String:
	for m in WHY:
		if found.has(m):
			return "%s would find you. %s" % [DuelWords.action({"method": m, "at": found[m][0]}), WHY[m]]
	return ""


## Before the hider stays.
func summary(id: String) -> String:
	if found.is_empty():
		return "None of their checks would find you in one go."
	var out := "These would find you in one go:"
	for m in Duel.methods(id):
		if found.has(m.method):
			var more: int = found[m.method].size() - 1
			out += "\n%s%s, %d min" % [DuelWords.action({"method": m.method, "at": found[m.method][0]}), "" if more == 0 else " and one other way" if more == 1 else " and %d other ways" % more, m.price]
	return out
