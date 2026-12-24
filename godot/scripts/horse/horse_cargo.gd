class_name HorseCargo
extends Node3D
## Stones, straw and braces, each a thing of its own, so that they can be seen to fall and to slide. A thing is known by the
## tile it began in, as HorseSearch has it.

const Z := -0.88

var _things: Dictionary[int, MeshInstance3D] = {}
var _kinds: Dictionary[int, int] = {}
var _to: Dictionary[int, Vector3] = {}
var _speed: Dictionary[int, float] = {}
var _meshes: Dictionary[int, Array] = {}
var _mats: Dictionary[int, Material] = {}
var lit_mats: Array[ShaderMaterial] = []


func _ready() -> void:
	var stone := HayProps.matte()
	stone.set_shader_parameter("mask_mode", 1)
	stone.set_shader_parameter("sky_y", 40.0)
	stone.set_shader_parameter("lit_size", Vector3(HorsePlace.W, HorsePlace.H, 1))
	stone.set_shader_parameter("rim", Color(0.55, 0.75, 0.95, 0.35))
	stone.set_shader_parameter("glow", Color(0.42, 0.52, 0.62, 0.05))
	var wood := HorseBody._wood()
	lit_mats = [stone, wood]
	_mats = {HorseState.Tile.STONE: stone, HorseState.Tile.STRAW: HayProps.hay(0.26), HorseState.Tile.BRACE: wood}
	for t in _mats:
		_meshes[t] = []
	for i in 3:
		var kit := MeshKit.new()
		kit.ball(Transform3D(Basis(Vector3(1, 1, 0).normalized(), i * 1.1), Vector3.ZERO), Vector3(0.5, 0.47, 0.62), 5, 8, Color("8b98a3"), 0.22, i + 3)
		_meshes[HorseState.Tile.STONE].append(kit.mesh())
		_meshes[HorseState.Tile.STRAW].append(_bale(i).mesh())
	_meshes[HorseState.Tile.BRACE].append(_brace().mesh())


static func _bale(seed_: int) -> MeshKit:
	var kit := MeshKit.new()
	kit.box(Transform3D(Basis(Vector3.BACK, (MeshKit.rnd(seed_, 1) - 0.5) * 0.08), Vector3(0, -0.02, 0)), Vector3(0.97, 0.93, 1.5), Color(0, 0.5, 0), 0.1, seed_)
	for x: float in [-0.24, 0.24]: # Tied up twice.
		for s: Array in [[Vector3(x, 0, 0.76), Vector3(0.05, 0.96, 0.03)], [Vector3(x, 0.46, 0), Vector3(0.05, 0.03, 1.5)]]:
			kit.box(Transform3D(Basis.IDENTITY, s[0]), s[1], Color(1, 0.0, 0))
	for i in 46:
		var side := MeshKit.rnd(i, seed_, 1)
		var at := Vector3(MeshKit.rnd(i, seed_, 2) - 0.5, MeshKit.rnd(i, seed_, 3) - 0.5, 0.74)
		var out := Vector3(0, 0, 1)
		if side < 0.3:
			at = Vector3(at.x, 0.44, (MeshKit.rnd(i, seed_, 4) - 0.3) * 1.4)
			out = Vector3.UP
		var lean := (out * 0.35 + Vector3(MeshKit.rnd(i, seed_, 5) - 0.5, MeshKit.rnd(i, seed_, 6) - 0.5, 0.1)).normalized()
		var wide := lean.cross(out).normalized() * 0.016
		kit.tri(at - wide, at + wide, at + lean * (0.16 + 0.2 * MeshKit.rnd(i, seed_, 7)), out, Color(1, 0.35 + 0.65 * MeshKit.rnd(i, seed_, 8), 0))
	return kit


static func _brace() -> MeshKit:
	var kit := MeshKit.new()
	for i in 3:
		BarrelBody.beam(kit, Vector3(-0.49, -0.49 + i * 0.33, -0.85), Vector3(0.49, -0.18 + i * 0.33, 0.62), 0, 0.75, MeshKit.rnd(i, 61))
	for x: float in [-0.4, 0.22]:
		BarrelBody.beam(kit, Vector3(x, -0.49, 0.62), Vector3(x + 0.18, 0.49, 0.76), 1, 0.75, 0.2 + x * 0.2)
		for y: float in [-0.3, 0.02, 0.34]: # Pegs.
			kit.box(Transform3D(Basis(Vector3.BACK, 0.4), Vector3(x + 0.09, y, 0.78)), Vector3(0.09, 0.09, 0.05), Color(0.5, 0.95, 0))
	return kit


static func spot(i: int) -> Vector3:
	@warning_ignore("integer_division")
	return MeshKit.at(Vector3i(i % HorsePlace.W, i / HorsePlace.W, 0)) * Vector3(1, 1, 0) + Vector3(0, 0, Z)


func _make(id: int, t: int, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var list := _meshes[t]
	m.mesh = list[id % list.size()]
	m.material_override = _mats[t]
	m.position = at
	add_child(m)
	_things[id] = m
	_kinds[id] = t
	_to[id] = at
	_speed[id] = 0.0


func _drop(id: int) -> void:
	_things[id].queue_free()
	for d: Dictionary in [_things, _kinds, _to, _speed]:
		d.erase(id)


func clear() -> void:
	for id: int in _things.keys():
		_drop(id)


## The horse as it is built now. What was there already falls to where it went; what is new comes in at `from`.
func show_grid(grid: PackedByteArray, from: Variant, at_once: bool) -> void:
	if at_once:
		clear()
	var left: Array[int] = []
	var free := _things.keys()
	var nodes: Dictionary[int, MeshInstance3D] = {}
	var speeds: Dictionary[int, float] = {}
	for i in grid.size():
		if grid[i] < HorseState.Tile.STONE:
			continue
		if _kinds.get(i, 0) == grid[i] and free.has(i):
			nodes[i] = _things[i]
			free.erase(i)
		else:
			left.append(i)
	for k in range(left.size() - 1, -1, -1): # From the bottom up, with what stood nearest above.
		var i := left[k]
		var best := -1
		for id: int in free:
			if _kinds[id] == grid[i] and id % HorsePlace.W == i % HorsePlace.W and id < i and id > best:
				best = id
		if best >= 0:
			nodes[i] = _things[best]
			speeds[i] = 0.0
			free.erase(best)
			left.remove_at(k)
	for id: int in free:
		_things[id].queue_free()
	var kinds: Dictionary[int, int] = {}
	_to.clear()
	for i: int in nodes:
		kinds[i] = grid[i]
		_to[i] = spot(i)
	_things = nodes
	_kinds = kinds
	_speed = speeds
	for i in left:
		var start := spot(i)
		if from is Vector3i and (from as Vector3i).x == i % HorsePlace.W and grid[i] != HorseState.Tile.BRACE:
			start = spot((from as Vector3i).y * HorsePlace.W + (from as Vector3i).x)
		_make(i, grid[i], start)
		_to[i] = spot(i)


## The things of this horse, moved to where ids has them. What is in no tile is gone.
func show_ids(ids: PackedInt32Array) -> void:
	var here: Dictionary[int, bool] = {}
	for i in ids.size():
		if ids[i] >= 0 and _things.has(ids[i]):
			_to[ids[i]] = spot(i)
			here[ids[i]] = true
	for id: int in _things:
		_things[id].visible = here.has(id)


## Between two frames of the search.
func between(a: PackedInt32Array, b: PackedInt32Array, part: float) -> void:
	var from: Dictionary[int, int] = {}
	for i in a.size():
		if a[i] >= 0:
			from[a[i]] = i
	for id: int in _things:
		_things[id].visible = from.has(id)
	for i in b.size():
		if b[i] >= 0 and from.has(b[i]) and _things.has(b[i]):
			var was := _things[b[i]].position
			_things[b[i]].position = spot(from[b[i]]).lerp(spot(i), part)
			_turn(b[i], _things[b[i]].position - was)
			_to[b[i]] = _things[b[i]].position


## Stones roll, a little less than they should.
func _turn(id: int, by: Vector3) -> void:
	if _kinds[id] == HorseState.Tile.STONE:
		_things[id].rotation.z -= by.x * 1.2


func _process(dt: float) -> void:
	for id: int in _things:
		var m := _things[id]
		if m.position.is_equal_approx(_to[id]):
			_speed[id] = 0.0
			continue
		var was := m.position
		_speed[id] = minf(22.0, _speed.get(id, 0.0) + dt * 42.0)
		m.position = m.position.move_toward(_to[id], _speed[id] * dt)
		_turn(id, m.position - was)
