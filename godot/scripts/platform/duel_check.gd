class_name DuelCheck
extends RefCounted
## Plays a thousand duels by a fixed script and boils everything that happened down to a few short texts. In a duel over
## the internet both computers work out every answer for themselves, so these have to come out the same on every kind of
## computer. tests/test_duel_same.gd compares them, and so does the finished game when it is started with "-- --check".
##
## When a rule of the duel changes, these change too: raise Duel.VERSION and copy what the test prints.

const YARDS := 1000
const BLOCK := 125 ## Yards to one text, so that a difference can be looked up.
const TRIES := 14
const ACTIONS := 9
const EXPECTED: Array[String] = ["17568fcdeb354eb9", "cb7e414cce5307b5", "34019aecaabb2973", "0d5169959ae56039", "16642e63dc72b91b", "313de32f7c8d1525", "21d4c2081021118f", "3ae955d8846d3cfb"]

var yards: int = 0
var jobs: int = 0
var answers: int = 0
var found: int = 0
var coughs: int = 0

var _dice: int = 1
var _to: HashingContext


## Runs all of it: one text for each block.
func run() -> Array[String]:
	var out: Array[String] = []
	@warning_ignore("integer_division")
	for b in YARDS / BLOCK:
		_to = HashingContext.new()
		_to.start(HashingContext.HASH_SHA256)
		for k in BLOCK:
			_dice = b * BLOCK + k + 1
			_play()
		out.append(_to.finish().hex_encode().left(16))
	return out


## Whole numbers only, and not Godot's own generator, which is checked apart.
func _throw(sides: int) -> int:
	_dice = (_dice * 48271) % 2147483647
	return (_dice >> 8) % sides


func _put(v: Variant) -> void:
	_to.update(var_to_bytes(v)) # to the last bit, decimal numbers included


func _play() -> void:
	var y := Duel.new_yard()
	if _throw(2):
		y = Duel.walk(y, Duel.PLACES[1])
	# Some disorder, a hideout, sometimes a second one with nobody in it, and a yard where nobody is in sight if that works out.
	for k in _throw(TRIES):
		y = _or(_work(y), y)
	for k in 6:
		var next := _tunnel(y) if y.here == "haystack" else _room(y)
		if next and _throw(4) == 0:
			next = _or(Duel.walk(next, Duel.PLACES[1 - Duel.PLACES.find(next.here)]), next)
			continue
		if next:
			y = next
			if Duel.hidden(y).ok:
				break
	jobs += y.jobs.size()
	for id in Duel.PLACES:
		_put_state(y.places[id])
	var text := Duel.encode_jobs(y)
	_put(text)
	_put(Duel.encode_jobs(Duel.replay_jobs(text)))
	_put(Duel.hidden(y))
	yards += 1
	var s := Duel.begin_search(y)
	_put(JSON.stringify(s.book.first))
	for k in ACTIONS:
		if s.over:
			break
		var a := _question(s.book)
		var r := Duel.act(s, a)
		s = r.state
		answers += 1
		found += int(s.found)
		coughs += int(r.reply.cough != "")
		_put(JSON.stringify(r.reply))
		_put(s.breathed)
		if s.here != "" and Duel.place(s.here).changes(a.method):
			_put_state(s.yard.places[s.here])
	if yards % 8 == 0:
		_put(Duel.verify(text, "salt", Duel.commitment(y, "salt"), s.book.history, s.book.first).ok)


static func _or(a: YardState, b: YardState) -> YardState:
	return a if a else b


## A walled room somewhere in the wine, bailed out as far as the time goes, and the player in it. Null when it does not work.
func _room(y: YardState) -> YardState:
	var from := Vector3i(_throw(8), 2 + _throw(9), 0)
	var tiles: Array[Vector3i] = []
	for x in 1 + _throw(3):
		for h in 1 + _throw(3):
			var p := from + Vector3i(x, h, 0)
			if y.place().inside(p) and y.place().tile(p) == BarrelState.Tile.OPEN:
				tiles.append(p)
	for p in tiles:
		for d in BarrelSenses.SIDES:
			var q := p + d
			if not tiles.has(q) and y.place().inside(q) and y.place().tile(q) == BarrelState.Tile.OPEN:
				y = Duel.apply(y, Place.Job.WALL, q)
				if y == null:
					return null
	for p in tiles:
		while (y.place() as BarrelState).is_wet(p):
			y = Duel.apply(y, Place.Job.BAIL, p)
			if y == null:
				return null
	return Duel.apply(y, Place.Job.MOVE, tiles[-1]) if tiles else null


## A way into the hay, closed behind them, and the player at the end. Null when it does not work.
func _tunnel(y: YardState) -> YardState:
	var above := _throw(5) < 2
	var row := 2 + _throw(8)
	var side := _throw(2)
	var p := Vector3i(6 + _throw(5), 1, 0) if above else Vector3i(HaystackPlace.SHAPE[row - 1][side], row, 0)
	var d := Vector3i(0, 1, 0) if above else Vector3i(1 - 2 * side, 0, 0)
	var path: Array[Vector3i] = []
	for k in 4 + _throw(5):
		if k > 1 and y:
			y = Duel.apply(y, Place.Job.STUFF, path[k - 2])
		y = Duel.apply(y, Place.Job.PULL, p) if y else null
		if y == null:
			return null
		path.append(p)
		if k > 1 and _throw(4) == 0:
			d = Vector3i(0, 1, 0) if d.y == 0 else Vector3i(_throw(2) * 2 - 1, 0, 0)
		p += d
	return Duel.apply(y, Place.Job.MOVE, path[-1])


## One job: mostly near where the last one was, so that rooms and tunnels come of it.
func _work(y: YardState) -> YardState:
	if _throw(14) == 0:
		return Duel.walk(y, Duel.PLACES[_throw(2)])
	var s := y.place()
	var list := Duel.place(y.here).rules().jobs()
	var at := Vector3i(_throw(s.width), _throw(s.height), 0)
	if _throw(3):
		at = s.player + Vector3i(_throw(5) - 2, _throw(5) - 2, 0)
		if not s.inside(at):
			return null
	return Duel.apply(y, list[_throw(list.size())].job, at)


func _question(book: SearchBook) -> Dictionary:
	if book.here == "" or _throw(9) == 0:
		return {"method": "walk", "place": Duel.PLACES[_throw(2)], "at": null}
	var list := Duel.methods(book.here)
	var method: String = list[_throw(list.size())].method
	var at := Duel.aims(book, book.here, method)
	return {"method": method, "place": book.here, "at": at[_throw(at.size())] if at else null}


func _put_state(s: GameState) -> void:
	_put([s.player, s.minutes_left, s.grid])
	_put(s.foul)
	if s is BarrelState:
		var b := s as BarrelState
		_put([b.wine, b.hoses, b.seat])
		var air := BarrelSenses.air(b)
		_put([air.vented, air.tiles, air.minutes])
	else:
		var h := s as HaystackState
		_put([h.loose, h.marks, h.combed, h.carried, h.seat])
		var smell := HaystackSenses.scent(h)
		_put([smell.cost, smell.left, smell.right])


## The parts of the engine that games lean on without thinking. The duel uses none of them for its answers. For the report.
static func engine_marks() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var whole := []
	var parts := []
	for i in 500:
		whole.append(rng.randi_range(0, 99))
		parts.append(rng.randf())
	var curves := []
	for i in 500:
		var x := i * 0.37
		curves.append([sin(x), exp(-x * 0.1), pow(x, 0.4), sqrt(x)])
	var vectors := []
	for i in 500:
		vectors.append(Vector3(i, 3, -i * 0.3).lerp(Vector3(1.1, i, 2.3), i / 501.0).normalized())
	var out := {}
	for k: Array in [["random whole numbers", whole], ["random decimals", parts], ["sin exp pow sqrt", curves], ["vectors", vectors]]:
		out[k[0]] = var_to_bytes(k[1]).hex_encode().sha256_text().left(12)
	return out


## For somebody without the source: does this computer agree with the one the game was made on?
static func report() -> String:
	var from := Time.get_ticks_msec()
	var c := DuelCheck.new()
	var got := c.run()
	var text := "%d yards and %d answers in %.1f seconds on %s, %s.\n" % [c.yards, c.answers, (Time.get_ticks_msec() - from) / 1000.0, OS.get_name(), Engine.get_architecture_name()]
	return text + ("They are the same as on the computer the game was made on." if got == EXPECTED else "They are NOT the same. Please send this text: %s" % " ".join(got))
