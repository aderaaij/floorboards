class_name DuelHaystack
extends DuelPlace
## The haystack in the duel. Digging loosens a line, and the cart takes columns away for good.

const STAB := 2
const DOG := 2
const DIG := 5
const CART := 5
## Packed tiles a fork goes through. With six it gets nearly everywhere, and the stack hides nobody.
const REACH := 4
const DIG_DEPTH := 8
const CART_COLUMNS := 3
const CARTS := 2 ## From each side.
## Up to these the scent at the foot of the stack counts as strong, and as weak.
const SCENT_STRONG := 10.0
const SCENT_WEAK := 20.0
## Marks above this show clearly, lower ones a little.
const CLEAR_MARK := 130

const _W := HaystackPlace.W
const _H := HaystackPlace.H

var _hay: HaystackPlace = HaystackPlace.new()


func rules() -> Place:
	return _hay


func untouched() -> GameState:
	return _hay.fresh_night(1)


func leave(s: GameState) -> GameState:
	var h := s as HaystackState
	if h.outside:
		return h
	return _hay.apply(h, Place.Job.MOVE, Vector3i(0 if HaystackSenses.heap_side(h) == "left" else _W - 1, h.foot(), 0))


func methods() -> Array[Dictionary]:
	return [
		{"method": "stab", "name": "Stab", "price": STAB, "aim": "line", "hint": "Four tiles of packed hay deep. Loose hay does not count"},
		{"method": "dog", "name": "Dog", "price": DOG, "aim": "none", "hint": "Smells hollows where somebody has been, and pulls to one side"},
		{"method": "dig", "name": "Dig", "price": DIG, "aim": "line", "hint": "Eight tiles in, through anything"},
		{"method": "cart", "name": "Cart", "price": CART, "aim": "side", "hint": "Take three columns away"},
	]


func changes(method: String) -> bool:
	return method == "dig" or method == "cart"


## A line is named by the tile at the edge of the grid where it begins: [0, y] from the left, [16, y] from the right,
## [x, 0] from above.
func aims(method: String) -> Array:
	var out := []
	match method:
		"stab", "dig":
			for x: int in [0, _W - 1]:
				for y in range(1, _H - 1):
					out.append([x, y])
			for x in range(1, _W - 1):
				out.append([x, 0])
		"cart":
			out.append_array(SIDES)
		"dog":
			out.append(null)
	return out


func aim_problem(o: Dictionary, method: String, at: Variant) -> String:
	if not aims(method).has(at):
		return "Pick a side" if method == "cart" else "Aim at the stack, from the side or from above"
	match method:
		"cart":
			return "" if o.carts[SIDES.find(at)] < CARTS else "The cart cannot get any closer"
		"stab", "dig":
			var k := 0 if at[1] == 0 else 1
			for t: Array in o.hay + o.boards:
				if t[k] == at[k]:
					return ""
			return "There is no hay there"
	return ""


func in_grid(x: int, y: int) -> bool:
	return x >= 0 and x < _W and y >= 0 and y < _H - 1


func clue_kinds() -> Array[String]:
	return ["hay", "loose", "hollow", "wood", "soft"]


# --- Outside ----------------------------------------------------------------------------------------------------

## {place, seen, hay: [x, y, 0 untouched, 1 a little disturbed, 2 clearly] of every tile on the outside, open: [x, y] where hay
## is missing in plain sight, boards: [x, y] bare ones, heap: [tiles on the left, on the right] at the foot, carts: [left, right],
## holes: [x, y] of the lines stabbed}
func outside(s: GameState, occupied: bool) -> Dictionary:
	var h: HaystackState = s.copy()
	h.holes = []
	if not occupied:
		h.seat = []
	var sight := HaystackSenses.plain(h)
	var marks: Dictionary[int, int] = {}
	var seen := false
	for side in HaystackSenses.SIDES:
		for n in HaystackSenses.lines(h, side):
			var f := HaystackSenses.face(h, side, n)
			seen = seen or f.seen
			if f.at != null:
				var i := h.idx(f.at)
				marks[i] = maxi(marks.get(i, 0), HaystackSenses.mark(h, side, n, f, sight))
	var hay := []
	var open := []
	var boards := []
	for i in _W * (_H - 1):
		var p := h.pos(i)
		if h.grid[i] == HaystackState.Tile.OPEN:
			if h.stack[i] and sight[i]:
				open.append([p.x, p.y])
		elif marks.has(i):
			if h.grid[i] == HaystackState.Tile.BOARD:
				boards.append([p.x, p.y])
			else:
				hay.append([p.x, p.y, 0 if marks[i] == 0 else 1 if marks[i] <= CLEAR_MARK else 2])
	var holes: Dictionary[Array, bool] = {}
	for hole in (s as HaystackState).holes:
		var from: Vector3i = hole.from
		holes[[from.x, 0] if hole.dir.y else [0 if hole.dir.x > 0 else _W - 1, from.y]] = true
	var lines := holes.keys()
	lines.sort_custom(DuelBarrel._by_place)
	var left := HaystackSenses.heap_side(h) == "left"
	return {"place": "haystack", "seen": seen, "hay": hay, "open": open, "boards": boards,
		"heap": [h.carried if left else 0, 0 if left else h.carried], "carts": _carts(h), "holes": lines}


## How often the cart came, left and right.
func _carts(h: HaystackState) -> Array:
	@warning_ignore("integer_division")
	return [HaystackSenses.nose(h, "left").x / CART_COLUMNS, (_W - 1 - HaystackSenses.nose(h, "right").x) / CART_COLUMNS]


func read_outside(d: Dictionary) -> Dictionary:
	var out := {"place": "haystack", "seen": d.get("seen"), "hay": read_tiles(d.get("hay"), true, 0, 2), "open": read_tiles(d.get("open")),
		"boards": read_tiles(d.get("boards")), "heap": _pair(d.get("heap"), HaystackPlace.ARMS), "carts": _pair(d.get("carts"), CARTS),
		"holes": read_tiles(d.get("holes"))}
	if d.size() != out.size() or not out.seen is bool or out.values().has(null):
		return {}
	return out


func _pair(v: Variant, most: int) -> Variant:
	if not v is Array or v.size() != 2 or whole(v[0], 0, most) < 0 or whole(v[1], 0, most) < 0:
		return null
	return [int(v[0]), int(v[1])]


# --- Answers ----------------------------------------------------------------------------------------------------

func perform(s: GameState, occupied: bool, method: String, at: Variant) -> Dictionary:
	var h: HaystackState = s.copy()
	if not occupied:
		h.seat = []
	var out := {}
	match method:
		"stab":
			out = _stab(h, at)
		"dog":
			out = _dog(h)
		"dig":
			out = _dig(h, at)
		"cart":
			out = _cart(h, at)
	h.seat = (s as HaystackState).seat.duplicate()
	return out


## The tiles of a line, from the first hay or board on it to the far side of the stack.
func _line(h: HaystackState, at: Array) -> Array[Vector3i]:
	var side := "above" if at[1] == 0 else "left" if at[0] == 0 else "right"
	var out: Array[Vector3i] = []
	var f := HaystackSenses.face(h, side, at[0] if side == "above" else at[1])
	if f.at == null:
		return out
	var p: Vector3i = f.at
	while h.inside(p) and h.tile(p) != HaystackState.Tile.GROUND and (out.is_empty() or h.stack[h.idx(p)] or h.tile(p) != HaystackState.Tile.OPEN):
		out.append(p)
		p += HaystackSenses.DIRS[side]
	return out


func _what(h: HaystackState, p: Vector3i) -> String:
	match h.tile(p):
		HaystackState.Tile.OPEN:
			return "hollow"
		HaystackState.Tile.BOARD:
			return "wood"
	return "loose" if h.loose[h.idx(p)] else "hay"


## He feels how deep it goes, and so how many tiles gave way, but not which.
func _stab(h: HaystackState, at: Array) -> Dictionary:
	var line := _line(h, at)
	var packed := 0
	var soft := 0
	var end := "out"
	var hit := false
	var tip := line[0]
	for p in line:
		tip = p
		if packed == REACH:
			end = "hay"
			break
		if h.seat.has(p):
			end = "you"
			hit = true
			break
		var what := _what(h, p)
		if what == "wood":
			end = "wood"
			break
		packed += int(what == "hay")
		soft += int(what != "hay")
	var length := packed + soft
	var clues := []
	for k in length:
		clues.append(clue(line[k], "soft" if soft else "hay"))
	if end == "wood":
		clues.append(clue(tip, "wood"))
	h.holes.append({"from": line[0], "dir": _dir(at), "length": length})
	return answer(h, clues, {"length": length, "soft": soft, "end": end}, hit, tip)


func _dir(at: Array) -> Vector3i:
	return HaystackSenses.DIRS["above" if at[1] == 0 else "left" if at[0] == 0 else "right"]


## Every hollow the hider made smells of them, whether they are in it or not. So it tells nothing about who is where.
func _dog(h: HaystackState) -> Dictionary:
	var t: HaystackState = h.copy()
	var sight := HaystackSenses.plain(t)
	t.seat = []
	for i in t.grid.size():
		if t.stack[i] and t.grid[i] == HaystackState.Tile.OPEN and sight[i] == 0:
			t.seat.append(t.pos(i))
	var smell := HaystackSenses.scent(t)
	var best := minf(smell.left, smell.right)
	var level := 2 if best <= SCENT_STRONG else 1 if best <= SCENT_WEAK else 0
	return answer(h, [], {"level": level, "side": "" if level == 0 else "left" if smell.left <= smell.right else "right"}, false)


## The hay goes back in, but loose. Boards stay where they are.
func _dig(h: HaystackState, at: Array) -> Dictionary:
	var clues := []
	var soft := 0
	var wood := 0
	for p in _line(h, at).slice(0, DIG_DEPTH):
		if h.seat.has(p):
			return answer(h, clues, {"length": clues.size(), "soft": soft, "wood": wood}, true, p)
		var what := _what(h, p)
		clues.append(clue(p, what))
		wood += int(what == "wood")
		soft += int(what == "loose" or what == "hollow")
		if what == "hay":
			h.loose[h.idx(p)] = 1
		h.combed[h.idx(p)] = 0
	HaystackSenses.refresh(h)
	return answer(h, clues, {"length": clues.size(), "soft": soft, "wood": wood}, false)


func _cart(h: HaystackState, side: String) -> Dictionary:
	var clues := []
	var soft := 0
	var wood := 0
	var x := HaystackSenses.nose(h, side).x
	for k in CART_COLUMNS:
		x += HaystackSenses.DIRS[side].x
		for y in _H - 1:
			var p := Vector3i(x, y, 0)
			var i := h.idx(p)
			if h.seat.has(p):
				return answer(h, clues, {"soft": soft, "wood": wood}, true, p)
			if h.stack[i] or h.grid[i] != HaystackState.Tile.OPEN:
				var what := _what(h, p)
				clues.append(clue(p, what))
				wood += int(what == "wood")
				soft += int(what == "loose" or what == "hollow")
			h.grid[i] = HaystackState.Tile.OPEN
			h.loose[i] = 0
			h.stack[i] = 0
			h.combed[i] = 0
	h.holes = h.holes.filter(func(hole: Dictionary) -> bool: return h.stack[h.idx(hole.from)] == 1)
	var film := {"soft": soft, "wood": wood}
	var seen := not HaystackPlace.sag(h)
	for from in HaystackSenses.SIDES:
		for n in HaystackSenses.lines(h, from):
			seen = seen or HaystackSenses.face(h, from, n).seen
	if seen:
		return answer(h, clues, film, true, h.player)
	HaystackSenses.refresh(h)
	return answer(h, clues, film, false)


func read_film(method: String, film: Dictionary) -> Variant:
	match method:
		"stab":
			return read_keys(film, {"length": [0, _W], "soft": [0, _W], "end": ["hay", "wood", "out", "you"]})
		"dog":
			return read_keys(film, {"level": [0, 2], "side": ["", "left", "right"]})
		"dig":
			return read_keys(film, {"length": [0, DIG_DEPTH], "soft": [0, DIG_DEPTH], "wood": [0, DIG_DEPTH]})
		"cart":
			return read_keys(film, {"soft": [0, _W * _H], "wood": [0, _W * _H]})
	return null


func words(method: String, film: Dictionary, found: bool) -> String:
	if found:
		return "The next forkful is heavy." if method == "cart" else "Something in there says ow."
	match method:
		"stab":
			if film.end == "wood":
				return "Thunk. A board."
			if film.soft == 0:
				return "Good hay, all the way in."
			return "It goes in too easily. %s soft." % ("One tile is" if film.soft == 1 else "%d tiles are" % film.soft)
		"dog":
			if film.level == 0:
				return "The dog yawns."
			return "The dog pulls %sto the %s." % ["hard " if film.level == 2 else "a little ", film.side]
		"dig":
			if film.wood > 0:
				return "Boards in there, and nobody."
			return "Just hay." if film.soft == 0 else "Somebody was digging here. Nobody now."
		"cart":
			if film.wood > 0:
				return "Three columns gone. There were boards in them."
			return "Three columns gone. Just hay." if film.soft == 0 else "Three columns gone. The hay was not whole."
	return ""

