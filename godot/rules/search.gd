class_name Search
extends RefCounted
## One visit by the soldier, played out into frames. Made and used once, by Sim.run_search.

const WALK_IN := 40
const RIM_LOOK := 20
const BOTTOM_LOOK := 12
const WAIT := 100
const WALK_OUT := 25
const HURRY_OUT := 16 # From the near bush, when they stopped to cut.
const FOUND_BEAT := 20
const RIM_Y := Sim.SURFACE - 1
const YARD_LIGHT := 3

var _s: GameState
var _result: SearchResult = SearchResult.new()
var _smoke_minutes: int
var _climbs: bool
var _pots: int
var _checks: Array = [] # The kinds of the checks in their order, on the nights that keep count.
var _check: int = -1
var _bushes: Array[Vector2i] # What still stands.
var _roams: bool = false # He is away from the well, in the grass.
var _extra: int # Minutes added by a suspicious heap.
var _vented: bool
var _air_tiles: int
var _air_minutes: float

var _minute: float = 0.0
var _peak: float = 0.0
var _caption: String = ""
var _lit: PackedInt32Array = PackedInt32Array()
var _smoke: PackedFloat32Array = PackedFloat32Array()
var _field: SmokeField = null # Set once the pot is lit.
var _views: Dictionary[Vector3i, PackedInt32Array] = {}


func _init(s: GameState) -> void:
	_s = s
	var night := Sim.patrol(s.night, s.visit)
	_smoke_minutes = night.smoke
	_climbs = night.climbs
	_pots = night.get("pots", 1)
	_checks = night.get("checks", [])
	_bushes = s.bushes.duplicate()
	_extra = maxi(0, s.spoil - Sim.NORMAL_HEAP)
	var air := Sim.air_info(s)
	_vented = air.vented
	_air_tiles = air.tiles
	_air_minutes = air.minutes


func run() -> SearchResult:
	# Each part returns false once he has found the player.
	if _cross_yard() and _look_from_rim():
		if not _climbs or (_climb_down() and (_smoke_minutes == 0 or _smoke_out())):
			_leave()
			_result.closest = _closest_call()
	return _result


# 1. Across the yard. A bare pipe mouth ends it at once.
func _cross_yard() -> bool:
	var bare := bare_mouth(_s)
	var target := bare if bare.x >= 0 else _shaft(RIM_Y)
	_check = _checks.find("yard")
	if _check >= 0 and bare.x < 0:
		return _sweep_yard()
	var pose := "yard" if _check >= 0 else "walk"
	_caption = "Boots in the grass."
	for i in range(1, WALK_IN + 1):
		var way := float(i) / WALK_IN
		var at := Vector3(target.x * way, RIM_Y, lerpf(_s.well.y, target.z, way))
		_lit = _view(Vector3i(roundi(at.x), RIM_Y, roundi(at.z)), YARD_LIGHT)
		if not _show(pose, at, 0.5 / WALK_IN):
			return false
	if bare.x < 0:
		return true
	_caption = "He has stopped walking."
	for i in 25:
		if not _show("look", Vector3(target.x, RIM_Y, target.z)):
			return false
	return _found("He bends down and looks into the pipe.", "pipe", bare, [bare],
		"He found your pipe in the grass", "A bare pipe sticks out on a lawn. What grows up there?" if not _s.bushes.is_empty()
		else "Nothing grows over it any more. The end of a pipe can be pulled out.")


## Past everything that ever grew in the yard, bent over the grass, and back to the well.
func _sweep_yard() -> bool:
	_caption = "He holds the lantern low, over the grass."
	_roams = true
	var far := Yard.BUSHES[-1].x
	const OUT := 44
	const BACK := 18
	for i in range(1, OUT + BACK + 1):
		var x := float(far) * i / OUT if i <= OUT else lerpf(far, _s.well.x, float(i - OUT) / BACK)
		var at := Vector3(x, RIM_Y, _s.well.y)
		_lit = _view(Vector3i(roundi(x), RIM_Y, _s.well.y), YARD_LIGHT)
		if i == OUT:
			_caption = "Stumps. No pipes."
		if not _show("yard", at, 0.5 / (OUT + BACK), 1 if i <= OUT else -1):
			return false
	_roams = false
	return true


## The first uncovered pipe mouth he comes to, or x = -1. He walks in from the left, along the row of the well.
static func bare_mouth(s: GameState) -> Vector3i:
	for x in Sim.W:
		var best := Vector3i(-1, 0, 0)
		for z in s.depth:
			var p := Vector3i(x, Sim.SURFACE, z)
			if s.tile(p) != Sim.Tile.PIPE or s.bushes.has(Vector2i(x, z)):
				continue
			if best.x < 0 or absi(z - s.well.y) < absi(best.z - s.well.y):
				best = p
		if best.x >= 0:
			return best
	return Vector3i(-1, 0, 0)


# 2. The rim.
func _look_from_rim() -> bool:
	_check = _checks.find("look")
	_caption = "That is a lot of fresh dirt. He will take his time." if _extra > 0 else "He leans over the well."
	_lit = Senses.visible_from_rim(_s.grid, _s.well)
	var minutes := 0.5 + (0 if _climbs else _extra)
	for i in RIM_LOOK:
		if not _show("look", _shaft(RIM_Y), minutes / RIM_LOOK):
			return false
	if not _lit.has(_s.idx(_s.player)):
		return true
	var line: Array[Vector3i] = []
	for y in range(RIM_Y, _s.player.y + 1):
		line.append(_shaft(y))
	return _found("The light stops on you.", "seen", _s.player, line,
		"He saw you from the rim", "His lantern shines straight down the shaft.")


# 3. Down the rope, looking into every opening.
func _climb_down() -> bool:
	_check = _checks.find("climb")
	var bottom := Senses.shaft_bottom(_s.grid, _s.well)
	var rungs := bottom - Sim.SURFACE + 1
	_caption = "The rope creaks."
	for y in range(Sim.SURFACE, bottom + 1):
		var eye := _shaft(y)
		_lit = _view(eye)
		for k in 3:
			if not _show("climb", eye, 0.5 / rungs / 3.0, 1 if y % 2 else -1):
				return false
		var line: Array[Vector3i] = []
		if Senses.sight_line(_s.grid, _s.depth, eye, _s.player, line):
			var in_shaft := _in_shaft(_s.player)
			return _found("The light stops on you.", "seen", _s.player, line,
				"He climbed right down to you" if in_shaft else "He could see you from the well",
				"There was a clear straight line from the rope to you.")
	_caption = "He holds up the lantern. You hold your breath."
	var minutes := 0.5 + (0 if _smoke_minutes else _extra)
	for i in BOTTOM_LOOK:
		if not _show("look", _shaft(bottom), minutes / BOTTOM_LOOK, -1 if i * 2 < BOTTOM_LOOK else 1):
			return false
	return true


# 4. The pot.

## What this patrol burns at the bottom of the well, just lit.
static func pots_of(s: GameState) -> SmokeField:
	var bottom := Senses.shaft_bottom(s.grid, s.well)
	return SmokeField.new(s, Vector3i(s.well.x, bottom, s.well.y), Sim.patrol(s.night, s.visit).get("pots", 1))


## How long it burns, as steps of the field. A suspicious heap makes it longer.
static func burn_steps(s: GameState) -> int:
	return roundi((int(Sim.patrol(s.night, s.visit).smoke) + maxi(0, s.spoil - Sim.NORMAL_HEAP)) / SmokeField.STEP)


func _smoke_out() -> bool:
	_check = _checks.find("smoke")
	var bottom := Senses.shaft_bottom(_s.grid, _s.well)
	var smoke := pots_of(_s)
	_field = smoke
	var steps := burn_steps(_s)
	var done := 0
	var up_frames := mini(20, (bottom - Sim.SURFACE + 1) * 2)
	_caption = "He lights something. It is not a cigarette." if _pots == 1 else "They light something. All four of them."
	for i in WAIT:
		var due := roundi(float(steps * (i + 1)) / WAIT) - done
		var burned := smoke.burn(due)
		done += burned
		_smoke = smoke.levels()
		_peak = smoke.peak
		if i == 8 + up_frames:
			_caption = "He waits at the top."
		if i == 65 and _smoke_minutes > 10:
			_caption = "He is still there."
		var up := clampf(float(i - 7) / up_frames, 0.0, 1.0)
		var y := roundi(bottom + (RIM_Y - bottom) * up)
		_lit = Senses.visible_from_rim(_s.grid, _s.well) if y == RIM_Y else _view(_shaft(y))
		var pose := "smoke" if i < 8 else "climb" if up < 1.0 else "look"
		if not _show(pose, _shaft(y), burned * SmokeField.STEP):
			return false
		if smoke.peak >= SmokeField.COUGH:
			return _cough(smoke.route())
	return true


# 5. Gone. The smoke thins out behind him.
func _leave() -> void:
	var from := float(_s.well.x)
	var steps := WALK_OUT
	_caption = "Nothing. He leaves."
	_check = _checks.find("cut")
	if _check >= 0:
		from = _cut_bushes()
		steps = HURRY_OUT
		_check = -1
	for i in range(1, steps + 1):
		var x := from * (1.0 - float(i) / steps)
		if _field:
			_smoke = _field.thinned(_smoke)
		_lit = _view(Vector3i(roundi(x), RIM_Y, _s.well.y), YARD_LIGHT)
		if i == 15:
			_caption = "Quiet."
		_show("walk", Vector3(x, RIM_Y, _s.well.y), 0.0, -1)


## From the far bush back to the near one. What stood in them is left for the next patrol to find.
func _cut_bushes() -> float:
	const CUT := 5
	_caption = "Nothing. They cut the bushes on their way out."
	_roams = true
	var from := Vector3(_s.well.x, RIM_Y, _s.well.y)
	while not _bushes.is_empty():
		var bush: Vector2i = _bushes[-1]
		var to := Vector3(bush.x, RIM_Y, bush.y)
		var steps := maxi(6, roundi(from.distance_to(to) * 0.7))
		for i in range(1, steps + CUT + 1):
			var at := from.lerp(to, minf(1.0, float(i) / steps))
			_smoke = _field.thinned(_smoke) if _field else _smoke
			_lit = _view(Vector3i(at.round()), YARD_LIGHT)
			if i == steps + CUT - 2:
				_bushes = _bushes.slice(0, -1)
			_show("walk" if i <= steps else "cut", at, 0.0, 1 if to.x > from.x else -1)
		from = to
	_caption = "They will be back."
	return from.x


func _cough(path: Array[Vector3i]) -> bool:
	const TEXT := "You cough."
	for p in path:
		if _s.tile(p) == Sim.Tile.BOARDS:
			return _found(TEXT, "smoke", p, path, "The smoke got through your boards",
				"Boards slow smoke down. They do not stop it.")
	for p in path:
		if _s.tile(p) == Sim.Tile.PIPE:
			return _found(TEXT, "smoke", p, path, "The smoke came through your pipe",
				"Whatever carries air carries smoke. Where does the other end open?")
	var mouth := path[-1]
	for p in path:
		if not _in_shaft(p):
			mouth = p
			break
	for i in range(1, path.size()):
		if path[i].y > path[i - 1].y:
			if _pots > 1:
				return _found(TEXT, "smoke", mouth, path, "The smoke sank down to you",
					"One pot thins out on the way down. Four do not. Something has to stop it.")
			return _found(TEXT, "smoke", mouth, path, "The smoke sank down to you",
				"Every step down thins it. There were not enough of them.")
	return _found(TEXT, "smoke", mouth, path, "The smoke drifted straight in",
		"Nothing stood in its way, and it never had to sink.")


func _closest_call() -> String:
	var spare := _air_minutes - _minute
	if spare < 5.0:
		var left := roundi(spare)
		if left < 1:
			return "You were on your last breath when he left."
		return "You had about %d %s of air left." % [left, "minute" if left == 1 else "minutes"]
	if _peak >= SmokeField.COUGH * 0.6:
		return "The smoke reached you. You kept the cough in."
	var seen: Dictionary[int, bool] = {}
	if _climbs:
		for y in range(Sim.SURFACE, Senses.shaft_bottom(_s.grid, _s.well) + 1):
			for i in _view(_shaft(y)):
				seen[i] = true
	else:
		for i in Senses.visible_from_rim(_s.grid, _s.well):
			seen[i] = true
	for d in Senses.NEIGHBOURS:
		var p := _s.player + d
		if _s.inside(p) and seen.has(_s.idx(p)):
			return "His light stopped one step away from you."
	if _peak > 0.02:
		return "You could smell the smoke, but only just."
	return "He never came close."


func _shaft(y: int) -> Vector3i:
	return Vector3i(_s.well.x, y, _s.well.y)


func _in_shaft(p: Vector3i) -> bool:
	return p.x == _s.well.x and p.z == _s.well.y


func _view(eye: Vector3i, reach: int = Senses.LANTERN_RANGE) -> PackedInt32Array:
	# Above ground he never sees as far as in the shaft, so the place alone says which view this is.
	if not _views.has(eye):
		_views[eye] = Senses.visible_from(_s.grid, _s.depth, eye, reach)
	return _views[eye]


## Adds a frame. Returns false once the air is gone, which ends the search.
func _show(pose: String, at: Vector3, minutes: float = 0.0, facing: int = 1) -> bool:
	_minute += minutes
	var air := -1.0 if _vented else maxf(0.0, 1.0 - _minute / _air_minutes)
	_result.frames.append({
		"minute": _minute, "soldier": at, "pose": pose, "facing": facing,
		"lit": _lit, "smoke": _smoke, "air": air, "caption": _caption, "check": _check, "bushes": _bushes, "roams": _roams,
	})
	_caption = ""
	if _minute <= _air_minutes + 1e-6:
		return true
	return _found("You gasp. He hears it.", "air", _s.player, [], "You ran out of air",
		"The first patrol used up most of it. Open the room for a moment, and it is fresh again." if not _s.foul.is_empty()
		else "Nothing gets in, not even air. A space this small does not last." if _air_tiles <= 2
		else "He stayed longer than your air did. More room, or some way to breathe?")


## Records what gave the player away and holds the last picture still for a moment. Always false.
func _found(caption: String, kind: String, at: Vector3i, path: Array[Vector3i], title: String, hint: String) -> bool:
	_result.found = true
	_result.failed_check = _check
	_result.kind = kind
	_result.at = at
	_result.path = path
	_result.title = title
	_result.hint = hint
	for i in FOUND_BEAT:
		var frame: Dictionary = _result.frames[-1].duplicate()
		frame.pose = "found"
		frame.caption = caption if i == 0 else ""
		_result.frames.append(frame)
	return false
