class_name Farmyard
extends Node3D
## Where the stack stands: a mown field with haycocks, a barn, and the track over the hill on which the lantern is the clock.

const GROUND := -3.0
const EYE := Vector3(16.0, 8.2, 31.5) ## The standard view, from which the track was laid out.
const TRACK: Array[Vector2] = [Vector2(2, -150), Vector2(-25, -146), Vector2(-46, -137), Vector2(-32, -124), Vector2(-9, -113), Vector2(-11, -101),
	Vector2(-30, -91), Vector2(-34, -78), Vector2(-21, -63), Vector2(-14.5, -49), Vector2(-14.5, -36), Vector2(-17, -25), Vector2(-14, -14),
	Vector2(-10, -6), Vector2(-8.5, -0.5)]
const BARN := Vector3(18.5, GROUND, -16.0) ## The middle of its floor.
const HALF := Vector3(8.2, 6.2, 5.0) ## Half its length, the height of the eaves, half its depth.
const RIDGE := 12.0

var points := PackedVector3Array()
var _long := PackedFloat32Array()
var _posts: Array[MeshInstance3D] = []
var life: YardLife
var _party: RoadParty
var _windy: Array[ShaderMaterial] = []
var _mist: Array[MeshInstance3D] = []
var _ridges: Array[StandardMaterial3D] = []
var _rain: MultiMeshInstance3D
var _leaves: MultiMeshInstance3D
var _flies: MultiMeshInstance3D
var _awake := 0.0
var _way := 0.0
var _here := false ## He is in the yard.
var _window: MeshInstance3D
var _window_light := 1.0
var _weather := Weather.new()
var _preview: MeshInstance3D


func _ready() -> void:
	_land()
	_track()
	_hills()
	_barn()
	_cocks()
	_trees()
	_fences()
	_stubble()
	_make_rider()
	life = YardLife.new()
	add_child(life)
	_farm()
	_banks()
	_carry()
	set_weather(_weather)
	Graphics.bus.changed.connect(_quality)
	_quality()


# --- The night ---------------------------------------------------------------------------------------------------

## The weather of the night: only the look of things.
func set_weather(w: Weather) -> void:
	_weather = w
	for m in _windy:
		m.set_shader_parameter("wind", w.wind)
		m.set_shader_parameter("cloud_cover", w.clouds)
	for m in _mist:
		var mat := m.material_override as ShaderMaterial
		mat.set_shader_parameter("wind", w.wind)
		mat.set_shader_parameter("amount", w.mist)
		mat.set_shader_parameter("colour", w.haze.lerp(w.tint, 0.22))
	for r in _ridges.size():
		_ridges[r].albedo_color = w.haze.lerp(w.sky_low, 0.25 + r * 0.28)
	_rain.visible = w.rain > 0.0
	_rain.transparency = 1.0 - minf(1.0, w.rain)
	_leaves.visible = w.leaves > 0.0
	life.wind = w.wind


func _quality() -> void:
	for i in _mist.size():
		_mist[i].visible = Graphics.level > 0 or i % 2 == 0
	_rain.multimesh.visible_instance_count = int(_rain.multimesh.instance_count * [0.45, 0.75, 1.0][Graphics.level])


func _banks() -> void:
	for at: Array in [[-26.0, 2.0, 0.45], [-44.0, 3.4, 0.7], [-68.0, 4.6, 0.9], [-100.0, 6.0, 1.0], [-140.0, 8.0, 1.0], [-172.0, 12.0, 1.0]]:
		var z: float = at[0]
		var m := Scenery.bank(Vector2(330.0, at[1]), at[2])
		m.position = Vector3(-20.0, ground(-20.0, z) + float(at[1]) * 0.34, z)
		add_child(m)
		_mist.append(m)


## What the air carries, and the fireflies along the fence.
func _carry() -> void:
	_rain = Scenery.carried(620, Vector2(0.012, 0.55), Color(0.62, 0.74, 0.86, 0.26), Vector3(2.2, -17.0, 0.0), 0.0)
	_leaves = Scenery.carried(80, Vector2(0.10, 0.06), Color(0.55, 0.50, 0.36, 0.9), Vector3(9.0, -0.7, 0.0), 5.0) # hay, mostly
	for m in [_rain, _leaves]:
		m.position = Vector3(-10, GROUND, 4)
		m.custom_aabb = AABB(Vector3(-20, -2, -30), Vector3(80, 14, 34))
		add_child(m)
	var places := PackedVector3Array()
	for i in 46:
		var x := -34.0 + MeshKit.rnd(i, 81) * 56.0
		var z := -9.0 - pow(MeshKit.rnd(i, 82), 1.4) * 32.0
		if x > BARN.x - HALF.x - 1.0 and z < BARN.z + HALF.z + 1.0:
			x -= 24.0
		places.append(Vector3(x, ground(x, z) + 0.6 + MeshKit.rnd(i, 83) * 1.3, z))
	_flies = Wildlife.flies(places)
	add_child(_flies)


const HOUSE := Vector2(-43.5, -117.0)
const HOUSE_WAY := 0.30 ## The candle is out before the lantern has come this far.


## The neighbours. They are still up, and would rather not be asked.
func _farm() -> void:
	var m := HayProps.instance(Scenery.farm_kit(), _flat(Color.WHITE), self)
	m.position = Vector3(HOUSE.x, ground(HOUSE.x, HOUSE.y) - 0.1, HOUSE.y)
	m.scale = Vector3.ONE * 1.25
	m.rotation.y = 0.35
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window = Scenery.farm_window()
	m.add_child(_window)


func _process(dt: float) -> void:
	var up := _way < HOUSE_WAY and not _here
	_window_light = move_toward(_window_light, 1.0 if up else 0.0, dt * (0.5 if up else 3.0))
	Scenery.light_window(_window, _window_light)
	var near := 1.0 if _here else smoothstep(0.45, 0.92, _way)
	_awake = move_toward(_awake, (1.0 - near) * _weather.fireflies, dt * (0.9 if near > 0.0 else 0.25))
	_flies.visible = _awake > 0.01
	(_flies.material_override as ShaderMaterial).set_shader_parameter("awake", _awake)


## Flat round the stack, then slowly up to the hills.
static func ground(x: float, z: float) -> float:
	var d := maxf(0.0, -z - 9.0)
	var soft := smoothstep(4.0, 34.0, d)
	return GROUND + d * 0.045 * smoothstep(0.0, 24.0, d) + soft * (sin(x * 0.052 + d * 0.035) * 0.75 + sin(x * 0.12 - d * 0.05 + 2.0) * 0.35)


func _flat(tint: Color) -> ShaderMaterial:
	var m := HayProps.matte()
	m.set_shader_parameter("tint", tint)
	return m


func _land() -> void:
	var kit := MeshKit.new()
	var xs := PackedFloat32Array()
	for i in 73:
		xs.append(-150.0 + i * 3.6)
	var zs := PackedFloat32Array([44.0, 32.0]) # as far as the widest view looks down
	for j in 9:
		zs.append(20.0 - j * 3.6)
	for j in range(1, 41):
		zs.append(-8.8 - 165.0 * pow(j / 40.0, 1.6))
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				p.append(Vector3(xs[i + c.x], ground(xs[i + c.x], zs[j + c.y]), zs[j + c.y]))
			kit.tri(p[0], p[1], p[2], Vector3.UP, Color(0, MeshKit.rnd(i, j), 0))
			kit.tri(p[0], p[2], p[3], Vector3.UP, Color(0, MeshKit.rnd(i, j, 2), 0))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/field.gdshader")
	mat.set_shader_parameter("soil", preload("res://assets/textures/Ground103_1K-JPG_Color.jpg"))
	_windy.append(mat)
	HayProps.instance(kit, mat, self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _track() -> void:
	for i in TRACK.size() - 1:
		for k in 24:
			var q := TRACK[i].cubic_interpolate(TRACK[i + 1], TRACK[maxi(0, i - 1)], TRACK[mini(TRACK.size() - 1, i + 2)], k / 24.0)
			points.append(Vector3(q.x, ground(q.x, q.y) + 0.05, q.y))
	points.append(Vector3(TRACK[-1].x, GROUND + 0.05, TRACK[-1].y))
	_long.append(0.0)
	for i in range(1, points.size()): # measured as the eye sees it, so the light moves evenly across the picture
		_long.append(_long[-1] + (points[i - 1] - EYE).angle_to(points[i] - EYE))
	var kit := MeshKit.new()
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var side := ((b - a) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
		for rut: float in [-0.62, 0.62]:
			var w := 0.26 + absf(a.z) * 0.004
			var off := side * rut * (1.0 + absf(a.z) * 0.006)
			var up := Vector3(0, 0.03 + absf(a.z) * 0.003, 0)
			kit.quad(_lay(a + off - side * w) + up, _lay(a + off + side * w) + up, _lay(b + off + side * w) + up, _lay(b + off - side * w) + up, Vector3.UP, Color.WHITE)
	HayProps.instance(kit, _flat(Color("6c7c84")), self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _lay(p: Vector3) -> Vector3:
	return Vector3(p.x, ground(p.x, p.z), p.z)


func track_at(way: float) -> Vector3:
	var want := clampf(way, 0.0, 1.0) * _long[-1]
	var i := clampi(_long.bsearch(want), 1, _long.size() - 1)
	return points[i - 1].lerp(points[i], clampf((want - _long[i - 1]) / maxf(_long[i] - _long[i - 1], 0.00001), 0.0, 1.0))


## Lines of hills, each paler than the one before it. The nearest carries a wood.
func _hills() -> void:
	for r in 3:
		var far := 185.0 + r * 45.0
		var kit := MeshKit.new()
		var last := Vector3.ZERO
		var fine := 5 if r == 0 else 1
		for i in 90 * fine:
			var x := -330.0 + i * 6.4 / fine
			var rise := 0.1 + r * 0.42 + sin(x * 0.021 + r * 2.4) * 0.34 + sin(x * 0.05 + r) * 0.16
			if r == 0: # the tops of the trees
				rise += (0.04 + 0.2 * MeshKit.rnd(i, 7)) * (1.0 if i % 2 else 0.25) * smoothstep(-0.3, 0.3, sin(x * 0.034 + 1.0))
			else:
				rise += (MeshKit.rnd(i, r) - 0.5) * 0.05
			var p := Vector3(x, EYE.y + far * tan(deg_to_rad(rise)), -far)
			if i:
				kit.quad(last, p, p + Vector3(0, -7, 1), last + Vector3(0, -7, 1), Vector3.BACK, Color(0.62, 0.64, 0.70)) # dark along the top
				kit.quad(last + Vector3(0, -7, 1), p + Vector3(0, -7, 1), p + Vector3(0, -60, 8), last + Vector3(0, -60, 8), Vector3.BACK, Color.WHITE)
			last = p
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
		mat.vertex_color_use_as_albedo = true
		_ridges.append(mat)
		HayProps.instance(kit, mat, self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- The barn ----------------------------------------------------------------------------------------------------

func _barn() -> void:
	var wood := MeshKit.new()
	var roof := MeshKit.new()
	var stone := MeshKit.new()
	var front := BARN.z + HALF.z
	var x0 := BARN.x - HALF.x
	var x1 := BARN.x + HALF.x
	var eaves := GROUND + HALF.y
	for i in 30: # the foot of the wall
		var x := x0 + (i + 0.5) * HALF.x * 2.0 / 30.0
		for k in 2:
			if absf(x - BARN.x) < 2.3 and k == 1:
				continue
			stone.box(Transform3D(Basis.IDENTITY, Vector3(x + (0.13 if k else -0.13), GROUND + 0.2 + k * 0.4, front + 0.04)), Vector3(0.54, 0.39, 0.4),
				Color("6d7a84") * (0.62 + 0.38 * MeshKit.rnd(i, k)), 0.07, i * 2 + k)
	var wide := 0.46
	var n := int(HALF.x * 2.0 / wide)
	for i in n: # upright boards, with a wide door in the middle
		var x := x0 + i * wide
		var low := GROUND + 0.8
		if absf(x + wide * 0.5 - BARN.x) < 2.2:
			low = GROUND + 4.6
		BarrelBody.beam(wood, Vector3(x, low, front - 0.12), Vector3(x + wide - 0.02, eaves + 0.3, front + 0.02 * MeshKit.rnd(i, 4)), 1, 0.0, MeshKit.rnd(i, 14) * 0.8)
	for side: float in [-1.0, 1.0]: # the two leaves of the door, one a little open
		var hinge := Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else -1.0), Vector3(BARN.x + side * 2.2, GROUND, front + 0.06))
		for i in 5:
			var x := (i * 0.435 if side < 0.0 else -(i + 1) * 0.435)
			BarrelBody.beam(wood, Vector3(x, 0.12, -0.05), Vector3(x + 0.42, 4.5, 0.06), 1, 0.0, 0.35 + 0.4 * MeshKit.rnd(i, int(side) + 6), hinge)
		for y: float in [0.9, 3.6]:
			BarrelBody.beam(wood, Vector3(0.05 if side < 0.0 else -2.1, y, 0.06), Vector3(2.1 if side < 0.0 else -0.05, y + 0.28, 0.14), 0, 0.0, 0.2, hinge)
	BarrelBody.beam(wood, Vector3(BARN.x - 2.6, GROUND + 4.5, front - 0.05), Vector3(BARN.x + 2.6, GROUND + 4.85, front + 0.2), 0, 0.5, 0.1)
	for x: float in [x0, x1 - 0.3]:
		BarrelBody.beam(wood, Vector3(x, GROUND, front - 0.1), Vector3(x + 0.3, eaves + 0.2, front + 0.14), 1, 0.5, 0.05)
	for side: float in [x0, x1]: # the ends
		var kit := wood
		for i in 22:
			var z := BARN.z - HALF.z + i * HALF.z * 2.0 / 22.0
			var top := lerpf(eaves, GROUND + RIDGE, 1.0 - absf(z + 0.22 - BARN.z) / HALF.z)
			BarrelBody.beam(kit, Vector3(side - 0.08, GROUND, z), Vector3(side + 0.08, top, z + 0.43), 1, 0.0, MeshKit.rnd(i, int(side)) * 0.8)
	var slope := Vector3(0, GROUND + RIDGE - eaves, -HALF.z)
	var pitch := Basis(Vector3.RIGHT, atan2(slope.y, HALF.z))
	for s: float in [1.0, -1.0]:
		for row in 15:
			for i in 34:
				var t := (row + 0.5) / 15.0
				var at := Vector3(x0 - 0.5 + (i + 0.5 + (0.25 if row % 2 else 0.0)) * (HALF.x * 2.0 + 1.0) / 34.0, lerpf(eaves - 0.45, GROUND + RIDGE + 0.1, t), BARN.z + s * lerpf(HALF.z + 0.55, 0.0, t))
				roof.box(Transform3D(pitch if s > 0.0 else pitch.inverse(), at + Vector3(0, 0.04 * MeshKit.rnd(i, row), 0)), Vector3(0.52, 0.09, 0.76), Color("394149") * (0.78 + 0.26 * MeshKit.rnd(i, row, 5)), 0.05, i + row * 30)
	var boards := BarrelBody.material()
	boards.set_shader_parameter("outside", Color("4b4641"))
	HayProps.instance(wood, boards, self)
	HayProps.instance(roof, _flat(Color.WHITE), self)
	HayProps.instance(stone, _flat(Color.WHITE), self)
	var dark := MeshKit.new()
	dark.quad(Vector3(BARN.x - 2.3, GROUND, front - 0.3), Vector3(BARN.x + 2.3, GROUND, front - 0.3), Vector3(BARN.x + 2.3, GROUND + 4.7, front - 0.3),
		Vector3(BARN.x - 2.3, GROUND + 4.7, front - 0.3), Vector3.BACK, Color("0b0f15"))
	HayProps.instance(dark, _flat(Color.WHITE), self)


# --- The field ---------------------------------------------------------------------------------------------------

func _near_track(x: float, z: float, room: float) -> bool:
	for i in range(0, points.size(), 5):
		var q := points[i]
		var before := z - q.z # what stands in front of the track hides the light
		if absf(q.x - x) < room + absf(z) * 0.012 and before > -room and before < room + absf(z) * 0.16:
			return true
	return false


func _many(mesh: Mesh, places: Array[Transform3D], mat: Material, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


func _cocks() -> void:
	var places: Array[Transform3D] = []
	for j in 9:
		for i in 26:
			var z := -21.0 - j * 11.5 + (MeshKit.rnd(i, j, 5) - 0.5) * 3.0
			var x := -112.0 + i * 7.4 + j * 2.6 + (MeshKit.rnd(i, j, 6) - 0.5) * 2.4
			if _near_track(x, z, 2.6) or (x > BARN.x - 12.0 and z > -34.0) or (x > -9.0 and z > -24.0) or MeshKit.rnd(i, j, 8) < 0.12 or (absf(x - HOUSE.x) < 9.0 and z > HOUSE.y - 4.0 and z < HOUSE.y + 22.0):
				continue
			var s := 0.85 + MeshKit.rnd(i, j, 7) * 0.4
			places.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(s, s, s)), Vector3(x, ground(x, z) - 0.1, z)))
	var mat := HayProps.hay(0.05)
	mat.set_shader_parameter("hay", Color("6d6e60"))
	_many(HayProps.mound(Vector3(1.25, 1.9, 1.25), 11, 40).mesh(), places, mat, true)


func _tree_material(tint: Color) -> ShaderMaterial:
	var m := _flat(tint)
	m.set_shader_parameter("palette", preload("res://assets/models/halloweenbits_texture.png"))
	m.set_shader_parameter("recolour", 1.0)
	return m


func _trees() -> void:
	var kinds: Array[String] = ["tree_pine_orange_large", "tree_pine_orange_medium"]
	for k in 2:
		var mesh := Scenery.model(kinds[k])
		var places: Array[Transform3D] = []
		for i in 230:
			var x := -140.0 + MeshKit.rnd(i, k, 31) * 210.0
			var z := -70.0 - MeshKit.rnd(i, k, 32) * 100.0
			if sin(x * 0.07 + z * 0.05) + sin(x * 0.026 + 0.6) < 0.75 or _near_track(x, z, 4.0):
				continue
			var tall := (3.0 + MeshKit.rnd(i, k, 33) * 2.6) / mesh.get_aabb().size.y
			places.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * tall), Vector3(x, ground(x, z) - 0.1, z)))
		_many(mesh, places, _tree_material(Color("1f3039")), false)
	var bare := Scenery.model("tree_dead_large")
	_many(bare, [Transform3D(Basis(Vector3.UP, 1.9).scaled(Vector3.ONE * 9.0 / bare.get_aabb().size.y), Vector3(-25.0, ground(-25, -27), -27))], _tree_material(Color("3a4249")), true)


func _fences() -> void:
	var mesh := Scenery.model("fence")
	var size := 1.5 / mesh.get_aabb().size.y
	var wide := mesh.get_aabb().size.x * size
	var places: Array[Transform3D] = []
	for i in 22:
		var x := 9.6 - i * wide * 0.97
		var z := -18.5 + sin(x * 0.3) * 0.3
		if _near_track(x, z, 2.0) or i == 4:
			continue
		places.append(Transform3D(Basis(Vector3.UP, (MeshKit.rnd(i, 3) - 0.5) * 0.09).scaled(Vector3.ONE * size), Vector3(x, ground(x, z) - 0.03, z)))
	_many(mesh, places, _tree_material(Color("6d6a66")), true)


func _stubble() -> void:
	var kit := MeshKit.new()
	for b in 3:
		var turn := Basis(Vector3.UP, b * 2.1)
		kit.verts.append_array([turn * Vector3(-0.022, 0, 0.03), turn * Vector3(0.022, 0, 0.03), turn * Vector3(0.01, 0.17 + b * 0.05, 0.08)])
		kit.normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		kit.colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		kit.uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = kit.mesh()
	mm.instance_count = 11000
	for i in mm.instance_count:
		var x := -30.0 + MeshKit.rnd(i, 53) * 70.0
		var z := 7.0 - pow(MeshKit.rnd(i, 54), 1.3) * 38.0
		x = lerpf(x, roundf(x / 0.55) * 0.55, 0.75) # it was mown in rows
		var tall := 0.7 + MeshKit.rnd(i, 55) * 0.9
		if (x > -0.5 and x < 17.5 and z < 0.1 and z > -5.6) or (x > BARN.x - HALF.x and z < BARN.z + HALF.z + 0.2):
			tall = 0.001
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * tall), Vector3(x, ground(x, z), z)))
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 56), 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/grass.gdshader")
	mat.set_shader_parameter("base", Color("3a433d"))
	mat.set_shader_parameter("tip", Color("7f8570"))
	_windy.append(mat)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.layers = 1 | Scenery.BACK_LAYER
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Graphics.thin(inst)
	add_child(inst)


# --- The clock ---------------------------------------------------------------------------------------------------

func _make_rider() -> void:
	_party = RoadParty.new()
	add_child(_party)
	for s: Sprite3D in [_party._glow, _party._core]: # the stack can stand before it
		(s.material_override as StandardMaterial3D).no_depth_test = false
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
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview)


## How many come down the track.
func set_people(count: int) -> void:
	_party.set_people(count)


## A post for every four minutes.
func set_night(minutes: float) -> void:
	for p in _posts:
		p.queue_free()
	_posts.clear()
	var m := 4.0
	while m < minutes:
		var way := 1.0 - m / minutes
		var at := track_at(way)
		var tall := at.distance_to(EYE) * 0.0105
		var kit := MeshKit.new()
		kit.bar(Vector3.ZERO, Vector3(0, tall, 0), tall * 0.1, tall * 0.08, 5, Color.WHITE)
		var post := HayProps.instance(kit, _flat(Color("b9c9d0")), self)
		(post.material_override as ShaderMaterial).set_shader_parameter("glow", Color(0.6, 0.72, 0.8, 0.45))
		post.position = at + Vector3(0, 0, 0.9 + absf(at.z) * 0.012)
		post.set_meta("way", way)
		_posts.append(post)
		m += 4.0


## way: 0 at the far end of the track, 1 in the yard. ghost: where the hovered job would put him, or -1.
func set_clock(way: float, ghost: float, on_road: bool) -> void:
	_way = way
	_here = not on_road
	_party.visible = on_road
	var at := track_at(way)
	_party.put(at, track_at(way + 0.004) if way < 0.99 else at * 2.0 - track_at(way - 0.004), at.distance_to(EYE), way, 1.0)
	for p in _posts:
		p.visible = not on_road or float(p.get_meta("way")) > way
	_preview.visible = on_road and ghost >= 0.0
	if _preview.visible:
		var g := track_at(ghost)
		_preview.position = g + Vector3(0, 1.2, 0)
		_preview.scale = Vector3.ONE * g.distance_to(EYE) * 0.0055
