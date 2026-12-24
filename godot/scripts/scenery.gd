class_name Scenery
extends Node3D
## Everything that does not follow from the tiles alone: the yard, the well above ground, the hills and the road,
## where the lantern on its way here is the clock.

const EYE := Vector3(20, 2.2, 47) ## Where the hills are composed from: the standard view.
const TURNED_EYE := Vector3(34.2, 2.2, 45) ## The same while building, where the block is seen from the side.
const ROAD: Array[Vector2] = [Vector2(38.6, 2.75), Vector2(33.5, 2.95), Vector2(29.5, 3.3), Vector2(33, 3.75), Vector2(30, 4.15),
	Vector2(21, 4.05), Vector2(13.5, 4.2), Vector2(10.5, 4.6), Vector2(14.5, 5.05), Vector2(9, 5.45), Vector2(3, 5.75), Vector2(-3, 6.5)]
const DEEP := 150.0
const ROWS := 44
const COLS := 80
const WEST := -130.0
const EAST := 170.0
const FOOT := -2.42 ## How far below the eye the near edge of the meadow lies, in degrees,
const CREST := 0.95 ## and how far above it the furthest field.
const HOUSE_WAY := 0.36 ## The farm stands where the road has come this far.
const BACK_LAYER := 2 ## What stands in the open is also lit from behind, by the moon in the picture.

var matte: Shader = preload("res://shaders/matte.gdshader")
var road_points := PackedVector3Array()
var _road_len := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _cut_materials: Array[ShaderMaterial] = []
var _lit_materials: Array[ShaderMaterial] = []

var _curb_front: MeshInstance3D
var _well_top: MeshInstance3D
var _heap: MeshInstance3D
var _heap_size := -1
var _posts: Array[Node3D] = []
var _party: RoadParty
var life: Wildlife
var buried: Buried
var _way := 0.0
var calm := false ## The search is over and he has gone: the night breathes out.
var _hush := false
var _windy: Array[ShaderMaterial] = []
var _blown_mats: Dictionary[ShaderMaterial, float] = {}
var _mist: Array[MeshInstance3D] = []
var _mist_mats: Array[ShaderMaterial] = []
var _ridge_mats: Array[StandardMaterial3D] = []
var _rain: MultiMeshInstance3D
var _leaves: MultiMeshInstance3D
var _grass_on: MultiMeshInstance3D
var _fringe: MultiMeshInstance3D
var _tufts: Array[MultiMeshInstance3D] = []
var _window: MeshInstance3D
var _window_light := 1.0
var _house := Vector3.ZERO
var _weather := Weather.new()
var _preview: MeshInstance3D
var _rope: MeshInstance3D
var _bushes: Array[MeshInstance3D] = []
var bush_layer := -1 ## Only the bushes of this layer are drawn in full, or all of them.


func _ready() -> void:
	_land()
	_road()
	_ridges()
	_farm()
	_trees()
	_grass()
	_well()
	_fences()
	_heap = _add(null, Color.WHITE, 1)
	_banks()
	_make_rider()
	life = Wildlife.new()
	add_child(life)
	life.build(self)
	buried = Buried.new()
	add_child(buried)
	buried.build(self)
	_rain = _carried(620, Vector2(0.012, 0.55), Color(0.62, 0.74, 0.86, 0.26), Vector3(2.2, -17.0, 0.0), 0.0)
	_leaves = _carried(70, Vector2(0.10, 0.06), Color(0.34, 0.33, 0.30, 0.9), Vector3(9.0, -0.7, 0.0), 5.0)
	set_weather(_weather)
	Graphics.bus.changed.connect(_quality)
	_quality()


## The weather of the night: only the look of things.
func set_weather(w: Weather) -> void:
	_weather = w
	for m in _windy:
		m.set_shader_parameter("wind", w.wind)
		m.set_shader_parameter("cloud_cover", w.clouds)
	for m in _blown_mats:
		m.set_shader_parameter("sway", _blown_mats[m] * (0.35 + w.wind))
	for m in _mist_mats:
		m.set_shader_parameter("wind", w.wind)
		m.set_shader_parameter("amount", w.mist)
		m.set_shader_parameter("colour", w.haze.lerp(w.tint, 0.22))
	for r in _ridge_mats.size():
		_ridge_mats[r].albedo_color = w.haze.lerp(w.sky_low, 0.25 + r * 0.28)
	_rain.visible = w.rain > 0.0
	_rain.transparency = 1.0 - minf(1.0, w.rain) # it thins out in the morning
	_leaves.visible = w.leaves > 0.0
	life.set_weather(w)


## Fewer blades and banks of mist on a slow computer.
func _quality() -> void:
	var part: float = [0.45, 0.75, 1.0][Graphics.level]
	for g in _tufts:
		g.multimesh.visible_instance_count = int(g.multimesh.instance_count * part)
	_rain.multimesh.visible_instance_count = int(_rain.multimesh.instance_count * part)
	for i in _mist.size():
		_mist[i].visible = Graphics.level > 0 or i % 2 == 0


func cut_materials() -> Array[ShaderMaterial]:
	return _cut_materials


func lit_materials() -> Array[ShaderMaterial]:
	return _lit_materials


func _material(tint: Color, mask: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = matte
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("mask_mode", mask)
	_lit_materials.append(m)
	return m


func _add(mesh: Mesh, tint: Color, mask: int, parent: Node = self) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = _material(tint, mask)
	i.layers = 1 | BACK_LAYER
	parent.add_child(i)
	return i


# --- Hills ------------------------------------------------------------------------------------------------------

## The way up the picture, in degrees, for a height on the browser version's sheet.
static func _rise(y: float) -> float:
	return 0.62 - (y - 2.75) * 0.80


static func _depth_for(rise: float) -> float:
	return DEEP * pow(clampf((rise - FOOT) / (CREST - FOOT), 0.0, 1.0), 1.0 / 0.6)


static func _height(x: float, d: float) -> float:
	var rise := lerpf(FOOT, CREST, pow(d / DEEP, 0.6))
	var y := EYE.y + (52.0 + d) * tan(deg_to_rad(rise))
	var soft := smoothstep(1.0, 30.0, d)
	return y + soft * (sin(x * 0.055 + d * 0.03) * 0.9 + sin(x * 0.13 - d * 0.05 + 2.0) * 0.45) * (0.35 + d / DEEP)


static func _row(j: int) -> float:
	return DEEP * pow(float(j) / ROWS, 1.7)


func _land() -> void:
	var step := (EAST - WEST) / COLS
	for j in ROWS + 1:
		for i in COLS + 1:
			_heights.append(_height(WEST + i * step, _row(j)))
	var kit := MeshKit.new()
	for j in ROWS:
		for i in COLS:
			var x0 := WEST + i * step
			var a := Vector3(x0, _heights[j * (COLS + 1) + i], -5.0 - _row(j))
			var b := Vector3(x0 + step, _heights[j * (COLS + 1) + i + 1], -5.0 - _row(j))
			var c := Vector3(x0 + step, _heights[(j + 1) * (COLS + 1) + i + 1], -5.0 - _row(j + 1))
			var d := Vector3(x0, _heights[(j + 1) * (COLS + 1) + i], -5.0 - _row(j + 1))
			kit.tri(a, b, c, Vector3.UP, Color(0, MeshKit.rnd(i, j), 0))
			kit.tri(a, c, d, Vector3.UP, Color(0, MeshKit.rnd(i, j, 2), 0))
	for i in COLS: # the face of the cliff
		var x0 := WEST + i * step
		kit.quad(Vector3(x0, 0, -5.4), Vector3(x0 + step, 0, -5.4), Vector3(x0 + step, -60, -5.4), Vector3(x0, -60, -5.4), Vector3.BACK, Color(0, 0.5, 0))
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/land.gdshader")
	m.material_override = mat
	m.layers = 1 | BACK_LAYER
	_windy.append(mat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## The height of the built surface, facets and all.
func ground(x: float, z: float) -> float:
	var d := -z - 5.0
	if d <= 0.0:
		return 0.0
	var step := (EAST - WEST) / COLS
	var u := clampf((x - WEST) / step, 0.0, COLS - 0.001)
	var j := 0
	while j < ROWS - 1 and _row(j + 1) < d:
		j += 1
	var v := clampf((d - _row(j)) / (_row(j + 1) - _row(j)), 0.0, 1.0)
	var i := int(u)
	u -= i
	var a := _heights[j * (COLS + 1) + i]
	var b := _heights[j * (COLS + 1) + i + 1]
	var c := _heights[(j + 1) * (COLS + 1) + i + 1]
	var e := _heights[(j + 1) * (COLS + 1) + i]
	return a + (b - a) * u + (c - b) * v if u > v else a + (e - a) * v + (c - e) * u


func _road() -> void:
	for i in ROAD.size() - 1:
		var p0 := ROAD[maxi(0, i - 1)]
		var p3 := ROAD[mini(ROAD.size() - 1, i + 2)]
		for k in 40:
			var q := ROAD[i].cubic_interpolate(ROAD[i + 1], p0, p3, k / 40.0)
			_road_point(q)
	_road_point(ROAD[-1])
	_road_len.append(0.0)
	# measured as the eye sees it, so the light moves evenly across the picture
	for i in range(1, road_points.size()):
		var a := road_points[i - 1] - EYE
		var b := road_points[i] - EYE
		_road_len.append(_road_len[-1] + a.angle_to(b))
	var kit := MeshKit.new()
	for i in range(1, road_points.size() - 1):
		var before := (road_points[i] - road_points[i - 1]) * Vector3(1, 0, 1)
		var after := (road_points[i + 1] - road_points[i]) * Vector3(1, 0, 1)
		var s0 := before.normalized().cross(Vector3.UP) * _half_width(road_points[i - 1])
		var s1 := after.normalized().cross(Vector3.UP) * _half_width(road_points[i])
		var a := road_points[i - 1]
		var b := road_points[i]
		kit.quad(_lay(a - s0), _lay(a + s0), _lay(b + s1), _lay(b - s1), Vector3.UP, Color(1, 1, 1))
	var road := _add(kit.mesh(), Color("8b9499"), 0)
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _half_width(p: Vector3) -> float:
	return 0.35 + absf(p.z) * 0.012


func _lay(p: Vector3) -> Vector3:
	return Vector3(p.x, ground(p.x, p.z) + 0.05 + absf(p.z) * 0.0035, p.z)


func _road_point(q: Vector2) -> void:
	var d := _depth_for(_rise(q.y))
	# the far end is pulled to the left, so that the light can be seen from the start in the turned view of the building
	var x := 20.0 + (q.x - 20.0) * 0.9 * (52.0 + d) / 47.0 - d * 0.36
	road_points.append(Vector3(x, ground(x, -5.0 - d) + 0.05, -5.0 - d))


func road_at(way: float) -> Vector3:
	var want := clampf(way, 0.0, 1.0) * _road_len[-1]
	var i := maxi(1, _road_len.bsearch(want))
	i = mini(i, _road_len.size() - 1)
	return road_points[i - 1].lerp(road_points[i], clampf((want - _road_len[i - 1]) / maxf(_road_len[i] - _road_len[i - 1], 0.00001), 0.0, 1.0))


## Three lines of hills, each paler than the one before it, with the mist lying at their feet. The nearest carries a wood.
func _ridges() -> void:
	for r in 3:
		var far := 175.0 + r * 45.0
		var kit := MeshKit.new()
		var last := Vector3.ZERO
		var fine := 5 if r == 0 else 1
		for i in 90 * fine:
			var x := -260.0 + i * 6.4 / fine
			var rise := 0.62 + r * 0.30 + sin(x * 0.021 + r * 2.4) * 0.30 + sin(x * 0.05 + r) * 0.12
			if r == 0: # the tops of the trees
				rise += (0.04 + 0.16 * MeshKit.rnd(i, 7)) * (1.0 if i % 2 else 0.25) * smoothstep(-0.3, 0.3, sin(x * 0.034 + 1.0))
			else:
				rise += (MeshKit.rnd(i, r) - 0.5) * 0.05
			var p := Vector3(x, EYE.y + (52.0 + far) * tan(deg_to_rad(rise)), -5.0 - far)
			if i:
				kit.quad(last, p, p + Vector3(0, -7, 1), last + Vector3(0, -7, 1), Vector3.BACK, Color.WHITE)
				kit.quad(last + Vector3(0, -7, 1), p + Vector3(0, -7, 1), p + Vector3(0, -60, 8), last + Vector3(0, -60, 8), Vector3.BACK, Color(1.5, 1.5, 1.5))
			last = p
		for i in kit.verts.size(): # dark along the top, paler where the mist begins
			kit.colors[i] = Color(0.62, 0.64, 0.70) if (i % 12) in [0, 1, 2, 3, 4, 5] and kit.verts[i].z < -5.0 - far + 0.5 else Color(1.0, 1.0, 1.0)
		var m := MeshInstance3D.new()
		m.mesh = kit.mesh()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
		mat.vertex_color_use_as_albedo = true
		m.material_override = mat
		_ridge_mats.append(mat)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


## Banks of mist between the hills, one behind the other.
func _banks() -> void:
	for at: Array in [[-17.0, 2.4, 0.55], [-36.0, 3.8, 0.8], [-62.0, 5.0, 1.0], [-95.0, 6.5, 1.0], [-138.0, 8.5, 1.0], [-172.0, 12.0, 1.0]]:
		var z: float = at[0]
		var high: float = at[1]
		var m := bank(Vector2(330.0, high), at[2])
		m.position = Vector3(20.0, ground(20.0, z) + high * 0.36, z)
		add_child(m)
		_mist.append(m)
		_mist_mats.append(m.material_override)


## One bank of mist, for any landscape.
static func bank(size: Vector2, thick: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := MeshInstance3D.new()
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/mist.gdshader")
	m.material_override = mat
	m.transparency = 1.0 - thick
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Rain or leaves: a box full of them above the yard, moved by the shader alone.
func _carried(count: int, size: Vector2, colour: Color, speed: Vector3, tumble: float) -> MultiMeshInstance3D:
	var inst := carried(count, size, colour, speed, tumble)
	add_child(inst)
	return inst


static func carried(count: int, size: Vector2, colour: Color, speed: Vector3, tumble: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 101), MeshKit.rnd(i, 102), MeshKit.rnd(i, 103), MeshKit.rnd(i, 104)))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/drops.gdshader")
	mat.set_shader_parameter("colour", colour)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("tumble", tumble)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.custom_aabb = AABB(Vector3(-10, 0, -24), Vector3(60, 9, 24))
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst


## A farm beside the road. Somebody there is still up, until the lantern comes near.
func _farm() -> void:
	var on := road_at(HOUSE_WAY)
	var z := on.z - 6.0
	var x := on.x + 3.0
	_house = Vector3(x, ground(x, z) - 0.1, z)
	var m := _add(farm_kit().mesh(), Color.WHITE, 0)
	m.position = _house
	m.scale = Vector3.ONE * 0.78
	m.rotation.y = 0.28
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window = farm_window()
	m.add_child(_window)


## A house and its shed, with the front along z.
static func farm_kit() -> MeshKit:
	var kit := MeshKit.new()
	var wall := Color("6f757c")
	var roof := Color("3f4350")
	kit.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0)), Vector3(5.2, 2.2, 3.2), wall)
	for side: float in [-1.0, 1.0]:
		kit.quad(Vector3(-2.85, 2.0, side * 1.95), Vector3(2.85, 2.0, side * 1.95), Vector3(2.7, 4.0, 0), Vector3(-2.7, 4.0, 0), Vector3(0, 1, side), roof)
		kit.tri(Vector3(side * 2.6, 2.2, -1.6), Vector3(side * 2.6, 2.2, 1.6), Vector3(side * 2.6, 3.95, 0), Vector3(side, 0, 0), wall * 0.9)
	kit.box(Transform3D(Basis.IDENTITY, Vector3(1.5, 4.0, 0)), Vector3(0.6, 1.3, 0.6), wall * 0.8)
	kit.box(Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.8, 1.62)), Vector3(0.8, 1.6, 0.1), Color("353a44"))
	kit.box(Transform3D(Basis.IDENTITY, Vector3(-4.6, 0.8, 0.3)), Vector3(3.2, 1.6, 2.6), wall * 0.75) # the shed
	kit.quad(Vector3(-6.4, 1.5, 1.9), Vector3(-2.7, 1.5, 1.9), Vector3(-2.7, 2.5, -1.2), Vector3(-6.4, 2.5, -1.2), Vector3(0, 1, 0.4), roof * 0.9)
	return kit


static func farm_window() -> MeshInstance3D:
	var pane := QuadMesh.new()
	pane.size = Vector2(0.85, 0.85)
	var window := MeshInstance3D.new()
	window.mesh = pane
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.disable_fog = true
	window.material_override = lit
	window.position = Vector3(1.35, 1.25, 1.66)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := glow_sprite(5.0)
	(glow.material_override as StandardMaterial3D).no_depth_test = false
	glow.position.z = 0.24
	window.add_child(glow)
	return window


## on: how much of the candle is left, 0 to 1.
static func light_window(window: MeshInstance3D, on: float) -> void:
	var f := on * (0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.005))
	(window.material_override as StandardMaterial3D).albedo_color = Color(0.10, 0.12, 0.16).lerp(Color(1.05, 0.93, 0.74), f)
	(window.get_child(0) as Sprite3D).modulate = Color(1.0, 0.95, 0.85, 0.34 * f)


static func model(path: String) -> Mesh:
	var root: Node = (load("res://assets/models/" + path + ".gltf") as PackedScene).instantiate()
	var found := root.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh
	root.free()
	return mesh


func _scatter(mesh: Mesh, places: Array[Transform3D], tint: Color, texture: String, shadow: bool) -> ShaderMaterial:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	var mat := _material(tint, 0)
	mat.set_shader_parameter("palette", load("res://assets/models/" + texture))
	mat.set_shader_parameter("recolour", 1.0)
	inst.material_override = mat
	inst.layers = 1 | BACK_LAYER
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mat


## Lets it move in the wind. by: how far its top goes.
func _blown(mat: ShaderMaterial, mesh: Mesh, by: float) -> void:
	mat.set_shader_parameter("sway", by)
	mat.set_shader_parameter("tall", mesh.get_aabb().end.y)
	_blown_mats[mat] = by


func _trees() -> void:
	var kinds: Array[String] = ["tree_pine_orange_large", "tree_pine_orange_medium", "tree_pine_orange_small"]
	for k in 3:
		var mesh := model(kinds[k])
		var size := mesh.get_aabb().size.y
		var near: Array[Transform3D] = []
		var far: Array[Transform3D] = []
		for i in 170:
			var x := -90.0 + MeshKit.rnd(i, k, 1) * 220.0
			var d := 9.0 + pow(MeshKit.rnd(i, k, 2), 1.3) * 132.0
			# they grow in stands, away from the road and never between the eye and the yard
			if sin(x * 0.09 + d * 0.06) + sin(x * 0.031 + 1.3) < 0.35:
				continue
			if d < 26.0 and x > -9.0 and x < 47.0:
				continue
			var p := Vector3(x, 0, -5.0 - d)
			var free := true
			for r in range(0, road_points.size(), 6):
				var q := road_points[r]
				var gap := Vector2(q.x - p.x, q.z - p.z)
				# a tree in front of the road would hide the light
				if absf(gap.x) < 2.5 + d * 0.02 and gap.y < 2.0 and gap.y > -9.0 - d * 0.3:
					free = false
					break
			for r in range(0, int(road_points.size() * 0.36), 4): # and in the turned view, over the first part of the way
				var q := road_points[r] - TURNED_EYE
				var own := p - TURNED_EYE
				if own.z > q.z and absf(own.x / -own.z - q.x / -q.z) < 1.6 / -own.z + 0.004 and MeshKit.rnd(i, k, 8) > 0.12:
					free = false
					break
			if not free or (absf(p.x - _house.x) < 9.0 and p.z > _house.z - 5.0 and p.z < _house.z + 22.0):
				continue
			p.y = ground(p.x, p.z) - 0.1
			var tall := (2.2 + MeshKit.rnd(i, k, 3) * 1.8) * (1.0 + d * 0.004)
			var t := Transform3D(Basis(Vector3.UP, MeshKit.rnd(i, k, 4) * TAU).scaled(Vector3.ONE * tall / size), p)
			(near if d < 45.0 else far).append(t)
		_blown(_scatter(mesh, near, Color("2b433f"), "halloweenbits_texture.png", true), mesh, 0.14)
		_blown(_scatter(mesh, far, Color("263c40"), "halloweenbits_texture.png", false), mesh, 0.12)
	var bare := model("tree_dead_large")
	_scatter(bare, [Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 5.4 / bare.get_aabb().size.y), Vector3(7.2, ground(7.2, -10.5), -10.5)),
		Transform3D(Basis(Vector3.UP, 2.9).scaled(Vector3.ONE * 4.0 / bare.get_aabb().size.y), Vector3(43.5, ground(43.5, -9.0), -9.0))],
		Color("3a4249"), "halloweenbits_texture.png", true)
	var rock := model("rock_single_C")
	var rocks: Array[Transform3D] = []
	for i in 40:
		var x := -20.0 + MeshKit.rnd(i, 5) * 80.0
		var z := -5.8 - MeshKit.rnd(i, 6) * 22.0
		rocks.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * (0.25 + MeshKit.rnd(i, 7) * 0.6) / rock.get_aabb().size.y), Vector3(x, ground(x, z) - 0.05, z)))
	_scatter(rock, rocks, Color("56646f"), "hexagons_medieval.png", true)


func _fences() -> void:
	var kinds: Array[String] = ["fence", "fence_broken"]
	for k in 2:
		var mesh := model(kinds[k])
		var box := mesh.get_aabb()
		var size := 0.85 / box.size.y
		var wide := box.size.x * size
		var places: Array[Transform3D] = []
		for i in 40:
			var x := -8.0 + i * wide * 0.97
			if x > 49.0 or (i * 7) % 13 == 5: # gaps
				continue
			if ((i * 5) % 11 == 3) != (k == 1):
				continue
			var z := -7.4 + sin(x * 0.4) * 0.2
			places.append(Transform3D(Basis(Vector3.UP, (MeshKit.rnd(i, 3) - 0.5) * 0.09).rotated(Vector3.BACK, (MeshKit.rnd(i, 9) - 0.5) * 0.07).scaled(Vector3.ONE * size), Vector3(x, ground(x, z) - 0.03, z)))
		_scatter(mesh, places, Color("6d6a66"), "halloweenbits_texture.png", true)


func _grass() -> void:
	var kit := MeshKit.new()
	for b in 3:
		var turn := Basis(Vector3.UP, b * 2.1)
		var lean := turn * Vector3(0.05, 0.0, 0.03)
		var foot := turn * Vector3(0.022, 0, 0)
		kit.verts.append_array([lean * 0.6 - foot, lean * 0.6 + foot, lean * 2.2 + Vector3(0, 0.15 + b * 0.035, 0)])
		kit.normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		kit.colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		kit.uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = kit.mesh()
	var places: Array[Transform3D] = []
	for i in 9000:
		var x := MeshKit.rnd(i, 51) * 40.0
		var z := -MeshKit.rnd(i, 52) * 5.0
		if i > 5200:
			x = -30.0 + MeshKit.rnd(i, 53) * 100.0
			z = -5.0 - pow(MeshKit.rnd(i, 54), 1.6) * 24.0
		if absf(x - 20.5) < 0.85 and absf(z + 2.5) < 0.85:
			continue
		var tall := 0.6 + MeshKit.rnd(i, 55) * 0.9
		if sin(x * 0.7) * sin(x * 0.23 + z) > 0.45:
			tall *= 1.5
		places.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3(tall, tall, tall)), Vector3(x, ground(x, z), z)))
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 56), 0, 0))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/grass.gdshader")
	inst.material_override = mat
	inst.layers = 1 | BACK_LAYER
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	_cut_materials.append(mat)
	_windy.append(mat)
	_tufts.append(inst)
	# the turf that hangs over the edge of the cut, wherever that is now
	var edge := MultiMesh.new()
	edge.transform_format = MultiMesh.TRANSFORM_3D
	edge.use_custom_data = true
	edge.mesh = kit.mesh()
	edge.instance_count = 900
	for i in edge.instance_count:
		var x := MeshKit.rnd(i, 57) * 40.0
		var tall := 0.55 + MeshKit.rnd(i, 58) * 0.7
		var over := 0.3 + MeshKit.rnd(i, 59) * (1.9 if i % 3 == 0 else 0.7) # some stand, some droop
		if absf(x - 20.5) < 1.2:
			tall = 0.001
		edge.set_instance_transform(i, Transform3D((Basis(Vector3.RIGHT, over) * Basis(Vector3.UP, i)).scaled(Vector3.ONE * tall), Vector3(x, -0.02 - 0.05 * MeshKit.rnd(i, 60), -0.05 * MeshKit.rnd(i, 61))))
		edge.set_instance_custom_data(i, Color(MeshKit.rnd(i, 62) * 0.8, 0, 0))
	_fringe = MultiMeshInstance3D.new()
	_fringe.multimesh = edge
	var own := ShaderMaterial.new()
	own.shader = mat.shader
	_fringe.material_override = own
	_fringe.layers = 1 | BACK_LAYER
	_fringe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fringe)
	_windy.append(own)
	_tufts.append(_fringe)


# --- The yard ---------------------------------------------------------------------------------------------------

func _well() -> void:
	var mid := Vector3(20.5, 0, -2.5)
	var stone := Color("76858f")
	var back := MeshKit.new()
	var front := MeshKit.new()
	for row in 2:
		for side in 4:
			for k in 3:
				var along := (k - 1) * 0.47 + (0.1 if row else -0.1)
				var turn := Basis(Vector3.UP, side * PI / 2)
				var at := mid + turn * Vector3(along, 0.13 + row * 0.25, -0.66)
				var kit := front if side == 2 else back
				kit.box(Transform3D(turn, at), Vector3(0.46, 0.245, 0.27), stone * (0.68 + 0.32 * MeshKit.rnd(side, k, row)), 0.06, side * 20 + row * 5 + k)
	var wood := Color("a08d70")
	var dark := Color("65594b")
	for x: float in [-0.68, 0.68]:
		back.box(Transform3D(Basis.IDENTITY, mid + Vector3(x, 0.95, -0.35)), Vector3(0.11, 1.9, 0.11), dark, 0.02, 3)
	back.bar(mid + Vector3(-0.8, 1.42, -0.35), mid + Vector3(0.92, 1.42, -0.35), 0.055, 0.055, 8, wood)
	back.bar(mid + Vector3(0.92, 1.42, -0.35), mid + Vector3(0.92, 1.2, -0.35), 0.03, 0.03, 6, dark)
	back.bar(mid + Vector3(-0.2, 1.42, -0.35), mid + Vector3(0.2, 1.42, -0.35), 0.085, 0.085, 8, Color("b5a98e"))
	# the roof: two slopes of shingles, a little uneven
	for slope: float in [-1.0, 1.0]:
		for row in 3:
			for k in 6:
				var tone := 0.72 + 0.28 * MeshKit.rnd(k, row, int(slope) + 4)
				var tilt := Basis(Vector3.RIGHT, slope * 0.62)
				var out := 0.16 + row * 0.27
				var at := mid + Vector3(-0.875 + k * 0.35, 2.42 - row * 0.185, -0.35 + slope * out)
				back.box(Transform3D(tilt.rotated(Vector3.UP, (MeshKit.rnd(k, row, 3) - 0.5) * 0.05), at), Vector3(0.335, 0.045, 0.37), wood * tone, 0.03, k * 9 + row)
	back.box(Transform3D(Basis.IDENTITY, mid + Vector3(0, 2.52, -0.35)), Vector3(2.15, 0.07, 0.1), dark, 0.02, 8)
	_well_top = _add(back.mesh(), Color.WHITE, 0)
	_curb_front = _add(front.mesh(), Color.WHITE, 0)
	_rope = _add(null, Color("b5a98e"), 0)
	set_rope(3.4)


## How far down the shaft the rope hangs.
func set_rope(to: float) -> void:
	var kit := MeshKit.new()
	kit.bar(Vector3(20.5, 1.38, -2.78), Vector3(20.5, -to, -2.78), 0.022, 0.022, 5, Color.WHITE)
	_rope.mesh = kit.mesh()


func set_bushes(at: Array[Vector2i]) -> void:
	for b in _bushes:
		b.queue_free()
	_bushes.clear()
	for n in at.size():
		var kit := MeshKit.new()
		for i in 11:
			var a := i * 2.4 + n
			var far := 0.0 if i == 0 else 0.2 + 0.28 * MeshKit.rnd(n, i, 1)
			var r := 0.24 + 0.13 * MeshKit.rnd(n, i, 2)
			var p := Vector3(cos(a) * far * 1.25, 0.2 + (0.5 - far) * 0.75 * MeshKit.rnd(n, i, 3) + 0.05, sin(a) * far * 0.9)
			kit.ball(Transform3D(Basis(Vector3(1, 1, 0).normalized(), i), p), Vector3(r, r * 0.86, r), 5, 8, Color("48695f") * (0.62 + 0.5 * MeshKit.rnd(n, i, 4)), 0.35, n * 20 + i)
		var b := _add(kit.mesh(), Color.WHITE, 0)
		b.position = Vector3(at[n].x + 0.5, 0, -at[n].y - 0.5)
		_bushes.append(b)


func set_heap(tiles: int) -> void:
	if tiles == _heap_size:
		return
	_heap_size = tiles
	var kit := MeshKit.new()
	if tiles > 0:
		var a := sqrt(tiles)
		var w := 0.55 + a * 0.34
		var h := minf(3.2, a * 0.3)
		var mid := Vector3(21.7 + w, 0, -2.15 - w * 0.86)
		var t := Transform3D(Basis.IDENTITY, mid)
		kit.lathe(t, [Vector2(w, -0.02), Vector2(w * 0.8, h * 0.2), Vector2(w * 0.5, h * 0.62), Vector2(w * 0.24, h * 0.93), Vector2(0.001, h)], 13, Color("6a616c"), 0.8, 0.16)
		for i in kit.verts.size(): # nothing thrown up with a spade is round
			var v := kit.verts[i]
			var a2 := roundi(v.x * 50.0)
			var b2 := roundi(v.z * 50.0)
			if v.y > 0.03:
				kit.verts[i] = v + Vector3(MeshKit.rnd(a2, b2) - 0.5, MeshKit.rnd(b2, a2) - 0.6, MeshKit.rnd(a2, b2, 2) - 0.5) * 0.2 * minf(1.0, h)
		for i in range(0, kit.verts.size(), 3):
			var n := (kit.verts[i + 2] - kit.verts[i]).cross(kit.verts[i + 1] - kit.verts[i]).normalized()
			for k in 3:
				kit.normals[i + k] = n
		for i in 10 + tiles * 3: # clods, thrown on by the spade
			var turn := MeshKit.rnd(i, 3) * TAU
			var out := sqrt(MeshKit.rnd(i, 8))
			var p := Vector3(cos(turn) * w * out * 1.08, h * (1.0 - smoothstep(0.0, 1.0, out)) + 0.01, sin(turn) * w * out * 0.86)
			var r := 0.04 + 0.075 * MeshKit.rnd(i, 5)
			kit.ball(Transform3D(Basis(Vector3.UP, i), mid + p), Vector3(r, r * 0.8, r), 3, 5, Color("7b727e") if i % 3 == 0 else Color("4d4651"), 0.5, i)
	_heap.mesh = kit.mesh()


func _process(dt: float) -> void:
	# somebody at the farm blows the candle out in time, and does not light it again while they are about
	var up := _way < HOUSE_WAY - 0.16 and not _hush
	_window_light = move_toward(_window_light, 1.0 if up else 0.0, dt * (3.0 if not up else 0.5))
	light_window(_window, _window_light)


## z is the front of what is left of the block. The turf in front of it is gone, and so is the front of the ring.
func set_cut(z: float) -> void:
	for m in _cut_materials:
		m.set_shader_parameter("cut_z", z + 0.02)
	_fringe.position.z = z
	_curb_front.visible = z > -1.95
	for b in _bushes:
		var gone := b.position.z > z
		var other := bush_layer >= 0 and floori(-b.position.z) != bush_layer # it stands in another layer, and hides nothing in this one
		(b.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.42, 0.5, 0.6) if other else Color(0.6, 0.6, 0.6) if gone else Color.WHITE)
		b.transparency = 0.8 if gone and other else 0.62 if gone else 0.5 if other else 0.0
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if gone else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# what stands over earth that is gone would throw its shadow on the cut
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if z < -2.05 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for m: GeometryInstance3D in [_heap, _well_top, _curb_front, _rope]:
		m.cast_shadow = shadow


# --- The clock --------------------------------------------------------------------------------------------------

static func glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.08, 0.3, 1.0]
	g.colors = [Color(1, 0.95, 0.82, 1), Color(1, 0.8, 0.5, 0.42), Color(1, 0.72, 0.4, 0.1), Color(1, 0.7, 0.36, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


static func glow_sprite(size: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = glow_texture()
	s.pixel_size = size / 256.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = s.texture
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.no_depth_test = true
	s.material_override = m
	return s


func _make_rider() -> void:
	_party = RoadParty.new()
	add_child(_party)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.8
	ring.outer_radius = 1.0
	_preview = MeshInstance3D.new()
	_preview.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffcf8a")
	mat.no_depth_test = true
	mat.disable_fog = true
	_preview.material_override = mat
	_preview.rotation.x = PI / 2
	add_child(_preview)


## How many people come down the road.
func set_people(count: int) -> void:
	_party.set_people(count)


## A post for every four minutes, about one dug tile.
func set_night(minutes: float) -> void:
	for p in _posts:
		p.queue_free()
	_posts.clear()
	var m := 4.0
	while m < minutes:
		var way := 1.0 - m / minutes
		var at := road_at(way)
		var tall := absf(at.z - EYE.z) * 0.0085
		var kit := MeshKit.new()
		kit.bar(Vector3.ZERO, Vector3(0, tall, 0), tall * 0.1, tall * 0.08, 5, Color.WHITE)
		var post := _add(kit.mesh(), Color("b9c9d0"), 0)
		post.position = at + Vector3(0, 0, 0.8 + absf(at.z) * 0.012)
		post.set_meta("way", way)
		(post.material_override as ShaderMaterial).set_shader_parameter("glow", Color(0.6, 0.72, 0.8, 0.45))
		_posts.append(post)
		m += 4.0


## way: 0 at the far end of the road, 1 in the yard. ghost: where the next job would put him, or -1.
func set_clock(way: float, ghost: float, on_road: bool) -> void:
	_way = 0.0 if calm and not on_road else way
	_hush = not on_road and not calm
	_party.visible = on_road
	var left := calm and not on_road
	life.set_patrol(0.0 if left else way, not on_road and not calm)
	var at := road_at(way)
	# with the eye close to the block, the road can lie behind the earth
	var seen := 1.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		var ray := at + Vector3(0, 0.6, 0) - cam.global_position
		var hit := cam.global_position + ray * ((-3.0 - cam.global_position.z) / ray.z)
		seen = smoothstep(-0.4, 0.3, hit.y)
	_party.put(at, road_at(way + 0.004) if way < 0.99 else at * 2.0 - road_at(way - 0.004), at.distance_to(EYE), way, seen)
	for p in _posts:
		p.visible = not on_road or float(p.get_meta("way")) > way
	_preview.visible = on_road and ghost >= 0.0
	if _preview.visible:
		var g := road_at(ghost)
		_preview.position = g + Vector3(0, 0.6, 0)
		_preview.scale = Vector3.ONE * g.distance_to(EYE) * 0.0055
