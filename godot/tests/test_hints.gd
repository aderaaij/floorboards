extends "res://tests/hideouts.gd"
## A player who does anything at all, and one who does his worst, ask for a hint. Whatever it says has to be so.

const PATIENCE := 1200 ## Milliseconds for each hint. In the game it has longer.

var _dice := RandomNumberGenerator.new()
var _asked := 0
var _ways := 0
var _elsewhere := 0


func run() -> bool:
	_dice.seed = 1943
	for id: String in ["well", "barrel", "haystack", "horse"]:
		var place := Place.by_id(id)
		for night in range(1, place.night_count() + 1):
			var evening := _evening(place, night)
			for worst: bool in [false, true]:
				var s := _play(place, evening, worst)
				_ask(place, s, evening, "%s %d, %s" % [id, night, "at his worst" if worst else "at random"])
				if place.visit_count(night) > 1:
					var gap := place.next_visit(s)
					_ask(place, _play(place, gap, worst), gap, "%s %d, the gap" % [id, night])
	note("%d hints, a way from there in %d, from earlier in %d" % [_asked, _ways, _elsewhere])
	ok(_ways + _elsewhere >= 5, "it often knows a way")
	_words()
	_lessons()
	return true


## The well has no hideout of its own to begin a later night with, so there it is one from the nights before.
func _evening(place: Place, night: int) -> GameState:
	if night == 1:
		return place.new_game()
	if place.id() == "well":
		return survive([niche, back_corner, clay_room, big_room][night - 2])
	return place.fresh_night(night)


## Jobs at random until he has had enough; at his worst he takes the dearest he can, until nothing fits any more.
func _play(place: Place, from: GameState, worst: bool) -> GameState:
	var s := from
	var tiles: Array[Vector3i] = []
	for i in s.grid.size():
		var wide: int = s.get("width") if s.get("width") != null else Sim.W
		var high: int = s.get("height") if s.get("height") != null else Sim.H
		@warning_ignore("integer_division")
		tiles.append(Vector3i(i % wide, i / wide % high, i / (wide * high)))
	for i in (60 if worst else _dice.randi_range(1, 5)):
		var can: Array = []
		var most := 0.0
		for b in place.jobs():
			var from_here := _dice.randi() % tiles.size()
			var legal := 0
			for n in tiles.size():
				var at := tiles[(from_here + n) % tiles.size()]
				if place.check(s, b.job, at).ok:
					can.append([b.job, at])
					legal += 1
					if legal > 5:
						break
		if can.is_empty():
			break
		var pick: Array = can[_dice.randi() % can.size()]
		if worst:
			for c: Array in can:
				var cost := s.minutes_left - place.apply(s, c[0], c[1]).minutes_left
				if cost > most:
					most = cost
					pick = c
			if most == 0.0:
				break
		s = place.apply(s, pick[0], pick[1])
	return s


func _ask(place: Place, s: GameState, earlier: GameState, what: String) -> void:
	var was := Progress.pack(s).duplicate(true)
	var w := Hints.Work.new()
	w.place = place
	w.state = s.copy()
	w.patience = PATIENCE
	w.earlier = [[earlier.copy(), "From how the evening began"]]
	w.run()
	_asked += 1
	ok(Progress.pack(s) == was, "%s: nothing was changed" % what)
	var now := place.run_search(s)
	ok(w.now.found == now.found and w.now.title == now.title, "%s: it saw what he will see" % what)
	ok(not now.found or Hints.HELPS.has(now.kind), "%s: something to say about %s" % [what, now.kind])
	if w.plan.is_empty():
		return
	var at := s if w.plan_from == "" else earlier
	if w.plan_from == "":
		_ways += 1
	else:
		_elsewhere += 1
	var minutes := at.minutes_left
	at = _follow(place, at, w.plan.jobs)
	if ok(at != null, "%s: every job of the way is allowed" % what):
		ok(not place.run_search(at).found, "%s: and he does not find them" % what)
		ok(at.minutes_left >= 0.0 and at.minutes_left <= minutes, "%s: in the time there is" % what)
		if not w.plan.gap.is_empty():
			at = _follow(place, place.next_visit(at), w.plan.gap.jobs)
			ok(at != null and not place.run_search(at).found, "%s: nor the second patrol" % what)


func _follow(place: Place, s: GameState, jobs: Array) -> GameState:
	for j: Array in jobs:
		if s == null or not place.check(s, j[0], j[1]).ok:
			return null
		s = place.apply(s, j[0], j[1])
	return s


func _words() -> void:
	var fine := SearchResult.new()
	fine.found = false
	ok(Hints.notices(fine).contains("does not find you"), "says so when there is nothing to help with")
	ok(Hints.notices(fine, true).contains("they do not find you"), "and when there are more of them")
	for kind: String in ["noise", "tips", "sawn", "spill", "knock", "spear", "stuck"]:
		ok(Hints.HELPS.has(kind), "the horse: something to say about %s" % kind)
	var odd := SearchResult.new()
	odd.found = true
	odd.kind = "trunk"
	odd.title = "The elephant sat on you"
	ok(Hints.notices(odd).contains(odd.title) and Hints.helps(odd, {}, Place.by_id("well")) == "", "a kind it does not know")


## Doing what the first night points at, one thing after the other, ends well in every place and is not shown again.
func _lessons() -> void:
	for id: String in ["well", "barrel", "haystack", "horse"]:
		var place := Place.by_id(id)
		var s := place.new_game()
		var taught := {}
		var shown: Array[String] = []
		for i in 60:
			var t := Lessons.first_night(place, s, taught)
			if t.is_empty() or t.key.ends_with("_come"):
				break
			ok((t.words as String).split(" ").size() <= 11, "%s: few words" % t.key)
			if t.has("button"):
				taught[t.key] = true
			elif t.key == "barrel_wall":
				for w: Array in [[0, 8], [1, 8], [2, 9], [2, 10], [1, 11]]: # Drawn by the player; the lesson marks one.
					s = place.apply(s, Place.Job.WALL, Vector3i(w[0], w[1], 0))
				taught[t.key] = true
			elif ok(place.check(s, t.job, t.tile).ok, "%s: allowed" % t.key):
				s = place.apply(s, t.job, t.tile)
				if t.key != "hay_pull" or place.check(s, Place.Job.MOVE, t.tile).ok:
					taught[t.key] = true
			if not shown.has(t.key):
				shown.append(t.key)
		ok(shown.size() >= 2 and s.minutes_left >= 0.0, "%s: %s" % [id, ", ".join(shown)])
		if id != "haystack": # There the lesson ends with a choice.
			ok(not place.run_search(s).found, "%s: hidden: %s" % [id, place.run_search(s).title])
		for night in range(2, place.night_count() + 1):
			var known := {}
			for v in place.visit_count(night):
				for n in 9:
					var c := Lessons.new_check(place, night, v, known)
					if c.is_empty():
						break
					ok(not known.has(c.key) and c.number < place.night_info(night, v).checks.size(), "%s: once" % c.key)
					known[c.key] = true
