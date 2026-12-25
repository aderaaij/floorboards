class_name FarmFace
extends Node3D
## A face that can be looked at from very close: eyes with a white, lids that come down, a mouth that is a line until it is not.
## From across the room it reads as the dots that everybody in this game has.

var look := Vector2.ZERO ## Where the eyes go, x to +x and y up, -1 to 1.
var open := 1.0 ## 0: shut, 1: as always, 1.6: all the white there is.
var brow := 0.0 ## -1: down, 1: up.
var worry := 0.0 ## 1: the inner ends of the brows are up. -1: a frown.
var gape := 0.0
var smile := 0.0 ## Below 0: the other way.
var press := 0.0 ## Lips held tight.
var squeeze := 0.0 ## Eyes shut as hard as they go.
var lift := 0.0 ## One brow, on its own.
var blinks := true

var _apart: float
var _size: float
var _bend: float
var _mouth_at: float
var _sockets: Array[Node3D] = []
var _irises: Array[Node3D] = []
var _uppers: Array[Node3D] = []
var _lowers: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _line: Array[Node3D] = []
var _hole: Node3D
var _wide: float
var _blink := 0.0
var _next := 2.0
var _now := PackedFloat32Array([0, 0, 1, 0, 0, 0, 0, 0, 0, 0])


## look_: colours and sizes: skin, iris, brow, lips, apart, size, bend, mouth (below the eyes), wide, brow_thick.
static func make(parent: Node3D, part: Callable, eye_part: Callable, at: Vector3, how: Dictionary) -> FarmFace:
	var f := FarmFace.new()
	parent.add_child(f)
	f.position = at
	f._apart = how.apart
	if MeshKit.drawn: # flat colours leave a face with what is drawn on it, so that is drawn with a thicker pen
		if how.size < 0.02:
			how.size *= 1.3
			how.brow_thick *= 1.25
		how.brow = (how.brow as Color).darkened(0.45)
		how.lips = (how.lips as Color).darkened(0.4)
		how.iris = (how.iris as Color).darkened(0.45)
	f._size = how.size
	f._bend = how.bend
	f._mouth_at = how.mouth
	f._wide = how.wide
	var s: float = how.size
	var skin: Color = how.skin
	for side: float in [-1.0, 1.0]:
		var socket := Node3D.new()
		f.add_child(socket)
		var x: float = side * how.apart
		socket.position = Vector3(x, 0, -f._bend * x * x - s * 0.35)
		socket.rotation.y = x * f._bend * 1.1
		socket.scale = Vector3(1.0, 1.06, 0.8)
		f._sockets.append(socket)
		eye_part.call(socket, func(k: MeshKit) -> void: k.ball(Transform3D.IDENTITY, Vector3.ONE * s, 7, 10, Color("dfe4e0")))
		var iris := Node3D.new()
		socket.add_child(iris)
		eye_part.call(iris, func(k: MeshKit) -> void:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 0.5)), Vector3(s * 0.66, s * 0.66, s * 0.56), 6, 10, how.iris)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 0.62)), Vector3(s * 0.36, s * 0.36, s * 0.5), 5, 8, Color("0c1016"))
			k.ball(Transform3D(Basis.IDENTITY, Vector3(s * 0.22, s * 0.26, s * 0.98)), Vector3.ONE * s * 0.15, 4, 6, Color(1.6, 1.7, 1.7)))
		f._irises.append(iris)
		f._uppers.append(part.call(socket, func(k: MeshKit) -> void: _shell(k, s * 1.16, 1.0, skin * 0.93)))
		f._lowers.append(part.call(socket, func(k: MeshKit) -> void: _shell(k, s * 1.12, -1.0, skin * 0.97)))
		f._brows.append(part.call(f, func(k: MeshKit) -> void:
			var t: float = how.brow_thick
			k.bar(Vector3(-side * s * 1.25, -s * 0.12, 0), Vector3(0, s * 0.12, s * 0.1), s * 0.26 * t, s * 0.3 * t, 5, how.brow)
			k.bar(Vector3(0, s * 0.12, s * 0.1), Vector3(side * s * 1.4, -s * 0.2, -s * 0.2), s * 0.3 * t, s * 0.1 * t, 5, how.brow)))
	f._hole = part.call(f, func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(f._wide * 0.5, f._wide * 0.52, s * 0.4), 6, 10, Color("2a1a1e")))
	for i in 6:
		f._line.append(part.call(f, func(k: MeshKit) -> void:
			k.bar(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 1.0, 1.0, 5, how.lips)))
	for n: Node in f.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.act(1.0)
	return f


## Half a ball, for a lid.
static func _shell(k: MeshKit, r: float, up: float, colour: Color) -> void:
	for a in 4:
		for b in 12:
			var p: Array[Vector3] = []
			for n: Array in [[a, b], [a, b + 1], [a + 1, b + 1], [a + 1, b]]:
				var u: float = PI * 0.5 * n[0] / 4.0
				var v: float = TAU * n[1] / 12.0
				p.append(Vector3(sin(u) * cos(v), cos(u) * up, sin(u) * sin(v)) * r)
			var out := p[0] + p[1] + p[2] + p[3]
			if a > 0:
				k.tri(p[0], p[1], p[2], out, colour)
			k.tri(p[0], p[2], p[3], out, colour)


func act(dt: float) -> void:
	_next -= dt
	if _next < 0.0:
		_next = randf_range(2.0, 5.5)
		_blink = 0.13 if blinks else 0.0
	_blink = maxf(0.0, _blink - dt)
	var want := [look.x, look.y, open, brow, worry, gape, smile, press, squeeze, lift]
	for i in 10:
		_now[i] = lerpf(_now[i], want[i], 1.0 - exp(-dt * (20.0 if i < 2 else 11.0)))
	var o := 0.0 if _blink > 0.0 else _now[2] * (1.0 - _now[8])
	var top := lerpf(-0.42, 0.62, minf(o, 1.0)) + 0.45 * maxf(0.0, o - 1.0) + 0.16 * _now[1] * minf(o, 1.0)
	var low := lerpf(-0.42, -0.72, minf(o, 1.0)) - 0.35 * maxf(0.0, o - 1.0) + 0.3 * _now[8] + 0.16 * maxf(0.0, _now[6]) * minf(o, 1.0)
	top = maxf(top, low + 0.02)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_irises[i].rotation = Vector3(-_now[1] * 0.5, _now[0] * 0.62, 0)
		_uppers[i].rotation.x = -top
		_lowers[i].rotation.x = -low
		var x := side * _apart
		var up := _now[3] * 0.55 + (_now[9] * 0.8 if i == 1 else 0.0) - 0.5 * _now[8]
		_brows[i].position = Vector3(x * (1.0 - 0.06 * maxf(0.0, -_now[4])), _size * (1.75 + up), _size * 0.5 - _bend * x * x)
		_brows[i].rotation = Vector3(0, x * _bend * 1.1, -side * _now[4] * 0.45)
	var hole := clampf(_now[5], 0.0, 1.0)
	_hole.visible = hole > 0.05
	_hole.position = Vector3(0, _mouth_at - _wide * 0.16 * hole, -_size * 0.3)
	_hole.scale = Vector3(0.95 - 0.25 * hole, maxf(0.05, hole), 1.0)
	# the line of the lips: a curve, opened when the mouth is
	var w := _wide * (0.5 + 0.09 * absf(_now[6]) - 0.12 * _now[7] - 0.1 * hole)
	var r := _size * 0.16 * (1.0 - 0.45 * _now[7])
	for i in 6:
		var a := _lip(i, w, hole)
		var b := _lip(i + 1, w, hole)
		var way := b - a
		_line[i].transform = Transform3D(Basis(way, way.normalized().cross(Vector3.FORWARD) * r, Vector3(0, 0, r)), (a + b) * 0.5)


func _lip(i: int, w: float, hole: float) -> Vector3:
	var u := i / 3.0 - 1.0
	var y := _now[6] * _wide * 0.2 * (u * u - 0.4) + hole * _wide * 0.3 * (1.0 - u * u)
	return Vector3(u * w, _mouth_at + y, -_bend * u * u * w * w * 1.3 + _size * 0.12)
