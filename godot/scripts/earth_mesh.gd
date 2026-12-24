class_name EarthMesh
extends RefCounted
## Turns the tiles into a block of earth: only faces that touch air are built. Faces near a tunnel are split up and
## smoothed, so a room looks dug rather than stacked, while the cut face stays flat and stone keeps its facets.

const N := 4 ## Splits per tile, near a tunnel.
const SX := Sim.W + 2
const SY := Sim.H - Sim.SURFACE + 2
const SYX := SX * SY
const LX := Sim.W * N + 1
const LY := (Sim.H - Sim.SURFACE) * N + 1

const GONE := 0 ## In front of the cut, or the open sky.
const DIRT := 1
const STONE := 2
const ROOM := 3
const PIPE := 4
const EDGE := 5 ## Past the bottom or the back, where nobody looks.

const CUT_DIRT := 0.0
const ROOM_DIRT := 0.25
const ROCK := 0.5
const LAWN := 0.75

# For each of the six directions: the step, the outward normal, and a face's corner and two sides in tile space.
const STEP: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0), Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]
const OUT: Array[Vector3] = [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const CORNER: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 0), Vector3i(0, 0, 1)]
const SIDE_U: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0)]
const SIDE_V: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0)]

var _kind := PackedByteArray()
var _near := PackedByteArray()
var _kit := MeshKit.new()

# The shared grid of corners near tunnels.
var _ids: Dictionary[int, int] = {}
var _pos := PackedVector3Array()
var _hold := PackedByteArray() ## Bits 1, 2, 4: may not leave its x, y or z plane. Bit 8: touches a room.
var _quads := PackedInt32Array()
var _quad_kind := PackedFloat32Array()
var _quad_side := PackedInt32Array() ## Which facet of a stone pyramid, or -1.


## cut holds, for each column (y * W + x), the first layer that is still there.
static func build(s: GameState, cut: PackedInt32Array) -> ArrayMesh:
	return EarthMesh.new()._build(s, cut)


static func _i(x: int, y: int, z: int) -> int:
	return ((z + 1) * SY + (y - Sim.SURFACE + 1)) * SX + x + 1


func _build(s: GameState, cut: PackedInt32Array) -> ArrayMesh:
	_kind.resize(SYX * (s.depth + 2))
	_kind.fill(GONE)
	_near.resize(_kind.size())
	var step: PackedInt32Array = [-1, 1, -SX, SX, -SYX, SYX]
	var rooms := PackedInt32Array()
	for z in s.depth:
		for y in range(Sim.SURFACE, Sim.H):
			for x in Sim.W:
				if z < cut[y * Sim.W + x]:
					continue
				var k := DIRT
				match s.grid[(z * Sim.H + y) * Sim.W + x]:
					Sim.Tile.STONE:
						k = STONE
					Sim.Tile.OPEN, Sim.Tile.BOARDS, Sim.Tile.CLAY:
						k = ROOM
						rooms.append(_i(x, y, z))
					Sim.Tile.PIPE:
						k = PIPE if z == cut[y * Sim.W + x] else DIRT
				_kind[_i(x, y, z)] = k
	for z in range(-1, s.depth + 1):
		for x in range(-1, Sim.W + 1):
			_kind[_i(x, Sim.H, z)] = EDGE
	for y in range(Sim.SURFACE, Sim.H):
		for x in Sim.W:
			_kind[_i(x, y, s.depth)] = EDGE
	for r in rooms:
		for dz: int in [-SYX, 0, SYX]:
			for dy: int in [-SX, 0, SX]:
				for dx in range(-1, 2):
					_near[r + dx + dy + dz] = 1

	for z in s.depth:
		for y in range(Sim.SURFACE, Sim.H):
			var i := _i(0, y, z) - 1
			for x in Sim.W:
				i += 1
				var k := _kind[i]
				if k == GONE or k == ROOM:
					continue
				for d in 6:
					var n := _kind[i + step[d]]
					if n != GONE and n != ROOM:
						continue
					if k == PIPE and d == 4:
						_trench(x, y, z, i, step)
					elif _near[i] == 1:
						_split(x, y, z, d, k, n == ROOM)
					elif k == STONE:
						_facets(x, y, z, d, i, step)
					else:
						_plain(x, y, z, d, k)
	for r in rooms: # the last wall of a room that reaches the back or the bottom of the block
		@warning_ignore("integer_division")
		var at := Vector3i(r % SX - 1, (r % SYX) / SX - 1 + Sim.SURFACE, r / SYX - 1)
		if _kind[r + SYX] == EDGE:
			_split(at.x, at.y, at.z + 1, 4, DIRT, true)
		if _kind[r + SX] == EDGE:
			_split(at.x, at.y + 1, at.z, 2, DIRT, true)
	_smooth()
	_emit()
	return _kit.mesh()


static func _world(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, Sim.SURFACE - y, -z)


static func _color(kind: float, shade: float) -> Color:
	return Color(kind, shade, 0.0)


func _face_kind(k: int, d: int, y: int, room: bool) -> float:
	if k == STONE:
		return ROCK
	if room:
		return ROOM_DIRT
	return LAWN if d == 2 and y == Sim.SURFACE else CUT_DIRT


func _plain(x: int, y: int, z: int, d: int, k: int) -> void:
	var c := Vector3i(x, y, z) + CORNER[d]
	var u := SIDE_U[d]
	var v := SIDE_V[d]
	_kit.quad(_world(c.x, c.y, c.z), _world(c.x + u.x, c.y + u.y, c.z + u.z), _world(c.x + u.x + v.x, c.y + u.y + v.y, c.z + u.z + v.z),
		_world(c.x + v.x, c.y + v.y, c.z + v.z), OUT[d], _color(_face_kind(k, d, y, false), MeshKit.rnd(x, y, z * 6 + d) if d == 2 else 0.5))


## A stone face stands out from the cut as a low pyramid. Loose corners are chipped off.
func _facets(x: int, y: int, z: int, d: int, i: int, step: PackedInt32Array) -> void:
	var o := Vector3(Vector3i(x, y, z) + CORNER[d])
	var u := Vector3(SIDE_U[d])
	var v := Vector3(SIDE_V[d])
	var su := _axis_step(SIDE_U[d], step)
	var sv := _axis_step(SIDE_V[d], step)
	var ring := PackedVector2Array()
	var chip := 0.2
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var at := Vector2(corner)
		var iu := i + (su if corner.x else -su)
		var iv := i + (sv if corner.y else -sv)
		if _kind[iu] == STONE or _kind[iv] == STONE:
			ring.append(at)
			continue
		var du := Vector2(1.0 - 2.0 * corner.x, 0) * chip
		var dv := Vector2(0, 1.0 - 2.0 * corner.y) * chip
		var first := du if (corner.x == corner.y) == false else dv
		var second := dv if first == du else du
		ring.append(at + first)
		ring.append(at + second)
		_kit.tri(_w(o, u, v, at), _w(o, u, v, at + du), _w(o, u, v, at + dv), OUT[d], _color(CUT_DIRT, 0.5))
	var peak := _w(o, u, v, Vector2(0.32 + 0.36 * MeshKit.rnd(x, y, z + 40), 0.32 + 0.36 * MeshKit.rnd(x, y, z + 60)))
	peak += OUT[d] * (0.1 + 0.12 * MeshKit.rnd(x, y, z + 80))
	for n in ring.size():
		_kit.tri(_w(o, u, v, ring[n]), _w(o, u, v, ring[(n + 1) % ring.size()]), peak, OUT[d], _color(ROCK, MeshKit.rnd(x * 7 + n, y, z + d)))


static func _w(o: Vector3, u: Vector3, v: Vector3, at: Vector2) -> Vector3:
	var p := o + u * at.x + v * at.y
	return _world(p.x, p.y, p.z)


static func _axis_step(axis: Vector3i, step: PackedInt32Array) -> int:
	return step[1] if axis.x else step[3] if axis.y else step[5]


## A pipe in the cut lies in a shallow trench, so it can be seen.
func _trench(x: int, y: int, z: int, i: int, step: PackedInt32Array) -> void:
	var back := 0.5
	_kit.quad(_world(x, y, z + back), _world(x + 1, y, z + back), _world(x + 1, y + 1, z + back), _world(x, y + 1, z + back), OUT[4], _color(CUT_DIRT, 0.5))
	var sides: Array[Array] = [[0, x, y, x, y + 1], [1, x + 1, y, x + 1, y + 1], [2, x, y, x + 1, y], [3, x, y + 1, x + 1, y + 1]]
	for e in sides:
		var n := _kind[i + step[e[0]]]
		if n == PIPE or n == ROOM or n == GONE:
			continue
		_kit.quad(_world(e[1], e[2], z), _world(e[3], e[4], z), _world(e[3], e[4], z + back), _world(e[1], e[2], z + back), -OUT[e[0]], _color(CUT_DIRT, 0.5))


func _split(x: int, y: int, z: int, d: int, k: int, room: bool) -> void:
	var c := (Vector3i(x, y, z) + CORNER[d] - Vector3i(0, Sim.SURFACE, 0)) * N
	var u := SIDE_U[d]
	var v := SIDE_V[d]
	var flags := 8 if room else 0
	if not room:
		flags = 1 if d < 2 else 2 if d < 4 else 4
	var id := PackedInt32Array()
	for b in N + 1:
		for a in N + 1:
			id.append(_corner(c + u * a + v * b, flags))
	var kind := _face_kind(k, d, y, room)
	var peak := k == STONE and not room
	if peak: # the same low pyramid as a stone away from the tunnels
		var high := 0.13 + 0.1 * MeshKit.rnd(x, y, z + 80)
		for b in range(1, N):
			for a in range(1, N):
				_pos[id[b * (N + 1) + a]] += OUT[d] * high * (1.0 - maxf(absf(a * 2.0 / N - 1.0), absf(b * 2.0 / N - 1.0)))
	for b in N:
		for a in N:
			var q := b * (N + 1) + a
			_quads.append_array([id[q], id[q + 1], id[q + N + 2], id[q + N + 1], d])
			_quad_kind.append(kind)
			var side := -1
			if peak:
				var u0 := a - (N - 1) * 0.5
				var v0 := b - (N - 1) * 0.5
				side = (0 if v0 < 0.0 else 1) if absf(v0) > absf(u0) else (2 if u0 < 0.0 else 3)
				if absf(v0) == absf(u0): # on a ridge the two halves of the square belong to two facets
					side = 4 + (0 if v0 < 0.0 else 1) * 2 + (0 if u0 < 0.0 else 1)
			_quad_side.append(-1 if side < 0 else (x * 7 + y * 131 + z * 977 + d * 57) * 8 + side)


func _corner(p: Vector3i, flags: int) -> int:
	var key := (p.z * LY + p.y) * LX + p.x
	var id: int = _ids.get(key, -1)
	if id < 0:
		id = _pos.size()
		_ids[key] = id
		_pos.append(Vector3(float(p.x) / N, -float(p.y) / N, -float(p.z) / N))
		_hold.append(flags)
	else:
		_hold[id] |= flags
	return id


func _smooth() -> void:
	var count := _pos.size()
	for pass_ in 3:
		var sum := PackedVector3Array()
		sum.resize(count)
		var times := PackedInt32Array()
		times.resize(count)
		for q in range(0, _quads.size(), 5):
			for e in 4:
				var a := _quads[q + e]
				var b := _quads[q + (e + 1) % 4]
				if (_hold[a] | _hold[b]) & 8:
					sum[a] += _pos[b]
					sum[b] += _pos[a]
					times[a] += 1
					times[b] += 1
		for i in count:
			var h := _hold[i]
			if h & 8 and times[i]:
				var to := sum[i] / times[i]
				var p := _pos[i]
				if h & 1:
					to.x = p.x
				if h & 2:
					to.y = p.y
				if h & 4:
					to.z = p.z
				_pos[i] = p.lerp(to, 0.62)
	for i in count:
		var h := _hold[i]
		if h & 8:
			var p := _pos[i]
			var a := roundi(p.x * 16.0)
			var b := roundi(p.y * 16.0)
			var c := roundi(p.z * 16.0)
			_pos[i] = p + Vector3(0.0 if h & 1 else MeshKit.rnd(a, b, c) - 0.5, 0.0 if h & 2 else (MeshKit.rnd(b, c, a) - 0.5) * 0.7,
				0.0 if h & 4 else MeshKit.rnd(c, a, b) - 0.5) * 0.11


func _emit() -> void:
	var f := 0
	for q in range(0, _quads.size(), 5):
		var a := _pos[_quads[q]]
		var b := _pos[_quads[q + 1]]
		var c := _pos[_quads[q + 2]]
		var d := _pos[_quads[q + 3]]
		var out := OUT[_quads[q + 4]]
		var kind := _quad_kind[f]
		if _quad_side[f] >= 0:
			var stone := _quad_side[f] >> 3
			var side := _quad_side[f] & 7
			if side < 4:
				var tone := _color(kind, MeshKit.rnd(stone, side))
				_kit.tri(a, b, c, out, tone)
				_kit.tri(a, c, d, out, tone)
			else:
				var top := (side >> 1) & 1 # v above the middle?
				var right := side & 1
				var by_v := _color(kind, MeshKit.rnd(stone, top))
				var by_u := _color(kind, MeshKit.rnd(stone, 2 + right))
				if top == right: # the ridge runs from a to c
					_kit.tri(a, b, c, out, by_u if right else by_v)
					_kit.tri(a, c, d, out, by_v if right else by_u)
				else: # from b to d
					_kit.tri(a, b, d, out, by_v if right else by_u)
					_kit.tri(b, c, d, out, by_u if right else by_v)
		elif (f + f / N) % 2:
			_kit.tri(a, b, c, out, _color(kind, MeshKit.rnd(f, 1)))
			_kit.tri(a, c, d, out, _color(kind, MeshKit.rnd(f, 2)))
		else:
			_kit.tri(a, b, d, out, _color(kind, MeshKit.rnd(f, 1)))
			_kit.tri(b, c, d, out, _color(kind, MeshKit.rnd(f, 2)))
		f += 1
