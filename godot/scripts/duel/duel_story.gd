class_name DuelStory
extends RefCounted
## One search as it is told at the reveal: what was done, what the yard was like at every step, and how near it came.

var searcher := ""
var owner := ""
var yards: Array[YardState] = [] ## As built, and after every action.
var outsides: Array[Dictionary] = [] ## Place to what could be seen, at the same moments.
var history: Array[Dictionary] = []
var found := false
var left := 0.0 ## Minutes left when the hider was found.
var spent := 0.0
var closest := ""


func _init(searcher_: String, owner_: String, yard: YardState, history_: Array[Dictionary]) -> void:
	searcher = searcher_
	owner = owner_
	history = history_
	var s := Duel.begin_search(yard)
	yards.append(s.yard)
	outsides.append(s.book.outsides)
	for h in history:
		s = Duel.act(s, h.action).state
		yards.append(s.yard)
		outsides.append(s.book.outsides)
	found = s.found
	left = s.minutes_left if found else 0.0
	spent = s.book.minutes_total - s.minutes_left
	closest = _closest()


func title() -> String:
	return "The other player searched your yard" if owner == "you" else "You searched their yard" if searcher == "You" else "%s searched the yard of %s" % [searcher, owner]


## The place where step k happened; step 0 is the yard as it was built.
func place(k: int) -> String:
	for i in range(k, 0, -1):
		if history[i - 1].action.place != "":
			return history[i - 1].action.place
	return yards[0].here


func lines() -> Array[String]:
	var out: Array[String] = ["The yard as it was built"]
	for h in history:
		out.append(DuelWords.action(h.action))
	return out


## The hider's tiles.
static func seats(y: YardState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Vector3i in y.place().get("seat"):
		out.append(Vector2i(p.x, p.y))
	return out


## The action that came nearest, when nobody was found.
func _closest() -> String:
	if found:
		return "Found by: %s." % _lower(DuelWords.action(history[-1].action)) if not history.is_empty() else "In plain sight from the start."
	var near := 99
	var what := {}
	var there := false
	for k in history.size():
		var h := history[k]
		if h.action.place != yards[k].here or h.action.method in ["walk", "give_up"]:
			continue
		there = true
		var tiles := DuelWords.reach(outsides[k][h.action.place], h.action.method, h.action.at)
		if h.action.method == "stab" and not h.reply.clues.is_empty(): # it went as far as it went
			tiles.clear()
			for c: Dictionary in h.reply.clues:
				tiles.append(Vector2i(c.at[0], c.at[1]))
		for t in tiles:
			for s in seats(yards[k]):
				var d := absi(t.x - s.x) + absi(t.y - s.y)
				if d < near:
					near = d
					what = h.action
	if not there:
		return "Never searched the right place."
	if what.is_empty():
		return "Never came near."
	return "Closest: %s, %s away." % [_lower(DuelWords.action(what)), "one tile" if near <= 1 else "%d tiles" % near]


static func _lower(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## 1 when the first wins, -1 when the second does, 0 for a draw.
static func compare(a: DuelStory, b: DuelStory) -> int:
	if a.found != b.found:
		return 1 if a.found else -1
	return signi(roundi(a.left - b.left)) if a.found else 0
