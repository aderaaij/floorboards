class_name Film
extends RefCounted
## Reads a search before it is shown, the way a director reads a script: where each check begins, where it comes closest,
## and where it ends. Every near miss is worked out from the frames and the rules, so nothing is said that did not happen.

const MOST := 0.26 ## The slow moments may make a search this much longer, and never more.
const ARRIVING := 0.7 ## What the lantern's arrival already took of that, in seconds.
const NEAR_LIGHT := "His light stopped one step away from you."
const LEAD := 16.0 ## Frames in which the camera closes in before the moment.
const TAIL := 9.0
const WAIT := [0.04, 0.08, 0.12, 0.14, 0.12] ## How a pause is spread over the frames before a moment. The rest of it is a full stop.

var starts: Array[int] = [] ## For each check the frame it begins with, or -1 when he never got to it.
var leaves := -1 ## The frame in which he gives up.
var caught := -1 ## The first frame in which he has found something.
## {frame, line, near: 0 is a hair, at: where the threat came to rest, slow: worth stopping for}
var misses: Array[Dictionary] = []

var _frames: Array[Dictionary]
var _result: SearchResult
var _state: GameState
var _checks: Array = []
var _slow := PackedFloat32Array() ## For each frame, the part of its normal speed.
var _stops: Dictionary[int, float] = {} ## Frames where everything holds its breath, and for how many seconds.


## tempo: how fast the view itself runs the film at a frame.
func _init(place: Place, state: GameState, result: SearchResult, tempo: Callable) -> void:
	_frames = result.frames
	_result = result
	_state = state
	_checks = place.night_info(state.night, state.visit).get("checks", [])
	_find_checks()
	match place.id():
		"well":
			_read_well()
		"barrel":
			_read_barrel()
		"haystack":
			_read_haystack()
		"horse":
			_read_horse()
	_read_air()
	_choose()
	_time(tempo)


# --- The order of things -----------------------------------------------------------------------------------------

func _find_checks() -> void:
	for i in _frames.size():
		if caught < 0 and _frames[i].pose == "found":
			caught = i
		if leaves < 0 and _is_leaving(_frames[i].caption):
			leaves = i
	var from := 0
	for n in _checks.size():
		var at := -1
		for i in range(from, _frames.size()):
			if i == caught:
				break
			if _frames[i].check == n or (_frames[i].check < 0 and _shows(_frames[i], _checks[n].kind)):
				at = i
				break
		starts.append(at)
		if at >= 0:
			from = at + 1


## What is said when there is nothing more to be afraid of. In the horse they sleep, or go in to eat.
static func _is_leaving(caption: String) -> bool:
	return caption.begins_with("Nothing. ") or caption == "All asleep." or caption.begins_with("They go in to eat.")


## The well only counts its checks on the last night. On the others the pose tells which one it is.
static func _shows(f: Dictionary, kind: String) -> bool:
	return f.has("roams") and f.pose == kind


## The check he is at in this frame, or -1.
func check_at(i: int) -> int:
	if _frames[i].check >= 0:
		return _frames[i].check
	if leaves >= 0 and i >= leaves:
		return -1
	var at := -1
	for n in starts.size():
		if starts[n] >= 0 and starts[n] <= i and not _frames[starts[n]].check >= 0:
			at = n
	return at


## The check that found the player, or -1 when it was none of them.
func failed() -> int:
	return check_at(caught) if caught >= 0 else -1


# --- Near misses -------------------------------------------------------------------------------------------------

func _miss(frame: int, near: float, line: String, at: Vector3, slow := true) -> void:
	for m in misses: # a line is said once, where it is most true
		if m.line == line:
			if near < m.near:
				m.near = near
				m.frame = frame
				m.at = at
			return
	misses.append({"frame": frame, "near": near, "line": line, "at": at, "slow": slow})


func _read_well() -> void:
	var me := _state.idx(_state.player)
	var beside: Array[Vector3i] = []
	for d in Senses.NEIGHBOURS:
		if _state.inside(_state.player + d):
			beside.append(_state.player + d)
	var closest := INF
	var light := -1
	var edge := Vector3i.ZERO
	var peak := 0.0
	var smoke := -1
	for i in _frames.size():
		var f := _frames[i]
		if i == caught:
			break
		if not (f.smoke as PackedFloat32Array).is_empty() and f.smoke[me] > peak + 0.001 and (leaves < 0 or i < leaves):
			peak = f.smoke[me]
			smoke = i
		if (f.pose == "look" or f.pose == "climb") and not (f.lit as PackedInt32Array).has(me):
			var far := (f.soldier as Vector3).distance_to(Vector3(_state.player))
			if far < closest - 0.01:
				for p in beside:
					if (f.lit as PackedInt32Array).has(_state.idx(p)):
						closest = far
						light = i
						edge = p
						break
	if light >= 0:
		if _frames[light].pose == "look": # give him time to hold the lantern up
			for k in 6:
				if light + 1 < _frames.size() and _frames[light + 1].pose == "look" and light + 1 != caught:
					light += 1
		_miss(light, 0.25, NEAR_LIGHT, MeshKit.at(edge))
	if peak >= SmokeField.COUGH * 0.6 and caught < 0:
		_miss(smoke, 1.0 - peak / SmokeField.COUGH, "A little thicker and you would have coughed.", MeshKit.at(_state.player) + Vector3(0, 0.2, 0))
	for i in _frames.size():
		var f := _frames[i]
		if i == caught:
			break
		var p: Vector3 = f.soldier
		if not f.pose in ["walk", "yard"] or p.y > Sim.SURFACE - 0.9 or (leaves >= 0 and i >= leaves):
			continue
		for b: Vector2i in f.bushes:
			if absf(p.x - b.x) < 0.5 and _state.tile(Vector3i(b.x, Sim.SURFACE, b.y)) == Sim.Tile.PIPE:
				_miss(i, 0.3, "Your pipe is in the bush he just passed.", Vector3(b.x + 0.5, 0.4, -b.y - 0.5))


func _read_barrel() -> void:
	var b := _state as BarrelState
	var i := 0
	while i < _frames.size() and i != caught:
		var f := _frames[i]
		if f.pose == "poke" and not (f.rod as Dictionary).is_empty():
			var x: int = f.rod.column
			var deepest := i
			while i < _frames.size() and i != caught and _frames[i].rod.get("column", -1) == x:
				if _frames[i].rod.depth > _frames[deepest].rod.depth + 0.001:
					deepest = i
				i += 1
			if i != caught:
				_read_rod(b, x, deepest)
			continue
		if f.pose == "lean" and (i + 1 >= _frames.size() or _frames[i + 1].pose != "lean"):
			_read_look(b, i - 6)
		if f.pose == "pour" and _result.closest.begins_with("The tap had") and _frames[mini(i + 1, _frames.size() - 1)].pose != "pour":
			_miss(i - 1, 0.35, "The tap had almost nothing left to give.", BarrelView.AT_TAP + Vector3(-1.0, 1.0, 0))
		i += 1


func _read_rod(b: BarrelState, x: int, frame: int) -> void:
	var stop := roundi(_frames[frame].rod.depth)
	var tip := Vector3(x + 0.5, BarrelBody.TOP - stop, -0.9)
	var under := Vector3i(x, stop, 0)
	if b.inside(under) and b.tile(under) == BarrelState.Tile.WALL:
		_miss(frame, 0.1, "One more push and it would have knocked on your roof.", tip)
		return
	for side: int in [-1, 1]:
		for y in mini(stop, b.height):
			var p := Vector3i(x + side, y, 0)
			if b.inside(p) and b.tile(p) == BarrelState.Tile.WALL:
				_miss(frame, 0.5, "It slid down right beside your wall.", tip)
				return


## How much wine there was over what he should not see.
func _read_look(b: BarrelState, frame: int) -> void:
	var wine: PackedFloat32Array = _frames[frame].wine
	var least := 0.5
	for i in (_frames[frame].lit as PackedInt32Array):
		var cover := wine[i]
		if cover * BarrelState.UNIT <= BarrelState.DAMP or cover > least:
			continue
		var under := b.pos(i) + Vector3i(0, 1, 0)
		if b.hoses[i]:
			least = cover
			_miss(frame, cover, "Only a little wine covered your hose.", MeshKit.at(b.pos(i)))
		elif b.inside(under) and b.tile(under) == BarrelState.Tile.WALL:
			least = cover
			_miss(frame, cover, "The wine only just covered your wall.", MeshKit.at(under))


func _read_haystack() -> void:
	var s := _state as HaystackState
	var i := 0
	while i < _frames.size() and i != caught:
		var f := _frames[i]
		if (f.fork as Dictionary).is_empty():
			i += 1
			continue
		var deepest := i
		while i < _frames.size() and i != caught and _frames[i].fork.get("from") == f.fork.from and _frames[i].fork.get("dir") == f.fork.dir:
			if _frames[i].fork.depth > _frames[deepest].fork.depth:
				deepest = i
			i += 1
		if i != caught and f.check >= 0:
			_read_fork(s, deepest)
	for n in _checks.size():
		if starts[n] < 0:
			continue
		match String(_checks[n].kind):
			"dog":
				_read_dog(s, n)
			"cart":
				if _result.closest.begins_with("When the cart left"):
					for k in range(starts[n], _frames.size()):
						if _frames[k].caption == "The cart is full.":
							_miss(k - 2, 0.3, "There is not much hay left beside you.", MeshKit.at(s.player))


func _read_fork(s: HaystackState, frame: int) -> void:
	var f := _frames[frame]
	var then := s.copy() as HaystackState
	then.grid = f.hay
	then.loose = f.loose
	var from: Vector3i = f.fork.from
	var dir: Vector3i = f.fork.dir
	var t := HaystackSenses.thrust(then, from, dir, int(_checks[f.check].reach))
	var tip := HayMarks.mouth(from, dir) + HayMarks.way(dir) * float(f.fork.depth) + Vector3(0, 0, -0.3)
	if t.near == 1:
		_miss(frame, 0.05, "One hand further and he would have touched you.", tip)
	elif t.near == 2:
		_miss(frame, 0.2, "Two hands further and he would have touched you.", tip)
	elif t.near < 0:
		for k in int(t.length):
			for p in s.seat:
				var by: Vector3i = p - from - dir * k
				if absi(by.x) + absi(by.y) == 1:
					_miss(frame, 0.15, "The fork went in right beside you.", tip)
					return


## The rules say how strong the scent is at the foot of the stack, and how weak a scent the dog still minds.
func _read_dog(s: HaystackState, n: int) -> void:
	var checks: Array[Dictionary] = []
	checks.assign(_checks)
	var smell := HaystackSearch.new(s, checks).scent(n)
	for i in range(starts[n], _frames.size()):
		var f := _frames[i]
		if i == caught or f.check != n:
			return
		if f.dog == null or f.pose != "look":
			continue
		var side := "left" if f.facing > 0 else "right"
		var spare: float = smell[side] - smell.strength
		if spare > 0.0 and spare <= 2.0:
			_miss(mini(i + 3, _frames.size() - 1), 0.1 + spare * 0.2, "Your scent ran out just short of the dog's nose.", MeshKit.at(Vector3i((f.dog as Vector3).round())))
			

## Check by check, on the horse as it was when each of them began. All places are in the horse, wherever it is by then.
func _read_horse() -> void:
	for n in _checks.size():
		var first: int = starts[n]
		if first < 0 or (caught >= 0 and check_at(caught) == n):
			continue
		var c: Dictionary = _checks[n]
		var last := first
		while last + 1 < _frames.size() and _frames[last + 1].check == n:
			last += 1
		var s := _horse_in(_frames[first])
		var me := s.seat[0]
		match String(c.kind):
			"hill":
				_read_hill(s, c, first, last)
			"rut", "rider":
				var lean := HorseRide.lean(s) + (HorseRide.rider(c.column) if c.kind == "rider" else 0)
				if absi(lean) == int(c.limit): # the wheel that everything rests on
					_miss((first + last) / 2, 0.1, "One more to the %s, and it would have gone over." % ("front" if lean > 0 else "tail"),
						Vector3(HorseBody.FRONT if lean > 0 else HorseBody.REAR, -2.6, -0.5))
			"gate", "tail":
				var dir := Vector3i(0, 1, 0) if c.kind == "gate" else Vector3i(1, 0, 0)
				for i in range(first, last + 1):
					if _frames[i].pose != "look":
						continue
					var open_ := _horse_in(_frames[i])
					var seen: PackedInt32Array = _frames[i].lit
					for p in open_.seat:
						var q := p - dir
						if open_.tile(q) == HorseState.Tile.STRAW and (seen.has(open_.idx(q - dir)) or open_.tile(q - dir) == HorseState.Tile.HULL):
							_miss(mini(i + 6, last), 0.1, "They looked straight at the straw you were behind.", MeshKit.at(q))
					break
			"light":
				for i in range(first, last + 1):
					for p in s.seat:
						var under := p + Vector3i(0, 1, 0)
						if _frames[i].pose == "light" and absf(_frames[i].soldier.x - p.x) < 0.1 and s.tile(under) == HorseState.Tile.STRAW \
								and (under.y == HorsePlace.FLOOR or (_frames[i].lit as PackedInt32Array).has(s.idx(under + Vector3i(0, 1, 0)))):
							_miss(i, 0.4, "There was one layer of straw between you and the lantern.", MeshKit.at(under))
			"knock":
				for i in range(first, last + 1):
					for p in s.seat:
						if absi(p.y - int(c.row)) == 1 and _frames[i].knock == p.x:
							_miss(i, 0.3, "He knocked right beside you, and thought of something else.", MeshKit.at(Vector3i(p.x, c.row, 0)))
			"spear":
				for i in range(first, last + 1):
					if not (_frames[i].spear as Dictionary).is_empty() and _frames[i].spear.stuck:
						_read_spear(s, c, i)
						break
			"out":
				if _result.closest.begins_with("You ate"):
					for i in range(first, last + 1):
						if _frames[i].escape > 0.12:
							_miss(i, 0.6, _result.closest, MeshKit.at(me), false)
							break


func _horse_in(f: Dictionary) -> HorseState:
	var s := _state.copy() as HorseState
	s.grid = f.grid
	s.seat.assign(f.seat)
	s.player = s.seat[0]
	s.head = f.head
	s.tail = f.tail
	return s


func _read_hill(s: HorseState, c: Dictionary, first: int, last: int) -> void:
	var was := s.seat[0]
	var ids := PackedInt32Array()
	ids.resize(s.grid.size())
	var t := HorseRide.tilt(s, c.dir, ids, false)
	var rest := first # the frame in which everything has come to lie
	for i in range(first + 1, last + 1):
		if _frames[i].ids != _frames[i - 1].ids or _frames[i].seat != _frames[i - 1].seat:
			rest = i
	if rest == first:
		return
	if int(t.near) > 0:
		_miss(rest, 0.35, "Something slid one tile, just too short to hear.", MeshKit.at(s.seat[0]), false)
	elif was != s.seat[0]:
		_miss(rest, 0.5, "You slid through the whole horse, and the straw said nothing." if absi(was.x - s.seat[0].x) >= 6 else "You slid, and the straw said nothing.", MeshKit.at(s.seat[0]))


func _read_spear(s: HorseState, c: Dictionary, frame: int) -> void:
	var t := HorseRide.throw_spear(s, c.from, c.dir, c.reach)
	var path: Array[Vector3i] = t.path
	var next: Vector3i = (c.from as Vector3i) + (c.dir as Vector3i) * path.size()
	if t.wood and s.seat.has(next + (c.dir as Vector3i)):
		_miss(frame, 0.02, "The spear stopped %s right in front of you." % ("at the stone" if s.tile(next) == HorseState.Tile.STONE else "in the brace"), MeshKit.at(next))
		return
	for k in range(path.size() - 1, -1, -1):
		for q in s.seat:
			if absi(q.x - path[k].x) + absi(q.y - path[k].y) == 1:
				_miss(frame, 0.05, "The spear went by so close that you could have held it.", MeshKit.at(path[k]))
				return


func _read_air() -> void:
	if leaves > 0 and (_result.closest.begins_with("You were on your last") or _result.closest.begins_with("You had about")):
		_miss(leaves + 3, 0.2, _result.closest, MeshKit.at(_state.player), false)


## The nearest few, and never two on top of each other.
func _choose() -> void:
	misses.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.near < b.near)
	var out: Array[Dictionary] = []
	for m in misses:
		var room := out.size() < 3 and (caught < 0 or caught - int(m.frame) > 8)
		for o in out:
			room = room and absi(o.frame - m.frame) > (12 if m.slow and o.slow else 2)
		if room:
			out.append(m)
	misses = out


# --- Time --------------------------------------------------------------------------------------------------------

func _time(tempo: Callable) -> void:
	_slow.resize(_frames.size())
	_slow.fill(1.0)
	var length := PackedFloat32Array()
	var all := 0.0
	for i in _frames.size():
		length.append(0.1 / maxf(0.05, tempo.call(float(i))))
		all += length[i]
	var spare := all * MOST - ARRIVING
	if caught >= 0:
		spare = _pause(caught, minf(1.2, spare * 0.7), spare, length)
	for m in misses:
		if m.slow:
			spare = _pause(m.frame, minf(1.9, spare * 0.7), spare, length)


## Spends some seconds around a frame. Returns what is left to spend.
func _pause(at: int, seconds: float, spare: float, length: PackedFloat32Array) -> float:
	if seconds < 0.15:
		return spare
	var left := seconds
	for k in WAIT.size():
		var i := at - WAIT.size() + k
		if i >= 0:
			var now := length[i] / _slow[i]
			_slow[i] = length[i] / (now + seconds * WAIT[k])
			left -= seconds * WAIT[k]
	_stops[at] = left
	return spare - seconds


## The first full stop after one moment and up to another, or -1.
func stop_between(from: float, to: float) -> int:
	for i in range(int(from) + 1, int(to) + 1):
		if _stops.has(i):
			return i
	return -1


func stop_for(frame: int) -> float:
	return _stops.get(frame, 0.0)


## The part of normal speed at which the film runs here.
func pace(playhead: float) -> float:
	return _slow[clampi(int(playhead), 0, _slow.size() - 1)]


## The player has seen enough of this moment.
func let_go(playhead: float) -> bool:
	var i := int(playhead)
	if pace(playhead) > 0.85:
		return false
	while i < _slow.size() and _slow[i] < 1.0:
		_slow[i] = 1.0
		i += 1
	_stops.erase(i)
	return true


## The near miss that the camera should be on, or an empty one, with "by": how much of the picture is its own, 0 to 1.
func moment(playhead: float) -> Dictionary:
	var best := {}
	var most := 0.02
	for m in misses:
		if not m.slow:
			continue
		var by := smoothstep(m.frame - LEAD, m.frame - 4.0, playhead) * (1.0 - smoothstep(m.frame + 2.5, m.frame + TAIL, playhead))
		if by > most:
			most = by
			best = m
	if best.is_empty():
		return best
	best["by"] = most
	return best


## What to say of the frames from (not with) one to (and with) another, or nothing.
func line_between(from: int, to: int) -> String:
	for m in misses:
		if m.frame > from and m.frame <= to:
			return m.line
	return ""


## The caption that stands at this frame.
func caption_at(i: int) -> String:
	while i > 0 and _frames[i].caption == "":
		i -= 1
	return _frames[i].caption
