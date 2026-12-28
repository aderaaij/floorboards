class_name Loose
extends RefCounted
## What a body adds to its poses. A pose is where somebody is going: this lets the hips go first, the head and the hands come after,
## and everything swing a little past it before it settles. Feet are left alone, for they stand on something.

const SMALLEST := 1.0 / 120.0
## How quickly each part follows, in radians a second, and how much of the swing is taken out of it.
const FAST: Dictionary[int, float] = {BodyRig.PELVIS: 27.0, BodyRig.PELVIS_TURN: 25.0, BodyRig.CHEST_TURN: 21.0, BodyRig.HEAD_TURN: 19.0,
	BodyRig.HAND_L: 19.0, BodyRig.HAND_R: 19.0}
const DAMP := 0.46

var _at := PackedVector3Array()
var _speed := PackedVector3Array()


func forget() -> void:
	_at.clear()


func follow(p: PackedVector3Array, dt: float) -> PackedVector3Array:
	if _at.size() != p.size():
		_at = p.duplicate()
		_speed = PackedVector3Array()
		_speed.resize(p.size())
		return p
	var out := p.duplicate()
	var steps := ceili(minf(dt, 0.1) / SMALLEST)
	var h := minf(dt, 0.1) / maxf(1.0, steps)
	for i: int in FAST:
		var w := FAST[i]
		for n in steps:
			_speed[i] += ((p[i] - _at[i]) * w * w - _speed[i] * 2.0 * DAMP * w) * h
			_at[i] += _speed[i] * h
		out[i] = _at[i]
	return out


## One number on its way from 0 to 1 or back, as somebody makes up his mind: first a little the other way, then past it, then there.
class Turn extends RefCounted:
	var now := 0.0
	var _speed := 0.0
	var _to := 0.0

	func go(to: float, dt: float) -> float:
		if to != _to:
			_speed -= 2.6 * signf(to - _to)
			_to = to
		var steps := ceili(minf(dt, 0.1) / SMALLEST)
		var h := minf(dt, 0.1) / maxf(1.0, steps)
		for n in steps:
			_speed += ((_to - now) * 169.0 - _speed * 14.5) * h
			now += _speed * h
		if absf(now - _to) < 0.0005 and absf(_speed) < 0.005:
			now = _to
			_speed = 0.0
		return now

	func put(at: float) -> void:
		now = at
		_to = at
		_speed = 0.0
