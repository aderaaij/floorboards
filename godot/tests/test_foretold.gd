extends "res://tests/hideouts.gd"
## No loss may surprise somebody who read what was on the screen. Every way to be found, in every place, is in WAYS with the
## check that does it and the words that have to be on his list whenever he does it.

## title: [the kind of check, or "" for any; what the line of that check has to say].
const WAYS: Dictionary[String, Dictionary] = {
	"well": {
		"He found your pipe in the grass": ["", "pipes"],
		"He saw you from the rim": ["look", "down the well"],
		"He climbed right down to you": ["climb", "Climbs down"],
		"He could see you from the well": ["climb", "every opening"],
		"The smoke got through your boards": ["smoke", "smoke"],
		"The smoke came through your pipe": ["smoke", "smoke"],
		"The smoke sank down to you": ["smoke", "smoke"],
		"The smoke drifted straight in": ["smoke", "smoke"],
		"You ran out of air": ["air", ""],
	},
	"barrel": {
		"The rod hit you": ["poke", "hit nothing"],
		"The rod knocked on wood too soon": ["poke", "hit nothing"],
		"He looked straight at you": ["look", "lantern"],
		"He saw your hose above the wine": ["look", "stick out"],
		"Your wall stuck out of the wine": ["look", "stick out"],
		"There was too little wine left": ["look", "should be"],
		"Nothing came out of the tap": ["pour", "at the tap"],
		"The tap ran dry too soon": ["pour", "at the tap"],
		"You ran out of air": ["air", ""],
	},
	"haystack": {
		"He looked straight at you": ["look", "lantern"],
		"He could see right in": ["look", "No holes"],
		"He saw a bare board": ["look", "no bare boards"],
		"The fork hit a board": ["stab", "Boards go thunk"],
		"The hay had sunk in over your hollow": ["stab", "packed tiles deep"],
		"The fork went in where the hay was disturbed": ["stab", "packed tiles deep"],
		"One of his usual spots": ["stab", "packed tiles deep"],
		"The dog smelled you": ["dog", "smells you"],
		"They forked you out": ["cart", "Forks"],
		"They forked out a board": ["cart", "Forks"],
		"The hay came down on you": ["cart", "Forks"],
		"They took the hay you were behind": ["cart", "behind them"],
		"The cart laid a board bare": ["cart", "behind them"],
	},
}
const SOURCES: Dictionary[String, String] = {"well": "search", "barrel": "barrel_search", "haystack": "haystack_search"}

var _dice := RandomNumberGenerator.new()


func run() -> bool:
	_dice.seed = 11
	for id: String in WAYS:
		_all_known(id)
		_on_the_lists(id)
		_played(id)
	_said_beforehand()
	return true


## The rules know no way to be found that is not in WAYS.
func _all_known(id: String) -> void:
	var code := FileAccess.get_file_as_string("res://rules/%s.gd" % SOURCES[id])
	var titles: Array[String] = []
	for at in range(1, code.get_slice_count("_found(")):
		var call_ := code.get_slice("_found(", at).left(420)
		for piece in call_.split("\""):
			if WAYS[id].has(piece) and not titles.has(piece):
				titles.append(piece)
	ok(titles.size() == WAYS[id].size(), "%s: every way to be found is in the rules, %d of %d" % [id, titles.size(), WAYS[id].size()])
	var calls := RegEx.create_from_string("return _found\\(|\\t_found\\(").search_all(code).size()
	var known := 0
	for title: String in WAYS[id]:
		known += code.count("\"%s\"" % title)
	ok(known >= calls, "%s: and no other is: %d of %d" % [id, known, calls])


func _on_the_lists(id: String) -> void:
	var place := Place.by_id(id)
	for night in range(1, place.night_count() + 1):
		for v in place.visit_count(night):
			for title: String in WAYS[id]:
				ok(_foretold(place, night, v, title), "%s %d, patrol %d: %s" % [id, night, v + 1, title])


## The line is there, or nothing on this night can do it.
func _foretold(place: Place, night: int, v: int, title: String) -> bool:
	var info := place.night_info(night, v)
	var way: Array = WAYS[place.id()].get(title, ["?", "?"])
	if way[0] == "air": # The number of minutes stands beside the air that is left.
		return int(info.get("stay", 0)) > 0
	var found := false
	for c: Dictionary in info.checks:
		if way[0] == "" or c.kind == way[0]:
			found = true
			if (c.text as String).contains(way[1]):
				return true
	return not found


## However somebody plays, what ends the night was on the list of that night. And he stays no longer than he said.
func _played(id: String) -> void:
	var place := Place.by_id(id)
	var seen: Dictionary[String, int] = {}
	for night in range(1, place.night_count() + 1):
		for n in 12 if id == "well" else 40:
			var s := _anything(place, NightBook.scratch(place, night))
			var r := place.run_search(s)
			_judge(place, s, r, seen)
			var gap := place.next_visit(s) if not r.found else null
			if gap:
				gap = _anything(place, gap)
				_judge(place, gap, place.run_search(gap), seen)
	# Nobody gets far by chance. So also the hideouts of the other tests, as they were meant and with something done to them.
	for s in _known(id):
		for n in 2 if id == "well" else 3:
			var now := s
			if n > 0:
				now = s.copy()
				now.minutes_left += 12.0
				now = _anything(place, now)
			var r := place.run_search(now)
			_judge(place, now, r, seen)
			if not r.found:
				for next: GameState in [place.next_visit(now), place.next_night(now)]:
					if next:
						_judge(place, next, place.run_search(next), seen)
	note("%s: %s" % [id, seen])
	ok(seen.size() >= 6, "%s: it is found in many ways" % id)


func _known(id: String) -> Array[GameState]:
	var out: Array[GameState] = []
	var from: Object = self if id == "well" else load("res://tests/%ss.gd" % id).new()
	for p in from.get_property_list():
		var v: Variant = from.get(p.name)
		if v is GameState:
			out.append(v)
	return out


func _judge(place: Place, s: GameState, r: SearchResult, seen: Dictionary[String, int]) -> void:
	if r.found:
		seen[r.title] = int(seen.get(r.title, 0)) + 1
		ok(WAYS[place.id()].has(r.title) and _foretold(place, s.night, s.visit, r.title), "%s %d: %s" % [place.id(), s.night, r.title])
	var info := place.night_info(s.night, s.visit)
	if info.has("stay"):
		var longer := maxi(0, s.spoil - Sim.NORMAL_HEAP) if place.id() == "well" else 0
		ok(r.frames[-1].minute <= info.stay + longer + 0.01, "%s %d: he is gone in time: %.1f of %d" % [place.id(), s.night, r.frames[-1].minute, info.stay + longer])


func _anything(place: Place, from: GameState) -> GameState:
	var s := from
	for i in _dice.randi_range(2, 14):
		var b: Dictionary = place.jobs()[_dice.randi() % place.jobs().size()]
		var first := _dice.randi() % s.grid.size()
		for n in s.grid.size():
			var at := _tile(s, (first + n) % s.grid.size())
			if place.check(s, b.job, at).ok:
				s = place.apply(s, b.job, at)
				break
	return s


func _tile(s: GameState, i: int) -> Vector3i:
	var wide: int = s.get("width") if s.get("width") != null else Sim.W
	var high: int = s.get("height") if s.get("height") != null else Sim.H
	@warning_ignore("integer_division")
	return Vector3i(i % wide, i / wide % high, i / (wide * high))


## The label beside the mouse, against what the rules do next.
func _said_beforehand() -> void:
	var barrel := Place.by_id("barrel")
	var s := barrel.new_game()
	var deep := Vector3i(0, 10, 0)
	for w: Array in [[0, 8], [1, 8], [2, 9], [2, 10]]:
		s = barrel.apply(s, Place.Job.WALL, Vector3i(w[0], w[1], 0))
	ok(_label(barrel, s, Place.Job.BAIL, deep).contains("run back in"), "one wall is missing, so it runs back")
	ok(barrel.apply(s, Place.Job.BAIL, deep).is_wet(deep), "and it does")
	s = barrel.apply(s, Place.Job.WALL, Vector3i(1, 11, 0))
	ok(_label(barrel, s, Place.Job.BAIL, deep) == "", "closed, it does not")
	ok(not barrel.apply(s, Place.Job.BAIL, deep).is_wet(deep), "and it is dry")
	var well := Place.by_id("well")
	for hideout: GameState in [vent]:
		ok(Foretell.there(well, hideout, Vector3i(26, 7, 4)) == "Hidden by the bush" and Foretell.there(well, hideout, Vector3i(26, 8, 4)) == "", "only the end of a pipe has one")
		var top: Vector3i = Vector3i(26, 7, 4)
		var before := hideout.copy()
		before.grid[before.idx(top)] = Sim.Tile.DIRT
		before.minutes_left = 99.0
		ok(top.y == Sim.SURFACE and _label(well, before, Place.Job.PIPE, top) == "Hidden by the bush", "under a bush")
		before.night = 5
		ok(_label(well, before, Place.Job.PIPE, top).contains("until they cut it"), "but not for long")
		before.night = 4
		before.bushes.clear()
		ok(_label(well, before, Place.Job.PIPE, top) == "Shows in the grass", "on a lawn")
		var r := well.run_search(well.apply(before, Place.Job.PIPE, top))
		ok(r.found and r.kind == "pipe", "and he finds it")


func _label(place: Place, s: GameState, job: int, at: Vector3i) -> String:
	return Foretell.words(place, s, place.apply(s, job, at), job, at)
