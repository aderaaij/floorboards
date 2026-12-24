class_name HorseRoad
extends Node3D
## The way home: a road over the hills with the ruts in it that the rules speak of, a gate, and the yard behind it. The horse
## stays where it is and all this moves by underneath, so that the hills are real hills. Heights are above the wheels at way 0.

const HEAR := 4.6 ## How high a hill is.
const LOW_GATE := 9.35 ## Under its beam. The horse is higher, until they saw.
const EYE := Vector3(17, 3.5, 42)
## Between the horse's nose and the edge of the picture, seen from where the evening is spent.
const PATH: Array[Vector2] = [Vector2(24.6, -120), Vector2(16.6, -104), Vector2(22.6, -88), Vector2(16.4, -72), Vector2(21.4, -56), Vector2(17.2, -42), Vector2(20.0, -28),
	Vector2(20.4, -15), Vector2(18.5, -1.5)]
const STONE := Color("6d7a84")
const YARD := 30.0

var total := 0.0
var _slopes: Array[Vector3] = [] ## x: where it begins, y: where it ends, z: how much it rises.
var _ruts := PackedFloat32Array()
var _gate := 0.0 ## The front of the gate, along the road.
var _low := false
var _made: Node3D
var _posts: Array[MeshInstance3D] = []
var _path := PackedVector3Array()
var _long := PackedFloat32Array()
var _party: RoadParty ## They, on their way to it.
var _mist: Array[MeshInstance3D] = []
var _weather := Weather.new()
var _preview: MeshInstance3D
var _smoke: Array[Node3D] = []
var _built := []


func _ready() -> void:
	_make_party()


## Lays out the road for these checks. Without any the horse is in the yard already.
func set_journey(checks: Array) -> void:
	var kinds := checks.map(func(c: Dictionary) -> String: return "%s%s" % [c.kind, c.get("dir", "")])
	if kinds == _built:
		return
	_built = kinds
	_slopes.clear()
	_ruts.clear()
	_low = false
	var at := HorseSearch.stations(checks)
	total = at[-1]
	_gate = total - 3.0 if total > 0.0 else -17.0
	for i in checks.size():
		match String(checks[i].kind):
			"hill":
				_slopes.append(Vector3(at[i] + 10.0, at[i] + 34.0, -HEAR * float(checks[i].dir)))
			"rut":
				_ruts.append(at[i] + 12.5)
			"gate":
				_low = true
				_gate = at[i] + 8.0 + 15.9
	if _made:
		_made.queue_free()
	_made = Node3D.new()
	add_child(_made)
	_smoke.clear()
	_land()
	_verge()
	_gatehouse(_gate, _low)
	if total > 0.0:
		_gatehouse(-15.0, false)
	_yard()
	_banks()
	_lay_path()


## Mist in the hollows, as much as the night has. It lies along the whole way and stays where it is.
func _banks() -> void:
	_mist.clear()
	for b: Array in [[-27.0, 2.6, 0.5], [-46.0, 4.0, 0.7], [-70.0, 5.4, 0.9], [-104.0, 7.5, 1.0]]:
		var m := Scenery.bank(Vector2(total + 340.0, b[1]), b[2])
		m.position = Vector3(total * 0.5, ground(total * 0.5, b[0]) + float(b[1]) * 0.34, b[0])
		_made.add_child(m)
		_mist.append(m)
	set_weather(_weather)


## Only the look of things.
func set_weather(w: Weather) -> void:
	_weather = w
	for i in _mist.size():
		var mat := _mist[i].material_override as ShaderMaterial
		mat.set_shader_parameter("wind", w.wind)
		mat.set_shader_parameter("amount", w.mist)
		mat.set_shader_parameter("colour", w.haze.lerp(w.tint, 0.22))
		_mist[i].visible = Graphics.level > 0 or i % 2 == 0


## The road itself.
func height(x: float) -> float:
	var y := 0.0
	for s in _slopes:
		y += s.z * smoothstep(s.x, s.y, x)
	for r in _ruts:
		y -= 0.62 * exp(-pow((x - r) / 0.95, 2.0))
	return y


## Where the ruts are, along the road.
func ruts() -> PackedFloat32Array:
	return _ruts


## How far the horse has come when its nose is under the beam of the last gate.
func gate_at() -> float:
	return _gate - 13.0 if total > 0.0 else INF


## Smooth, without the ruts: for everything beside it.
func _hill(x: float) -> float:
	var y := 0.0
	for s in _slopes:
		y += s.z * smoothstep(s.x, s.y, x)
	return y


func ground(x: float, z: float) -> float:
	if z > -5.0 and z < 2.0:
		return height(x)
	var far := maxf(0.0, -z - 16.0)
	var soft := smoothstep(0.0, 30.0, far)
	return _hill(x) * lerpf(1.0, 0.45, smoothstep(0.0, 70.0, far)) + far * 0.05 * soft + soft * (sin(x * 0.07 + z * 0.04) * 1.1 + sin(x * 0.15 - z * 0.05 + 2.0) * 0.5)


func _flat(tint: Color) -> ShaderMaterial:
	var m := HayProps.matte()
	m.set_shader_parameter("tint", tint)
	return m


func _land() -> void:
	var zs: Array[float] = [26, 15, 9, 5.5, 2.0, 1.0, -4.99, -7, -10, -14, -19, -26, -36, -50, -70, -95, -130]
	var kit := MeshKit.new()
	var from := -90.0
	var n := int(total + 200.0) / 2
	for j in zs.size() - 1:
		for i in n:
			var x := from + i * 2.0
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var z := zs[j + c.y]
				var gx := x + c.x * 2.0
				p.append(Vector3(gx, (_hill(gx) - 0.7 if z > -5.0 and z < 2.0 else ground(gx, z)), z))
			kit.tri(p[0], p[1], p[2], Vector3.UP, Color(0, MeshKit.rnd(i, j), 0))
			kit.tri(p[0], p[2], p[3], Vector3.UP, Color(0, MeshKit.rnd(i, j, 2), 0))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/field.gdshader")
	mat.set_shader_parameter("soil", preload("res://assets/textures/Ground103_1K-JPG_Color.jpg"))
	mat.set_shader_parameter("near_c", Color("353d38"))
	HayProps.instance(kit, mat, _made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The road, fine enough for its ruts.
	var road := MeshKit.new()
	var m := int(total + 120.0) * 2
	for i in m:
		var x0 := -50.0 + i * 0.5
		var x1 := x0 + 0.5
		var tone := 0.96 + 0.07 * MeshKit.rnd(i, 3)
		var y0 := height(x0)
		var y1 := height(x1)
		for s: Array in [[2.0, 0.75, 1.0], [0.75, 0.2, 0.62], [0.2, -3.55, 1.06], [-3.55, -4.1, 0.62], [-4.1, -5.0, 1.0]]: # Two tracks.
			var c := Color("5d6263") * (tone * float(s[2]))
			road.quad(Vector3(x0, y0, s[0]), Vector3(x1, y1, s[0]), Vector3(x1, y1, s[1]), Vector3(x0, y0, s[1]), Vector3.UP, c)
		road.quad(Vector3(x0, y0, 2.0), Vector3(x1, y1, 2.0), Vector3(x1, _hill(x1) - 0.7, 2.6), Vector3(x0, _hill(x0) - 0.7, 2.6), Vector3(0, 1, 1), Color("3d423f") * tone)
	HayProps.instance(road, _flat(Color.WHITE), _made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _many(mesh: Mesh, places: Array[Transform3D], mat: Material, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 56), 0, 0))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_made.add_child(inst)


func _in_yard(x: float, z: float) -> bool:
	return x > _gate - 2.0 and x < _gate + YARD + 6.0 and z > -30.0


## Would a tree here stand before the road they come along?
func _in_sight(x: float, z: float) -> bool:
	var side := (x - EYE.x) / (EYE.z - z)
	return side > -0.05 and side < 0.09


func _tree_material(tint: Color) -> ShaderMaterial:
	var m := _flat(tint)
	m.set_shader_parameter("palette", preload("res://assets/models/halloweenbits_texture.png"))
	m.set_shader_parameter("recolour", 1.0)
	return m


## Trees, a fence, stones and grass along the way: what shows that it moves.
func _verge() -> void:
	var long := total + 150.0
	var kinds: Array[String] = ["tree_pine_orange_large", "tree_pine_orange_medium", "tree_dead_large"]
	for k in 3:
		var mesh := Scenery.model(kinds[k])
		var places: Array[Transform3D] = []
		for i in int(long * (0.75 if k < 2 else 0.12)):
			var x := -65.0 + MeshKit.rnd(i, k, 31) * long
			var z := -15.0 - pow(MeshKit.rnd(i, k, 32), 1.4) * 80.0
			if _in_yard(x, z) or (x > -20.0 and x < 0.0 and z > -24.0) or (k < 2 and (sin(x * 0.09 + z * 0.05) < -0.35 or _in_sight(x, z))):
				continue
			var tall := (4.5 + MeshKit.rnd(i, k, 33) * 5.0 + (3.0 if k == 2 else 0.0)) / mesh.get_aabb().size.y
			places.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * tall), Vector3(x, ground(x, z) - 0.15, z)))
		_many(mesh, places, _tree_material(Color("20313a") if k < 2 else Color("3a4249")), Graphics.level > Graphics.LOW)
	var fence := Scenery.model("fence")
	var size := 2.0 / fence.get_aabb().size.y
	var wide := fence.get_aabb().size.x * size
	var rails: Array[Transform3D] = []
	for i in int(long / wide):
		var x := -60.0 + i * wide
		var z := -8.6 + sin(x * 0.21) * 0.3
		if _in_yard(x, z) or MeshKit.rnd(i, 71) < 0.18 or (x > -19.0 and x < -8.0):
			continue
		var tilt := atan2(_hill(x + 1.0) - _hill(x - 1.0), 2.0)
		rails.append(Transform3D(Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, (MeshKit.rnd(i, 3) - 0.5) * 0.1).scaled(Vector3.ONE * size), Vector3(x, ground(x, z) - 0.05, z)))
	_many(fence, rails, _tree_material(Color("6d6a66")), true)
	var kit := MeshKit.new()
	for i in int(long / 3.0): # Stones by the road.
		var x := -55.0 + i * 3.0 + MeshKit.rnd(i, 81) * 2.0
		var z := -5.6 - MeshKit.rnd(i, 82) * 1.6 if i % 3 else 3.2 + MeshKit.rnd(i, 82) * 2.5
		var r := 0.16 + MeshKit.rnd(i, 83) * 0.34
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(x, ground(x, z) + r * 0.3 - (0.3 if z > 0.0 else 0.0), z)), Vector3(r * 1.3, r, r), 4, 6, STONE * (0.6 + 0.4 * MeshKit.rnd(i, 84)), 0.3, i)
	HayProps.instance(kit, _flat(Color.WHITE), _made)
	var blade := MeshKit.new()
	for i in 4:
		var a := i * 1.7
		var foot := Vector3(cos(a), 0, sin(a)) * 0.07
		var first := blade.verts.size()
		blade.tri(foot + Vector3(-0.035, 0, 0), foot + Vector3(0.035, 0, 0), foot * 2.4 + Vector3(0, 0.5 + 0.12 * i, 0), Vector3.BACK, Color.WHITE)
		for v in range(first, blade.verts.size()):
			blade.uvs[v] = Vector2(0, clampf(blade.verts[v].y / 0.8, 0.0, 1.0))
	var places: Array[Transform3D] = []
	for i in int(long * [10.0, 22.0, 44.0][Graphics.level]):
		var x := -60.0 + MeshKit.rnd(i, 53) * long
		var z := -5.3 - pow(MeshKit.rnd(i, 54), 1.7) * 26.0 if i % 4 else 2.7 + MeshKit.rnd(i, 54) * 6.0
		if x > _gate - 1.0 and x < _gate + YARD:
			continue
		places.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * (0.8 + MeshKit.rnd(i, 55) * 1.1)), Vector3(x, ground(x, z) - (0.3 if z > 0.0 and z < 5.5 else 0.05), z)))
	var grass := ShaderMaterial.new()
	grass.shader = preload("res://shaders/grass.gdshader")
	grass.set_shader_parameter("base", Color("2f3a38"))
	grass.set_shader_parameter("tip", Color("74836f"))
	_many(blade.mesh(), places, grass, false)


# --- Gate and yard -----------------------------------------------------------------------------------------------

## A tower at the far side of the road, and the beam over it, sawn off where we look in.
func _gatehouse(x: float, low: bool) -> void:
	var y := height(x + 1.2)
	var top := LOW_GATE if low else 15.2
	var kit := MeshKit.new()
	var wood := MeshKit.new()
	for row in 24:
		for i in 5:
			for side in 2: # The front, and the side one sees when coming.
				var w := 0.92
				var off := 0.46 if row % 2 else 0.0
				var at := Vector3(x + i * w + off, y + row * 0.72 + 0.36, -5.6) if side == 0 else Vector3(x - 0.1, y + row * 0.72 + 0.36, -6.0 - i * w - off)
				if side == 0 and i == 4 and row % 2:
					continue
				kit.box(Transform3D(Basis.IDENTITY, at), Vector3(0.88, 0.68, 0.6) if side == 0 else Vector3(0.6, 0.68, 0.88), STONE * (0.5 + 0.34 * MeshKit.rnd(row, i, side)), 0.07, row * 9 + i)
	kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 2.0, y + 8.6, -8.4)), Vector3(4.2, 17.2, 5.2), STONE * 0.42)
	for i in 4:
		kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.3 + i * 1.25, y + 17.9, -5.8)), Vector3(0.75, 1.1, 0.8), STONE * (0.5 + 0.2 * MeshKit.rnd(i, 4)), 0.08, i)
	kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 2.2, y + 10.6, -5.28)), Vector3(0.5, 1.7, 0.08), Color("10131a"))
	for k in 3: # The beam over the road.
		BarrelBody.beam(wood, Vector3(x + 0.25 + k * 0.62, y + top, -5.7), Vector3(x + 0.84 + k * 0.62, y + top + 0.72, 1.1), 2, 0.0, MeshKit.rnd(k, 8))
		BarrelBody.beam(wood, Vector3(x + 0.27 + k * 0.62, y + top + 0.02, 1.08), Vector3(x + 0.82 + k * 0.62, y + top + 0.7, 1.12), 0, 0.5, MeshKit.rnd(k, 9))
	for row in 3:
		for i in 7:
			kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 1.15, y + top + 1.08 + row * 0.7, 0.55 - i * 0.95 - (0.4 if row % 2 else 0.0))), Vector3(1.7, 0.66, 0.9), STONE * (0.52 + 0.3 * MeshKit.rnd(row, i, 6)), 0.06, row * 7 + i)
	HayProps.instance(kit, _flat(Color.WHITE), _made)
	var boards := BarrelBody.material()
	boards.set_shader_parameter("outside", Color("5c5045"))
	HayProps.instance(wood, boards, _made)


func _yard() -> void:
	var x0 := _gate + 4.0
	var y := height(total + 6.0)
	var z := -13.0
	var stone := MeshKit.new()
	var wood := MeshKit.new()
	for i in 40: # A wall behind it all, and the barracks before that.
		for row in 9:
			var x := _gate + 4.4 + (i + (0.5 if row % 2 else 0.0)) * 1.15
			stone.box(Transform3D(Basis.IDENTITY, Vector3(x, y + 0.35 + row * 0.7, -24.0)), Vector3(1.1, 0.66, 0.7), STONE * (0.36 + 0.2 * MeshKit.rnd(row, i, 2)), 0.06, row * 40 + i)
	var from := x0 + 3.0
	var wide := 24.0
	for i in 32:
		for row in 2:
			stone.box(Transform3D(Basis.IDENTITY, Vector3(from + (i + 0.5) * 0.75, y + 0.3 + row * 0.55, z + 0.1)), Vector3(0.72, 0.52, 0.5), STONE * (0.55 + 0.3 * MeshKit.rnd(row, i, 3)), 0.07, i + row * 50)
	var boards := int(wide / 0.55)
	var door := from + 14.0
	for i in boards:
		var x := from + i * 0.55
		var low := y + 1.1
		if absf(x + 0.27 - door) < 1.35:
			low = y + 5.2
		BarrelBody.beam(wood, Vector3(x, low, z - 0.2), Vector3(x + 0.53, y + 7.0, z + 0.02 * MeshKit.rnd(i, 4)), 1, 0.0, MeshKit.rnd(i, 14) * 0.8)
	var dark := MeshKit.new()
	dark.box(Transform3D(Basis.IDENTITY, Vector3(door, y + 2.6, z - 0.4)), Vector3(2.8, 5.2, 0.1), Color("0d1016"))
	for w: float in [2.6, 6.2, 9.8, 18.4, 21.8]: # Windows, all dark.
		var at := Vector3(from + w, y + 4.1, z + 0.06)
		dark.box(Transform3D(Basis.IDENTITY, at), Vector3(1.5, 1.7, 0.1), Color("131a24"))
		for k: float in [-0.8, 0.0, 0.8]:
			BarrelBody.beam(wood, at + Vector3(k - 0.07, -0.95, 0.02), at + Vector3(k + 0.07, 0.95, 0.16), 1, 0.5, 0.2)
		for k: float in [-0.95, 0.0, 0.85]:
			BarrelBody.beam(wood, at + Vector3(-0.9, k, 0.02), at + Vector3(0.9, k + 0.13, 0.16), 0, 0.5, 0.2)
	var leaf := Transform3D(Basis(Vector3.UP, -1.1), Vector3(door - 1.35, y, z + 0.1)) # The door stands open.
	for i in 5:
		BarrelBody.beam(wood, Vector3(i * 0.52, 0.1, -0.05), Vector3(i * 0.52 + 0.5, 5.0, 0.07), 1, 0.0, 0.3 + 0.4 * MeshKit.rnd(i, 6), leaf)
	var roof := MeshKit.new()
	for row in 8:
		for i in 34:
			var t := (row + 0.5) / 8.0
			roof.box(Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(from - 0.8 + (i + (0.5 if row % 2 else 0.0)) * 0.78, y + 6.7 + t * 4.4, z + 0.7 - t * 6.0)), Vector3(0.76, 0.12, 1.05), Color("39434c") * (0.75 + 0.3 * MeshKit.rnd(i, row, 5)), 0.06, i + row * 40)
	var things := MeshKit.new()
	for i in 6: # Boots by the door, in pairs. One pair has fallen over.
		for s: float in [-0.17, 0.17]:
			var at := Vector3(door + 2.0 + i * 0.85 + s, y, z + 0.95)
			var t := Transform3D(Basis(Vector3.UP, (MeshKit.rnd(i, 2) - 0.5) * 0.4), at)
			if i == 3 and s > 0.0:
				t = Transform3D(Basis(Vector3.BACK, 1.5), at + Vector3(0.1, 0.12, 0))
			things.bar(t * Vector3(0, 0.1, 0), t * Vector3(0, 0.75, 0), 0.13, 0.15, 7, Color("2a2523"))
			things.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0.12)), Vector3(0.22, 0.18, 0.46), Color("2a2523"), 0.02, i)
	for b: Vector3 in [Vector3(total + 23.0, 0, -5.6), Vector3(total + 25.0, 0, -6.4), Vector3(total - 3.6 + 0.0, 0, -7.6)]: # Barrels, and mugs on them.
		var t := Transform3D(Basis.IDENTITY, Vector3(b.x, y, b.z))
		things.lathe(t, [Vector2(0.68, 0.0), Vector2(0.86, 0.7), Vector2(0.88, 1.1), Vector2(0.86, 1.5), Vector2(0.68, 2.2), Vector2(0.01, 2.2)], 13, Color("6a5a49"), 1.0, 0.2)
		for h: float in [0.35, 1.7]:
			things.lathe(t, [Vector2(0.84, h), Vector2(0.86, h + 0.18)], 13, Color("48515a"))
		for k in 3:
			things.lathe(Transform3D(Basis.IDENTITY, Vector3(b.x - 0.35 + k * 0.33, y + 2.2, b.z + 0.1 * k)), [Vector2(0.1, 0.0), Vector2(0.11, 0.3), Vector2(0.08, 0.3)], 8, Color("a9a392"))
	for x: float in [total - 6.5, total + 15.6, total + 28.0]: # Torches that have gone out.
		things.bar(Vector3(x, y, -8.2), Vector3(x, y + 5.4, -8.2), 0.12, 0.1, 6, Color("5a4d40"))
		things.lathe(Transform3D(Basis.IDENTITY, Vector3(x, y + 5.3, -8.2)), [Vector2(0.12, 0.0), Vector2(0.3, 0.35), Vector2(0.27, 0.6), Vector2(0.01, 0.62)], 8, Color("22222a"))
		_smoke.append(_wisp(Vector3(x, y + 6.0, -8.2)))
	things.box(Transform3D(Basis(Vector3.BACK, 0.02), Vector3(total + 19.5, y + 0.9, -9.6)), Vector3(5.2, 0.16, 0.9), Color("7a6850")) # A bench.
	for x: float in [-2.0, 2.0]:
		things.box(Transform3D(Basis.IDENTITY, Vector3(total + 19.5 + x, y + 0.42, -9.6)), Vector3(0.2, 0.85, 0.75), Color("5d4f3f"))
	var mat := BarrelBody.material()
	mat.set_shader_parameter("outside", Color("55493f"))
	HayProps.instance(wood, mat, _made)
	for kit: MeshKit in [stone, dark, roof, things]:
		HayProps.instance(kit, _flat(Color.WHITE), _made)


## What rises from a torch that was put out.
func _wisp(at: Vector3) -> Node3D:
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 4.0
	p.preprocess = 4.0
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.1, 1, 0)
	m.spread = 6.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 0.9
	m.gravity = Vector3(0.12, 0.05, 0)
	m.scale_min = 0.5
	m.scale_max = 1.4
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Scenery.glow_texture()
	mat.albedo_color = Color(0.5, 0.58, 0.66, 0.07)
	quad.material = mat
	p.draw_pass_1 = quad
	p.position = at
	_made.add_child(p)
	return p


# --- The clock ---------------------------------------------------------------------------------------------------

func _make_party() -> void:
	_party = RoadParty.new()
	add_child(_party)
	for s: Sprite3D in [_party._glow, _party._core]: # the horse can stand before it
		(s.material_override as StandardMaterial3D).no_depth_test = false
	_party.set_people(3)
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
	_party.visible = false
	_preview.visible = false


func _lay_path() -> void:
	_path.clear()
	_long.clear()
	for i in PATH.size() - 1:
		for k in 16:
			var q := PATH[i].cubic_interpolate(PATH[i + 1], PATH[maxi(0, i - 1)], PATH[mini(PATH.size() - 1, i + 2)], k / 16.0)
			_path.append(Vector3(q.x, ground(q.x, q.y), q.y))
	_path.append(Vector3(PATH[-1].x, height(PATH[-1].x), PATH[-1].y))
	_long.append(0.0)
	for i in range(1, _path.size()): # As the eye sees it, so that the light moves evenly.
		_long.append(_long[-1] + (_path[i - 1] - EYE).angle_to(_path[i] - EYE))


func path_at(way: float) -> Vector3:
	var want := clampf(way, 0.0, 1.0) * _long[-1]
	var i := clampi(_long.bsearch(want), 1, _long.size() - 1)
	return _path[i - 1].lerp(_path[i], clampf((want - _long[i - 1]) / maxf(_long[i] - _long[i - 1], 0.00001), 0.0, 1.0))


## A white post for every four minutes.
func set_night(minutes: float) -> void:
	for p in _posts:
		p.queue_free()
	_posts.clear()
	var m := 4.0
	while m < minutes:
		var way := 1.0 - m / minutes
		var at := path_at(way)
		var tall := at.distance_to(EYE) * 0.017
		var kit := MeshKit.new()
		kit.bar(Vector3.ZERO, Vector3(0, tall, 0), tall * 0.09, tall * 0.07, 5, Color.WHITE)
		var mat := _flat(Color("b9c9d0"))
		mat.set_shader_parameter("glow", Color(0.6, 0.72, 0.8, 0.45))
		var post := HayProps.instance(kit, mat, self)
		post.position = at + Vector3(0, 0, 0.8)
		post.set_meta("way", way)
		_posts.append(post)
		m += 4.0


func set_clock(way: float, ghost: float, on_road: bool) -> void:
	_party.visible = on_road
	var at := path_at(way)
	_party.put(at, path_at(way + 0.004) if way < 0.99 else at * 2.0 - path_at(way - 0.004), at.distance_to(EYE), way, 1.0)
	for p in _posts:
		p.visible = on_road and float(p.get_meta("way")) > way
	_preview.visible = on_road and ghost >= 0.0
	if _preview.visible:
		var g := path_at(ghost)
		_preview.position = g + Vector3(0, 2.2, 0)
		_preview.scale = Vector3.ONE * g.distance_to(EYE) * 0.0055
