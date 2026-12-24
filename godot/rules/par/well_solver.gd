class_name WellSolver
extends Solver
## Rooms off the well: dig to a tile, shut the way behind, and see to the air with more room or a pipe to a bush. Before the
## second patrol also: pull the mouth of a pipe out of the grass, or open the clay for a moment to let new air in.

const J := Place.Job
const FAR := 1 << 20
const NEAR := 3 ## With clay in front, a room further than so many tiles from what is open already gains nothing.

var _now: GameState ## After the preparations that are being looked at.
var _first: Array = [] ## The preparations still to look at, as job lists.
var _patrol: Dictionary
var _stay := 0.0
var _keys: Dictionary = {}


func _prepare() -> bool:
	if _patrol.is_empty():
		_patrol = Sim.patrol(start.night, start.visit)
		_first = _preparations()
		_todo.append({"cost": 0, "jobs": [[]]})
	if _first.is_empty():
		_sort()
		return true
	var jobs: Array = _first.pop_back()
	_now = follow(start, jobs)
	if _now:
		_stay = 1.5 + float(_patrol.smoke) + maxi(0, _now.spoil - Sim.NORMAL_HEAP)
		for order in 3:
			_look_round(jobs, order)
	return false


func _preparations() -> Array:
	var out := [[]]
	for i in start.grid.size():
		var p := Senses.pos_of(i)
		if start.grid[i] == Sim.Tile.PIPE and p.y == Sim.SURFACE and start.night >= Sim.PULL_NIGHT:
			out.append([[J.REMOVE, p]])
		if start.grid[i] == Sim.Tile.CLAY and start.in_reach(p):
			if not start.foul.is_empty():
				out.append([[J.REMOVE, p], [J.CLAY, p]])
			else:
				out.append([[J.REMOVE, p]])
	return out


## Every tile that can be dug to, and what could be done there.
func _look_round(before: Array, order: int) -> void:
	var s := _now
	var spent := start.minutes_left - s.minutes_left
	var shaft: Array[Vector3i] = []
	for y in range(Sim.SURFACE, Senses.shaft_bottom(s.grid, s.well) + 1):
		shaft.append(Vector3i(s.well.x, y, s.well.y))
	# The way back to the well, from every tile.
	var back: Dictionary[int, int] = {}
	var cost: Dictionary[int, int] = {}
	var ring: Array[PackedInt32Array] = [PackedInt32Array()]
	for p in shaft:
		back[s.idx(p)] = -1
		cost[s.idx(p)] = 0
		ring[0].append(s.idx(p))
	var sides: Array[Vector3i] = [Senses.DOWN, Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1), Senses.UP]
	if order == 1:
		sides = [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Senses.UP, Senses.DOWN]
	elif order == 2:
		sides = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Senses.UP, Senses.DOWN, Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	var c := 0
	while c < ring.size():
		var k := 0
		while k < ring[c].size():
			var i := ring[c][k]
			k += 1
			if cost[i] < c:
				continue
			for d in sides:
				var q := Senses.pos_of(i) + d
				if not s.inside(q) or q.y <= Sim.SURFACE:
					continue
				var n := s.idx(q)
				var t := s.grid[n]
				if t == Sim.Tile.PIPE or t == Sim.Tile.SKY:
					continue
				var step := 10 if t == Sim.Tile.STONE else 4 if t == Sim.Tile.DIRT else 0
				if c + step > s.minutes_left or cost.get(n, FAR) <= c + step:
					continue
				cost[n] = c + step
				back[n] = i
				while ring.size() <= c + step:
					ring.append(PackedInt32Array())
				ring[c + step].append(n)
		c += 1
	var ready := _keep_from_well(back, shaft)
	for i: int in cost:
		if back[i] >= 0:
			_choices(before, spent, i, cost[i], back, ready)


## What share of the smoke is left at every tile, along the way back to the well. 0 behind clay, -1 behind boards.
func _keep_from_well(back: Dictionary[int, int], shaft: Array[Vector3i]) -> Dictionary[int, float]:
	var keep: Dictionary[int, float] = {}
	var share := 1.0
	for k in range(shaft.size() - 1, -1, -1):
		keep[_now.idx(shaft[k])] = share
	for i: int in back:
		if back[i] < 0:
			continue
		var way := PackedInt32Array()
		var at := i
		while not keep.has(at):
			way.append(at)
			at = back[at]
		for k in range(way.size() - 1, -1, -1):
			var from := back[way[k]]
			var v := keep[from]
			var t := _now.grid[way[k]]
			if t == Sim.Tile.CLAY:
				v = 0.0
			elif t == Sim.Tile.BOARDS and v > 0.0:
				v = -1.0
			elif v > 0.0:
				var d := Senses.pos_of(way[k]) - Senses.pos_of(from)
				v *= SmokeField.KEEP_DOWN if d.y > 0 else SmokeField.KEEP_UP if d.y < 0 else SmokeField.KEEP_SIDE
			keep[way[k]] = v
	return keep


func _choices(before: Array, spent: float, goal: int, digs: int, back: Dictionary[int, int], keep: Dictionary[int, float]) -> void:
	var s := _now
	if s.grid[goal] == Sim.Tile.BOARDS or s.grid[goal] == Sim.Tile.CLAY:
		return
	var way := PackedInt32Array([goal])
	while back[way[-1]] >= 0:
		way.append(back[way[-1]])
	way.resize(way.size() - 1) # Without the well itself.
	var key := hash([before, way])
	if _keys.has(key):
		return
	_keys[key] = true
	var fresh := 0
	var boards := -1
	var clay := false
	for i in way:
		if s.grid[i] == Sim.Tile.DIRT or s.grid[i] == Sim.Tile.STONE:
			fresh += 1
		elif s.grid[i] == Sim.Tile.BOARDS and boards < 0:
			boards = i
		clay = clay or s.grid[i] == Sim.Tile.CLAY
	var base := {"before": before, "way": way, "shut": -1, "with": -1, "swap": false, "air": 0, "vent": false}
	var price := spent + digs
	var smoke: int = _patrol.smoke
	var thick := minf(1.0, SmokeField.POT_START + SmokeField.POT_PER_MINUTE * smoke) * float(_patrol.get("pots", 1))
	if clay:
		if fresh <= NEAR:
			_with_air(base, price)
		return
	if smoke == 0 or keep[goal] < 0.0 or keep[goal] * thick < SmokeField.COUGH * 1.1:
		_offer(base, price)
	if way.size() < 2 or fresh > NEAR:
		return
	for k in range(1, mini(way.size(), 4)):
		var there := s.grid[way[k]]
		if there == Sim.Tile.BOARDS:
			if smoke > 0:
				var c := base.duplicate()
				c.merge({"shut": way[k], "with": J.CLAY, "swap": true}, true)
				_with_air(c, price + Sim.COST_REMOVE + Sim.COST_CLAY)
			continue
		if smoke < 10:
			var c := base.duplicate()
			c.merge({"shut": way[k], "with": J.BOARDS}, true)
			_offer(c, price + Sim.COST_BOARDS)
		if smoke > 0:
			var c := base.duplicate()
			c.merge({"shut": way[k], "with": J.CLAY}, true)
			_with_air(c, price + Sim.COST_CLAY)


## Behind clay the air has to last: as it is, with more room, or with a pipe.
func _with_air(c: Dictionary, price: float) -> void:
	for more in range(0, 9):
		var with := c.duplicate()
		with.air = more
		_offer(with, price + more * Sim.COST_DIG)
	if _patrol.smoke > 10 and not _now.bushes.is_empty():
		var with := c.duplicate()
		with.vent = true
		_offer(with, price + 12)


func _offer(c: Dictionary, price: float) -> void:
	if price <= start.minutes_left:
		c.cost = ceili(price)
		_todo.append(c)


func _expand(c: Dictionary) -> Array[Array]:
	if c.has("jobs"):
		var none: Array[Array] = []
		none.assign(c.jobs)
		return none
	var s := follow(start, c.before)
	var jobs: Array = c.before.duplicate()
	var way: PackedInt32Array = c.way
	for k in range(way.size() - 1, -1, -1):
		if s.grid[way[k]] == Sim.Tile.DIRT or s.grid[way[k]] == Sim.Tile.STONE:
			jobs.append([J.DIG, Senses.pos_of(way[k])])
	var seat := Senses.pos_of(way[0])
	s = follow(start, jobs)
	if s == null:
		return []
	if s.player != seat:
		jobs.append([J.MOVE, seat])
	if c.shut >= 0:
		if c.swap:
			jobs.append([J.REMOVE, Senses.pos_of(c.shut)])
		jobs.append([c.with, Senses.pos_of(c.shut)])
	s = follow(start, jobs)
	if s == null or _in_sight(s):
		return []
	for k in int(c.air):
		var at := _roomier(s)
		if at.x < 0:
			return []
		jobs.append([J.DIG, at])
		s = place.apply(s, J.DIG, at)
		if s == null:
			return []
	if c.vent:
		var pipe := _pipe(s)
		if pipe.is_empty():
			return []
		for p in pipe:
			jobs.append([J.PIPE, p])
		s = follow(start, jobs)
		if s == null:
			return []
	var air := Sim.air_info(s)
	if not air.vented and air.minutes < _stay - 1.0:
		return []
	return [jobs]


func _in_sight(s: GameState) -> bool:
	if not _patrol.climbs:
		return Senses.visible_from_rim(s.grid, s.well).has(s.idx(s.player))
	for y in range(Senses.shaft_bottom(s.grid, s.well), Sim.SURFACE - 1, -1):
		var line: Array[Vector3i] = []
		if Senses.sight_line(s.grid, s.depth, Vector3i(s.well.x, y, s.well.y), s.player, line):
			return true
	return false


## The space the player is in, and whether something that is not in it would be opened up from this tile.
static func _touches_other(s: GameState, p: Vector3i, room: Dictionary) -> bool:
	for d in Senses.NEIGHBOURS:
		var q := p + d
		if s.inside(q) and Senses.carries(s.tile(q)) and not room.has(s.idx(q)):
			return true
	return false


static func _room(s: GameState) -> Dictionary:
	var room := {}
	for i in Senses.space_at(s, s.idx(s.player)).open:
		room[i] = true
	return room


## The next tile of dirt to dig for air: beside the room, and beside nothing else.
func _roomier(s: GameState) -> Vector3i:
	var room := _room(s)
	for i: int in room:
		for d in Senses.NEIGHBOURS:
			var q := Senses.pos_of(i) + d
			if s.inside(q) and q.y > Sim.SURFACE and s.tile(q) == Sim.Tile.DIRT and not _touches_other(s, q, room):
				return q
	return Vector3i(-1, 0, 0)


## The cheapest pipe from the room to a bush that touches no other space on its way.
func _pipe(s: GameState) -> Array[Vector3i]:
	var room := _room(s)
	var cost: Dictionary[int, int] = {}
	var from: Dictionary[int, int] = {}
	var ring: Array[PackedInt32Array] = [PackedInt32Array()]
	for i: int in room:
		cost[i] = 0
		from[i] = -1
		ring[0].append(i)
	var c := 0
	while c < ring.size() and c <= s.minutes_left:
		var k := 0
		while k < ring[c].size():
			var i := ring[c][k]
			k += 1
			if cost[i] < c:
				continue
			var p := Senses.pos_of(i)
			if p.y == Sim.SURFACE:
				var out: Array[Vector3i] = []
				while from[i] >= 0:
					out.append(Senses.pos_of(i))
					i = from[i]
				out.reverse()
				return out
			for d in Senses.NEIGHBOURS:
				var q := p + d
				if not s.inside(q) or q.y < Sim.SURFACE or (q.y == Sim.SURFACE and not s.bushes.has(Vector2i(q.x, q.z))):
					continue
				var n := s.idx(q)
				var t := s.grid[n]
				if t != Sim.Tile.DIRT and t != Sim.Tile.STONE:
					continue
				var step := Sim.COST_PIPE_STONE if t == Sim.Tile.STONE else Sim.COST_PIPE
				if cost.get(n, FAR) <= c + step or _touches_other(s, q, room):
					continue
				cost[n] = c + step
				from[n] = i
				while ring.size() <= c + step:
					ring.append(PackedInt32Array())
				ring[c + step].append(n)
		c += 1
	return []
