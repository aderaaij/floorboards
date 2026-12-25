class_name Face
extends Node3D
## Two eyes, two brows and a mouth on the front of a head, small enough to be dots and still say how somebody feels.

var eyes: Array[Node3D] = []
var brows: Array[Node3D] = []
var mouth: Node3D
var smile: Node3D

var look := Vector2.ZERO ## Where the eyes go, x to +x and y up, -1 to 1.
var open := 1.0 ## The lids. 0: shut.
var brow := 0.0 ## -1: down, 1: up.
var worry := 0.0 ## 1: the inner ends of the brows are up. -1: a frown.
var gape := 0.0 ## The mouth.
var grin := 0.0

var _apart: float
var _size: float
var _bend: float
var _blink := 0.0
var _next := 2.0
var _now := PackedFloat32Array([0, 0, 1, 0, 0, 0, 0])


## part: makes a mesh node under a parent, as the figures do. apart: between the eyes. bend: how round the face is.
static func make(parent: Node3D, part: Callable, at: Vector3, apart: float, size: float, bend: float, ink: Color, hair: Color, lips: Color, bright := false) -> Face:
	var f := Face.new()
	parent.add_child(f)
	f.position = at
	if MeshKit.drawn: # flat colours leave a face with what is drawn on it
		size *= 1.38 if size < 0.02 else 1.12
		hair = hair.darkened(0.4)
		lips = lips.darkened(0.3)
	f._apart = apart
	f._size = size
	f._bend = bend
	for side: float in [-1.0, 1.0]:
		f.eyes.append(part.call(f, func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(size, size * 1.3, size * 0.7), 5, 8, ink)
			if bright:
				k.ball(Transform3D(Basis.IDENTITY, Vector3(size * 0.35, size * 0.5, size * 0.55)), Vector3.ONE * size * 0.3, 3, 5, Color("f2f8f8"))))
		f.brows.append(part.call(f, func(k: MeshKit) -> void:
			k.box(Transform3D(Basis(Vector3.BACK, -side * 0.12), Vector3.ZERO), Vector3(size * 2.7, size * 0.62, size * 0.8), hair, 0.004, 3)))
	f.mouth = part.call(f, func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(size * 1.05, size * 1.25, size * 0.5), 5, 8, lips))
	f.smile = part.call(f, func(k: MeshKit) -> void:
		var last := Vector3(-size * 1.6, size * 0.6, -size * 0.35)
		for i in range(1, 6):
			var x := lerpf(-1.6, 1.6, i / 5.0)
			var p := Vector3(size * x, size * (0.6 * (x * x / 2.56)), -size * 0.35 * (x * x / 2.56))
			k.bar(last, p, size * 0.24, size * 0.24, 4, lips)
			last = p)
	for n: Node3D in f.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.act(1.0)
	return f


func act(dt: float) -> void:
	_next -= dt
	if _next < 0.0:
		_next = randf_range(1.6, 4.8)
		_blink = 0.14
	_blink = maxf(0.0, _blink - dt)
	var want := [look.x, look.y, open, brow, worry, gape, grin]
	var k := 1.0 - exp(-dt * 14.0)
	for i in 7:
		_now[i] = lerpf(_now[i], want[i], k)
	var lids := maxf(0.1, _now[2] * (0.1 if _blink > 0.0 else 1.0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var x := side * _apart + _now[0] * _size * 1.5
		eyes[i].position = Vector3(x, _now[1] * _size * 1.3 - (1.0 - minf(1.0, lids)) * _size * 0.5, -_bend * x * x)
		eyes[i].scale = Vector3(1.0 + maxf(0.0, lids - 1.0) * 0.5, lids, 1.0)
		eyes[i].rotation.y = x * _bend * 1.2
		var b := side * _apart + _now[0] * _size * 0.6
		brows[i].position = Vector3(b, _size * (2.3 + _now[3] * 1.1 + 0.4 * absf(_now[4])), _size * 0.25 - _bend * b * b)
		brows[i].rotation = Vector3(0, b * _bend * 1.2, -side * _now[4] * 0.5)
	mouth.visible = _now[5] > 0.06
	mouth.position = Vector3(0, -_size * 3.0, -_size * 0.1)
	mouth.scale = Vector3(0.7 + 0.35 * _now[5], maxf(0.1, _now[5]), 1.0)
	smile.visible = _now[6] > 0.15 and not mouth.visible
	smile.position = Vector3(0, -_size * 3.1, 0)
	smile.scale = Vector3(0.6 + 0.4 * _now[6], _now[6], 1.0)
