class_name Duel
extends RefCounted
## The duel: one yard with several places to hide, and a searcher with too little time. DESIGN-DUEL.md says why.
## Static functions only; no nodes, no randomness, no clock. DuelPlace knows the places, this knows the yard and the match.

const PLACES: Array[String] = ["barrel", "haystack"]
## Raise this when a rule or a number changes. Both players need the same.
const VERSION := 1

const BUILD_MINUTES := 44.0
const SEARCH_MINUTES := 24.0
const WALK := 2
## Stands for a walk in the list of jobs.
const WALK_JOB := 99
## More than anybody needs in BUILD_MINUTES.
const MAX_JOBS := 300
const MAX_TEXT := 4000
const MAX_SALT := 200

static var _places: Dictionary[String, DuelPlace] = {}


## Null when there is no such place in the duel.
static func place(id: String) -> DuelPlace:
	if not PLACES.has(id):
		return null
	if not _places.has(id):
		_places[id] = DuelPlace.by_id(id)
	return _places[id]


# --- Building ---------------------------------------------------------------------------------------------------

static func new_yard() -> YardState:
	var y := YardState.new()
	y.minutes_total = BUILD_MINUTES
	y.minutes_left = BUILD_MINUTES
	y.here = PLACES[0]
	for id in PLACES:
		var s := place(id).untouched()
		s.minutes_total = BUILD_MINUTES
		s.minutes_left = BUILD_MINUTES
		y.places[id] = s
	return y


## In the place where the player is: {ok, cost, reason}.
static func check(y: YardState, job: int, at: Vector3i) -> Dictionary:
	var c := place(y.here).rules().check(y.place(), job, at)
	if c.ok and y.jobs.size() >= MAX_JOBS:
		return {"ok": false, "cost": c.cost, "reason": "That is enough for one evening"}
	return c


## Null when check says no.
static func apply(y: YardState, job: int, at: Vector3i) -> YardState:
	if y.jobs.size() >= MAX_JOBS:
		return null
	var rules := place(y.here).rules()
	var s := rules.apply(y.place(), job, at)
	if s == null:
		return null
	var next := y.copy()
	next.places[y.here] = s
	next.minutes_left = s.minutes_left
	next.jobs.append(PackedInt32Array([job, at.x, at.y, at.z]))
	if job != Place.Job.MOVE:
		next.trail = []
		return next
	# Moving is free, so only moves that lead somewhere new are kept.
	if next.trail.is_empty():
		next.trail = [y.place()]
	var before := y.jobs.size() - (next.trail.size() - 1)
	for k in next.trail.size():
		if _same_spot(next.trail[k], s):
			next.jobs = y.jobs.slice(0, before + k)
			next.trail = next.trail.slice(0, k + 1)
			return next
	if next.trail.size() > 1:
		var direct := rules.apply(next.trail[0], job, at)
		if direct and _same_spot(direct, s):
			next.jobs = y.jobs.slice(0, before)
			next.jobs.append(PackedInt32Array([job, at.x, at.y, at.z]))
			next.trail = [next.trail[0]]
	next.trail.append(s)
	return next


static func _same_spot(a: GameState, b: GameState) -> bool:
	return a.player == b.player and a.get("seat") == b.get("seat")


## {ok, cost, reason}. Before any work is done it costs nothing: you begin where you like.
static func walk_check(y: YardState, to: String) -> Dictionary:
	var cost := 0 if _untouched(y) else WALK
	var reason := ""
	if not PLACES.has(to):
		reason = "There is no such place"
	elif to == y.here:
		reason = "You are already there"
	elif cost > y.minutes_left:
		reason = "Not enough time left"
	elif y.jobs.size() >= MAX_JOBS:
		reason = "That is enough for one evening"
	elif place(y.here).leave(y.place()) == null:
		reason = "You cannot get out of here"
	return {"ok": reason == "", "cost": cost, "reason": reason}


## The place is left as it is, with nobody inside. Null when walk_check says no.
static func walk(y: YardState, to: String) -> YardState:
	var c := walk_check(y, to)
	if not c.ok:
		return null
	var next := y.copy()
	next.trail = []
	next.places[y.here] = place(y.here).leave(y.place())
	next.here = to
	next.minutes_left -= float(c.cost)
	var s := y.places[to].copy()
	s.minutes_left = next.minutes_left
	next.places[to] = s
	if _untouched(y):
		next.jobs = []
		if to == PLACES[0]:
			return next
	next.jobs.append(PackedInt32Array([WALK_JOB, PLACES.find(to), 0, 0]))
	return next


static func _untouched(y: YardState) -> bool:
	return y.jobs.is_empty() or (y.jobs.size() == 1 and y.jobs[0][0] == WALK_JOB)


## Is the player out of sight where they are now? {ok, reason}. A search of a yard where they are not is over at once.
static func hidden(y: YardState) -> Dictionary:
	var seen: bool = place(y.here).outside(y.place(), true).seen
	return {"ok": not seen, "reason": "You can be seen from outside" if seen else ""}


# --- Sending a yard ---------------------------------------------------------------------------------------------

## "1:7,3,4,0;99,1,0,0": the version, then the jobs.
static func encode_jobs(y: YardState) -> String:
	var out := PackedStringArray()
	for j in y.jobs:
		out.append("%d,%d,%d,%d" % [j[0], j[1], j[2], j[3]])
	return "%d:%s" % [VERSION, ";".join(out)]


## Null for anything encode_jobs would not have written.
static func replay_jobs(text: String) -> YardState:
	var start := "%d:" % VERSION
	if text.length() > MAX_TEXT or not text.begins_with(start):
		return null
	var y := new_yard()
	var list := text.substr(start.length())
	if list == "":
		return y
	var jobs := list.split(";")
	if jobs.size() > MAX_JOBS:
		return null
	for part in jobs:
		var n := _numbers(part)
		if n.size() != 4:
			return null
		if n[0] == WALK_JOB:
			y = walk(y, PLACES[n[1]]) if n[1] < PLACES.size() else null
		else:
			y = apply(y, n[0], Vector3i(n[1], n[2], n[3]))
		if y == null:
			return null
	return y if encode_jobs(y) == text else null


static func _numbers(text: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	if text.length() > 20:
		return out
	for part in text.split(","):
		if part.length() < 1 or part.length() > 3:
			return PackedInt32Array()
		for k in part.length():
			if part.unicode_at(k) < 48 or part.unicode_at(k) > 57:
				return PackedInt32Array()
		out.append(part.to_int())
	return out


## A promise of this yard that gives nothing away. The salt must be random and stay secret until the reveal.
static func commitment(y: YardState, salt: String) -> String:
	return _promise(encode_jobs(y), salt)


static func _promise(jobs: String, salt: String) -> String:
	return ("%s\n%s" % [salt, jobs]).sha256_text()


# --- The search, on the owner's side ----------------------------------------------------------------------------

static func methods(place_id: String) -> Array[Dictionary]:
	var p := place(place_id)
	return p.methods() if p else ([] as Array[Dictionary])


static func begin_search(y: YardState) -> SearchState:
	var s := SearchState.new()
	s.yard = y
	var outsides := {}
	for id in PLACES:
		outsides[id] = outside(s, id)
	s.book = SearchBook.begin(outsides)
	return s


## What can be seen of a place from outside now.
static func outside(s: SearchState, place_id: String) -> Dictionary:
	var p := place(place_id)
	return p.outside(s.yard.places[place_id], s.yard.here == place_id) if p else {}


## {state, reply}. What is not allowed changes nothing, and the reply says why.
static func act(s: SearchState, action: Dictionary) -> Dictionary:
	var a := read_action(action)
	var c := search_check(s.book, a)
	if not c.ok:
		return {"state": s, "reply": _refusal(s.book, c.reason)}
	var next := SearchState.new()
	next.yard = s.yard
	next.coughed = s.coughed
	next.breathed = s.breathed
	var here: String = a.place if a.method == "walk" else s.here
	var done := {"clues": [], "film": {}, "found": false}
	if a.method != "walk" and a.method != "give_up":
		done = place(here).perform(s.yard.places[here], s.yard.here == here, a.method, a.at)
		next.yard = s.yard.copy()
		next.yard.places[here] = done.state
	var cough := ""
	if not done.found and not s.coughed:
		var air := place(s.yard.here).rules().air_info(s.yard.place())
		if not air.vented:
			next.breathed += c.cost / maxf(0.001, air.minutes)
			if next.breathed >= 1.0 - 1e-6:
				next.coughed = true
				cough = s.yard.here
	var reply := {"ok": true, "minutes_left": int(s.minutes_left) - int(c.cost), "clues": done.clues,
		"text": _words(here, a.method, done.film, done.found, cough), "outside": outside(next, here) if here != "" else {},
		"found": done.found, "cough": cough, "film": done.film}
	next.book = s.book.add(a, reply)
	return {"state": next, "reply": reply}


static func _refusal(book: SearchBook, reason: String) -> Dictionary:
	return {"ok": false, "minutes_left": int(book.minutes_left), "clues": [], "text": reason, "outside": {}, "found": false, "cough": "", "film": {}}


static func _words(here: String, method: String, film: Dictionary, found: bool, cough: String) -> String:
	var text := ""
	if method == "give_up":
		text = "You leave it at that."
	elif method == "walk":
		text = "You walk to the %s." % here
	else:
		text = place(here).words(method, film, found)
	return text if cough == "" else "%s Then somebody coughs, in the %s." % [text, cough]


# --- The search, on the searcher's side -------------------------------------------------------------------------

## {ok, cost, reason}, from the book alone. The cost is set even when refused.
static func search_check(book: SearchBook, action: Dictionary) -> Dictionary:
	var a := read_action(action)
	if a.is_empty():
		return {"ok": false, "cost": 0, "reason": "That is not something you can do"}
	var cost := 0
	var reason := ""
	if a.method == "walk":
		cost = 0 if book.here == "" else WALK
		if a.place == book.here:
			reason = "You are already there"
	elif a.method != "give_up":
		for m in methods(a.place):
			if m.method == a.method:
				cost = m.price
		if book.here != a.place:
			reason = "Walk there first"
		else:
			reason = place(a.place).aim_problem(book.outsides[a.place], a.method, a.at)
			if reason == "" and _in_vain(book, a):
				reason = "You did that already"
	if book.over:
		reason = "The search is over"
	elif reason == "" and cost > book.minutes_left:
		reason = "Not enough time left"
	return {"ok": reason == "", "cost": cost, "reason": reason}


## Every aim this method has now, each as the at of an action.
static func aims(book: SearchBook, place_id: String, method: String) -> Array:
	var p := place(place_id)
	if p == null:
		return []
	return p.aims(method).filter(func(at: Variant) -> bool: return p.aim_problem(book.outsides[place_id], method, at) == "")


## The same thing again, with nothing changed there since.
static func _in_vain(book: SearchBook, a: Dictionary) -> bool:
	for k in range(book.history.size() - 1, -1, -1):
		var b: Dictionary = book.history[k].action
		if b.place != a.place or b.method == "walk":
			continue
		if b == a and a.method != "pour" and a.method != "cart":
			return true
		if place(a.place).changes(b.method):
			return false
	return false


## An action in the usual form: {method, place, at}, with at [x, y], "left", "right" or null. Empty when it is not one.
static func read_action(d: Dictionary) -> Dictionary:
	var method: Variant = d.get("method")
	var where: Variant = d.get("place", "")
	if not method is String or not where is String:
		return {}
	if method == "give_up":
		return {"method": method, "place": "", "at": null}
	if not PLACES.has(where):
		return {}
	if method == "walk":
		return {"method": method, "place": where, "at": null}
	if not methods(where).any(func(m: Dictionary) -> bool: return m.method == method):
		return {}
	var at: Variant = d.get("at")
	if at is Array:
		if at.size() != 2 or DuelPlace.whole(at[0], 0, 99) < 0 or DuelPlace.whole(at[1], 0, 99) < 0:
			return {}
		at = [int(at[0]), int(at[1])]
	elif at != null and not (at is String and DuelPlace.SIDES.has(at)):
		return {}
	return {"method": method, "place": where, "at": at}


static func read_outside(place_id: String, d: Variant) -> Dictionary:
	var p := place(place_id)
	return p.read_outside(d) if p and d is Dictionary and d.get("place") is String and d.place == place_id else {}


## A reply in the usual form, or empty when it cannot be the answer to this action.
static func read_reply(book: SearchBook, action: Dictionary, d: Dictionary) -> Dictionary:
	const KEYS := ["ok", "minutes_left", "clues", "text", "outside", "found", "cough", "film"]
	if d.size() != KEYS.size() or not d.has_all(KEYS) or not d.ok is bool or not d.found is bool or not d.text is String \
			or not d.clues is Array or not d.film is Dictionary or not d.outside is Dictionary or not d.cough is String:
		return {}
	var c := search_check(book, action)
	if not c.ok or not d.ok:
		var no := _refusal(book, c.reason)
		return no if c.ok == d.ok and d.text == c.reason else {}
	var left := int(book.minutes_left) - int(c.cost)
	if DuelPlace.whole(d.minutes_left, 0, 999) != left or (d.cough != "" and (book.cough != "" or not PLACES.has(d.cough))):
		return {}
	var here: String = action.place if action.method == "walk" else book.here
	var out := {"ok": true, "minutes_left": left, "clues": [], "text": d.text, "outside": {}, "found": d.found, "cough": d.cough, "film": {}}
	if here != "":
		out.outside = read_outside(here, d.outside)
		if out.outside.is_empty():
			return {}
	if action.method == "walk" or action.method == "give_up":
		if d.found or not d.clues.is_empty() or not d.film.is_empty():
			return {}
	else:
		var p := place(here)
		var film: Variant = p.read_film(action.method, d.film)
		if film == null or film.has("at") != d.found or d.clues.size() > 60:
			return {}
		out.film = film
		for k: Variant in d.clues:
			if not k is Dictionary or k.size() != 2 or not k.get("is") is String or not p.clue_kinds().has(k.get("is")):
				return {}
			var at: Variant = p.read_tiles([k.get("at")])
			if at == null:
				return {}
			out.clues.append({"at": at[0], "is": k.is})
	return out if d.text == _words(here, action.method, out.film, out.found, out.cough) else {}


# --- The reveal -------------------------------------------------------------------------------------------------

## Was everything the other side said true? {ok, reason, yard}: the yard as it was built, null when it cannot be one.
## History is that of the book, outsides what it began with (book.first); left out, it is not checked.
static func verify(jobs_text: String, salt: String, promised: String, history: Array, outsides: Dictionary = {}) -> Dictionary:
	if salt.length() > MAX_SALT or jobs_text.length() > MAX_TEXT or _promise(jobs_text, salt) != promised:
		return {"ok": false, "reason": "This is not the yard that was promised", "yard": null}
	var y := replay_jobs(jobs_text)
	if y == null:
		return {"ok": false, "reason": "This yard cannot be built", "yard": null}
	var s := begin_search(y)
	if not outsides.is_empty():
		var b := SearchBook.begin(outsides)
		if b == null or b.first != s.book.first:
			return {"ok": false, "reason": "The yard did not look like this", "yard": y}
	for h: Variant in history:
		if not h is Dictionary or not h.get("action") is Dictionary or not h.get("reply") is Dictionary:
			return {"ok": false, "reason": "The record of the search is damaged", "yard": y}
		var a := read_action(h.action)
		var r := act(s, a)
		if read_reply(s.book, a, h.reply) != r.reply:
			return {"ok": false, "reason": "One answer was not true", "yard": y}
		s = r.state
	return {"ok": true, "reason": "", "yard": y}
