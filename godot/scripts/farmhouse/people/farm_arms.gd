class_name FarmArms
extends RefCounted
## Sends two hands to where they have something to do, and turns them the way a hand would be turned there. A figure says it anew
## in every frame; the arms take care that nothing jumps.

var rig: BodyRig
var hands: Array[FarmHand] = []
var quick := 9.0 ## How fast they get where they are going.
var shake := 0.0 ## Nerves.

var _want: Array[bool] = [false, false]
var _to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _at: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _q: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _t := 0.0


func clear() -> void:
	for i in 2:
		_want[i] = false
		hands[i].shape = &"rest"
		for n in 5:
			hands[i].tap[n] = 0.0


## i: 0 left, 1 right. to: the middle of the palm. fingers, palm: which way they point. space: rig, chest, head or world.
func reach(i: int, to: Vector3, fingers: Vector3, palm: Vector3, shape: StringName, space: StringName = &"rig") -> void:
	var s := Transform3D.IDENTITY
	match space:
		&"head":
			s = rig.head_at
		&"chest":
			s = rig.chest_at
		&"world":
			s = rig.global_transform.affine_inverse()
	var side := -1.0 if i == 0 else 1.0
	var f := (s.basis.orthonormalized() * fingers).normalized()
	var x := -side * (s.basis.orthonormalized() * palm)
	x = (x - f * x.dot(f)).normalized()
	_want[i] = true
	_turn[i] = Basis(x, -f, x.cross(-f)).get_rotation_quaternion()
	_to[i] = s * to - f * hands[i].palm * 0.55
	hands[i].shape = shape


## Takes hold of something round whose middle is at this point. r: how thick it is. The thumb is on the side of palm x fingers.
func grasp(i: int, middle: Vector3, fingers: Vector3, palm: Vector3, r: float, space: StringName = &"rig", shape: StringName = &"grip") -> void:
	var h := hands[i]
	reach(i, middle - palm.normalized() * (r + h.thick * 0.55) - fingers.normalized() * h.palm * 0.37, fingers, palm, shape, space)


func wants(i: int) -> bool:
	return _want[i]


## Between the back and the limbs.
func settle(p: PackedVector3Array, dt: float) -> void:
	_t += dt
	var k := 1.0 - exp(-dt * quick)
	for i in 2:
		var to: Vector3 = _to[i] if _want[i] else p[BodyRig.HAND_L + i]
		if not _at[i].is_finite():
			_at[i] = to
		_at[i] += ((to - _at[i]) * k).limit_length(3.6 * dt) # as fast as an arm can be, however far it is
		p[BodyRig.HAND_L + i] = _at[i] + Vector3(sin(_t * 31.0 + i), sin(_t * 37.0 + i * 2.0), sin(_t * 29.0)) * 0.0035 * shake


## After the limbs: the wrists.
func turn(dt: float) -> void:
	var k := 1.0 - exp(-dt * quick * 1.15)
	for i in 2:
		var natural := rig.hands[i].transform.basis.orthonormalized().get_rotation_quaternion()
		_q[i] = _q[i].slerp(_turn[i] if _want[i] else natural, k).normalized()
		rig.hands[i].basis = Basis(_q[i])
		hands[i].settle(dt)
