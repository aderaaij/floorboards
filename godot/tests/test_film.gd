extends RefCounted
## What the film says of a search has to be so. Thousands of hideouts are searched, and every line is held against the frames and
## the state by other sums than the film's own.

const SEARCHES := 700 ## In each place.

var passed: int = 0
var failures: PackedStringArray = PackedStringArray()
var notes: PackedStringArray = PackedStringArray()

var _dice := RandomNumberGenerator.new()
var _known := 0
var _said: Dictionary[String, int] = {}


func run() -> bool:
	_dice.seed = 1943
	var from: Dictionary[String, String] = {"well": "hideouts", "barrel": "barrels", "haystack": "haystacks"}
	for id in from:
		var place := Place.by_id(id)
		var known: Array[GameState] = []
		var book: Object = load("res://tests/%s.gd" % from[id]).new()
		for p in book.get_property_list():
			if book.get(p.name) is GameState:
				known.append(book.get(p.name))
		var visits: Array[Vector2i] = []
		for night in range(1, place.night_count() + 1):
			for visit in place.visit_count(night):
				visits.append(Vector2i(night, visit))
		for n in SEARCHES:
			var s := _changed(place, known[n % known.size()], visits[_dice.randi() % visits.size()])
			var r := place.run_search(s)
			var film := Film.new(place, s, r, func(_i: float) -> float: return 1.0)
			if n % 5 == 0:
				_same_again(place, film, r, s)
			for m in film.all:
				var line: String = m.line
				_said[line] = _said.get(line, 0) + 1
				_ok(m.frame >= 0 and m.frame < r.frames.size() and (film.caught < 0 or m.frame < film.caught), "%s: before he finds them" % line)
				_ok(_is_so(place, s, r, m), "%s %d.%d, search %d: %s" % [id, s.night, s.visit, n, line])
	for line in LINES:
		_ok(_said.has(line), "said at least once: %s" % line)
	var count := 0
	for line in _said:
		count += _said[line]
	_ok(_known > 1000, "a second try has something that is known")
	notes.append("%d searches, %d lines said, %d different" % [SEARCHES * 3, count, _said.size()])
	return true


## On a second try only that may go by quickly which he did in just that way before, and without a near miss that is new.
func _same_again(place: Place, was: Film, before: SearchResult, s: GameState) -> void:
	var next := _changed(place, s, Vector2i(s.night, s.visit))
	var r := place.run_search(next)
	var film := Film.new(place, next, r, func(_i: float) -> float: return 1.0)
	film.recall(was.memory())
	var old: Dictionary[Array, bool] = {}
	for i in before.frames.size() if was.caught < 0 else was.caught:
		old[_doing(before.frames[i])] = true
	var good := true
	for i in r.frames.size():
		if film.is_known(i):
			good = good and old.has(_doing(r.frames[i])) and (film.caught < 0 or i < film.caught - 4)
			_known += 1
	for m in film.misses:
		good = good and (not film.is_known(m.frame) or was.misses.any(func(o: Dictionary) -> bool: return o.line == m.line))
	_ok(good, "%s %d.%d: only what is known goes by quickly" % [place.id(), s.night, s.visit])


func _doing(f: Dictionary) -> Array:
	return [f.soldier, f.pose, f.check, f.get("fork"), f.get("rod"), f.get("dog")]


func _ok(good: bool, what: String) -> void:
	if good:
		passed += 1
	else:
		failures.append(what)


## A known hideout after a few jobs around the player, on any night.
func _changed(place: Place, from: GameState, when: Vector2i) -> GameState:
	var s := from.copy()
	s.night = when.x
	s.visit = when.y
	s.minutes_left = 500.0
	for k in _dice.randi_range(0, 9):
		var job: Place.Job = place.jobs()[_dice.randi() % place.jobs().size()].job
		var at := s.player + Vector3i(_dice.randi_range(-4, 4), _dice.randi_range(-5, 3), _dice.randi_range(-1, 1) if s.depth > 1 else 0)
		if s.inside(at) and job != Place.Job.MOVE and place.check(s, job, at).ok:
			s = place.apply(s, job, at)
	if place.id() == "well" and _dice.randf() < 0.3 and not s.bushes.is_empty():
		var bush: Vector2i = s.bushes[_dice.randi() % s.bushes.size()]
		s.grid[s.idx(Vector3i(bush.x, Sim.SURFACE, bush.y))] = Sim.Tile.PIPE
	if s is BarrelState and _dice.randf() < 0.45:
		_rebuild(place, s as BarrelState)
	if s is HaystackState:
		for k in _dice.randi_range(0, 2): # a board that nobody could afford there
			var p := s.player + Vector3i(_dice.randi_range(-3, 4), _dice.randi_range(-4, 1), 0)
			if s.inside(p) and s.tile(p) == HaystackState.Tile.HAY:
				s.grid[s.idx(p)] = HaystackState.Tile.BOARD
		HaystackSenses.refresh(s)
	return s


## Odd barrels, for what hardly ever happens: a room right under the reach of the rod, and a tap with little behind it.
func _rebuild(place: Place, b: BarrelState) -> void:
	if _dice.randf() < 0.35:
		for c in place.night_info(b.night, b.visit).checks:
			if c.kind != "poke" or int(c.depth) + 3 > b.height:
				continue
			var x: int = c.columns[_dice.randi() % c.columns.size()]
			var y := int(c.depth)
			for k in b.grid.size():
				var p := b.pos(k)
				if b.grid[k] == BarrelState.Tile.STAVE:
					continue
				var ring := p.x >= x - 1 and p.x <= x + 2 and p.y >= y and p.y <= y + 3
				var room := p.x >= x and p.x <= x + 1 and p.y >= y + 1 and p.y <= y + 2
				b.grid[k] = BarrelState.Tile.WALL if ring and not room else BarrelState.Tile.OPEN
				b.wine[k] = 0.0 if ring else 1.0
				b.hoses[k] = 0
			b.player = Vector3i(x, y + 2, 0)
			b.seat.assign([Vector3i(x, y + 1, 0), Vector3i(x + 1, y + 1, 0), Vector3i(x, y + 2, 0), Vector3i(x + 1, y + 2, 0)])
	else:
		for c in place.night_info(b.night, b.visit).checks:
			if c.kind != "pour" or int(c.amount) > 10:
				continue
			var wall := b.tap.x - 1 # a closed shaft behind the tap, with a little more in it than he pours
			var tiles := int(c.amount) + _dice.randi_range(0, 3)
			for y in range(b.tap.y, b.tap.y - tiles - 1, -1):
				for x: int in [wall, b.tap.x]:
					var k := y * b.width + x
					var solid := x == wall or y == b.tap.y - tiles
					if b.grid[k] == BarrelState.Tile.STAVE or b.seat.has(b.pos(k)):
						continue
					b.hoses[k] = 0
					b.grid[k] = BarrelState.Tile.WALL if solid else BarrelState.Tile.OPEN
					b.wine[k] = 0.0 if solid else 1.0


const LINES: Array[String] = ["His light stopped one step away from you.", "A little thicker and you would have coughed.",
	"The smoke reached you. You kept the cough in.", "Your pipe is in the bush he just passed.", "His light went over the bush with your pipe in it.",
	"The tap had almost nothing left to give.", "There was not much wine left behind the tap.",
	"One more push and it would have knocked on your roof.", "One more push and it would have knocked on your wall.",
	"It slid down right beside your wall.", "Only a little wine covered your hose.", "The wine only just covered your wall.",
	"The end of your hose stood outside his light.",
	"One hand further and he would have touched you.", "Two hands further and he would have touched you.",
	"One hand further and he would have struck your board.", "The fork went in right beside you.",
	"Your scent ran out just short of the dog's nose.", "One tile of hay left on that side of you.", "Two tiles of hay left on that side of you."]


func _is_so(place: Place, s: GameState, r: SearchResult, m: Dictionary) -> bool:
	var f: Dictionary = r.frames[m.frame]
	var line: String = m.line
	var checks: Array[Dictionary] = []
	checks.assign(place.night_info(s.night, s.visit).checks)
	if line.begins_with("You were on your last breath") or line.begins_with("You had about"):
		var then := s.copy()
		if then is BarrelState:
			(then as BarrelState).wine = r.frames[-1].wine
		var left: float = float(place.air_info(then).minutes) * float(r.frames[-1].air)
		return not r.found and (left < 1.0 if line.begins_with("You were") else absf(left - float(line.to_int())) <= 0.51)
	if s is BarrelState:
		return _barrel_is_so(s, f, line, checks)
	if s is HaystackState:
		return _haystack_is_so(s, f, line, checks, r)
	return _well_is_so(s, f, r.frames[m.frame - 1], line, r)


func _well_is_so(s: GameState, f: Dictionary, before: Dictionary, line: String, r: SearchResult) -> bool:
	match line:
		"His light stopped one step away from you.":
			var beside := false
			for i: int in f.lit:
				var by := Senses.pos_of(i) - s.player
				beside = beside or absi(by.x) + absi(by.y) + absi(by.z) == 1
			return beside and not f.lit.has(s.idx(s.player))
		"A little thicker and you would have coughed.", "The smoke reached you. You kept the cough in.":
			var most := 0.0
			for g in r.frames:
				if not g.smoke.is_empty():
					most = maxf(most, g.smoke[s.idx(s.player)])
			var missing := 0.3 / most - 1.0 # how much more smoke it would have taken
			return not r.found and absf(most - f.smoke[s.idx(s.player)]) <= 0.0011 \
				and (missing > 0.0 and missing <= 0.116 if line.begins_with("A little") else missing > 0.106 and missing <= 0.67)
		"Your pipe is in the bush he just passed.", "His light went over the bush with your pipe in it.":
			for b: Vector2i in f.bushes:
				var i := s.idx(Vector3i(b.x, Sim.SURFACE, b.y))
				if s.grid[i] != Sim.Tile.PIPE or signf(before.soldier.x - b.x) == signf(f.soldier.x - b.x) and before.soldier.x != b.x:
					continue
				var far := absf(f.soldier.z - b.y)
				if line.begins_with("Your") and far <= 1.5 or line.begins_with("His") and far > 1.5 and f.lit.has(s.idx(Vector3i(b.x, Sim.SURFACE - 1, b.y))):
					return true
	return false


func _barrel_is_so(b: BarrelState, f: Dictionary, line: String, checks: Array[Dictionary]) -> bool:
	var then := b.copy() as BarrelState
	then.wine = f.wine
	if not f.rod.is_empty():
		var tip := roundi(f.rod.depth) # the first row it did not reach
		var x: int = f.rod.column
		if line == "It slid down right beside your wall.":
			for y in tip:
				for side: int in [x - 1, x + 1]:
					if side >= 0 and side < b.width and b.grid[y * b.width + side] == BarrelState.Tile.WALL:
						return true
			return false
		var y := tip
		while y < b.height and b.grid[y * b.width + x] == BarrelState.Tile.WALL:
			y += 1
		var dry: bool = y > tip and y < b.height and BarrelSenses.space_at(then, then.idx(then.player)).tiles.has(y * b.width + x)
		return y > tip and dry == line.ends_with("roof.")
	match line:
		"Only a little wine covered your hose.", "The wine only just covered your wall.":
			for i: int in f.lit:
				var part: float = f.wine[i]
				if part * 2520.0 <= 50.0:
					continue
				if line.ends_with("hose.") and part <= 0.5 and b.hoses[i]:
					return true
				if line.ends_with("wall.") and part <= 0.35 and i + b.width < b.grid.size() and b.grid[i + b.width] == BarrelState.Tile.WALL:
					return true
		"The end of your hose stood outside his light.":
			# a piece of hose that is bare from above, with nothing of its column lit
			for i in b.hoses.size():
				if not b.hoses[i] or f.wine[i] * 2520.0 > 50.0 or f.lit.has(i):
					continue
				var bare := true
				for above in range(i - b.width, -1, -b.width):
					bare = bare and b.grid[above] != BarrelState.Tile.WALL and f.wine[above] * 2520.0 <= 50.0
				if bare:
					return true
		"The tap had almost nothing left to give.", "There was not much wine left behind the tap.":
			# pour on, and see how long it runs
			var flow := BarrelWine.new(then)
			var source := BarrelSearch.new(then, checks)._tap_source()
			var got := 0
			while not source.is_empty() and got < 4 * BarrelState.UNIT:
				var more := flow.draw(flow.node(then.idx(source[-1])), 60)
				if more == 0:
					break
				got += more
				flow.settle()
			var tiles := got / float(BarrelState.UNIT)
			return tiles < 1.03 if line.begins_with("The tap") else tiles > 0.97 and tiles < 3.03
	return false


func _haystack_is_so(s: HaystackState, f: Dictionary, line: String, checks: Array[Dictionary], r: SearchResult) -> bool:
	if not f.fork.is_empty():
		var tip: Vector3i = f.fork.from + f.fork.dir * roundi(f.fork.depth) # the first tile it did not reach
		match line:
			"One hand further and he would have touched you.":
				return s.seat.has(tip)
			"Two hands further and he would have touched you.":
				return s.seat.has(tip + f.fork.dir) and not s.seat.has(tip) and f.hay[s.idx(tip)] != HaystackState.Tile.BOARD
			"One hand further and he would have struck your board.":
				return f.hay[s.idx(tip)] == HaystackState.Tile.BOARD
			"The fork went in right beside you.":
				for k in roundi(f.fork.depth):
					var p: Vector3i = f.fork.from + f.fork.dir * k
					for q in s.seat:
						if (p - q).length_squared() == 1:
							return true
		return false
	match line:
		"Your scent ran out just short of the dog's nose.":
			var strength := float(checks[f.check].strength)
			var then := s.copy() as HaystackState
			then.grid = f.hay
			then.loose = f.loose
			var smell := HaystackSenses.scent(then)
			var side := "left" if f.dog.x < s.width / 2.0 else "right"
			if smell[side] <= strength: # then it would have barked
				return false
			for i in smell.cost.size():
				if smell.cost[i] <= strength and Vector3(s.pos(i)).distance_to(f.dog) <= 2.01:
					return true
		"One tile of hay left on that side of you.", "Two tiles of hay left on that side of you.":
			var want := 1 if line.begins_with("One") else 2
			var side: String = checks[f.check].side
			var least := 99
			for q in s.seat:
				var row := 0
				for x in s.width:
					if x < q.x if side == "left" else x > q.x:
						var t: int = f.hay[q.y * s.width + x]
						row += 1 if t == HaystackState.Tile.HAY else 99 if t == HaystackState.Tile.BOARD else 0
				least = mini(least, row)
			return least == want and not (r.found and r.kind == "cart")
	return false
