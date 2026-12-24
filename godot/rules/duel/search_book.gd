class_name SearchBook
extends RefCounted
## What the searcher knows, built only from what can be seen outside and from replies. Immutable: add returns a new one.
## Everything that comes in may be from another computer, so it is read strictly, and null means it cannot be true.

var minutes_left: float = 0.0
var minutes_total: float = 0.0
var here: String = "" ## "" until the first walk, which is free.
var found: bool = false
var over: bool = false
var cough: String = "" ## The place where somebody coughed.
var first: Dictionary = {} ## Place to what could be seen there at the start.
var outsides: Dictionary = {} ## Place to what can be seen there by now, as in Duel.outside.
var known: Dictionary = {} ## Place to a Dictionary of Vector2i to what is there: "wine", "wood" and so on.
var history: Array[Dictionary] = [] ## {action, reply} of everything done, in order.


## Outsides: place to Duel.outside of every place.
static func begin(from: Dictionary) -> SearchBook:
	if from.size() != Duel.PLACES.size():
		return null
	var b := SearchBook.new()
	b.minutes_total = Duel.SEARCH_MINUTES
	b.minutes_left = b.minutes_total
	for id in Duel.PLACES:
		var o := Duel.read_outside(id, from.get(id))
		if o.is_empty():
			return null
		b.first[id] = o
		b.outsides[id] = o
		b.known[id] = {}
		b.found = b.found or o.seen
	b.over = b.found
	return b


## A refused action changes nothing.
func add(action: Dictionary, reply: Dictionary) -> SearchBook:
	var a := Duel.read_action(action)
	var r := Duel.read_reply(self, a, reply)
	if r.is_empty():
		return null
	if not r.ok:
		return self
	var b := SearchBook.new()
	b.minutes_total = minutes_total
	b.minutes_left = float(r.minutes_left)
	b.here = a.place if a.method == "walk" else here
	b.found = r.found
	b.over = r.found or a.method == "give_up" or b.minutes_left <= 0.0
	b.cough = r.cough if r.cough != "" else cough
	b.first = first
	b.outsides = outsides.duplicate()
	b.known = known.duplicate()
	if b.here != "":
		b.outsides[b.here] = r.outside
		var tiles: Dictionary = known[b.here].duplicate()
		for c: Dictionary in r.clues:
			tiles[Vector2i(c.at[0], c.at[1])] = c.is
		b.known[b.here] = tiles
	b.history = history.duplicate()
	b.history.append({"action": a, "reply": r})
	return b
