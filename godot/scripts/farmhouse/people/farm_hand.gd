class_name FarmHand
extends Node3D
## A hand with fingers. In the other places a hand is a mitten of a few triangles; here the camera sits on the table next to it.
## It hangs from the wrist as an arm hangs: fingers down, the palm to the body, the thumb in front.

## Index, middle, ring, little, thumb. 0: straight, 1: closed.
const SHAPES := {
	&"rest": [0.22, 0.3, 0.36, 0.42, 0.3], &"flat": [0.02, 0.0, 0.02, 0.05, 0.05], &"fist": [0.95, 1.0, 1.0, 1.0, 0.95],
	&"grip": [0.46, 0.48, 0.5, 0.55, 0.62], &"pinch": [0.52, 0.62, 0.72, 0.8, 0.8], &"pen": [0.5, 0.58, 0.72, 0.8, 0.74],
	&"point": [0.03, 0.78, 0.88, 0.92, 0.7], &"cup": [0.28, 0.3, 0.32, 0.36, 0.25], &"open": [0.1, 0.12, 0.16, 0.22, 0.0],
	&"claw": [0.45, 0.42, 0.45, 0.5, 0.5]}
const LONG: Array[float] = [0.94, 1.05, 0.97, 0.76]

var side := 1.0
var palm := 0.066
var wide := 0.062
var thick := 0.026
var finger := 0.064
var bone := 0.0088

var shape: StringName = &"rest"
var tap := PackedFloat32Array([0, 0, 0, 0, 0]) ## Added to the shape, for a finger that does something of its own.
var slip := PackedFloat32Array([0, 0, 0, 0, 0]) ## How far each finger of a glove has been pulled, 0 to 1.
var gloved := false
var knitted := false ## In a mitten, that does not close all the way.

var _roots: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _skin: Array[Node3D] = []
var _glove: Array[Node3D] = []
var _pulled: Array[Node3D] = []
var _now := PackedFloat32Array([0.2, 0.3, 0.3, 0.4, 0.3])


## part: makes a mesh node under a parent, as in all figures. mitten: knitted, with the fingers in one bag.
func build(part: Callable, skin: Color, glove := Color.TRANSPARENT, mitten := false) -> void:
	_skin.append(part.call(self, func(k: MeshKit) -> void:
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -palm * 0.5, 0)), Vector3(thick * 0.62, palm * 0.62, wide * 0.54), 6, 9, skin, 0.03, 2)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(-side * thick * 0.25, -palm * 0.38, wide * 0.3)), Vector3(thick * 0.55, palm * 0.4, wide * 0.24), 5, 7, skin * 0.97)
		k.bar(Vector3(0, 0.012, 0), Vector3(0, -palm * 0.3, 0), thick * 0.72, thick * 0.8, 8, skin * 0.97)))
	knitted = mitten
	if mitten:
		_skin[0].queue_free()
		_skin.clear()
		part.call(self, func(k: MeshKit) -> void:
			k.bar(Vector3(0, 0.022, 0), Vector3(0, -0.012, 0), wide * 0.44, wide * 0.4, 9, glove * 0.8)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -palm * 0.5, 0)), Vector3(thick * 0.9, palm * 0.7, wide * 0.6), 6, 9, glove, 0.05, 3))
	for i in 5:
		var root := Node3D.new()
		add_child(root)
		var tip := Node3D.new()
		root.add_child(tip)
		_roots.append(root)
		_tips.append(tip)
		var long := finger * (LONG[i] if i < 4 else 0.82)
		var r := bone * (1.0 if i < 3 else 0.86 if i == 3 else 1.2)
		if i < 4:
			root.position = Vector3(0, -palm * (0.96 - 0.04 * absf(i - 1.0)), wide * (0.37 - 0.247 * i))
		else:
			root.position = Vector3(-side * thick * 0.35, -palm * 0.3, wide * 0.42)
		tip.position = Vector3(0, -long * 0.54, 0)
		if mitten:
			part.call(root, func(k: MeshKit) -> void: k.ball(Transform3D.IDENTITY, Vector3.ONE * r * (1.9 if i < 4 else 1.35), 4, 7, glove * 0.96))
			part.call(tip, func(k: MeshKit) -> void:
				k.bar(Vector3(0, long * 0.54, 0), Vector3.ZERO, r * (1.9 if i < 4 else 1.35), r * (1.8 if i < 4 else 1.3), 7, glove * (0.97 + 0.03 * (i % 2)))
				k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -long * 0.12, 0)), Vector3(r * 1.8, long * 0.3, r * 1.8), 4, 7, glove))
			continue
		_skin.append(part.call(root, func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * r * 1.12, 4, 6, skin * 0.98)
			k.bar(Vector3.ZERO, Vector3(0, -long * 0.54, 0), r * 1.06, r * 0.98, 6, skin)))
		_skin.append(part.call(tip, func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * r * 1.02, 4, 6, skin * 0.95) # a knuckle
			k.bar(Vector3.ZERO, Vector3(0, -long * 0.4, 0), r * 0.97, r * 0.82, 6, skin)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -long * 0.4, 0)), Vector3.ONE * r * 0.83, 4, 6, skin * 1.02)
			k.box(Transform3D(Basis.IDENTITY, Vector3(side * r * 0.72, -long * 0.38, 0)), Vector3(r * 0.4, r * 1.3, r * 1.1), skin.lerp(Color("f1d9d0"), 0.6))))
		if glove.a > 0.0:
			_glove.append(part.call(root, func(k: MeshKit) -> void:
				k.ball(Transform3D.IDENTITY, Vector3.ONE * r * 1.36, 4, 6, glove * 0.96)
				k.bar(Vector3.ZERO, Vector3(0, -long * 0.56, 0), r * 1.3, r * 1.24, 7, glove)))
			_pulled.append(part.call(tip, func(k: MeshKit) -> void:
				k.bar(Vector3(0, long * 0.05, 0), Vector3(0, -long * 0.42, 0), r * 1.26, r * 1.12, 7, glove * 1.05)
				k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -long * 0.42, 0)), Vector3(r * 1.12, r * 1.3, r * 1.12), 4, 7, glove * 1.1)))
	if glove.a > 0.0 and not mitten:
		_glove.append(part.call(self, func(k: MeshKit) -> void:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -palm * 0.5, 0)), Vector3(thick * 0.76, palm * 0.68, wide * 0.61), 6, 9, glove, 0.03, 4)
			k.bar(Vector3(0, 0.03, 0), Vector3(0, -palm * 0.2, 0), wide * 0.47, wide * 0.41, 9, glove * 0.92)
			for z: float in [-0.5, 0.0, 0.5]: # three seams on the back
				k.bar(Vector3(side * thick * 0.72, -palm * 0.2, z * wide * 0.5), Vector3(side * thick * 0.66, -palm * 0.85, z * wide * 0.66), 0.0018, 0.0018, 4, glove * 0.7)))
	settle(1.0)


func settle(dt: float) -> void:
	var want: Array = SHAPES.get(shape, SHAPES[&"rest"])
	var k := 1.0 - exp(-dt * 13.0)
	for i in 5:
		_now[i] = lerpf(_now[i], float(want[i]), k)
		var c := clampf(_now[i] + tap[i], -0.15, 0.4 if knitted else 1.1)
		if i < 4:
			var fan := (1.5 - i) * 0.07 * (1.0 - minf(c, 1.0))
			_roots[i].basis = Basis(Vector3.BACK, -side * c * 1.45) * Basis(Vector3.RIGHT, -fan)
			_tips[i].basis = Basis(Vector3.BACK, -side * c * 1.6)
		else: # the thumb comes over to meet the others
			var way := Vector3(-side * 0.25, -0.72, 0.64).lerp(Vector3(-side * 0.86, -0.5, -0.12), c).normalized()
			var y := -way
			var z := (Vector3(0, 0, 1) - y * y.z).normalized()
			_roots[i].basis = Basis(y.cross(z), y, z)
			_tips[i].basis = Basis(Vector3.RIGHT, 0.5 * c)
	for n in _skin:
		n.visible = true
	for n in _glove:
		n.visible = gloved
	for i in _pulled.size():
		_pulled[i].visible = gloved
		_pulled[i].position.y = -slip[i] * finger * 0.42
		_pulled[i].scale = Vector3(1.0 - 0.18 * slip[i], 1.0 + 0.35 * slip[i], 1.0 - 0.18 * slip[i])


func bare(on: bool) -> void:
	gloved = not on


## The end of a finger, in the world.
func tip(i: int) -> Vector3:
	return _tips[i].to_global(Vector3(0, -finger * 0.4, 0))


## Where something sits that is held in the whole hand: its middle, with its axis on the side of the thumb. r: how thick it is.
func held(r: float, along := 0.0) -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-side * (thick * 0.55 + r), -palm * 0.92, along))


## The same for something thin between the thumb and two fingers.
func pinched() -> Transform3D:
	var at := (tip(0) + tip(4)) * 0.5
	return Transform3D(global_basis, at)
