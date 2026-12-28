class_name BodyRig
extends Node3D
## The bones of a small person: a pelvis, a chest, a head, and arms and legs that reach for a point and bend by themselves.
## A pose is a list of vectors, one for each part, so that any two poses can be mixed. Everybody looks along +z, and "left"
## is the side of -x, as elsewhere in the game.

enum {PELVIS, PELVIS_TURN, CHEST_TURN, HEAD_TURN, HAND_L, HAND_R, FOOT_L, FOOT_R, ELBOWS, KNEES, TOES, PARTS}

# Lengths, to be set before build().
var hip := 0.075 ## Half the distance between the hip joints.
var thigh := 0.235
var shin := 0.235
var waist := 0.07 ## From the pelvis to where the back bends.
var neck := 0.37 ## From there to the neck.
var shoulder := Vector3(0.165, 0.29, 0.0)
var upper_arm := 0.2
var fore_arm := 0.2
var give := 1.12 ## How far an arm may stretch to reach what it must hold.

var pelvis: Node3D
var chest: Node3D
var head: Node3D ## Its origin is the neck.
var upper: Array[Node3D] = []
var fore: Array[Node3D] = []
var hands: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var feet: Array[Node3D] = []

var chest_at := Transform3D.IDENTITY ## Where the chest and the head are, seen from the figure.
var head_at := Transform3D.IDENTITY
var knees: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var ankles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var feet_follow := 0.0 ## 1: the feet go with the shins, as in someone lying down.


func build() -> void:
	pelvis = _joint(self)
	chest = _joint(pelvis)
	head = _joint(chest)
	for i in 2:
		upper.append(_joint(self))
		fore.append(_joint(self))
		hands.append(_joint(self))
		thighs.append(_joint(self))
		shins.append(_joint(self))
		feet.append(_joint(self))


func _joint(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	return n


static func pose() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(PARTS)
	p[ELBOWS] = Vector3(0.5, -0.4, -1.0)
	p[KNEES] = Vector3(0.12, 0.0, 1.0)
	return p


static func mix(a: PackedVector3Array, b: PackedVector3Array, k: float) -> PackedVector3Array:
	if absf(k) <= 0.001:
		return a
	if absf(k - 1.0) <= 0.001:
		return b
	var out := PackedVector3Array()
	out.resize(PARTS)
	for i in PARTS:
		out[i] = a[i].lerp(b[i], k)
	return out


## Back and head first, so that a hand can be told to go to the mouth.
func set_back(p: PackedVector3Array) -> void:
	pelvis.transform = Transform3D(Basis.from_euler(p[PELVIS_TURN]), p[PELVIS])
	chest.transform = Transform3D(Basis.from_euler(p[CHEST_TURN]), Vector3(0, waist, 0))
	head.transform = Transform3D(Basis.from_euler(p[HEAD_TURN]), Vector3(0, neck, 0.012))
	chest_at = pelvis.transform * chest.transform
	head_at = chest_at * head.transform


func set_limbs(p: PackedVector3Array) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var out := Vector3(side, 1, 1)
		var from := chest_at * (shoulder * out)
		var to := p[HAND_L + i]
		var stretch := clampf(from.distance_to(to) / (upper_arm + fore_arm), 1.0, give)
		var elbow := _bend(from, to, upper_arm * stretch, fore_arm * stretch, chest_at.basis * (p[ELBOWS] * out))
		var wrist := elbow + (to - elbow).normalized() * fore_arm * stretch
		var ahead := chest_at.basis * Vector3(0, 0, 1)
		upper[i].transform = _bone(from, elbow, ahead, stretch)
		fore[i].transform = _bone(elbow, wrist, ahead, stretch)
		hands[i].transform = _bone(wrist, wrist + (wrist - elbow), ahead, 1.0)
		var top := pelvis.transform * Vector3(hip * side, 0, 0)
		var foot := p[FOOT_L + i]
		var knee := _bend(top, foot, thigh, shin, pelvis.transform.basis * (p[KNEES] * out) if feet_follow > 0.5 else p[KNEES] * out)
		var ankle := knee + (foot - knee).normalized() * shin
		var front := (knee - (top + ankle) * 0.5).normalized()
		if front.length() < 0.5:
			front = Vector3(0, 0, 1)
		thighs[i].transform = _bone(top, knee, front, 1.0)
		shins[i].transform = _bone(knee, ankle, front, 1.0)
		var flat := Basis(Vector3.UP, side * p[TOES].z) * Basis(Vector3.RIGHT, p[TOES][i])
		if feet_follow > 0.0:
			flat = flat.slerp(shins[i].transform.basis.orthonormalized() * Basis(Vector3.RIGHT, 0.35), feet_follow)
		feet[i].transform = Transform3D(flat, ankle)
		hips[i] = top
		knees[i] = knee
		ankles[i] = ankle


## The joint between two bones that must end at a point.
static func _bend(from: Vector3, to: Vector3, a: float, b: float, towards: Vector3) -> Vector3:
	var way := to - from
	var far := clampf(way.length(), absf(a - b) + 0.01, a + b - 0.002)
	way = way.normalized() if way.length() > 0.0001 else Vector3.DOWN
	var along := (a * a + far * far - b * b) / (2.0 * a * far)
	var side := towards - way * towards.dot(way)
	side = side.normalized() if side.length() > 0.001 else way.cross(Vector3.RIGHT).normalized()
	return from + way * a * along + side * a * sqrt(maxf(0.0, 1.0 - along * along))


## A bone hangs down from its origin.
static func _bone(from: Vector3, to: Vector3, front: Vector3, stretch: float) -> Transform3D:
	var y := (from - to).normalized()
	var z := front - y * front.dot(y)
	z = z.normalized() if z.length() > 0.01 else y.cross(Vector3.RIGHT).normalized()
	return Transform3D(Basis(y.cross(z), y * stretch, z), from)


## Eases in, stays, and eases out: how much of a gesture there is at time t.
static func swell(t: float, long: float, ease_in := 0.3, ease_out := 0.35) -> float:
	return smoothstep(0.0, ease_in, t) * (1.0 - smoothstep(long - ease_out, long, t))
