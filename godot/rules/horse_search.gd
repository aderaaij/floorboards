class_name HorseSearch
extends RefCounted
## The journey of the horse, played out into frames: the checks in their order, each on the horse the one before it left.
## Made and used once, by HorsePlace.

const T := HorseState.Tile
const FOUND_BEAT := 25
const GROUND := 11.0 ## The row the soldiers walk on.
## How far the horse is pulled for each of these, in tiles. The view lays the road out by the same numbers.
const HILL := 30.0
const RUT := 14.0
const GATE := 16.0

var _s: HorseState # A copy: the checks change it.
var _checks: Array[Dictionary]
var _result: SearchResult = SearchResult.new()
var _check: int = -1
var _where: Vector3 = Vector3(24.0, GROUND, 0.0)
var _minute: float = 0.0
var _caption: String = ""
var _lit: PackedInt32Array = PackedInt32Array()
var _ids: PackedInt32Array = PackedInt32Array()
var _way: float = 0.0
var _spear: Dictionary = {}
var _knock: int = -1
var _rider: float = 0.0
var _saw: float = 0.0
var _night: float = 0.0
var _escape: float = 0.0
var _quiet: bool = false # Only the outcome is wanted: no frames.
var _flaw: float = 0.0 # How bad the last thing was that went wrong.
var _near: float = 1.0 # How near the nearest miss was: 0 is a hair, 1 is too far to mention.


func _init(s: HorseState, checks: Array[Dictionary]) -> void:
	_s = s.copy()
	_checks = checks
	for i in _s.grid.size():
		_ids.append(i if _s.grid[i] != T.OPEN and _s.grid[i] != T.HULL else -1)


## How far the horse has come when each check begins, and at the end.
static func stations(checks: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for c: Dictionary in checks:
		out.append(out[-1] + _length(c.kind))
	return out


static func _length(kind: String) -> float:
	return {"hill": HILL, "rut": RUT, "gate": GATE, "rider": GATE}.get(kind, 0.0)


func run() -> SearchResult:
	_result.failed_check = -1
	_arrive()
	for i in _checks.size():
		_check = i
		var c := _checks[i]
		if not _do(c):
			return _result
	_check = -1
	if _escape == 0.0:
		_caption = "They go in to eat. Nobody looks back."
		_walk(Vector3(24.0, GROUND, 0.0), 16)
	_caption = "Quiet."
	_show("sleep" if _escape > 0.0 else "walk")
	if _result.closest == "":
		_result.closest = "Nobody suspected a thing. Well, one of them did."
	return _result


func _do(c: Dictionary) -> bool:
	match String(c.kind):
		"hill":
			return _do_hill(c)
		"rut":
			return _do_rut(c)
		"rider":
			return _do_rider(c)
		"gate":
			return _do_gate(c)
		"tail":
			return _do_tail(c)
		"mouth":
			return _do_mouth(c)
		"light":
			return _do_light(c)
		"knock":
			return _do_knock(c)
		"spear":
			return _do_spear(c)
		"out":
			return _do_out(c)
	return true


## How much is wrong with this horse, for somebody looking for a better one: every check is played, also after one that
## found the player. 0 when run() would find nobody. Makes no frames, so it is quick.
func flaws() -> float:
	_quiet = true
	var sum := 0.0
	for i in _checks.size():
		_check = i
		_flaw = 1.0
		if _do(_checks[i]):
			continue
		sum += _flaw
		if _result.kind == "sawn": # There is no going on from here.
			return sum + _checks.size() - i
	return sum


## The horse once this many checks are over, found or not. Without frames.
func left_after(count: int) -> HorseState:
	for i in mini(count, _checks.size()):
		_change(_checks[i])
	return _s


## What one check says of the horse as the earlier ones leave it, whether or not the player gets that far.
func verdict(index: int) -> SearchResult:
	left_after(index)
	_check = index
	_do(_checks[index])
	return _result


## What a check does to the horse, whatever is in it.
func _change(c: Dictionary) -> void:
	match String(c.kind):
		"hill":
			HorseRide.tilt(_s, c.dir, _ids)
		"gate":
			_cut(func(p: Vector3i) -> bool: return p.y < int(c.rows))
			_s.head = false
		"tail":
			_cut(func(p: Vector3i) -> bool: return p.x <= int(c.columns))
			_s.tail = int(c.columns)


## Which thing lies in each tile now, by the tile it began in. -1 for nothing.
func ids() -> PackedInt32Array:
	return _ids


func _cut(gone: Callable) -> void:
	for i in _s.grid.size():
		if gone.call(_s.pos(i)):
			_s.grid[i] = T.HULL
			_ids[i] = -1


func _arrive() -> void:
	if _s.visit > 0:
		_caption = "They are back, with a saw."
		_walk(Vector3(14.5, GROUND, 0.0), 18)
	else:
		_caption = "Voices. \"It has wheels.\"" if _s.night == 1 else "Voices, and the ropes come tight."
		_walk(Vector3(18.0, GROUND, 0.0), 18)


# --- The road ---------------------------------------------------------------------------------------------------

func _do_hill(c: Dictionary) -> bool:
	const LEAD := 14
	var up: bool = int(c.dir) < 0
	var from := _way
	_caption = "They put their backs into it." if up else "Now it wants to go by itself."
	for i in range(1, LEAD + 1):
		_way = from + HILL * 0.36 * i / LEAD
		_show("pull", float(c.minutes) / 60.0)
	if _quiet:
		return HorseRide.tilt(_s, c.dir, _ids, false).noise == null
	var was_seat := _s.seat.duplicate()
	var before: HorseState = _s.copy()
	var ids := _ids.duplicate()
	var t := HorseRide.tilt(_s, c.dir, _ids)
	var steps: Array = t.steps
	var after_ids := _ids
	var after: HorseState = _s
	_s = before
	_ids = ids
	if not steps.is_empty():
		_caption = "Things begin to slide."
	var beats := maxi(6, steps.size())
	for k in beats:
		if k < steps.size():
			_s.grid = steps[k].grid
			_s.seat = steps[k].seat
			_s.player = _s.seat[0]
			_ids = steps[k].ids
		for i in 2:
			_way += HILL * 0.28 / beats / 2.0
			_show("pull", float(c.minutes) / 60.0)
	_s = after
	_ids = after_ids
	if t.noise != null:
		var path := _between(t.from, t.noise)
		var to := "tail" if up else "chest"
		if t.you:
			return _found("\"Did that horse just say something?\"", "noise", t.noise, path, "You slid, and they heard it",
				"On a slope everything loose goes to the %s, and so do you. A brace would hold you. Straw would be softer." % to)
		if t.hurt:
			return _found("The horse says ow.", "noise", t.noise, path, "A stone slid into you",
				"Stones go to the %s as well. What was between them and you?" % to)
		return _found("Bonk. They stop pulling.", "noise", t.noise, path, "A stone slid, and they heard it",
			"Two tiles on bare wood is enough. Keep it from sliding, or let it end in straw.")
	if int(t.near) > 0:
		_miss(0.35, "Something slid one tile, just too short to hear.")
	elif was_seat != _s.seat:
		var far := absi(was_seat[0].x - _s.seat[0].x)
		_miss(0.5, "You slid through the whole horse, and the straw said nothing." if far >= 7 else "You slid, and the straw said nothing.")
	for i in range(1, LEAD + 1):
		_way = from + HILL * lerpf(0.64, 1.0, float(i) / LEAD)
		_show("pull", float(c.minutes) / 60.0)
	return true


## The tiles something passed, across first and then down.
static func _between(from: Vector3i, to: Vector3i) -> Array[Vector3i]:
	var path: Array[Vector3i] = [from]
	var p := from
	while p != to:
		if p.x != to.x:
			p.x += signi(to.x - p.x)
		else:
			p.y += signi(to.y - p.y)
		path.append(p)
	return path


func _do_rut(c: Dictionary) -> bool:
	_caption = "A bad piece of road."
	return _roll(c, RUT, HorseRide.lean(_s), 26, "pull")


func _do_rider(c: Dictionary) -> bool:
	_caption = "\"A sergeant does not walk in.\""
	for i in range(1, 15):
		_rider = i / 14.0
		_show("ride", float(c.minutes) / 60.0)
	return _roll(c, GATE, HorseRide.lean(_s) + HorseRide.rider(c.column), 30, "ride")


## Pulls it on, and lets it tip when it leans too far.
func _roll(c: Dictionary, far: float, lean: int, frames: int, pose: String) -> bool:
	var from := _way
	var tips := absi(lean) > int(c.limit)
	for i in range(1, frames + 1):
		_way = from + far * i / frames
		_show(pose, float(c.minutes) / 60.0)
		if tips and i * 2 >= frames:
			_flaw = 1.0 + 0.12 * (absi(lean) - int(c.limit))
			var front := lean > 0
			var hint := "It was %d heavier %s. " % [absi(lean), "in front" if front else "at the tail"]
			if not _s.head and not front:
				hint += "The head was worth %d, and that is lying at the gate." % HorseRide.HEAD
			elif c.kind == "rider" and front:
				hint += "The sergeant is %d of that. Something has to sit at the tail for him." % HorseRide.rider(c.column)
			else:
				hint += "You weigh as much as a stone, and everything weighs more the further it is from the middle."
			return _found("It leans. It leans some more.", "tips", _heaviest(front), [], "The horse went over on its nose" if front else "The horse went over backwards", hint)
	if absi(lean) == int(c.limit):
		_miss(0.1, "One more to the %s, and it would have gone over." % ("front" if lean > 0 else "tail"))
	return true


## Points at what weighs most at that end.
func _heaviest(front: bool) -> Vector3i:
	var best := _s.seat[0]
	for i in _s.grid.size():
		var p := _s.pos(i)
		if _s.grid[i] == T.STONE and (p.x > best.x) == front and p.x != best.x:
			best = p
	return best


# --- The saw ----------------------------------------------------------------------------------------------------

func _do_gate(c: Dictionary) -> bool:
	var from := _way
	_caption = "The gate is lower than the horse."
	for i in range(1, 11):
		_way = from + GATE * 0.5 * i / 10
		_show("pull", float(c.minutes) / 60.0)
	_caption = "\"The gate stays. The ears go.\""
	if not _do_saw(func(p: Vector3i) -> bool: return p.y < int(c.rows), "head", c):
		return false
	var paths: Array[Array] = []
	for span: Array in HorsePlace.SHAPE[int(c.rows)]:
		for x in range(span[0], span[1] + 1):
			paths.append([Vector3i(x, int(c.rows), 0), Vector3i(0, 1, 0)])
	if not _look_in(paths, "They looked down the neck, and there you were", "The neck is open once the head is off. A brace or some straw on top of you would have hidden you."):
		return false
	from = _way
	for i in range(1, 11):
		_way = from + GATE * 0.5 * i / 10
		_show("pull", float(c.minutes) / 60.0)
	return true


func _do_tail(c: Dictionary) -> bool:
	_caption = "\"Only the tail end. It will not mind.\""
	if not _do_saw(func(p: Vector3i) -> bool: return p.x <= int(c.columns), "tail end", c):
		return false
	var paths: Array[Array] = []
	for y in _s.height:
		paths.append([Vector3i(int(c.columns) + 1, y, 0), Vector3i(1, 0, 0)])
	return _look_in(paths, "They looked in at the back, and there you were", "The belly is open where the tail was. A brace or some straw would have shut it again.")


func _do_saw(gone: Callable, what: String, c: Dictionary) -> bool:
	_walk(Vector3(14.5 if what == "head" else -1.2, GROUND, 0.0), 10)
	var spilt: Variant = null
	var stone := false
	for i in range(1, 19):
		_saw = i / 18.0
		_show("saw", float(c.minutes) / 30.0, -1 if what == "head" else 1)
		if i == 9:
			for p in _s.seat:
				if gone.call(p):
					return _found("The saw stops. \"This wood is soft.\"", "sawn", p, [], "They sawed off the end you were in",
						"The %s goes, with everything in it. It is on the list." % what)
	for i in _s.grid.size():
		var p := _s.pos(i)
		if gone.call(p) and (_s.grid[i] == T.STONE or _s.grid[i] == T.STRAW) and spilt == null:
			spilt = p
			stone = _s.grid[i] == T.STONE
	if _quiet and spilt != null:
		_flaw = 0.6
		for i in _s.grid.size():
			if gone.call(_s.pos(i)) and (_s.grid[i] == T.STONE or _s.grid[i] == T.STRAW):
				_flaw += 0.4 # more than it takes to throw it out, or nobody would begin
	_change(c)
	_saw = 0.0
	if spilt != null:
		return _found("\"Since when is a horse full of %s?\"" % ("stones" if stone else "straw"), "spill", spilt, [spilt] as Array[Vector3i],
			"Something fell out of the head" if what == "head" else "Something fell out of the tail end", "The %s has to be empty when it comes off. Braces are just wood, nobody minds those." % what)
	return true


## paths: [from, dir] for each line they look along.
func _look_in(paths: Array[Array], title: String, hint: String) -> bool:
	var bad: Array[Vector3i] = []
	var hidden := false
	for line in paths:
		var p: Vector3i = line[0]
		var path: Array[Vector3i] = []
		while _s.inside(p) and _s.tile(p) == T.OPEN:
			path.append(p)
			_lit.append(_s.idx(p))
			if _s.seat.has(p):
				if bad.is_empty():
					bad = path
				break
			p += line[1]
		hidden = hidden or (_s.inside(p) and _s.tile(p) == T.STRAW and _s.seat.has(p + (line[1] as Vector3i)))
	_caption = "\"Hollow. Well, it would be.\""
	for i in 10:
		_show("look", 0.1, -1)
	if not bad.is_empty():
		return _found("\"Hello,\" says the soldier.", "seen", bad[-1], bad, title, hint)
	if hidden:
		_miss(0.1, "They looked straight at the straw you were behind.")
	_lit = PackedInt32Array()
	return true


# --- The yard ---------------------------------------------------------------------------------------------------

func _do_mouth(c: Dictionary) -> bool:
	_walk(Vector3(15.2, GROUND, 0.0), 8)
	_caption = "He looks it in the mouth."
	var seen := HorseRide.through_mouth(_s)
	for p in seen:
		_lit.append(_s.idx(p))
	for i in 14:
		_show("look", float(c.minutes) / 14.0, -1)
	for p in seen:
		if _s.seat.has(p):
			return _found("\"Good teeth. Blue coat.\"", "seen", p, _between(HorsePlace.MOUTH, p), "He looked it in the mouth, and saw you",
				"All of the head shows through the mouth, unless something shuts it off.")
	_lit = PackedInt32Array()
	return true


func _do_light(c: Dictionary) -> bool:
	_walk(Vector3(float(c.from) - 1.5, GROUND, 0.0), 8)
	_caption = "Somebody holds a lantern under it."
	var minutes := float(c.minutes)
	for x in range(int(c.from), int(c.to) + 1):
		_where = Vector3(x, GROUND, 0.0)
		var line := HorseRide.light_from_below(_s, x, x)
		for p in line:
			_lit.append(_s.idx(p))
		for i in 2:
			_show("light", minutes / 24.0, 1)
		if not line.is_empty() and _s.seat.has(line[-1]):
			if _quiet:
				_flaw = 0.5 * HorseRide.light_from_below(_s, c.from, c.to).filter(func(p: Vector3i) -> bool: return _s.seat.has(p)).size() + 0.2
				_lit = PackedInt32Array()
				return false
			return _found("\"It has buttons.\"", "seen", line[-1], line, "The light came up through the floor, and found you",
				"It shines up between the planks until something stops it. Straw will do.")
		for q in _s.seat:
			if q.x == x and _s.tile(q + Vector3i(0, 1, 0)) == T.STRAW and (line[-1].y == q.y + 2 if not line.is_empty() else _s.tile(q + Vector3i(0, 2, 0)) == T.HULL):
				_miss(0.4, "There was one layer of straw between you and the lantern.")
	_lit = PackedInt32Array()
	return true


## Is this spot dull when somebody knocks on it?
func _is_dull(p: Vector3i) -> bool:
	return _s.tile(p) != T.OPEN or _s.seat.has(p)


func _do_knock(c: Dictionary) -> bool:
	_walk(Vector3(float(c.from) - 1.2, GROUND, 0.0), 8)
	_caption = "Knock. Knock."
	var minutes := float(c.minutes)
	var first := Vector3i(int(c.from), int(c.row), 0)
	var dull := _is_dull(first)
	for x in range(int(c.from), int(c.to) + 1):
		var p := Vector3i(x, int(c.row), 0)
		_where = Vector3(x - 0.7, GROUND, 0.0)
		_show("knock", minutes / 30.0, 1)
		_knock = x
		for i in 2:
			_show("knock", minutes / 30.0, 1)
		_knock = -1
		if _is_dull(p) != dull:
			if _quiet:
				var odd := 0
				for k in range(int(c.from), int(c.to) + 1):
					odd += 1 if _is_dull(Vector3i(k, int(c.row), 0)) else 0
				_flaw = 0.5 + 0.12 * mini(odd, int(c.to) - int(c.from) + 1 - odd)
				return false
			var you := _s.seat.has(p) or _s.seat.has(p - Vector3i(1, 0, 0))
			return _found("Tock, tock, %s. \"Again.\"" % ("tock" if dull else "tup"), "knock", p, [p - Vector3i(1, 0, 0), p] as Array[Vector3i], "One knock sounded different",
				("You sound like a full sack. " if you else "") + "A hollow horse is fine, and so is a full one. He does not like a horse that is both.")
	for q in _s.seat:
		if absi(q.y - int(c.row)) == 1:
			_miss(0.3, "He knocked right beside you, and thought of something else.")
	return true


func _do_spear(c: Dictionary) -> bool:
	var from: Vector3i = c.from
	var dir: Vector3i = c.dir
	_walk(Vector3(-5.0, GROUND, 0.0), 12)
	_caption = "\"I do not trust it,\" says the one nobody listens to."
	for i in 12:
		_show("aim", float(c.minutes) / 24.0, 1)
	var t := HorseRide.throw_spear(_s, from, dir, c.reach)
	var path: Array[Vector3i] = t.path
	for i in range(1, 6):
		_spear = {"from": from, "dir": dir, "depth": path.size() * i / 5.0, "stuck": i == 5}
		_show("throw", float(c.minutes) / 24.0, 1)
	if t.hit:
		return _found("The spear hums. Somebody says ow.", "spear", path[-1], path, "He was right, and he hit you",
			"It goes through straw and past everything else that is soft. In wood it stops, and nobody thinks that is strange.")
	for k in path.size():
		for q in _s.seat:
			if absi(q.x - path[k].x) + absi(q.y - path[k].y) == 1:
				_miss(0.05, "The spear went by so close that you could have held it.")
	if t.wood:
		var next := from + dir * path.size()
		for q in _s.seat:
			if q == next + dir:
				_miss(0.02, "The spear stopped %s right in front of you." % ("at the stone" if _s.tile(next) == T.STONE else "in the brace"))
	_caption = "It hums for a while. They tell him to stop that."
	for i in 12:
		_show("throw", 0.05, 1)
	return true


func _do_out(c: Dictionary) -> bool:
	const SLEEP := 26
	const LEAVE := 60
	_caption = "\"To the horse.\" They drink to it more than once." if _s.visit == 0 else "\"To the horse.\" It burns very well."
	_where = Vector3(19.0, GROUND, 0.0)
	for i in range(1, SLEEP + 1):
		_night = float(i) / SLEEP
		_show("sleep", float(c.minutes) / SLEEP)
	var way := HorseRide.way_out(_s)
	if way.is_empty():
		var hatch := Vector3i(_s.hatch[0], HorsePlace.FLOOR, 0)
		return _found("Morning. You are still looking for the way out.", "stuck", hatch, [], "You could not get to the hatch",
			"Straw lets you through. Stones and braces do not, and the road moves the stones.")
	var tight := 0
	for p in way:
		if _s.tile(p) == T.STRAW:
			tight += 1
	if tight > 3:
		_miss(0.6, "You ate a good deal of straw on the way to the hatch.")
	for i in range(1, LEAVE + 1):
		if i == 1:
			_caption = "All asleep."
		elif i == 20:
			_caption = "A hatch opens, very slowly."
		_escape = float(i) / LEAVE
		_show("sleep")
	return true


# --- Frames -----------------------------------------------------------------------------------------------------

## The nearest thing to a giveaway.
func _miss(how_near: float, text: String) -> void:
	if how_near < _near:
		_near = how_near
		_result.closest = text


func _walk(to: Vector3, frames: int) -> void:
	if _quiet:
		return
	var from := _where
	for i in range(1, frames + 1):
		_where = from.lerp(to, float(i) / frames)
		_show("walk", 0.0, 1 if to.x > from.x else -1)


func _show(pose: String, minutes: float = 0.0, facing: int = 1) -> void:
	if _quiet:
		return
	_minute += minutes
	if pose == "pull":
		_where = Vector3(18.0, GROUND, 0.0)
	_result.frames.append({
		"minute": _minute, "soldier": _where, "pose": pose, "facing": facing, "lit": _lit.duplicate(), "smoke": PackedFloat32Array(),
		"air": -1.0, "caption": _caption, "check": _check, "grid": _s.grid.duplicate(), "ids": _ids.duplicate(), "seat": _s.seat.duplicate(),
		"way": _way, "head": _s.head, "tail": _s.tail, "saw": _saw, "spear": _spear, "knock": _knock, "rider": _rider,
		"asleep": _night, "escape": _escape,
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
	if _quiet:
		return false
	_show(_result.frames[-1].pose)
	_result.frames[-1].caption = ""
	for i in FOUND_BEAT:
		var frame: Dictionary = _result.frames[-1].duplicate()
		frame.pose = "found"
		frame.caption = caption if i == 0 else ""
		_result.frames.append(frame)
	return false
