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
	var from: Dictionary[String, String] = {"well": "hideouts", "barrel": "barrels", "haystack": "haystacks", "horse": "horses"}
	for id in from:
		var place := Place.by_id(id)
		var known: Array[GameState] = []
		var book: Object = load("res://tests/%s.gd" % from[id]).new()
		if id == "horse":
			book.build_all()
			known.assign(book.built.values())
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
			var untouched := r.frames.duplicate(true)
			var film := Film.new(place, s, r, func(_i: float) -> float: return 1.0)
			if id == "horse" and not r.found and r.closest in LINES: # what the end says, the film must have shown
				_ok(film.all.any(func(m: Dictionary) -> bool: return m.line == r.closest), "horse %d.%d, search %d ends with: %s" % [s.night, s.visit, n, r.closest])
			_ok(r.frames == untouched, "%s: reading a search changes nothing in it" % id)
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
	notes.append("%d searches, %d lines said, %d different" % [SEARCHES * from.size(), count, _said.size()])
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
	return [f.soldier, f.pose, f.check, f.get("fork"), f.get("rod"), f.get("dog"), f.get("way"), f.get("knock"), f.get("spear")]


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
	if s is HorseState:
		_load(s as HorseState)
	if s is HaystackState:
		for k in _dice.randi_range(0, 2): # a board that nobody could afford there
			var p := s.player + Vector3i(_dice.randi_range(-3, 4), _dice.randi_range(-4, 1), 0)
			if s.inside(p) and s.tile(p) == HaystackState.Tile.HAY:
				s.grid[s.idx(p)] = HaystackState.Tile.BOARD
		HaystackSenses.refresh(s)
	return s


## What nobody would do in a horse: things in the way of the spear, and straw all over.
func _load(h: HorseState) -> void:
	if h.visit > 0: # the head is on, and the tail is there until they come with the saw
		h.tail = 0
	var odd := _dice.randf()
	if h.night == 3 and odd > 0.75 and odd < 0.85: # in the neck under straw, on braces all the way, and straw above the hatch
		h.seat.assign([Vector3i(8, 5, 0), Vector3i(8, 4, 0)])
		h.player = h.seat[0]
		for k in h.grid.size():
			var p := h.pos(k)
			if p.y >= 3 and h.grid[k] != HorseState.Tile.HULL:
				h.grid[k] = HorseState.Tile.OPEN if h.seat.has(p) else HorseState.Tile.STRAW if p.y != 4 or p.x == 9 else HorseState.Tile.BRACE
		h.grid[h.idx(Vector3i(7, 5, 0))] = HorseState.Tile.BRACE
		h.grid[h.idx(Vector3i(2, 7, 0))] = HorseState.Tile.STONE
	elif h.night == 3 and odd < 0.5: # nailed all round, so that only what is before them can differ
		h.seat.assign([Vector3i(3, 5, 0), Vector3i(4, 5, 0)])
		h.player = h.seat[0]
		for x in range(1, 11):
			h.grid[h.idx(Vector3i(x, 7, 0))] = HorseState.Tile.STRAW
			h.grid[h.idx(Vector3i(x, 6, 0))] = HorseState.Tile.STRAW if x != 3 else HorseState.Tile.BRACE
			h.grid[h.idx(Vector3i(x, 5, 0))] = HorseState.Tile.OPEN
			h.grid[h.idx(Vector3i(x, 4, 0))] = HorseState.Tile.OPEN
		h.grid[h.idx(Vector3i(5, 5, 0))] = HorseState.Tile.BRACE
		h.grid[h.idx(Vector3i(2, 5, 0))] = HorseState.Tile.STONE if odd < 0.25 else HorseState.Tile.BRACE
		h.grid[h.idx(Vector3i(1, 5, 0))] = HorseState.Tile.OPEN
		h.grid[h.idx(Vector3i(10 if odd < 0.25 else 6, 7, 0))] = HorseState.Tile.STONE # so that it does not go over
	elif h.night == 1 and odd > 0.7: # packed in all round, and nothing comes near
		h.seat.assign([Vector3i(3, 4, 0), Vector3i(4, 4, 0)])
		h.player = h.seat[0]
		for k in h.grid.size():
			if h.pos(k).y >= 4 and h.grid[k] != HorseState.Tile.HULL:
				h.grid[k] = HorseState.Tile.OPEN if h.seat.has(h.pos(k)) else HorseState.Tile.STRAW
	elif odd > 0.85:
		for k in h.grid.size():
			var p := h.pos(k)
			if p.y >= 5 and h.grid[k] == HorseState.Tile.OPEN and not h.seat.has(p):
				h.grid[k] = HorseState.Tile.STRAW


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
	"Your scent ran out just short of the dog's nose.", "One tile of hay left on that side of you.", "Two tiles of hay left on that side of you.",
	"Something slid one tile, just too short to hear.", "You slid, and the straw said nothing.", "You slid through the whole horse, and the straw said nothing.",
	"One more to the front, and it would have gone over.", "One more to the tail, and it would have gone over.",
	"They looked straight at the straw you were behind.", "There was one layer of straw between you and the lantern.",
	"He knocked right beside you, and thought of something else.", "The spear went by so close that you could have held it.",
	"The spear stopped in the brace right in front of you.", "The spear stopped at the stone right in front of you.",
	"You ate a good deal of straw on the way to the hatch."]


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
	if s is HorseState:
		return _horse_is_so(s, f, line, checks, r)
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


## From the frames alone: what lies where before a check and after it, and what everything weighs.
func _horse_is_so(s: HorseState, f: Dictionary, line: String, checks: Array[Dictionary], r: SearchResult) -> bool:
	var of_check: Array[Dictionary] = []
	of_check.assign(r.frames.filter(func(g: Dictionary) -> bool: return g.check == f.check and g.pose != "found"))
	var before := of_check[0]
	var after := of_check[-1]
	var c := checks[f.check]
	var at := func(p: Vector3i, g: Dictionary) -> int:
		return g.grid[p.y * s.width + p.x] if s.inside(p) else HorseState.Tile.HULL
	match line:
		"Something slid one tile, just too short to hear.":
			var one := _far(before.seat[0], after.seat[0]) == 1
			for i in s.grid.size():
				var to: int = (after.ids as PackedInt32Array).find(before.ids[i]) if before.ids[i] >= 0 else -1
				if to >= 0 and before.grid[i] == HorseState.Tile.STONE:
					one = one or _far(s.pos(i), s.pos(to)) == 1
			return c.kind == "hill" and one
		"You slid, and the straw said nothing.", "You slid through the whole horse, and the straw said nothing.":
			var way := absi(before.seat[0].x - after.seat[0].x)
			var soft := false
			for p: Vector3i in after.seat:
				for d: Vector3i in [Vector3i(0, 1, 0), Vector3i(c.dir, 0, 0)]:
					soft = soft or at.call(p + d, after) == HorseState.Tile.STRAW
			return c.kind == "hill" and before.seat != after.seat and soft and (way >= 7) == line.contains("whole")
		"One more to the front, and it would have gone over.", "One more to the tail, and it would have gone over.":
			var turn := 3.0 if before.head else 0.0 # twice the distance from the middle, which is between columns 5 and 6
			for i in s.grid.size():
				turn += 2.0 * (s.pos(i).x + 0.5 - 6.0) if before.grid[i] == HorseState.Tile.STONE else 0.0
			for p: Vector3i in before.seat: # half of the player each
				turn += p.x + 0.5 - 6.0
			turn += 6.0 if c.kind == "rider" else 0.0
			return c.kind in ["rut", "rider"] and is_equal_approx(turn, 3.0 if line.contains("front") else -3.0)
		"They looked straight at the straw you were behind.":
			for p: Vector3i in f.seat:
				var back := Vector3i(0, -1, 0) if c.kind == "gate" else Vector3i(-1, 0, 0)
				var q := p + back
				if at.call(q, f) != HorseState.Tile.STRAW:
					continue
				q += back
				while at.call(q, f) == HorseState.Tile.OPEN:
					q += back
				if q.y == 2 and c.kind == "gate" or q.x == 3 and c.kind == "tail": # out in the open, where they stand
					return f.pose == "look"
		"There was one layer of straw between you and the lantern.":
			for p: Vector3i in f.seat:
				var q := p + Vector3i(0, 1, 0)
				if roundi(f.soldier.x) != p.x or at.call(q, f) != HorseState.Tile.STRAW:
					continue
				var bare := true
				for y in range(q.y + 1, s.height):
					bare = bare and at.call(Vector3i(p.x, y, 0), f) in [HorseState.Tile.OPEN, HorseState.Tile.HULL]
				if bare:
					return f.pose == "light"
		"He knocked right beside you, and thought of something else.":
			return f.pose == "knock" and f.seat.any(func(p: Vector3i) -> bool: return p == Vector3i(f.knock, int(c.row) - 1, 0) or p == Vector3i(f.knock, int(c.row) + 1, 0))
		"The spear went by so close that you could have held it.":
			for k in roundi(f.spear.depth):
				for p: Vector3i in f.seat:
					if _far(p, f.spear.from + f.spear.dir * k) == 1:
						return f.spear.stuck
		"The spear stopped in the brace right in front of you.", "The spear stopped at the stone right in front of you.":
			var hit: Vector3i = f.spear.from + f.spear.dir * roundi(f.spear.depth)
			return f.spear.stuck and f.seat.has(hit + f.spear.dir) and at.call(hit, f) == (HorseState.Tile.BRACE if line.contains("brace") else HorseState.Tile.STONE)
		"You ate a good deal of straw on the way to the hatch.":
			var then := s.copy() as HorseState
			then.grid = f.grid
			then.seat.assign(f.seat)
			var way := HorseRide.way_out(then)
			var straw := way.filter(func(p: Vector3i) -> bool: return at.call(p, f) == HorseState.Tile.STRAW).size()
			var joined: bool = f.seat.has(way[0]) and way[-1].y == HorsePlace.FLOOR and s.hatch.has(way[-1].x)
			for k in range(1, way.size()):
				joined = joined and _far(way[k - 1], way[k]) == 1
			return straw >= 4 and joined and f.escape > 0.0
	return false


static func _far(a: Vector3i, b: Vector3i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)
