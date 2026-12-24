class_name HaystackSearch
extends RefCounted
## One visit to the haystack, played out into frames: the checks in their order, each on the stack the one before it left.
## Made and used once, by HaystackPlace.

const FOUND_BEAT := 25
# Where he walks, in tile coordinates.
const GATE := Vector3(-9.0, 9.0, 0.0)
const LADDER_X := 1.0 # Beside the column he stabs from above.

var _s: HaystackState # A copy: the checks change it.
var _checks: Array[Dictionary]
var _result: SearchResult = SearchResult.new()
var _check: int = -1
var _where: Vector3 = GATE
var _minute: float = 0.0
var _caption: String = ""
var _lit: PackedInt32Array = PackedInt32Array()
var _fork: Dictionary = {}
var _dog: Variant = null
var _scent: PackedFloat32Array = PackedFloat32Array()
var _cart: float = -1.0
var _near: float = 1.0 # How near the nearest miss was: 0 is a hair, 1 is too far to mention.


func _init(s: HaystackState, checks: Array[Dictionary]) -> void:
	_s = s.copy()
	_checks = checks


func run() -> SearchResult:
	_result.failed_check = -1
	_caption = "Boots in the straw."
	_walk(Vector3(-2.0, _s.foot(), 0.0), 12)
	if _s.outside:
		_check = 0
		_found("The light stops on you.", "seen", _s.player, [], "He looked straight at you", "There is a whole haystack to get into.")
		return _result
	for i in _checks.size():
		_check = i
		var c := _checks[i]
		var fine := false
		match String(c.kind):
			"look":
				fine = _do_look(c)
			"stab":
				fine = _do_stab(c)
			"dog":
				fine = _do_dog(c)
			"cart":
				fine = _do_cart(c)
		if not fine:
			return _result
	_check = -1
	_leave()
	return _result


## The stack after all the checks, found or not. Without frames.
func left_behind() -> HaystackState:
	for i in _checks.size():
		_pass(i)
	HaystackSenses.refresh(_s)
	return _s


## The stabs of this check, after what the checks before it do.
func stabs(index: int) -> Array[Dictionary]:
	for i in index:
		_pass(i)
	return _aims(index)


## As HaystackPlace.scent_for.
func scent(index: int) -> Dictionary:
	for i in index:
		_pass(i)
	return _smell(_checks[index])


## What a check changes, without showing it.
func _pass(i: int) -> void:
	match String(_checks[i].kind):
		"stab":
			for a in _aims(i):
				_leave_hole(a, HaystackSenses.thrust(_s, a.from, a.dir, a.reach))
		"cart":
			for x in _cart_columns(_checks[i]):
				_take_column(x)
			HaystackPlace.sag(_s)


func _aims(index: int) -> Array[Dictionary]:
	var c := _checks[index]
	var sides: Array = c.sides
	if sides.has("dog"):
		for i in index:
			if _checks[i].kind == "dog":
				var pull: String = _smell(_checks[i]).side
				sides = sides.map(func(side: String) -> String: return pull if side == "dog" else side)
	return HaystackSenses.aims(_s, c.count, sides, c.spots, c.reach)


func _smell(c: Dictionary) -> Dictionary:
	var out := HaystackSenses.scent(_s)
	out.strength = float(c.strength)
	out.side = "left" if out.left <= out.right else "right"
	return out


# --- Look -------------------------------------------------------------------------------------------------------

func _do_look(c: Dictionary) -> bool:
	const EACH := 9
	_caption = "He walks round it with the lantern up."
	var minutes := float(c.minutes)
	for side: String in ["left", "right"]:
		_walk(_stand_at(side), 14 if side == "right" else 4)
		var lit := PackedInt32Array()
		var bad: Dictionary = {}
		for from: String in [side, "above"]:
			for n in HaystackSenses.lines(_s, from):
				@warning_ignore("integer_division")
				if from == "above" and (n < _s.width / 2) != (side == "left"):
					continue
				var f := HaystackSenses.face(_s, from, n)
				var path := _sight(from, n)
				for p in path:
					lit.append(_s.idx(p))
				if not bad.is_empty():
					continue
				if f.seen:
					bad = {"kind": "seen", "path": path}
				elif f.at != null and _s.tile(f.at) == HaystackState.Tile.BOARD:
					bad = {"kind": "thunk", "path": path}
		_lit = lit
		for i in EACH:
			_show("look", minutes / EACH / 2.0, 1 if side == "left" else -1)
		if not bad.is_empty():
			var path: Array[Vector3i] = bad.path
			if bad.kind == "seen":
				for k in path.size():
					if _s.seat.has(path[k]):
						path.resize(k + 1)
						break
				return _found("The light stops on you.", "seen", path[-1], path, "He could see right in",
					"An open tunnel lets the light in as well. Hay stuffed behind you shuts it out.")
			return _found("\"Since when is hay made of wood?\"", "seen", path[-1], path, "He saw a bare board",
				"Boards belong under the hay, not on the outside of it.")
	_lit = PackedInt32Array()
	return true


## What the lantern lights on this line, up to and with the first thing in its way.
func _sight(side: String, n: int) -> Array[Vector3i]:
	var path: Array[Vector3i] = []
	var p := HaystackSenses.edge(_s, side, n)
	while _s.inside(p):
		path.append(p)
		if _s.tile(p) != HaystackState.Tile.OPEN:
			break
		p += HaystackSenses.DIRS[side]
	return path


func _stand_at(side: String) -> Vector3:
	var x := HaystackSenses.nose(_s, side).x
	return Vector3(x - 1.5 if side == "left" else x + 1.5, _s.foot(), 0.0)


# --- Stab -------------------------------------------------------------------------------------------------------

func _do_stab(c: Dictionary) -> bool:
	var aims := _aims(_check)
	for k in aims.size():
		var a := aims[k]
		var from: Vector3i = a.from
		var dir: Vector3i = a.dir
		var minutes := float(c.minutes) / aims.size()
		var quick := aims.size() > 5 and k > 0
		if dir.y == 0:
			_walk(_stand_at("left" if dir.x > 0 else "right"), 4 if quick else 8)
		else:
			var y := from.y
			while y > 0 and _s.tile(Vector3i(from.x, y - 1, 0)) != HaystackState.Tile.OPEN:
				y -= 1
			_walk(Vector3(from.x + LADDER_X, y - 1, 0.0), 5 if quick else 10, "climb")
		if k == 0:
			_caption = "He looks for a place where the hay is wrong." if a.marked else "Nothing catches his eye. He stabs anyway."
		elif a.marked != aims[k - 1].marked:
			_caption = "Then he just stabs."
		var facing := dir.x if dir.x != 0 else -1
		for i in 2 if quick else 4:
			_show("aim", minutes / 12.0, facing)
		var t := HaystackSenses.thrust(_s, from, dir, a.reach)
		for i in range(1, 5):
			_fork = {"from": from, "dir": dir, "depth": float(t.length) * i / 4.0}
			_show("stab", minutes / 12.0, facing)
		if t.hit or t.board:
			return _stabbed(a, t)
		if int(t.near) > 0:
			_miss(0.1 * float(t.near), "The fork stopped %s short of you." % _tiles(t.near))
		else:
			_beside(from, dir, int(t.length))
		for i in range(3, -1, -1):
			_fork = {"from": from, "dir": dir, "depth": float(t.length) * i / 4.0}
			_show("stab", minutes / 12.0, facing)
		_fork = {}
		_leave_hole(a, t)
	return true


func _stabbed(a: Dictionary, t: Dictionary) -> bool:
	var path: Array[Vector3i] = []
	for k in int(t.length):
		path.append((a.from as Vector3i) + (a.dir as Vector3i) * k)
	if t.board:
		return _found("Thunk.", "thunk", path[-1], path, "The fork hit a board",
			"Hay does not go thunk. A board stops the fork, and tells him where to dig.")
	var side: String = HaystackSenses.DIRS.find_key(a.dir)
	var thick := HaystackSenses.thickness(_s, side, a.from, HaystackSenses.plain(_s))
	if a.marked and thick <= HaystackSenses.THIN:
		return _found("Something in there says ow.", "fork", path[-1], path, "The hay had sunk in over your hollow",
			"With only %s of hay before it, a hollow shows from outside. Deeper in it does not." % _tiles(thick))
	if a.marked:
		return _found("Something in there says ow.", "fork", path[-1], path, "The fork went in where the hay was disturbed",
			"Loose hay does not stop a fork, and he goes for what looks wrong first." if int(t.packed) < path.size() - 1
			else "It can be combed, or he can be given something better to look at.")
	return _found("Something in there says ow.", "fork", path[-1], path, "One of his usual spots",
		"Nothing looked wrong, so he stabbed where he always does. Those spots are on his list.")


func _tiles(n: int) -> String:
	return "one tile" if n == 1 else "%d tiles" % n


func _leave_hole(a: Dictionary, t: Dictionary) -> void:
	_s.holes.append({"from": a.from, "dir": a.dir, "length": int(t.length)})


## Did the fork pass right beside the player?
func _beside(from: Vector3i, dir: Vector3i, length: int) -> void:
	for k in length:
		for p in _s.seat:
			if absi(p.x - from.x - dir.x * k) + absi(p.y - from.y - dir.y * k) == 1:
				_miss(0.15, "The fork slid past right beside you.")


# --- Dog --------------------------------------------------------------------------------------------------------

func _do_dog(c: Dictionary) -> bool:
	var smell := _smell(c)
	var strength: float = smell.strength
	_caption = "A dog, nose to the ground."
	var full := PackedFloat32Array()
	full.resize(_s.grid.size())
	for i in full.size():
		full[i] = clampf(1.0 - smell.cost[i] / (strength + 1.0), 0.0, 1.0)
	var minutes := float(c.minutes)
	var order: Array[String] = ["left", "right"]
	for side in order:
		var nose := HaystackSenses.nose(_s, side)
		var stop := Vector3(nose.x, nose.y, 0.0)
		var from: Vector3 = _dog if _dog != null else _where + Vector3(1.0, 0.0, 0.0)
		for i in range(1, 11):
			_dog = from.lerp(stop, i / 10.0)
			_where = (_dog as Vector3) + Vector3(-1.5 if side == "left" else 1.5, 0.0, 0.0)
			_scent = full if side == "right" else _faded(full, i / 10.0)
			_show("walk", minutes / 32.0, 1 if stop.x > from.x else -1)
		for i in 6:
			_show("look", minutes / 32.0, 1 if side == "left" else -1)
		if smell[side] <= strength:
			return _found("The dog sits down and barks.", "scent", nose, _trail(smell.cost, nose), "The dog smelled you",
				"Scent runs through hollows and loose hay. Packed hay holds it back, and a board stops it.")
	var best: float = minf(smell.left, smell.right)
	if best < INF:
		_miss((best - strength) / 6.0, "The dog stopped, sniffed the hay and walked on.")
	_caption = "It pulls to the %s." % smell.side if best < INF else "The dog yawns."
	_show("look")
	_dog = null
	_scent = PackedFloat32Array()
	return true


func _faded(full: PackedFloat32Array, part: float) -> PackedFloat32Array:
	var out := full.duplicate()
	for i in out.size():
		out[i] *= part
	return out


## From the player to the dog's nose, the way the scent went.
func _trail(cost: PackedFloat32Array, nose: Vector3i) -> Array[Vector3i]:
	var path: Array[Vector3i] = [nose]
	var i := _s.idx(nose)
	while cost[i] > 0.0:
		var best := i
		for n in _s.beside(i):
			if cost[n] < cost[best] and (_s.stack[n] or cost[n] == 0.0):
				best = n
		if best == i:
			break
		i = best
		path.append(_s.pos(i))
	path.reverse()
	return path


# --- Cart -------------------------------------------------------------------------------------------------------

## The columns that go, outermost first.
func _cart_columns(c: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var x := HaystackSenses.nose(_s, c.side).x
	var step := HaystackSenses.DIRS[c.side].x
	for k in int(c.columns):
		x += step
		out.append(x)
	return out


func _take_column(x: int) -> void:
	for y in _s.height - 1:
		var i := y * _s.width + x
		_s.grid[i] = HaystackState.Tile.OPEN
		_s.loose[i] = 0
		_s.stack[i] = 0
		_s.combed[i] = 0


func _do_cart(c: Dictionary) -> bool:
	const EACH := 9
	var columns := _cart_columns(c)
	var facing := HaystackSenses.DIRS[c.side].x
	_cart = 0.0
	_caption = "They back a cart up to the stack."
	_walk(_stand_at(c.side), 8)
	for k in columns.size():
		var x := columns[k]
		_where = Vector3(x - facing * 1.5, _s.foot(), 0.0)
		for i in EACH:
			_cart = (k + float(i) / EACH) / columns.size()
			_show("fork", float(c.minutes) / columns.size() / EACH, facing)
		for y in _s.height - 1:
			var p := Vector3i(x, y, 0)
			if _s.seat.has(p) and not _s.outside:
				return _found("The next forkful is heavy.", "cart", p, [p], "They forked you out",
					"The cart takes the same columns whatever is in them.")
			if _s.tile(p) == HaystackState.Tile.BOARD:
				return _found("\"Who puts boards in hay?\"", "cart", p, [p], "They forked out a board",
					"The cart takes the same columns whatever is in them.")
		_take_column(x)
	var held := HaystackPlace.sag(_s)
	_cart = 1.0
	_caption = "The cart is full."
	_show("walk", 0.0, facing)
	if not held:
		return _found("Something under the hay says ow.", "cart", _s.player, [_s.player], "The hay came down on you",
			"The cart took what held it up. A board would have held it.")
	for y in _s.height - 1:
		var f := HaystackSenses.face(_s, c.side, y)
		if f.seen and not _s.outside:
			var path := _sight(c.side, y)
			return _found("The lantern shines in on you.", "cart", _s.player, path, "They took the hay you were behind",
				"There was hay between you and them. Now it is on the cart.")
		if f.at != null and _s.tile(f.at) == HaystackState.Tile.BOARD:
			return _found("\"Who puts boards in hay?\"", "cart", f.at, [f.at], "The cart laid a board bare",
				"There was hay in front of it. Now it is on the cart.")
	var gap := absi(_s.player.x - columns[-1])
	_miss(0.2 * gap, "When the cart left there was not much hay beside you.")
	_cart = -1.0
	return true


# --- Leaving ----------------------------------------------------------------------------------------------------

func _leave() -> void:
	_caption = "Nothing. He leaves."
	_walk(GATE, 14)
	_caption = "Quiet."
	_show("walk")
	if _result.closest == "":
		_result.closest = "He never came close."


## The nearest thing to a giveaway.
func _miss(how_near: float, text: String) -> void:
	if how_near < _near:
		_near = how_near
		_result.closest = text


# --- Frames -----------------------------------------------------------------------------------------------------

func _walk(to: Vector3, frames: int, pose: String = "walk") -> void:
	var from := _where
	for i in range(1, frames + 1):
		_where = from.lerp(to, float(i) / frames)
		_show(pose, 0.0, 1 if to.x > from.x else -1)


func _show(pose: String, minutes: float = 0.0, facing: int = -1) -> void:
	_minute += minutes
	_result.frames.append({
		"minute": _minute, "soldier": _where, "pose": pose, "facing": facing, "lit": _lit, "smoke": PackedFloat32Array(),
		"air": -1.0, "caption": _caption, "check": _check, "hay": _s.grid.duplicate(), "loose": _s.loose.duplicate(),
		"holes": _s.holes.duplicate(), "fork": _fork, "dog": _dog, "scent": _scent, "cart": _cart,
	})
	_caption = ""


## Records what gave the player away and holds the last picture still for a moment. Always false.
func _found(caption: String, kind: String, at: Vector3i, path: Array[Vector3i], title: String, hint: String) -> bool:
	_result.found = true
	_result.kind = kind
	_result.at = at
	_result.path = path
	_result.title = title
	_result.hint = hint
	_result.failed_check = _check
	_result.closest = ""
	for i in FOUND_BEAT:
		var frame: Dictionary = _result.frames[-1].duplicate()
		frame.pose = "found"
		frame.check = _check
		frame.caption = caption if i == 0 else ""
		_result.frames.append(frame)
	return false
