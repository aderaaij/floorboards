class_name SmokeField
extends RefCounted
## Smoke from a pot at the bottom of the well. Only the tiles it can ever reach are simulated, with their neighbours
## and losses worked out once at the start.

const COUGH := 0.3 ## Smoke this strong on the player's tile makes them cough.
const STEP := 0.02 ## Minutes in one step.

# The share of its strength that smoke keeps per tile it moves.
const KEEP_UP := 1.0
const KEEP_SIDE := 0.97
const KEEP_DOWN := 0.8
const KEEP_SKY := 0.65
# How fast a tile fills, per minute. Boards only buy time.
const FILL_OPEN := 8.0
const FILL_BOARDS := 0.5
# The longer the pot burns, the thicker the smoke.
const POT_START := 0.35
const POT_PER_MINUTE := 0.05
const SKY_TOP := 2 ## Above this row it is gone.

const SETTLED := 1e-9

var peak: float = 0.0 ## The strongest smoke so far on the player's tile.
var _size: int = 0
var _tiles: PackedInt32Array = PackedInt32Array() # Grid index of each simulated tile. The pot is number 0.
var _level: PackedFloat64Array = PackedFloat64Array()
var _from: PackedInt32Array = PackedInt32Array()
var _fill: PackedFloat64Array = PackedFloat64Array()
# The sources of tile k are entries _first[k] up to _first[k + 1].
var _first: PackedInt32Array = PackedInt32Array()
var _source: PackedInt32Array = PackedInt32Array()
var _keep: PackedFloat64Array = PackedFloat64Array()
var _watch: int = -1 # The player's tile, or -1 when no smoke can get there.
var _burned: float = 0.0
var _settled: bool = false
var _pots: int = 1


func _init(s: GameState, pot: Vector3i, pots: int = 1) -> void:
	_pots = pots
	_size = s.grid.size()
	var number: Dictionary[int, int] = {}
	number[s.idx(pot)] = 0
	_tiles.append(s.idx(pot))
	var at := 0
	while at < _tiles.size():
		var p := Senses.pos_of(_tiles[at])
		at += 1
		if p.y < Sim.SURFACE: # It only drifts up from here, and thins out.
			if p.y > SKY_TOP:
				_add(s, p + Senses.UP, number)
			continue
		for d in Senses.NEIGHBOURS:
			var q := p + d
			if s.inside(q) and (q.y < Sim.SURFACE or Senses.carries(s.tile(q))):
				_add(s, q, number)
	for k in _tiles.size():
		var p := Senses.pos_of(_tiles[k])
		var sky := p.y < Sim.SURFACE
		_first.append(_source.size())
		_fill.append((FILL_BOARDS if s.tile(p) == Sim.Tile.BOARDS else FILL_OPEN) * STEP)
		for d in Senses.NEIGHBOURS:
			var q := p + d
			if not s.inside(q) or not number.has(s.idx(q)):
				continue
			if sky and d != Senses.DOWN or not sky and q.y < Sim.SURFACE:
				continue
			_source.append(number[s.idx(q)])
			_keep.append(KEEP_SKY if sky else KEEP_UP if d == Senses.DOWN else KEEP_DOWN if d == Senses.UP else KEEP_SIDE)
	_first.append(_source.size())
	_level.resize(_tiles.size())
	_level[0] = _pot_strength(0.0)
	_from.resize(_tiles.size())
	_from.fill(-1)
	_watch = number.get(s.idx(s.player), -1)


func _add(s: GameState, p: Vector3i, number: Dictionary[int, int]) -> void:
	var i := s.idx(p)
	if not number.has(i):
		number[i] = _tiles.size()
		_tiles.append(i)


func _pot_strength(minutes: float) -> float:
	return minf(1.0, POT_START + POT_PER_MINUTE * minutes) * _pots


## Burns for a number of steps: in each, every tile fills towards the strongest smoke next to it.
## Stops early when the player coughs. Returns the steps taken.
func burn(steps: int) -> int:
	if _settled:
		return steps
	var count := _tiles.size()
	var first := _first
	var source := _source
	var keep := _keep
	var fill := _fill
	for done in steps:
		_burned += STEP
		var before := _level
		var next := before.duplicate()
		next[0] = _pot_strength(_burned)
		var change := next[0] - before[0]
		var e := first[1]
		for k in range(1, count):
			var best := 0.0
			var from := -1
			var end := first[k + 1]
			while e < end:
				var v := before[source[e]] * keep[e]
				if v > best:
					best = v
					from = source[e]
				e += 1
			var gap := best - before[k]
			if gap > 0.0:
				next[k] = before[k] + gap * fill[k]
				_from[k] = from
				if gap > change:
					change = gap
		_level = next
		if _watch >= 0:
			peak = next[_watch]
			if peak >= COUGH:
				return done + 1
		if change < SETTLED: # Nothing moves any more, however long he waits.
			_settled = true
			return steps
	return steps


## The smoke on every tile of the grid, for a frame. Thicker than 1 looks the same.
func levels() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_size)
	for k in _tiles.size():
		out[_tiles[k]] = minf(1.0, roundf(_level[k] * 1000.0) / 1000.0)
	return out


## The same picture a frame later, once the pot is out.
func thinned(now: PackedFloat32Array) -> PackedFloat32Array:
	var out := now.duplicate()
	for i in _tiles:
		out[i] = 0.0 if out[i] < 0.01 else out[i] * 0.85
	return out


## The way the smoke really came, from the pot to the player.
func route() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var seen: Dictionary[int, bool] = {}
	var k := _watch
	while k >= 0 and not seen.has(k):
		seen[k] = true
		out.append(Senses.pos_of(_tiles[k]))
		k = _from[k]
	out.reverse()
	return out
