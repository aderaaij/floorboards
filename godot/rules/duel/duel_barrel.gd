class_name DuelBarrel
extends DuelPlace
## The barrel in the duel. Only the pour changes it.

const KNOCK := 1
const ROD := 2
const POUR := 3
const PRISE := 6
const CHOP := 7
const POUR_TILES := 10
## How far he feels in behind a stave, through walls and all.
const PRISE_DEPTH := 3
## He judges how full a row is in this many steps.
const STEPS := 4

const _W := BarrelPlace.W
const _H := BarrelPlace.H

var _barrel: BarrelPlace = BarrelPlace.new()


func rules() -> Place:
	return _barrel


func untouched() -> GameState:
	return _barrel.fresh_night(1)


func leave(s: GameState) -> GameState:
	if (s as BarrelState).at_hatch():
		return s
	return _barrel.apply(s, Place.Job.MOVE, Vector3i(BarrelPlace.HATCH[1], 0, 0))


func methods() -> Array[Dictionary]:
	return [
		{"method": "knock", "name": "Knock", "price": KNOCK, "aim": "tile", "hint": "On a stave. Wine, wood or nothing behind it"},
		{"method": "rod", "name": "Rod", "price": ROD, "aim": "column", "hint": "Down through the hatch, until something stops it"},
		{"method": "pour", "name": "Pour", "price": POUR, "aim": "none", "hint": "Ten tiles of wine from the tap. The surface falls"},
		{"method": "prise", "name": "Prise", "price": PRISE, "aim": "tile", "hint": "Take out a stave and feel three tiles in, through walls"},
		{"method": "chop", "name": "Chop", "price": CHOP, "aim": "column", "hint": "Down a column under the hatch, through everything"},
	]


func changes(method: String) -> bool:
	return method == "pour"


## Staves are the tiles right behind them, [0, y] and [8, y]; columns are [x, 0].
func aims(method: String) -> Array:
	var out := []
	match method:
		"knock", "prise":
			for x: int in [0, _W - 1]:
				for y in range(1, _H - 1):
					out.append([x, y])
		"rod", "chop":
			for x in BarrelPlace.HATCH:
				out.append([x, 0])
		"pour":
			out.append(null)
	return out


func aim_problem(_outside: Dictionary, method: String, at: Variant) -> String:
	if aims(method).has(at):
		return ""
	return "Pick a stave" if method == "knock" or method == "prise" else "Only under the hatch"


func in_grid(x: int, y: int) -> bool:
	return x >= 0 and x < _W and y >= 0 and y < _H


func clue_kinds() -> Array[String]:
	return ["wine", "dry", "wood", "clear"]


# --- Outside ----------------------------------------------------------------------------------------------------

## What the open hatch shows: {place, seen, open: [x, y] above the wine, surface: [x, y, quarters full], walls: [x, y],
## hoses: [x, y]}.
func outside(s: GameState, occupied: bool) -> Dictionary:
	var b := s as BarrelState
	var sight := BarrelSenses.seen_from_hatch(b)
	var open := []
	var surface := []
	var walls := []
	var hoses := []
	var tiles := sight.keys()
	tiles.sort()
	for i: int in tiles:
		var p := b.pos(i)
		if b.units(i) > BarrelState.DAMP:
			surface.append([p.x, p.y, ceili(float(b.units(i)) * STEPS / BarrelState.UNIT)])
			continue
		open.append([p.x, p.y])
		if b.hoses[i]:
			hoses.append([p.x, p.y])
		# Wine that fills its row to the top is not a space he sees into, but he does see the wine.
		var under := i + b.width
		if p.y + 1 < b.height and b.grid[under] == BarrelState.Tile.OPEN and not sight.has(under):
			surface.append([p.x, p.y + 1, STEPS])
	surface.sort_custom(_by_place)
	var bare := BarrelSenses.bare_walls(b, sight).keys()
	bare.sort()
	for i: int in bare:
		walls.append([b.pos(i).x, b.pos(i).y])
	return {"place": "barrel", "seen": occupied and _in_sight(b, sight), "open": open, "surface": surface, "walls": walls, "hoses": hoses}


static func _by_place(a: Array, b: Array) -> bool:
	return a[1] < b[1] or (a[1] == b[1] and a[0] < b[0])


func _in_sight(b: BarrelState, sight: Dictionary[int, int]) -> bool:
	return b.seat.any(func(p: Vector3i) -> bool: return sight.has(b.idx(p)))


func read_outside(d: Dictionary) -> Dictionary:
	var out := {"place": "barrel", "seen": d.get("seen"), "open": read_tiles(d.get("open")),
		"surface": read_tiles(d.get("surface"), true, 1, STEPS), "walls": read_tiles(d.get("walls")), "hoses": read_tiles(d.get("hoses"))}
	if d.size() != out.size() or not out.seen is bool or out.values().has(null):
		return {}
	return out


# --- Answers ----------------------------------------------------------------------------------------------------

func perform(s: GameState, occupied: bool, method: String, at: Variant) -> Dictionary:
	var b := s as BarrelState
	match method:
		"knock":
			var p := Vector3i(at[0], at[1], 0)
			var what := _behind(b, p)
			return answer(b, [clue(p, what)], {"is": what}, false)
		"rod":
			return _rod(b, occupied, at[0])
		"pour":
			return _pour(b, occupied)
		"prise":
			var line: Array[Vector3i] = []
			for k in PRISE_DEPTH:
				line.append(Vector3i(k if at[0] == 0 else _W - 1 - k, at[1], 0))
			return _open_up(b, occupied, line)
		"chop":
			var line: Array[Vector3i] = []
			for y in _H:
				line.append(Vector3i(at[0], y, 0))
			return _open_up(b, occupied, line)
	return {}


func _behind(b: BarrelState, p: Vector3i) -> String:
	if b.tile(p) != BarrelState.Tile.OPEN:
		return "wood"
	return "wine" if b.is_wet(p) else "dry"


func _rod(b: BarrelState, occupied: bool, x: int) -> Dictionary:
	var clues := []
	for y in _H:
		var p := Vector3i(x, y, 0)
		if occupied and b.seat.has(p):
			return answer(b, clues, {"depth": y, "end": "you"}, true, p)
		if b.tile(p) != BarrelState.Tile.OPEN:
			clues.append(clue(p, "wood"))
			return answer(b, clues, {"depth": y, "end": "wood"}, false)
		clues.append(clue(p, "clear"))
	return answer(b, clues, {"depth": _H, "end": "floor"}, false)


func _open_up(b: BarrelState, occupied: bool, line: Array[Vector3i]) -> Dictionary:
	var clues := []
	var wood := 0
	for p in line:
		if occupied and b.seat.has(p):
			return answer(b, clues, {"wood": wood}, true, p)
		var what := _behind(b, p)
		wood += int(what == "wood")
		clues.append(clue(p, what))
	return answer(b, clues, {"wood": wood}, false)


func _pour(b: BarrelState, occupied: bool) -> Dictionary:
	var next: BarrelState = b.copy()
	var source := BarrelSearch.new(b, [] as Array[Dictionary])._tap_source()
	var wine := BarrelWine.new(b)
	var n := wine.node(b.idx(source[-1])) if not source.is_empty() else -1
	var got := 0
	if n >= 0:
		for k in POUR_TILES:
			got += wine.draw(n, BarrelState.UNIT)
			wine.settle()
		next.wine = wine.to_tiles()
	var film := {"got": roundi(float(got) / BarrelState.UNIT)}
	if occupied:
		var sight := BarrelSenses.seen_from_hatch(next)
		for p in next.seat:
			if sight.has(next.idx(p)):
				return answer(next, [], film, true, p)
	return answer(next, [], film, false)


func read_film(method: String, film: Dictionary) -> Variant:
	match method:
		"knock":
			return read_keys(film, {"is": ["wine", "dry", "wood"]})
		"rod":
			return read_keys(film, {"depth": [0, _H], "end": ["floor", "wood", "you"]})
		"pour":
			return read_keys(film, {"got": [0, POUR_TILES]})
		"prise":
			return read_keys(film, {"wood": [0, PRISE_DEPTH]})
		"chop":
			return read_keys(film, {"wood": [0, _H]})
	return null


func words(method: String, film: Dictionary, found: bool) -> String:
	if found:
		return "The light falls on somebody." if method == "pour" else "Something in there says ow."
	match method:
		"knock":
			return {"wine": "A dull sound. Wine.", "dry": "It rings hollow.", "wood": "A short, hard sound. Wood behind wood."}[film.is]
		"rod":
			return "It slides down to the floor." if film.end == "floor" else "Knock. Wood, %s down." % _rows(film.depth)
		"pour":
			if film.got == 0:
				return "Not a drop."
			return "It runs, and keeps running." if film.got == POUR_TILES else "It runs, drips, and stops."
		"prise":
			return "An arm goes in. Nobody." if film.wood == 0 else "An arm goes in. Planks, and nobody."
		"chop":
			return "All the way down. Nobody." if film.wood == 0 else "Through planks, all the way down. Nobody."
	return ""


static func _rows(n: int) -> String:
	return "one row" if n == 1 else "%d rows" % n
