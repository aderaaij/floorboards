class_name BarrelSolver
extends Solver
## Rooms in the barrel: a block, or a block with a narrower or wider one on top, closed in by walls and bailed dry.
## With a hose up to the lid when the air is short, and one for the tap when the room is in its way.

const J := Place.Job

var _bottom := 11
var _stay := 0
var _now: BarrelState


func _prepare() -> bool:
	if _now == null:
		_now = start as BarrelState
		for c in place.night_info(start.night, start.visit).checks:
			_stay += int(c.minutes)
		_todo.append({"cost": 0, "jobs": []})
	for wide in range(2, 6):
		for x in range(0, _now.width - wide + 1):
			for tall in range(1, 5):
				for top_wide in range(1, 6):
					for top_tall in range(0 if tall > 1 else 1, 6):
						if top_tall == 0 and top_wide > 1:
							continue
						for right: bool in [false, true]:
							if right and (top_wide == wide or top_tall == 0):
								continue
							_consider(x, wide, tall, x + wide - top_wide if right else x, top_wide, top_tall)
	_bottom -= 1
	if _bottom < 3:
		_sort()
		return true
	return false


func _consider(x: int, wide: int, tall: int, top_x: int, top_wide: int, top_tall: int) -> void:
	var room: Dictionary[int, bool] = {}
	for y in range(_bottom - tall - top_tall + 1, _bottom + 1):
		var low := y > _bottom - tall
		for k in range(x if low else top_x, x + wide if low else top_x + top_wide):
			var p := Vector3i(k, y, 0)
			if not _now.inside(p) or (y == 0 and _now.hatch.has(k)):
				return
			if _now.tile(p) != BarrelState.Tile.STAVE:
				room[_now.idx(p)] = true
	if room.size() < 4 or room.size() > 16:
		return
	var walls: Array[int] = []
	var inner: Array[int] = []
	var ring: Dictionary[int, bool] = {}
	var wet := 0.0
	for i in room:
		if _now.grid[i] == BarrelState.Tile.WALL:
			inner.append(i)
		wet += _now.wine[i]
		for d in BarrelSenses.SIDES:
			var q := _now.pos(i) + d
			if not _now.inside(q) or _now.tile(q) == BarrelState.Tile.STAVE or room.has(_now.idx(q)) or ring.has(_now.idx(q)):
				continue
			if q.y == 0 and _now.hatch.has(q.x):
				return
			ring[_now.idx(q)] = true
			if _now.tile(q) == BarrelState.Tile.OPEN:
				walls.append(_now.idx(q))
	var roof := (_bottom - tall - top_tall) * _now.width
	var left: Array[int] = [] # Old walls that stand higher than the new roof, the topmost first.
	for i in roof:
		if _now.grid[i] == BarrelState.Tile.WALL and not ring.has(i) and not room.has(i):
			left.append(i)
	var cost := walls.size() * 3 + inner.size() * 2 + ceili(wet / 4.0) * 4
	var tap := _now.idx(_now.tap)
	var drain: Array[int] = [] # Hose from the tap to the wine outside.
	if room.has(tap) or ring.has(tap):
		var p := _now.tap
		while room.has(_now.idx(p)) or ring.has(_now.idx(p)):
			drain.append(_now.idx(p))
			p.x -= 1
			if p.x < 0:
				return
		drain.append(_now.idx(p))
	var pours: bool = place.night_info(start.night, start.visit).checks.any(func(c: Dictionary) -> bool: return c.kind == "pour")
	if pours:
		for i in drain:
			cost += 1 - _now.hoses[i]
	else:
		drain.clear()
	var airy := room.size() * BarrelPlace.AIR_PER_TILE >= _stay
	for vent in range(-1, _now.width):
		var pipe: Array[int] = []
		if vent < 0:
			if not airy and not _now.hoses.has(1):
				continue
		else:
			if airy or _now.hatch.has(vent):
				continue
			var y := 1 if vent == 0 or vent == _now.width - 1 else 0
			while y < _now.height and not room.has(y * _now.width + vent):
				pipe.append(y * _now.width + vent)
				y += 1
			if y >= _now.height:
				continue
			pipe.append(y * _now.width + vent)
			if vent == 0:
				pipe.push_front(1)
				pipe.insert(1, _now.width + 1)
			elif vent == _now.width - 1:
				pipe.push_front(vent - 1)
				pipe.insert(1, _now.width + vent - 1)
		var more := 0
		for i in pipe:
			more += 1 - _now.hoses[i]
		if cost + more > start.minutes_left:
			continue
		var c := {"cost": cost + more, "room": room.keys(), "walls": walls, "inner": inner, "left": left, "hose": drain + pipe, "tidy": 0}
		_todo.append(c)
		if not left.is_empty() and cost + more + left.size() * 2 <= start.minutes_left:
			for how: int in ([1, 2, 5] if left.size() > 1 else [1, 2]):
				var t := c.duplicate()
				t.tidy = how
				t.cost += left.size() * 2
				_todo.append(t)
		if _now.hoses.has(1) and pipe.is_empty() and cost + more + 2 <= start.minutes_left:
			for how: int in [3, 4]:
				var t := c.duplicate()
				t.tidy = how
				t.cost += 2 + (left.size() * 2 if how == 4 else 0)
				_todo.append(t)


func _expand(c: Dictionary) -> Array[Array]:
	if c.has("jobs"):
		return [c.jobs]
	var at := func(i: int) -> Vector3i: return _now.pos(i)
	var jobs := []
	if not _now.at_hatch():
		jobs.append([J.MOVE, Vector3i(_now.hatch[1], 0, 0)])
	var old: Array = c.left.map(func(i: int) -> Array: return [J.REMOVE, at.call(i)])
	var lines := _now.hose_lines()
	if c.tidy >= 3:
		for line in lines:
			jobs.append([J.REMOVE, at.call(line[0])])
	if c.tidy == 1 or c.tidy == 4: # Opened first, so that new air gets in.
		jobs.append_array(old)
		jobs.append_array(c.inner.map(func(i: int) -> Array: return [J.REMOVE, at.call(i)]))
	elif c.tidy == 5: # Only the top one.
		jobs.append(old.pop_front())
	var walls: Array = c.walls.duplicate()
	walls.sort()
	walls.reverse() # From the bottom up, so that what is pushed out can get away.
	for i: int in walls:
		jobs.append([J.WALL, at.call(i)])
	if c.tidy != 1 and c.tidy != 4:
		for i: int in c.inner:
			jobs.append([J.REMOVE, at.call(i)])
	for i: int in c.hose:
		if _now.hoses[i] == 0 or c.tidy >= 3:
			jobs.append([J.HOSE, at.call(i)])
	if c.tidy == 2 or c.tidy == 5:
		jobs.append_array(old)
	return [_dry(jobs, c.room)]


## Bails the room, however often it takes, and sits down in it.
func _dry(jobs: Array, room: Array) -> Array:
	var s := follow(_now, jobs) as BarrelState
	if s == null:
		return [[J.WALL, Vector3i(-1, -1, 0)]]
	for turn in 5:
		var wet := -1
		for i: int in room:
			if s.units(i) > BarrelState.DAMP and i > wet:
				wet = i
		if wet < 0:
			break
		jobs.append([J.BAIL, _now.pos(wet)])
		s = place.apply(s, J.BAIL, _now.pos(wet)) as BarrelState
		if s == null:
			return jobs
	var low := room.duplicate()
	low.sort()
	low.reverse()
	for i: int in low:
		if s.at_hatch() and place.check(s, J.MOVE, _now.pos(i)).ok:
			jobs.append([J.MOVE, _now.pos(i)])
			break
	return jobs
