class_name OutsideHay
extends Node3D
## The haystack with its front on. HayStack draws the back, the outline and the hollows he has laid open; this adds the
## front, as a sheet that lies before the grid, so that every tile is where it is in the book.

const PER := 5 ## Points of the sheet per tile.
const BULGE := 1.7

var stack: HayStack
var _sheet: MeshInstance3D
var _stalks: Array[MultiMeshInstance3D] = []
var _mat: ShaderMaterial
var _straw: ShaderMaterial
var _high := PackedFloat32Array() ## How far the sheet stands out, per point.
var _grid := PackedByteArray()
var _wide := 0
var _tall := 0 ## Of the sheet, in tiles.


func _ready() -> void:
	stack = HayStack.new()
	add_child(stack)
	for m: ShaderMaterial in [stack.material, stack.straw, stack.planks]:
		m.set_shader_parameter("lit_a", OutsideView.all_lit())
		m.set_shader_parameter("lit_b", OutsideView.all_lit())
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/outside_hay.gdshader")
	_mat.set_shader_parameter("packed_tex", preload("res://assets/textures/hay_packed.png"))
	_mat.set_shader_parameter("loose_tex", preload("res://assets/textures/hay_loose.png"))
	_straw = ShaderMaterial.new()
	_straw.shader = preload("res://shaders/outside_straw.gdshader")
	_sheet = MeshInstance3D.new()
	_sheet.material_override = _mat
	add_child(_sheet)


## untouched: the grid of a stack that nobody has been at.
func build(w: int, h: int, untouched: PackedByteArray) -> void:
	stack.build(w, h, untouched)
	_wide = w
	_tall = stack.floor_row
	for m: ShaderMaterial in [_mat, _straw]:
		for key: String in ["tiles", "tiles_size", "middle"]:
			m.set_shader_parameter(key, stack.material.get_shader_parameter(key))
	_plant(untouched)


## grid: what is known of it, with hay wherever nobody has looked.
func show_hay(grid: PackedByteArray, loose: PackedByteArray, marks: PackedByteArray, at_once: bool) -> void:
	stack.show_hay(grid, loose, marks, at_once)
	if grid == _grid:
		return
	_grid = grid
	_lay()
	_settle_stalks()


# --- The sheet ---------------------------------------------------------------------------------------------------

func _is_open(x: int, y: int) -> bool:
	if y >= _tall:
		return false
	return x < 0 or x >= _wide or y < 0 or _grid[y * _wide + x] == HaystackState.Tile.OPEN


## How far a point is from the nearest open tile. x: one that is outside the stack, y: one that was dug.
func _room(at: Vector2) -> Vector2:
	var out := Vector2(3.0, 3.0)
	var cx := floori(at.x)
	var cy := floori(at.y)
	for y in range(cy - 3, cy + 4):
		for x in range(cx - 3, cx + 4):
			if not _is_open(x, y):
				continue
			var d := Vector2(maxf(maxf(x - at.x, at.x - x - 1.0), 0.0), maxf(maxf(y - at.y, at.y - y - 1.0), 0.0)).length()
			if x < 0 or x >= _wide or y < 0 or stack.outside[y * _wide + x]:
				out.x = minf(out.x, d)
			else:
				out.y = minf(out.y, d)
	return out


func _lay() -> void:
	var nx := _wide * PER + 1
	var ny := _tall * PER + 1
	_high.resize(nx * ny)
	for j in ny:
		for i in nx:
			var at := Vector2(i, j) / PER
			var d := _room(at)
			var a := 1.0 - clampf(d.x / 2.6, 0.0, 1.0)
			var h := BULGE * sqrt(maxf(0.0, 1.0 - pow(a, 2.3)))
			h += 0.35 * exp(-(_tall - at.y) * 1.1) * smoothstep(0.0, 1.0, d.x) # it spreads a little at the foot
			h += (sin(at.x * 1.9 + at.y) + sin(at.y * 2.6 - at.x * 0.8)) * 0.045 * smoothstep(0.0, 0.8, d.x)
			_high[j * nx + i] = maxf(h * smoothstep(-0.02, 0.42, d.y), 0.015)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for j in ny:
		for i in nx:
			var x0 := maxi(i - 1, 0)
			var x1 := mini(i + 1, nx - 1)
			var y0 := maxi(j - 1, 0)
			var y1 := mini(j + 1, ny - 1)
			verts.append(Vector3(float(i) / PER, 7.0 - float(j) / PER, _high[j * nx + i]))
			normals.append(Vector3(-(_high[j * nx + x1] - _high[j * nx + x0]) * PER / (x1 - x0), (_high[y1 * nx + i] - _high[y0 * nx + i]) * PER / (y1 - y0), 1.0).normalized())
			if i and j:
				var k := j * nx + i
				index.append_array([k - nx - 1, k - nx, k, k - nx - 1, k, k - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sheet.mesh = m


func height(at: Vector2) -> float:
	if _high.is_empty():
		return 0.0
	var nx := _wide * PER + 1
	var ny := _tall * PER + 1
	var x := clampf(at.x * PER, 0.0, nx - 1.001)
	var y := clampf(at.y * PER, 0.0, ny - 1.001)
	var k := int(y) * nx + int(x)
	return lerpf(lerpf(_high[k], _high[k + 1], fmod(x, 1.0)), lerpf(_high[k + nx], _high[k + nx + 1], fmod(x, 1.0)), fmod(y, 1.0))


func point(at: Vector2, lift := 0.0) -> Vector3:
	return Vector3(at.x, 7.0 - at.y, height(at) + lift)


## Where a ray meets the front, in the grid, or null.
func hit(from: Vector3, way: Vector3) -> Variant:
	var t := (2.4 - from.z) / way.z
	var step := 0.04 / absf(way.z)
	for i in 70:
		var p := from + way * t
		if p.z <= height(Vector2(p.x, 7.0 - p.y)):
			return Vector2(p.x, 7.0 - p.y)
		t += step
	return null


# --- Stalks ------------------------------------------------------------------------------------------------------

func _plant(untouched: PackedByteArray) -> void:
	for torn in 2:
		var many := roundi((46 if torn == 0 else 26) * Graphics.share())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = HayStack._stalks(4, 0.5, 0.015, 0.28, -0.12, 13) if torn == 0 else HayStack._stalks(5, 0.55, 0.016, 0.75, 0.4, 14)
		var tiles: Array[Vector2i] = []
		for i in untouched.size():
			if untouched[i] == HaystackState.Tile.HAY:
				@warning_ignore("integer_division")
				tiles.append(Vector2i(i % _wide, i / _wide))
		mm.instance_count = tiles.size() * many
		for i in mm.instance_count:
			@warning_ignore("integer_division")
			var tile := tiles[i / many]
			mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 71), torn, tile.x, tile.y))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = _straw
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.custom_aabb = AABB(Vector3(-1, stack.ground() - 1, -1), Vector3(_wide + 2, 12, 5))
		inst.set_meta("tiles", tiles)
		inst.set_meta("many", many)
		add_child(inst)
		_stalks.append(inst)


## They stand on the sheet, wherever that is now.
func _settle_stalks() -> void:
	for torn in 2:
		var inst := _stalks[torn]
		var tiles: Array[Vector2i] = inst.get_meta("tiles")
		var many: int = inst.get_meta("many")
		for i in inst.multimesh.instance_count:
			@warning_ignore("integer_division")
			var tile := tiles[i / many]
			var at := Vector2(tile) + Vector2(MeshKit.rnd(i, 72), MeshKit.rnd(i, 73))
			var side := MeshKit.rnd(i, 74) - 0.5
			var way := Vector3(side * 0.5 + (at.x - _wide * 0.5) * 0.05, -1.0, 0.24 + 0.2 * MeshKit.rnd(i, 75))
			if torn:
				way = Vector3(side * 1.8, MeshKit.rnd(i, 76) - 0.6, 0.55)
			inst.multimesh.set_instance_transform(i, Transform3D(HayStack._point(way).scaled(Vector3.ONE * (0.7 + 0.5 * MeshKit.rnd(i, 77))), point(at, -0.03)))
