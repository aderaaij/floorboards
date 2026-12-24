class_name BarrelSearch
extends RefCounted
## One visit to the barrel, played out into frames: the checks in their order, each on the wine the one before it left.
## Made and used once, by BarrelPlace.run_search.

const UNIT := BarrelState.UNIT
const DAMP := BarrelState.DAMP

const FOUND_BEAT := 25
const POUR := 40
# Where he walks, in tile coordinates. The steps, the ladder and the tap are all on the right.
const FLOOR := 12.6 # The barrel stands on a low base.
const STEPS_TOP := Vector3(20.5, 3.8, 0.0)
const STEPS_FOOT := Vector3(13.0, FLOOR, 0.0)
const AT_TAP := Vector3(11.5, FLOOR, 0.0)
const LADDER_FOOT := Vector3(13.2, FLOOR, 0.0)
const LADDER_TOP := Vector3(10.2, -1.0, 0.0)

var _s: BarrelState # A copy: the pour changes its wine.
var _checks: Array[Dictionary]
var _result: SearchResult = SearchResult.new()
var _check: int = -1
var _up: bool = false
var _where: Vector3 = STEPS_TOP
var _minute: float = 0.0
var _breathed: float = 0.0 # Part of the air that is used up.
var _air: Dictionary
var _caption: String = ""
var _rod: Dictionary = {}
var _pour: float = 0.0
var _lit: PackedInt32Array = PackedInt32Array()
var _near: float = 1.0 # How near the nearest miss was: 0 is a hair, 1 is too far to mention.


func _init(s: BarrelState, checks: Array[Dictionary]) -> void:
	_s = s.copy()
	_checks = checks
	_air = BarrelSenses.air(_s)


func run() -> SearchResult:
	_result.failed_check = -1
	if _arrive() and _do_checks():
		_leave()
		_look_back()
	return _result


## The barrel as he leaves it. Only after run.
func left() -> BarrelState:
	var s: BarrelState = _s.copy()
	for i: int in BarrelSenses.space_at(s, s.idx(s.player)).tiles:
		s.foul[i] = 1.0 - (1.0 - s.foul.get(i, 0.0)) * clampf(1.0 - _breathed, 0.0, 1.0)
	BarrelSenses.mix_air(s)
	return s


func _do_checks() -> bool:
	for i in _checks.size():
		_check = i
		var c := _checks[i]
		var minutes := float(c.minutes)
		var fine := false
		match String(c.kind):
			"poke":
				fine = _climb(true) and _do_poke(c, minutes)
			"look":
				fine = _climb(true) and _do_look(c, minutes)
			"pour":
				fine = _climb(false) and _do_pour(c, minutes)
		if not fine:
			return false
	_check = -1
	return true


func _arrive() -> bool:
	_caption = "Boots on the cellar steps."
	return _walk(STEPS_FOOT, 25, "walk")


func _climb(up: bool) -> bool:
	if up == _up:
		return true
	if up:
		_caption = "The ladder creaks."
		if not _walk(LADDER_FOOT, 6, "walk") or not _walk(LADDER_TOP, 9, "climb"):
			return false
	else:
		_caption = "He climbs down again."
		if not _walk(LADDER_FOOT, 9, "climb"):
			return false
	_up = up
	return true


# --- Poke -------------------------------------------------------------------------------------------------------

func _do_poke(c: Dictionary, minutes: float) -> bool:
	var columns: Array = c.columns
	var each := maxi(16, 26 - 4 * columns.size())
	_caption = "Something slides down through the wine."
	for k in columns.size():
		var x: int = columns[k]
		if k > 0:
			_caption = "Again."
		if not _walk(Vector3(x, -1.0, 0.0), 3, "walk"):
			return false
		var stop := 0
		while stop < mini(int(c.depth), _s.height) and _s.tile(Vector3i(x, stop, 0)) == BarrelState.Tile.OPEN \
				and not _s.seat.has(Vector3i(x, stop, 0)):
			stop += 1
		var hit := stop < mini(int(c.depth), _s.height) and _s.tile(Vector3i(x, stop, 0)) != BarrelState.Tile.STAVE
		@warning_ignore("integer_division")
		var down := each / 2 + 2
		for i in range(1, each + 1):
			var part := minf(1.0, float(i) / down) if hit or i < down + 3 else 1.0 - float(i - down - 2) / (each - down - 2)
			_rod = {"column": x, "depth": stop * part}
			if not _show("poke", minutes / columns.size() / each):
				return false
			if hit and i == down:
				return _hit_by_rod(Vector3i(x, stop, 0))
		_rod = {}
	return true


func _hit_by_rod(at: Vector3i) -> bool:
	var path: Array[Vector3i] = []
	for y in at.y + 1:
		path.append(Vector3i(at.x, y, 0))
	if _s.seat.has(at):
		return _found("It stops against your shoulder.", "rod", at, path, "The rod hit you",
			"He pushes it straight down through the hatch. What was between it and you?")
	return _found("Knock. That is not the bottom.", "wall", at, path, "The rod knocked on wood too soon",
		"A barrel is hollow down to its floor. He knows how far down that is, and where he can push.")


# --- Look -------------------------------------------------------------------------------------------------------

func _do_look(c: Dictionary, minutes: float) -> bool:
	const LOOK := 20
	_caption = "A lantern, and then a face."
	@warning_ignore("integer_division")
	if not _walk(Vector3(_s.hatch[_s.hatch.size() / 2], -1.0, 0.0), 3, "walk"):
		return false
	var seen := BarrelSenses.seen_from_hatch(_s)
	_lit = PackedInt32Array(seen.keys())
	_lit.sort()
	for i in LOOK:
		if not _show("lean", minutes / LOOK, -1 if i * 2 < LOOK else 1):
			return false
	for i in seen:
		if _s.seat.has(_s.pos(i)):
			return _found("The light stops on you.", "seen", _s.pos(i), _line_of_sight(seen, i), "He looked straight at you",
				"Nothing in there hides you but the wine and what is under it.")
	for i in seen:
		if _s.hoses[i] and _s.units(i) <= DAMP:
			return _found("He tugs at something.", "pipe", _s.pos(i), _line_of_sight(seen, i), "He saw your hose above the wine",
				"The wine covered it once. How far down was the surface when he looked?" if _poured() or _s.visit > 0
				else "Wine hides a hose. So does the lid, right beside the hatch.")
	var walls := BarrelSenses.bare_walls(_s, seen)
	for i in walls:
		var path := _line_of_sight(seen, walls[i])
		path.append(_s.pos(i))
		return _found("He raps on the planks.", "wall", _s.pos(i), path, "Your wall stuck out of the wine",
			"It was covered before he poured. Every cup he takes brings the surface down." if _poured()
			else "It was covered before the wine was taken. The surface is lower now, and a roof has to be too." if _s.visit > 0
			else "He cannot see into wine. He can see everything above it.")
	for x in _s.hatch:
		var y := 0
		while y < _s.height and _s.tile(Vector3i(x, y, 0)) == BarrelState.Tile.OPEN and not _s.is_wet(Vector3i(x, y, 0)):
			y += 1
		if y > int(c.level):
			var path: Array[Vector3i] = []
			for k in mini(y, _s.height - 1) + 1:
				path.append(Vector3i(x, k, 0))
			return _found("\"Who has been at this one?\"", "level", path[-1], path, "There was too little wine left",
				"He knows how full it should be. Your room and your bucket both take from the same barrel.")
	_near_look(seen, int(c.level))
	_lit = PackedInt32Array()
	return true


func _poured() -> bool:
	for i in _check:
		if _checks[i].kind == "pour":
			return true
	return false


func _line_of_sight(seen: Dictionary[int, int], i: int) -> Array[Vector3i]:
	var path: Array[Vector3i] = []
	while i >= 0:
		path.append(_s.pos(i))
		i = seen[i]
	path.reverse()
	return path


# --- Pour -------------------------------------------------------------------------------------------------------

func _do_pour(c: Dictionary, minutes: float) -> bool:
	if not _walk(AT_TAP, 12, "walk"):
		return false
	var want := int(c.amount) * UNIT
	var got := 0
	var wine := BarrelWine.new(_s)
	var source := _tap_source()
	var n := wine.node(_s.idx(source[-1])) if not source.is_empty() else -1
	_caption = "He opens the tap." if int(c.amount) < 10 else "He opens the tap, and leaves it open."
	for i in range(1, POUR + 1):
		@warning_ignore("integer_division")
		var due := want * i / POUR
		while got < due and n >= 0:
			var more := wine.draw(n, due - got)
			if more == 0:
				break
			got += more
			wine.settle()
		_s.wine = wine.to_tiles()
		_air = BarrelSenses.air(_s)
		var dry := got < due
		_pour = 0.0 if dry else 1.0
		if i == 20:
			_caption = "He drinks. You listen." if int(c.amount) < 10 else "You hear the surface going down."
		if not _show("pour", minutes / POUR):
			return false
		if dry and (got > 0 or i >= 18):
			_pour = 0.0
			return _tap_failed(source, got)
	_pour = 0.0
	var left := wine.supply(n) / float(UNIT)
	if left < 3.0:
		_miss(left / 3.0, "The tap had almost nothing left to give.")
	return true


## From the tap to where it gets its wine: just the tile behind it, or a whole hose. Empty when a wall stops it.
func _tap_source() -> Array[Vector3i]:
	var path: Array[Vector3i] = [_s.tap]
	var tap := _s.idx(_s.tap)
	for line in _s.hose_lines():
		if line.size() > 1 and (line[0] == tap or line[-1] == tap):
			if line[-1] == tap:
				line.reverse()
			path.clear()
			for i in line:
				path.append(_s.pos(i))
	if _s.tile(path[-1]) != BarrelState.Tile.OPEN:
		return []
	return path


func _tap_failed(source: Array[Vector3i], got: int) -> bool:
	var path := source
	if path.is_empty():
		path = [_s.tap]
	if got == 0:
		return _found("Not a drop.", "tap", _s.tap, path, "Nothing came out of the tap",
			"A full barrel with an empty tap. What is right behind it?")
	return _found("It drips, and stops.", "tap", _s.tap, path, "The tap ran dry too soon",
		"He counts what comes out. How much wine could still find its way to the tap?")


# --- Leaving ----------------------------------------------------------------------------------------------------

func _leave() -> void:
	_climb(false)
	_caption = "Nothing. He leaves."
	_walk(STEPS_FOOT, 8, "walk")
	_walk(STEPS_TOP, 14, "walk")
	_caption = "Quiet."
	_show("walk")


## The nearest thing to a giveaway.
func _miss(how_near: float, text: String) -> void:
	if how_near < _near:
		_near = how_near
		_result.closest = text


func _near_look(seen: Dictionary[int, int], limit: int) -> void:
	for i in seen:
		if _s.units(i) <= DAMP:
			continue
		# The surface, and what lies right under it.
		var p := _s.pos(i)
		var cover := float(_s.units(i)) / UNIT
		if _s.hoses[i]:
			_miss(cover, "Only a little wine covered your hose.")
		if p.y + 1 < _s.height and _s.tile(p + Vector3i(0, 1, 0)) == BarrelState.Tile.WALL:
			_miss(cover, "The wine only just covered your wall.")
		if p.y == limit:
			_miss(cover, "He frowned at how little wine there was.")


func _look_back() -> void:
	if not _air.vented:
		var left := (1.0 - _breathed) * float(_air.minutes)
		if left < 1.0:
			_miss(0.0, "You were on your last breath when he left.")
		elif left < 5.0:
			_miss(left / 5.0, "You had about %d %s of air left." % [roundi(left), "minute" if roundi(left) == 1 else "minutes"])
	for c in _checks:
		if c.kind != "poke":
			continue
		for x: int in c.columns:
			var y := int(c.depth)
			if y < _s.height and _s.tile(Vector3i(x, y, 0)) == BarrelState.Tile.WALL:
				_miss(0.3, "The rod stopped just above your roof.")
			for side: int in [-1, 1]:
				for k in mini(y, _s.height):
					var p := Vector3i(x + side, k, 0)
					if _s.inside(p) and _s.tile(p) == BarrelState.Tile.WALL:
						_miss(0.6, "The rod slid down right beside your wall.")
	if _result.closest == "":
		_result.closest = "He never came close."


# --- Frames -----------------------------------------------------------------------------------------------------

func _walk(to: Vector3, frames: int, pose: String) -> bool:
	var from := _where
	for i in range(1, frames + 1):
		_where = from.lerp(to, float(i) / frames)
		if not _show(pose, 0.0, 1 if to.x > from.x else -1):
			return false
	return true


## Adds a frame. Returns false once the air is gone, which ends the search.
func _show(pose: String, minutes: float = 0.0, facing: int = -1) -> bool:
	_minute += minutes
	if not _air.vented:
		_breathed += minutes / float(_air.minutes)
	_result.frames.append({
		"minute": _minute, "soldier": _where, "pose": pose, "facing": facing, "lit": _lit, "smoke": PackedFloat32Array(),
		"air": -1.0 if _air.vented else clampf(1.0 - _breathed, 0.0, 1.0), "caption": _caption,
		"wine": _s.wine, "rod": _rod, "pour": _pour, "check": _check,
	})
	_caption = ""
	if _air.vented or _breathed <= 1.0 + 1e-6:
		return true
	return _found("You gasp. He hears it.", "air", _s.player, [], "You ran out of air",
		"He stayed longer than your air did. More room, or some way to breathe?" if _s.foul.is_empty()
		else "The first patrol used up most of it. Open the room for a moment, and it is fresh again.")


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
		frame.caption = caption if i == 0 else ""
		_result.frames.append(frame)
	return false
