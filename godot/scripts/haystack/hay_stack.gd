class_name HayStack
extends Node3D
## The stack: a slice of hay that follows the tiles, and behind it the rest of the stack, rounded off. Hay that nobody has
## touched lies in layers under a grey skin; loose hay is bright and lies every way.

const HOLLOW := 2.0 ## How far the hollows go back.
const DEEP := 5.4 ## How far the stack does.
const SLICES: Array[float] = [0.0, -0.7, -1.4, -2.0]
const REST: Array[float] = [-2.03, -2.5, -3.0, -3.6, -4.2, -4.7, -5.05, -5.28, -5.4]
const RAYS := 60 ## Points of the round outline.
const EASE := 5.0 ## How fast hay comes and goes.
const HAY := Color("c9b783")

var width := 0
var height := 0
var floor_row := 0 ## The first row of the ground.
var outside := PackedByteArray() ## 1 for an open tile that is not in the stack.
var material: ShaderMaterial
var straw: ShaderMaterial
var planks: ShaderMaterial

var _walls: MeshInstance3D
var _dome: MeshInstance3D
var _thatch: MultiMesh
var _ropes: MeshInstance3D
var _dome_of := PackedByteArray() ## The outside it was made for.
var _boards: MeshInstance3D
var _tiles: ImageTexture
var _rim: ImageTexture
var _grid := PackedByteArray()
var _was_out := PackedByteArray()
var _now := PackedFloat32Array()
var _to := PackedFloat32Array()
var _moving := false


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/hay.gdshader")
	material.set_shader_parameter("packed_tex", preload("res://assets/textures/hay_packed.png"))
	material.set_shader_parameter("loose_tex", preload("res://assets/textures/hay_loose.png"))
	straw = ShaderMaterial.new()
	straw.shader = preload("res://shaders/straw.gdshader")
	planks = BarrelBody.material()


## Sets up a stack of this size. untouched is the grid as it stands before anybody has been at it.
func build(w: int, h: int, untouched: PackedByteArray) -> void:
	width = w
	height = h
	floor_row = h
	for y in h:
		if untouched[y * w] == HaystackState.Tile.GROUND:
			floor_row = y
			break
	_was_out.resize(w * h)
	for i in w * h:
		_was_out[i] = 1 if untouched[i] == HaystackState.Tile.OPEN else 0
	var middle := Vector2(w * 0.5, 7.0 - floor_row)
	_now.resize((w + 2) * (h + 2) * 4)
	_tiles = ImageTexture.create_from_image(Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8))
	_rim = ImageTexture.create_from_image(Image.create_empty((w + 2) * FINE, (h + 2) * FINE, false, Image.FORMAT_RF))
	for m: ShaderMaterial in [material, straw]:
		m.set_shader_parameter("tiles", _tiles)
		m.set_shader_parameter("rim", _rim)
		m.set_shader_parameter("tiles_size", Vector2(w + 2, h + 2))
		m.set_shader_parameter("middle", middle)
	_faces()
	_walls = _mesh(material)
	_dome = _mesh(material)
	_ropes = _mesh(HayProps.matte())
	_dome_of = PackedByteArray()
	_lay_thatch()
	_boards = _mesh(planks)
	_plant()


func ground() -> float:
	return 7.0 - floor_row


func _mesh(mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = mat
	add_child(m)
	return m


## The cut, and the back of the hollows: two sheets, from which the shader leaves out what is open.
func _faces() -> void:
	var kit := MeshKit.new()
	for z: float in [0.0, -HOLLOW]:
		kit.quad(Vector3(-0.6, ground(), z), Vector3(width + 0.6, ground(), z), Vector3(width + 0.6, 7.7, z), Vector3(-0.6, 7.7, z),
			Vector3.BACK, Color(0.0 if z == 0.0 else 0.75, 0, 0))
	_mesh(material).mesh = kit.mesh()


## The outline gets smaller towards the back. The shader has the same.
static func shrink(z: float) -> float:
	var t := clampf((-z - HOLLOW) / (DEEP - HOLLOW), 0.0, 1.0)
	return sqrt(maxf(0.0, 1.0 - pow(t, 2.4)))


# --- What it looks like now --------------------------------------------------------------------------------------

func _at(x: int, y: int) -> int:
	if y >= floor_row:
		return HaystackState.Tile.GROUND
	if x < 0 or x >= width or y < 0:
		return HaystackState.Tile.OPEN
	return _grid[y * width + x]


func _is_out(x: int, y: int) -> bool:
	if x < 0 or x >= width or y < 0:
		return y < floor_row
	return y < floor_row and outside[y * width + x] == 1


## An open tile is outside the stack when it always was, or when nothing lies above it any more.
static func find_outside(grid: PackedByteArray, was: PackedByteArray, w: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(grid.size())
	for i in grid.size():
		if grid[i] != HaystackState.Tile.OPEN:
			continue
		out[i] = 1 if was[i] or i < w or (out[i - w] == 1) else 0
	return out


func show_hay(grid: PackedByteArray, loose: PackedByteArray, marks: PackedByteArray, at_once: bool) -> void:
	if grid != _grid:
		_grid = grid
		outside = find_outside(grid, _was_out, width)
		_draw_walls()
		if outside != _dome_of:
			_dome_of = outside.duplicate()
			_draw_dome()
			_draw_rim()
		_draw_boards()
	var w := width + 2
	_to.resize(_now.size())
	for y in range(-1, height + 1):
		for x in range(-1, width + 1):
			var i := ((y + 1) * w + x + 1) * 4
			var t := _at(x, y)
			var k := y * width + x
			var within := x >= 0 and x < width and y >= 0 and y < height
			_to[i] = 0.0 if t == HaystackState.Tile.OPEN else 0.9 if t == HaystackState.Tile.BOARD else 1.0
			_to[i + 1] = float(loose[k]) if within else 0.0
			_to[i + 2] = marks[k] / 255.0 if within and not marks.is_empty() else 0.0
			_to[i + 3] = 1.0 if _is_out(x, y) else 0.0
			if t == HaystackState.Tile.OPEN and within: # a rounded corner belongs to the hay beside it
				var most := 1.0
				var worst := 1.0
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _at(x + d.x, y + d.y) == HaystackState.Tile.HAY and x + d.x >= 0 and x + d.x < width:
						most = minf(most, float(loose[(y + d.y) * width + x + d.x]))
						worst = minf(worst, marks[(y + d.y) * width + x + d.x] / 255.0 if not marks.is_empty() else 0.0)
				_to[i + 1] = most
				_to[i + 2] = worst
	if at_once:
		_now = _to.duplicate()
	_moving = true


const FINE := 4 ## Points of the soft edge for each tile.
const SOFT := 0.62 ## How far it is blurred, in tiles. Enough to lose the steps.


## How much open air there is round every place, blurred until the steps of the tiles are gone from it.
func _draw_rim() -> void:
	var w := width + 2
	var h := height + 2
	var share: Array[PackedFloat32Array] = [] # what each tile from two before to two after adds, for each point in a tile
	for f in FINE:
		var all := PackedFloat32Array()
		var sum := 0.0
		for d in range(-2, 3):
			var part := 0.0
			for n in 4:
				var far := d + (n + 0.5) / 4.0 - (f + 0.5) / FINE
				part += exp(-far * far / (2.0 * SOFT * SOFT))
			all.append(part)
			sum += part
		for d in 5:
			all[d] /= sum
		share.append(all)
	var rows := PackedFloat32Array()
	rows.resize(w * FINE * h)
	for y in h:
		for x in w * FINE:
			var part := share[x % FINE]
			@warning_ignore("integer_division")
			var tile := x / FINE - 1
			for d in 5:
				if _is_out(tile + d - 2, y - 1):
					rows[y * w * FINE + x] += part[d]
	var out := PackedFloat32Array()
	out.resize(w * FINE * h * FINE)
	for y in h * FINE:
		var part := share[y % FINE]
		@warning_ignore("integer_division")
		var row := y / FINE
		for x in w * FINE:
			var sum := 0.0
			for d in 5:
				sum += rows[clampi(row + d - 2, 0, h - 1) * w * FINE + x] * part[d]
			out[y * w * FINE + x] = sum
	_rim.update(Image.create_from_data(w * FINE, h * FINE, false, Image.FORMAT_RF, out.to_byte_array()))


func _process(dt: float) -> void:
	if not _moving:
		return
	_moving = false
	var bytes := PackedByteArray()
	bytes.resize(_now.size())
	for i in _now.size():
		# what is hay and what is not goes with the walls, at once; how it looks changes while you watch
		if i % 4 == 0 or i % 4 == 3:
			_now[i] = _to[i]
		elif _now[i] != _to[i]:
			_now[i] = move_toward(_now[i], _to[i], dt * EASE)
			_moving = true
		bytes[i] = int(_now[i] * 255.0)
	_tiles.update(Image.create_from_data(width + 2, height + 2, false, Image.FORMAT_RGBA8, bytes))


# --- The sides ---------------------------------------------------------------------------------------------------

## Follows the edge between hay and air, halfway between the middles of the tiles, with round corners.
func _draw_walls() -> void:
	var kit := MeshKit.new()
	for y in range(-1, floor_row):
		for x in range(-1, width):
			_cell(kit, x, y)
	_walls.mesh = kit.mesh()


const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]


func _cell(kit: MeshKit, x: int, y: int) -> void:
	var full := PackedByteArray()
	var n := 0
	for c in CORNERS:
		var on := _at(x + c.x, y + c.y) != HaystackState.Tile.OPEN
		full.append(1 if on else 0)
		n += 1 if on else 0
	if n == 0 or n == 4:
		return
	var mid := Vector2(x + 1.0, 6.0 - y) # of the cell: the corner where four tiles meet
	if n == 2 and full[0] != full[2]:
		var up := full[0] == full[1] # hay above or below, against hay left or right
		if up and y + 1 == floor_row and not full[0]:
			return
		var a := mid + (Vector2(-0.5, 0) if up else Vector2(0, -0.5))
		var b := mid + (Vector2(0.5, 0) if up else Vector2(0, 0.5))
		var out := Vector2(0, -1.0 if full[0] else 1.0) if up else Vector2(1.0 if full[0] else -1.0, 0)
		var open := Vector2i(x, y) + (CORNERS[3 if full[0] else 0] if up else CORNERS[1 if full[0] else 0])
		_strip(kit, PackedVector2Array([a, a.lerp(b, 0.33), a.lerp(b, 0.67), b]), PackedVector2Array([out, out, out, out]), _is_out(open.x, open.y))
		return
	for i in 4:
		var alone := full[i] != full[(i + 1) % 4] and full[i] != full[(i + 3) % 4]
		if not alone:
			continue
		var c := CORNERS[i]
		var toward := Vector2(c.x - 0.5, 0.5 - c.y) * 2.0 # from the middle of the cell to this tile
		var line := PackedVector2Array()
		var outs := PackedVector2Array()
		for k in 5:
			var u := 0.5 * k / 4.0
			var v := 1.0 - 0.5 / (1.0 - u)
			line.append(mid + Vector2(toward.x * (0.5 - u), toward.y * (0.5 - v)))
			outs.append((Vector2(toward.x, toward.y) * Vector2(1.0 - v, 1.0 - u)).normalized() * (-1.0 if full[i] else 1.0))
		var open := Vector2i(x, y) + (c if not full[i] else CORNERS[(i + 2) % 4])
		_strip(kit, line, outs, _is_out(open.x, open.y))


func _strip(kit: MeshKit, line: PackedVector2Array, outs: PackedVector2Array, open_air: bool) -> void:
	var colour := Color(0.5 if open_air else 0.25, 0, 0)
	var zs := SLICES
	var foot := Vector2(width * 0.5, ground())
	for j in zs.size() - 1:
		for k in line.size() - 1:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			var uv: Array[Vector2] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := line[k + c.x]
				var o := outs[k + c.x]
				var z := zs[j + c.y]
				var swell := (sin(a.x * 2.3 + z * 1.7) + sin(a.y * 2.9 - z * 2.3 + a.x)) * 0.045 * smoothstep(0.0, -0.7, z)
				var q := foot + (a + o * swell - foot) * shrink(z)
				p.append(Vector3(q.x, maxf(q.y, foot.y - 0.02), z))
				n.append(Vector3(o.x, o.y, -0.9 * (1.0 - shrink(z))).normalized())
				uv.append(a)
			for t: int in [0, 1, 2, 0, 2, 3]:
				kit.verts.append(p[t])
				kit.normals.append(n[t])
				kit.uvs.append(uv[t])
				kit.colors.append(colour)


# --- The back ----------------------------------------------------------------------------------------------------

## The outline of the whole stack without its steps, seen from its middle on the ground: how far it goes at every angle, from
## the right over the top to the left. It is never smaller than the stack that the rules know.
func _outline() -> Vector3:
	var low := width
	var high := 0
	for x in width:
		if floor_row > 0 and not _is_out(x, floor_row - 1):
			low = mini(low, x)
			high = maxi(high, x + 1)
	return Vector3((low + high) * 0.5, ground(), 1.0 if high > low else 0.0)


func _rays(foot: Vector2) -> PackedFloat32Array:
	var far := PackedFloat32Array()
	for k in RAYS + 1:
		var a := PI * k / RAYS
		var way := Vector2(cos(a), sin(a))
		var r := 0.3
		var t := 0.3
		while t < 14.0:
			var p := foot + way * t + Vector2(0, 0.02)
			if not _is_out(floori(p.x), floori(7.0 - p.y)):
				r = t
			t += 0.12
		far.append(r)
	var soft := PackedFloat32Array()
	for k in RAYS + 1:
		var sum := 0.0
		var all := 0.0
		for d in range(-6, 7):
			var w := exp(-d * d / 14.0)
			sum += far[clampi(k + d, 0, RAYS)] * w
			all += w
		soft.append(maxf(far[k] + 0.04, sum / all + 0.20))
	for i in 2: # and no corners where the two meet
		var was := soft.duplicate()
		for k in range(1, RAYS):
			soft[k] = maxf((was[k - 1] + was[k] * 2.0 + was[k + 1]) * 0.25, far[k] + 0.02)
	return soft


## Behind the slice that the tiles are cut from the stack is round, as a stack is: hay is laid on so that rain runs off.
func _draw_dome() -> void:
	var kit := MeshKit.new()
	var ropes := MeshKit.new()
	var o := _outline()
	var foot := Vector2(o.x, o.y)
	if o.z < 0.5:
		_dome.mesh = null
		_ropes.mesh = null
		_thatch.visible_instance_count = 0
		return
	var rays := _rays(foot)
	var at := func(k: int, z: float, more: float) -> Vector3:
		var a := PI * k / RAYS
		var lump := (sin(k * 0.9 + z * 2.1) + sin(k * 0.37 - z * 3.0)) * 0.05 * smoothstep(-2.0, -2.6, z)
		var p := foot + Vector2(cos(a), sin(a)) * ((rays[k] + lump) * shrink(z) + more)
		return Vector3(p.x, p.y, z)
	var normal := func(k: int, z: float) -> Vector3:
		var p: Vector3 = at.call(maxi(k - 1, 0), z, 0.0)
		var q: Vector3 = at.call(mini(k + 1, RAYS), z, 0.0)
		var along := (q - p).normalized()
		return Vector3(along.y, -along.x, -0.9 * (1.0 - shrink(z))).normalized()
	var far := Vector2(-9, 40) # no tile has anything to say about it
	for k in RAYS:
		for j in REST.size() - 1:
			for c: Array in [[k, REST[j]], [k + 1, REST[j]], [k + 1, REST[j + 1]], [k, REST[j]], [k + 1, REST[j + 1]], [k, REST[j + 1]]]:
				kit.verts.append(at.call(c[0], c[1], 0.0))
				kit.normals.append(normal.call(c[0], c[1]))
				kit.uvs.append(far)
				kit.colors.append(Color(0.5, 0, 0))
		# the rim that shows round the slice: it curves over to the front
		for c: Array in [[k, 0.0], [k + 1, 0.0], [k + 1, 1.0], [k, 0.0], [k + 1, 1.0], [k, 1.0]]:
			var p: Vector3 = at.call(c[0], REST[0], 0.0)
			var n: Vector3 = normal.call(c[0], REST[0])
			var inner := Vector3(foot.x, foot.y, REST[0]).lerp(p, 0.72)
			kit.verts.append(p if c[1] == 0.0 else inner)
			kit.normals.append((n + Vector3.BACK * (0.5 if c[1] == 0.0 else 3.0)).normalized())
			kit.uvs.append(far)
			kit.colors.append(Color(0.5, 0, 0))
	_dome.mesh = kit.mesh()
	for r in 3: # held down with ropes, and the ropes with stones
		var z := -2.35 - r * 0.85
		for k in range(6, RAYS - 6):
			ropes.bar(at.call(k, z, 0.07), at.call(k + 1, z, 0.07), 0.035, 0.035, 5, Color("77705f"))
		for k: int in [6, RAYS - 6]:
			var p: Vector3 = at.call(k, z, 0.12)
			ropes.box(Transform3D(Basis(Vector3.UP, r * 1.3 + k), p - Vector3(0, 0.22, 0)), Vector3(0.36, 0.44, 0.34), Color("66727d"), 0.07, r + k)
	_ropes.mesh = ropes.mesh()
	_thatch.visible_instance_count = -1
	for i in _thatch.instance_count:
		var u := MeshKit.rnd(i, 91)
		var k := clampi(int(u * RAYS), 0, RAYS - 1)
		var z := -2.0 - pow(MeshKit.rnd(i, 92), 1.6) * 2.9
		var p: Vector3 = (at.call(k, z, -0.05) as Vector3).lerp(at.call(k + 1, z, -0.05), fmod(u * RAYS, 1.0))
		var n: Vector3 = normal.call(k, z)
		var down := Vector3(signf(p.x - foot.x) * (1.0 - absf(n.x)), -0.25 - absf(n.x), 0) # combed away from the ridge
		var way := down + n * (0.16 + 0.3 * MeshKit.rnd(i, 93)) + Vector3(0, 0, MeshKit.rnd(i, 94) - 0.4) * 0.5
		if p.y > foot.y + rays[k] * 0.93 and MeshKit.rnd(i, 95) < 0.3 and absf(p.x - foot.x) < 1.2: # the tuft on the ridge
			way = Vector3(MeshKit.rnd(i, 96) - 0.5, 1.2, 0)
		_thatch.set_instance_transform(i, Transform3D(_point(way).scaled(Vector3.ONE * (0.7 + 0.5 * MeshKit.rnd(i, 97))), p))


func _lay_thatch() -> void:
	_thatch = MultiMesh.new()
	_thatch.transform_format = MultiMesh.TRANSFORM_3D
	_thatch.use_custom_data = true
	_thatch.mesh = _stalks(5, 0.52, 0.016, 0.3, -0.15, 3)
	_thatch.instance_count = [900, 1700, 2600][clampi(Graphics.level, 0, 2)]
	for i in _thatch.instance_count:
		_thatch.set_instance_custom_data(i, Color(MeshKit.rnd(i, 61), 5, 0, 0))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _thatch
	inst.material_override = straw
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.custom_aabb = AABB(Vector3(-2, ground() - 1, -DEEP - 1), Vector3(width + 4, 12, DEEP + 3))
	add_child(inst)


func _draw_boards() -> void:
	var kit := MeshKit.new()
	for i in _grid.size():
		if _grid[i] != HaystackState.Tile.BOARD:
			continue
		@warning_ignore("integer_division")
		var low := MeshKit.at(Vector3i(i % width, i / width, 0)) - Vector3(0.5, 0.5, 0)
		for k in 4: # boards lying on two bearers, and their ends in the cut
			var y := low.y + 0.03 + k * 0.243
			var off := (MeshKit.rnd(i, k) - 0.5) * 0.06
			BarrelBody.beam(kit, Vector3(low.x - 0.02 + off, y, -HOLLOW), Vector3(low.x + 1.02 + off, y + 0.2, 0.07 + off * 0.5), 0, 0.75, MeshKit.rnd(i, k, 3))
		for x: float in [0.16, 0.74]:
			BarrelBody.beam(kit, Vector3(low.x + x, low.y + 0.02, 0.03), Vector3(low.x + x + 0.12, low.y + 0.98, 0.14), 1, 0.5, MeshKit.rnd(i, int(x * 10.0)))
	_boards.mesh = kit.mesh()


# --- Stalks ------------------------------------------------------------------------------------------------------

static func _stalks(count: int, long: float, wide: float, spread: float, bend: float, seed_: int) -> ArrayMesh:
	var kit := MeshKit.new()
	for i in count:
		var turn := Basis(Vector3.UP, MeshKit.rnd(i, seed_) * TAU) * Basis(Vector3.RIGHT, spread * sqrt(MeshKit.rnd(i, seed_, 1)))
		var tall := long * (0.6 + 0.4 * MeshKit.rnd(i, seed_, 2))
		var root := Vector3(MeshKit.rnd(i, seed_, 3) - 0.5, 0, MeshKit.rnd(i, seed_, 4) - 0.5) * long * 0.35
		var last: Array[Vector3] = []
		for k in 3:
			var t := k / 2.0
			var at := root + turn * Vector3(0, t * tall, t * t * bend * tall)
			var half := turn * Vector3(wide * (1.0 - 0.6 * t), 0, 0)
			var now: Array[Vector3] = [at - half, at + half]
			if k:
				for v: Array in [[last[0], t - 0.5], [last[1], t - 0.5], [now[1], t], [last[0], t - 0.5], [now[1], t], [now[0], t]]:
					kit.verts.append(v[0])
					kit.normals.append(turn * Vector3(0, 0.3, 1).normalized())
					kit.uvs.append(Vector2(0, v[1]))
					kit.colors.append(Color.WHITE)
			last = now
	return kit.mesh()


## Every stalk that may ever be needed, once. The shader shows them where they belong.
func _plant() -> void:
	var sets: Array[Array] = [[], [], [], [], []]
	for i in width * height:
		if _was_out[i] or i >= floor_row * width:
			continue
		@warning_ignore("integer_division")
		var tile := Vector2i(i % width, i / width)
		var mid := MeshKit.at(Vector3i(tile.x, tile.y, 0)) * Vector3(1, 1, 0)
		for k in 7: # pressed flat in the cut
			var at := mid + Vector3(_r(i, k, 1), _r(i, k, 2), 0.01)
			var lie := Basis(Vector3.BACK, (PI / 2 if k % 2 else -PI / 2) + _r(i, k, 3) * 0.35) * Basis(Vector3.RIGHT, 0.10)
			sets[0].append([at, lie, 0, tile])
		for k in 16: # every way
			var at := mid + Vector3(_r(i, k, 4), _r(i, k, 5), 0.0)
			var lie := Basis(Vector3.BACK, _r(i, k, 6) * TAU) * Basis(Vector3.RIGHT, 0.25 + 0.55 * absf(_r(i, k, 7)))
			sets[1].append([at, lie, 1, tile])
		for side in [1, 2, 3]:
			var n: Vector3 = [Vector3.UP, Vector3.LEFT, Vector3.RIGHT][side - 1]
			var along := Vector3.RIGHT if side == 1 else Vector3.UP
			for k in 15:
				var z := -pow(MeshKit.rnd(i, k, side + 10), 0.9) * (HOLLOW + 0.2)
				var at := mid + n * 0.47 + along * _r(i, k, side + 14) + Vector3(0, 0, z)
				var fall := signf(tile.x + 0.5 - width * 0.5) # it is combed down, away from the ridge
				var down := Vector3(fall, -0.85 * smoothstep(0.0, 4.0, absf(tile.x + 0.5 - width * 0.5)), 0) if side == 1 else Vector3(n.x * 0.1, -1, 0)
				sets[2].append([at, _point(down + n * 0.2 + Vector3(0, 0, _r(i, k, side + 18) * 0.5)), 2 + 8 * side, tile])
			for k in 14:
				var z := 0.02 - MeshKit.rnd(i, k, side + 22) * (HOLLOW + 0.3)
				var at := mid + n * 0.42 + along * _r(i, k, side + 26) * 0.95 + Vector3(0, 0, z)
				var way := n * 0.75 + along * _r(i, k, side + 30) * 1.7 + Vector3(0, 0, _r(i, k, side + 34) * 1.5)
				sets[3].append([at, _point(way), 3 + 8 * side, tile])
		for side in [1, 2, 3, 4]:
			var n: Vector3 = [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN][side - 1]
			var along := Vector3.RIGHT if n.x == 0.0 else Vector3.UP
			for k in [16, 9, 9, 10][side - 1]: # most of it in the bed
				var at := mid + n * 0.46 + along * _r(i, k, side + 40) + Vector3(0, 0, -MeshKit.rnd(i, k, side + 44) * HOLLOW)
				sets[4].append([at, _point(n * (0.22 if side == 1 else 0.5) + along * _r(i, k, side + 48) * 1.8 + Vector3(0, 0, _r(i, k, side + 52)) + Vector3(0, -0.3, 0)), 4 + 8 * side, tile])
	var kinds: Array[ArrayMesh] = [_stalks(3, 0.62, 0.012, 0.16, 0.12, 1), _stalks(4, 0.46, 0.015, 0.8, 0.35, 2), _stalks(5, 0.52, 0.016, 0.3, -0.15, 3),
		_stalks(6, 0.62, 0.017, 0.75, 0.4, 4), _stalks(3, 0.34, 0.013, 0.6, 0.4, 5)]
	for s in 5:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = kinds[s]
		mm.instance_count = sets[s].size()
		for i in sets[s].size():
			var one: Array = sets[s][i]
			mm.set_instance_transform(i, Transform3D((one[1] as Basis).scaled(Vector3.ONE * (0.75 + 0.5 * MeshKit.rnd(i, 60))), one[0]))
			mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 61), one[2], one[3].x, one[3].y))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = straw
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s == 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.custom_aabb = AABB(Vector3(-2, ground() - 1, -DEEP - 1), Vector3(width + 4, 12, DEEP + 3))
		if s == 3:
			inst.layers = 2 # the moon throws their shadow, the lantern does not: see HaystackView
		Graphics.thin(inst)
		add_child(inst)


static func _r(i: int, k: int, n: int) -> float:
	return MeshKit.rnd(i, k, n) - 0.5


static func _point(way: Vector3) -> Basis:
	var y := way.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))
