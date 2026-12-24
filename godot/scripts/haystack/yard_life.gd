class_name YardLife
extends Node3D
## Who and what else is in the yard at night: a scarecrow that somebody dressed too well, the washing, hens that sleep on a
## barrow, a donkey who wants to know what is going on. The same every night, whatever happens in the hay.

const COAT := Color("3c4757")
const STRAW := Color("b9ab7c")
const SCARECROW := Vector2(17.5, -9.6) ## Clear of the track, and of the list at the left in every close-up.
const WASHING := Vector2(-22.5, -12.5)
const BARROW := Vector2(20.0, -8.9)

var wind := 0.6
var _time := 0.0
var _cloths: Array[Node3D] = []
var _crow: Node3D
var _crow_head: Node3D
var _hens: Array[Node3D] = []
var _donkey: Node3D
var _ears: Array[Node3D] = []


func _ready() -> void:
	_scarecrow()
	_washing()
	_barrow()
	_donkey_in_door()


func _add(kit: MeshKit, parent: Node, rim := 0.22) -> MeshInstance3D:
	var m := HayProps.matte()
	m.set_shader_parameter("rim", Color(0.55, 0.72, 0.95, rim))
	var i := HayProps.instance(kit, m, parent)
	i.layers = 1 | Scenery.BACK_LAYER
	return i


static func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, Farmyard.ground(at.x, at.y), at.y)


## From afar he is one of them: a long coat, a flat cap, something over his shoulder. It is a broom.
func _scarecrow() -> void:
	var man := Node3D.new()
	add_child(man)
	man.position = _on_ground(SCARECROW)
	man.rotation = Vector3(0, -0.25, -0.05)
	man.scale = Vector3.ONE * 1.25
	var kit := MeshKit.new()
	var pole := HayProps.DARK
	kit.bar(Vector3(0, -0.2, 0), Vector3(0, 2.5, 0), 0.06, 0.05, 6, pole)
	kit.bar(Vector3(-0.95, 1.95, 0), Vector3(0.95, 1.98, 0), 0.045, 0.045, 6, pole)
	kit.lathe(Transform3D.IDENTITY, [Vector2(0.44, 0.62), Vector2(0.33, 1.25), Vector2(0.36, 1.85), Vector2(0.24, 2.08), Vector2(0.08, 2.14)], 9, COAT, 0.7, 0.25)
	kit.lathe(Transform3D.IDENTITY, [Vector2(0.345, 1.24), Vector2(0.345, 1.34)], 9, Color("7d7059"), 0.72) # a bit of rope
	for s: float in [-1.0, 1.0]:
		kit.bar(Vector3(s * 0.22, 1.95, 0), Vector3(s * 0.86, 1.93, 0), 0.15, 0.12, 7, COAT * 0.92)
		for k in 6: # straw for hands
			var a := (k - 2.5) * 0.28
			kit.bar(Vector3(s * 0.84, 1.95, 0), Vector3(s * (0.84 + 0.3 * cos(a)), 1.95 + 0.3 * sin(a) - 0.05, 0.06 * (k % 3)), 0.014, 0.008, 3, STRAW)
	for k in 9: # and for feet
		var a := TAU * k / 9.0
		kit.bar(Vector3(cos(a) * 0.3, 0.7, sin(a) * 0.2), Vector3(cos(a) * 0.36, 0.38 + 0.12 * MeshKit.rnd(k, 3), sin(a) * 0.24), 0.016, 0.008, 3, STRAW)
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 2.36, 0)), Vector3(0.21, 0.25, 0.21), 6, 9, Color("a89f8c"), 0.04, 7) # a sack
	for s: float in [-1.0, 1.0]:
		for turn: float in [0.7, -0.7]: # his eyes are sewn shut
			kit.box(Transform3D(Basis(Vector3.BACK, turn), Vector3(s * 0.08, 2.4, 0.2)), Vector3(0.09, 0.018, 0.02), Color("2b2a2c"))
	kit.lathe(Transform3D(Basis(Vector3.BACK, -0.12), Vector3(0, 2.52, 0)), [Vector2(0.22, 0.0), Vector2(0.23, 0.08), Vector2(0.31, 0.17), Vector2(0.27, 0.22), Vector2(0.001, 0.24)], 10, COAT * 0.85)
	kit.box(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 2.53, 0.25)), Vector3(0.3, 0.025, 0.16), Color("20262e"))
	kit.bar(Vector3(0.42, 0.9, 0.2), Vector3(0.24, 2.9, -0.15), 0.03, 0.03, 5, HayProps.WOOD * 0.8)
	for k in 12:
		var a := TAU * k / 12.0
		kit.bar(Vector3(0.24, 2.85, -0.15), Vector3(0.2 + cos(a) * 0.13, 3.35, -0.22 + sin(a) * 0.1), 0.02, 0.012, 3, HayProps.DARK * 1.15)
	_add(kit, man, 0.35)
	_crow = Node3D.new()
	man.add_child(_crow)
	_crow.position = Vector3(-0.62, 2.07, 0)
	_crow.rotation.y = 0.9
	var body := MeshKit.new()
	var black := Color("232a35")
	body.ball(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.14, 0)), Vector3(0.1, 0.11, 0.21), 5, 8, black)
	body.box(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.06, -0.27)), Vector3(0.09, 0.02, 0.22), black)
	_add(body, _crow, 0.5)
	_crow_head = Node3D.new()
	_crow.add_child(_crow_head)
	_crow_head.position = Vector3(0, 0.27, 0.14)
	var head := MeshKit.new()
	head.ball(Transform3D.IDENTITY, Vector3(0.075, 0.07, 0.085), 4, 7, black)
	head.bar(Vector3(0, -0.01, 0.06), Vector3(0, -0.03, 0.2), 0.03, 0.005, 5, Color("3e4650"))
	_add(head, _crow_head, 0.5)


## A shirt, a pair of long underpants, a sock without the other one, and a sheet.
func _washing() -> void:
	var line := Node3D.new()
	add_child(line)
	line.position = _on_ground(WASHING)
	line.rotation.y = 0.12
	var kit := MeshKit.new()
	var long := 7.2
	for x: float in [0.0, long]:
		kit.bar(Vector3(x, -0.2, 0), Vector3(x + (0.1 if x > 0.0 else -0.1), 3.1, 0), 0.08, 0.06, 6, HayProps.DARK)
	var sag := func(x: float) -> float: return 2.95 - 0.35 * (1.0 - pow(x / long * 2.0 - 1.0, 2.0))
	for k in 12:
		var a := long * k / 12.0
		var b := long * (k + 1) / 12.0
		kit.bar(Vector3(a, sag.call(a), 0), Vector3(b, sag.call(b), 0), 0.014, 0.014, 4, Color("9aa3a8"))
	_add(kit, line)
	var linen := Color("b4bcc2")
	var shirt := PackedVector2Array([Vector2(-0.28, 0), Vector2(-0.85, -0.12), Vector2(-0.9, -0.5), Vector2(-0.38, -0.42), Vector2(-0.42, -1.45), Vector2(0.42, -1.45), Vector2(0.38, -0.42), Vector2(0.9, -0.5), Vector2(0.85, -0.12), Vector2(0.28, 0)])
	var drawers := PackedVector2Array([Vector2(-0.36, 0), Vector2(-0.46, -1.65), Vector2(-0.14, -1.65), Vector2(0.0, -0.6), Vector2(0.14, -1.65), Vector2(0.46, -1.65), Vector2(0.36, 0)])
	var sock := PackedVector2Array([Vector2(-0.1, 0), Vector2(-0.11, -0.5), Vector2(-0.32, -0.58), Vector2(-0.3, -0.74), Vector2(0.1, -0.7), Vector2(0.1, 0)])
	var sheet := PackedVector2Array([Vector2(-0.95, 0), Vector2(-0.95, -1.9), Vector2(0.95, -1.9), Vector2(0.95, 0)])
	for c: Array in [[1.5, sheet, linen * 1.05], [3.6, shirt, linen], [5.1, sock, Color("8a6a70")], [6.2, drawers, linen * 0.95]]:
		var cloth := Node3D.new()
		line.add_child(cloth)
		cloth.position = Vector3(c[0], sag.call(c[0]) - 0.02, 0)
		var shape: PackedVector2Array = c[1]
		var tris := Geometry2D.triangulate_polygon(shape)
		var piece := MeshKit.new()
		for t in range(0, tris.size(), 3):
			var p: Array[Vector3] = []
			for j in 3:
				var q := shape[tris[t + j]]
				p.append(Vector3(q.x, q.y, 0.1 * sin(q.x * 5.0) * minf(1.0, -q.y)))
			piece.tri(p[0], p[1], p[2], Vector3.BACK, c[2])
		_add(piece, cloth, 0.1)
		_cloths.append(cloth)


func _barrow() -> void:
	var barrow := Node3D.new()
	add_child(barrow)
	barrow.position = _on_ground(BARROW)
	barrow.rotation.y = -0.35
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		kit.bar(Vector3(-1.9, 0.95, s * 0.42), Vector3(1.0, 0.5, s * 0.2), 0.05, 0.05, 5, HayProps.WOOD * 0.8)
		kit.bar(Vector3(-0.75, 0.75, s * 0.42), Vector3(-0.8, 0.0, s * 0.45), 0.05, 0.05, 5, HayProps.DARK)
		kit.box(Transform3D(Basis(Vector3.RIGHT, s * 0.3), Vector3(-0.2, 1.05, s * 0.58)), Vector3(1.6, 0.5, 0.06), HayProps.WOOD * 0.85, 0.02, 2)
	kit.box(Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.8, 0)), Vector3(1.55, 0.07, 1.0), HayProps.WOOD * 0.7, 0.02, 1)
	kit.box(Transform3D(Basis(Vector3.BACK, -0.3), Vector3(0.65, 1.05, 0)), Vector3(0.06, 0.55, 1.1), HayProps.WOOD * 0.9, 0.02, 3)
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		kit.bar(Vector3(1.05 + cos(a) * 0.38, 0.4 + sin(a) * 0.38, 0), Vector3(1.05 + cos(b) * 0.38, 0.4 + sin(b) * 0.38, 0), 0.05, 0.05, 5, HayProps.DARK)
	_add(kit, barrow)
	var perches: Array[Vector3] = [Vector3(-0.75, 1.28, 0.62), Vector3(-0.2, 1.28, 0.62), Vector3(0.36, 1.28, 0.6)]
	var tones: Array[Color] = [Color("a6a39c"), Color("7d5f50"), Color("8f8a84")]
	for i in 3: # they are only balls, as long as nobody comes
		var hen := Node3D.new()
		barrow.add_child(hen)
		hen.position = perches[i]
		hen.rotation.y = [0.2, -0.3, 0.5][i]
		var h := MeshKit.new()
		h.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), Vector3(0.2, 0.22, 0.27), 6, 9, tones[i], 0.05, i)
		h.ball(Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.33, -0.24)), Vector3(0.05, 0.08, 0.16), 4, 6, tones[i] * 0.85)
		h.ball(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.38, 0.17)), Vector3(0.09, 0.09, 0.1), 4, 7, tones[i] * 1.08)
		h.box(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.48, 0.17)), Vector3(0.02, 0.08, 0.13), Color("8c3f3f"), 0.02, i)
		h.bar(Vector3(0.06, 0.37, 0.25), Vector3(0.07, 0.34, 0.32), 0.022, 0.004, 4, Color("9b8a5c"))
		_add(h, hen, 0.3)
		_hens.append(hen)


## His head in the gap of the barn door.
func _donkey_in_door() -> void:
	_donkey = Node3D.new()
	add_child(_donkey)
	_donkey.position = Vector3(Farmyard.BARN.x + 0.62, Farmyard.GROUND + 2.3, Farmyard.BARN.z + Farmyard.HALF.z + 0.1)
	_donkey.scale = Vector3.ONE * 1.35
	var grey := Color("7e8088")
	var kit := MeshKit.new()
	kit.ball(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, -0.4, -0.32)), Vector3(0.24, 0.6, 0.3), 6, 9, grey * 0.8, 0.04, 1)
	kit.ball(Transform3D.IDENTITY, Vector3(0.23, 0.26, 0.28), 6, 9, grey, 0.03, 2)
	kit.ball(Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0, -0.18, 0.3)), Vector3(0.155, 0.17, 0.36), 6, 9, grey * 1.02, 0.02, 3)
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.37, 0.52)), Vector3(0.15, 0.13, 0.13), 5, 8, Color("c4c2bd"))
	for s: float in [-1.0, 1.0]:
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(s * 0.19, 0.03, 0.15)), Vector3(0.05, 0.055, 0.06), 5, 7, Color("14161b"))
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(s * 0.065, -0.35, 0.64)), Vector3(0.022, 0.03, 0.015), 3, 5, Color("3a3638"))
	kit.box(Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, 0.22, -0.1)), Vector3(0.06, 0.2, 0.45), Color("3e4048"), 0.03, 4)
	_add(kit, _donkey, 0.3)
	for s: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		_donkey.add_child(ear)
		ear.position = Vector3(s * 0.13, 0.18, -0.02)
		ear.rotation.z = -s * 0.28
		var e := MeshKit.new()
		e.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0)), Vector3(0.075, 0.32, 0.045), 6, 7, grey * 0.9)
		e.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0.022)), Vector3(0.045, 0.25, 0.035), 5, 6, Color("4c4a50"))
		_add(e, ear, 0.3)
		_ears.append(ear)


func _process(dt: float) -> void:
	_time += dt
	for i in _cloths.size():
		var gust := 0.6 + 0.4 * sin(_time * 0.31 + i * 0.3)
		_cloths[i].rotation.x = -0.05 - 0.22 * maxf(0.0, wind - 0.6) + sin(_time * (1.0 + wind * 0.8) - i * 0.8) * (0.03 + 0.07 * wind) * gust
	for i in _hens.size():
		_hens[i].scale = Vector3.ONE * (1.0 + 0.018 * sin(_time * 1.5 + i * 2.1))
	var look := fmod(_time, 11.0)
	_crow_head.rotation.y = -0.9 if look < 3.0 else 0.8 if look < 5.0 else 0.0
	_donkey.rotation = Vector3(0.12 + 0.03 * sin(_time * 0.7), -0.35 + 0.25 * smoothstep(-0.3, 0.3, sin(_time * 0.23)), 0)
	var twitch := maxf(0.0, sin(_time * 0.77) - 0.93) * 14.0
	_ears[0].rotation.x = sin(_time * 19.0) * 0.3 * twitch
	_ears[1].rotation.x = 0.5 * smoothstep(0.6, 0.9, sin(_time * 0.41))
