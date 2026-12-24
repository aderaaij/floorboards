class_name Wine
extends Node3D
## The wine in the barrel. The rules say where it ends up; this lets it get there with some weight, slosh and settle.

const ICON := Color("a3243a")
const PER := 4 ## Points of surface per tile.
const CROWN := Color("f0b5b8")

## A stretch of surface at one height, or a pocket that is full to its ceiling.
class Pool:
	var x0: int
	var x1: int
	var full: bool
	var level: float ## Where the surface belongs.
	var floors := PackedFloat32Array() ## Per column.
	var ceilings := PackedFloat32Array()
	var y := PackedFloat32Array() ## Per point.
	var v := PackedFloat32Array()

var _pools: Array[Pool] = []
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _guide: MeshInstance3D
var _guide_mat: ShaderMaterial
var _state: BarrelState
var _moving := true
var _unrest := 0.0
var _fizz := 0.0
var _fizz_to := 0.0 ## Kept up while the tap runs.


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/wine.gdshader")
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 6.0
	tex.noise = n
	_mat.set_shader_parameter("ripple", tex)
	_mesh = MeshInstance3D.new()
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_guide = MeshInstance3D.new()
	_guide_mat = ShaderMaterial.new()
	_guide_mat.shader = preload("res://shaders/mark.gdshader")
	_guide_mat.set_shader_parameter("colour", Color(CROWN, 0.85))
	_guide_mat.render_priority = 5
	_guide.material_override = _guide_mat
	_guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_guide)


func material() -> ShaderMaterial:
	return _mat


## Where every surface lies for a grid and its wine.
static func pools(s: BarrelState, wine: PackedFloat32Array) -> Array[Pool]:
	var runs: Array[Pool] = []
	for x in s.width:
		var y := s.height - 1
		while y >= 0:
			if s.grid[y * s.width + x] != BarrelState.Tile.OPEN:
				y -= 1
				continue
			var p := Pool.new()
			p.x0 = x
			p.x1 = x
			var low := 6.0 - y
			var sum := 0.0
			var tiles := 0
			while y >= 0 and s.grid[y * s.width + x] == BarrelState.Tile.OPEN:
				sum += wine[y * s.width + x]
				tiles += 1
				y -= 1
			if sum < 0.02:
				continue
			p.full = sum > tiles - 0.004
			p.level = low + (tiles if p.full else sum)
			p.floors.append(low)
			p.ceilings.append(low + tiles)
			runs.append(p)
	var out: Array[Pool] = []
	for r in runs: # side by side at one height is one surface
		var into: Pool = null
		if not r.full:
			for p in out:
				if not p.full and p.x1 == r.x0 - 1 and absf(p.level - r.level) < 0.03:
					into = p
		if into:
			into.x1 = r.x1
			into.floors.append(r.floors[0])
			into.ceilings.append(r.ceilings[0])
		else:
			out.append(r)
	return out


func show_wine(s: BarrelState, wine: PackedFloat32Array, at_once: bool) -> void:
	var old := _pools
	_state = s
	_pools = pools(s, wine)
	for p in _pools:
		var count := (p.x1 - p.x0 + 1) * PER
		p.y.resize(count)
		p.v.resize(count)
		for i in count:
			var was: Variant = null if at_once else _was_at(old, p.x0 * PER + i, p.level)
			@warning_ignore("integer_division")
			var c := i / PER
			if was == null:
				p.y[i] = p.level
			else:
				p.y[i] = clampf(was[0], p.floors[c], p.ceilings[c])
				p.v[i] = was[1]
	_moving = true
	if at_once:
		_unrest = 0.0


## The old surface nearest to a height at a point: [height, speed], or null.
static func _was_at(old: Array[Pool], point: int, level: float) -> Variant:
	var best: Variant = null
	var gap := 3.2
	for p in old:
		var i := point - p.x0 * PER
		if i >= 0 and i < p.y.size() and absf(p.y[i] - level) < gap:
			gap = absf(p.y[i] - level)
			best = [p.y[i], p.v[i]]
	return best


## Height of the surface at x that is nearest below y, or -100.
func surface(x: float, y: float = 100.0) -> float:
	var best := -100.0
	for p in _pools:
		var i := int((x - p.x0) * PER)
		if i >= 0 and i < p.y.size() and p.y[i] <= y:
			best = maxf(best, p.y[i])
	return best


## Something breaks the surface at x.
func disturb(x: float, how: float) -> void:
	for p in _pools:
		if p.full:
			continue
		for i in p.v.size():
			var d := absf(p.x0 + (i + 0.5) / PER - x)
			if d < 0.8:
				p.v[i] -= how * (1.0 - d / 0.8)
	_unrest = minf(1.0, _unrest + absf(how) * 0.4)
	stir(x, absf(how) * 0.55)
	_moving = true


## Bubbles rise from around x.
func stir(x: float, how: float, keep := false) -> void:
	if how > 0.01 and (how > _fizz or keep):
		_mat.set_shader_parameter("fizz_x", x)
	_fizz = maxf(_fizz, minf(1.0, how))
	_fizz_to = minf(1.0, how) if keep else 0.0


func _process(dt: float) -> void:
	_unrest = maxf(0.0, _unrest - dt * 0.35)
	_mat.set_shader_parameter("unrest", _unrest)
	if _fizz > 0.0:
		_fizz = maxf(_fizz_to, _fizz - dt * 0.3)
		_mat.set_shader_parameter("fizz", smoothstep(0.0, 0.7, _fizz))
	if not _moving:
		return
	_moving = false
	var steps := clampi(ceili(dt / 0.012), 1, 8)
	var h := minf(dt, 0.1) / steps
	for p in _pools:
		for step in steps:
			var n := p.y.size()
			for i in n:
				var left := p.y[maxi(i - 1, 0)]
				var right := p.y[mini(i + 1, n - 1)]
				var pull := (p.level - p.y[i]) * 26.0 + (left + right - 2.0 * p.y[i]) * 190.0
				p.v[i] = clampf(p.v[i] + pull * h, -6.0, 6.0) * exp(-h * 3.1)
			for i in n:
				p.y[i] += p.v[i] * h
		for i in p.y.size():
			@warning_ignore("integer_division")
			var c := i / PER
			p.y[i] = clampf(p.y[i], p.floors[c] + 0.01, p.ceilings[c])
			if absf(p.y[i] - p.level) > 0.002 or absf(p.v[i]) > 0.01:
				_moving = true
				_unrest = maxf(_unrest, minf(0.8, absf(p.v[i]) * 0.5))
	_build()


func _build() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var put := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cc: Color, da: float, dc: float) -> void:
		verts.append_array([a, b, c, a, c, d])
		for i in 6:
			normals.append(n)
		colors.append_array([ca, ca, cc, ca, cc, cc])
		uvs.append_array([Vector2(0, da), Vector2(0, da), Vector2(0, dc), Vector2(0, da), Vector2(0, dc), Vector2(0, dc)])
	var top := -100.0 # a pocket without a surface of its own is as dark as the wine around it
	for p in _pools:
		top = maxf(top, p.level)
	for p in _pools:
		var above := maxf(0.08, top - p.level) if p.full else 0.0
		var n := p.y.size()
		# a point per sample, and one at each end
		var xs := PackedFloat32Array([p.x0])
		var ys := PackedFloat32Array([p.y[0]])
		for i in n:
			xs.append(p.x0 + (i + 0.5) / PER)
			ys.append(p.y[i])
		xs.append(p.x1 + 1.0)
		ys.append(p.y[n - 1])
		if p.x0 == 0: # it follows the staves out past the grid
			var r := BarrelBody.radius(ys[0])
			for k: float in [0.35, 0.75, 0.97]:
				xs.insert(0, lerpf(0.0, BarrelBody.MID - r, k))
				ys.insert(0, ys[0])
		if p.x1 == _state.width - 1:
			var r := BarrelBody.radius(ys[-1])
			for k: float in [0.35, 0.75, 0.97]:
				xs.append(lerpf(_state.width, BarrelBody.MID + r, k))
				ys.append(ys[-1])
		for i in xs.size() - 1:
			var a := xs[i]
			var b := xs[i + 1]
			var c := clampi(int((a + b) * 0.5 - p.x0), 0, p.floors.size() - 1)
			var low := p.floors[c]
			var move := 0.0 if p.full else 1.0
			var za := BarrelBody.front(a, ys[i])
			var zb := BarrelBody.front(b, ys[i + 1])
			if za > -0.6 and zb > -0.6:
				put.call(Vector3(a, ys[i], za + 0.004), Vector3(b, ys[i + 1], zb + 0.004), Vector3(b, low, zb + 0.004), Vector3(a, low, za + 0.004), Vector3.BACK,
					Color(0, move, 0), Color(0, 0, 0), above, (ys[i] + ys[i + 1]) * 0.5 - low + above)
			if not p.full:
				put.call(Vector3(a, ys[i], za + 0.004), Vector3(b, ys[i + 1], zb + 0.004), Vector3(b, ys[i + 1], BarrelBody.back(b, ys[i + 1])),
					Vector3(a, ys[i], BarrelBody.back(a, ys[i])), Vector3.UP, Color(1, 1, 0), Color(1, 1, 0), 0.0, 0.0)
	var m := ArrayMesh.new()
	if not verts.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.mesh = m


## Dashes where the surfaces would come to lie with this wine, or nothing for null.
func preview(next: BarrelState, wine: PackedFloat32Array) -> void:
	_guide.visible = next != null
	if next == null:
		return
	var kit := MeshKit.new()
	for p in pools(next, wine):
		if p.full:
			continue
		for x in range(p.x0, p.x1 + 1):
			var now := false
			for q in _pools:
				if not q.full and x >= q.x0 and x <= q.x1 and absf(q.level - p.level) < 0.03:
					now = true
			if now:
				continue
			for k in 2:
				kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.25 + k * 0.5, p.level, 0.1)), Vector3(0.27, 0.05, 0.02), Color.WHITE)
	_guide.mesh = kit.mesh()
