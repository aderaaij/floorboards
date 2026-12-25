class_name FarmFigure
extends Node3D
## What the officer and the farmer have in common: bones, two hands with fingers, a face, a walk with weight in it, and one rule:
## nothing jumps. A pose only says where everything ought to be, and each part gets there in its own time, the slow ones last.

const NOWHERE := Vector3(INF, INF, INF)
const ANKLE := 0.06

var materials: Array[ShaderMaterial] = []
var lay: Dictionary[StringName, Vector3] = {} ## Where things on the table and in the room are, in the world.
var seat := 0.43 ## How high a chair is.

var rig: BodyRig
var arms := FarmArms.new()
var hands: Array[FarmHand] = []
var face: FarmFace
var skirt: Skirt

var things: Array[FarmThing] = [] ## What belongs to them. They lie in the world, not on the figure.
var talking := false
var pose_now: StringName = &""
var pose_for := 0.0
var still := 0.0 ## 1: he does not even breathe where you can see it.

var _mat: ShaderMaterial
var _eyes: ShaderMaterial
var _face_mat: ShaderMaterial ## The head is lit as one round thing, or every nose throws a stain over a cheek.
var _hip := 0.6
var _cycle := 1.1 ## How far two steps go.
var _p := PackedVector3Array()
var _time := 0.0
var _real := 0.0
var _spot := NOWHERE
var _yaw := 0.0
var _gait := 0.0
var _step := 0.0
var _sit := 0.0
var _head := Vector2.ZERO
var _neck := 4.0 ## How fast the head follows the eyes.
var _nod := Vector3.ZERO ## Of the head, on top of where he looks.
var _share := 0.75 ## How much of a look the head takes.
var _lean := Vector3.ZERO ## Of the back.
var _elbows := Vector3.ZERO ## Where the elbows would rather go than usual.
var _down := false ## On one knee.
var _kneel := 0.0
var _legs := Vector2.ZERO ## Feet apart, and forward, when standing.


func _ready() -> void:
	_mat = _material(0.3)
	_eyes = _material(0.0)
	_face_mat = _material(0.3)
	rig = BodyRig.new()
	_measure()
	add_child(rig)
	rig.build()
	_dress()
	arms.rig = rig
	arms.hands = hands


func _measure() -> void:
	pass


func _dress() -> void:
	pass


func _material(rim: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/matte.gdshader")
	m.set_shader_parameter("mask_mode", 0)
	m.set_shader_parameter("rim", Color(0.45, 0.62, 0.78, rim))
	materials.append(m)
	return m


func part(parent: Node3D, make: Callable) -> Node3D:
	return _mesh(parent, make, _face_mat if parent == rig.head or rig.head.is_ancestor_of(parent) else _mat)


func eye_part(parent: Node3D, make: Callable) -> Node3D:
	return _mesh(parent, make, _eyes)


func _mesh(parent: Node3D, make: Callable, mat: ShaderMaterial) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	parent.add_child(m)
	return m


func _give_hands(skin: Color, glove: Color, size: Dictionary) -> void:
	for i in 2:
		var h := FarmHand.new()
		h.side = -1.0 if i == 0 else 1.0
		for k: String in size:
			h.set(k, size[k])
		rig.hands[i].add_child(h)
		h.build(part, skin, glove)
		hands.append(h)


func own(t: FarmThing) -> FarmThing:
	t.top_level = true
	t.size = big()
	add_child(t)
	t.visible = false
	things.append(t)
	return t


## How many metres of the room one of the figure's own is.
func big() -> float:
	return scale.x


## At once, for the start.
func place(at: Vector3, yaw: float) -> void:
	_spot = at
	position = at
	_yaw = yaw
	rotation.y = yaw
	_p = PackedVector3Array()


## to: where he stands or sits. yaw: which way he faces. look: what he looks at, in the world.
func act(dt: float, to: Vector3, yaw: float, pose: StringName, sits: bool, look: Vector3) -> void:
	if dt <= 0.0:
		return
	if pose != pose_now:
		pose_now = pose
		pose_for = 0.0
	else:
		pose_for += dt
	_time += dt * (1.0 - still)
	_real += dt
	if not _spot.is_finite():
		place(to, yaw)
	var moved := (to - _spot) * Vector3(1, 0, 1)
	_spot = to
	position = to
	var far := moved.length() / scale.x
	_gait = lerpf(_gait, smoothstep(0.05, 0.35, far / dt), 1.0 - exp(-dt * 8.0))
	var ahead := moved.dot(Vector3(sin(_yaw), 0, cos(_yaw))) >= -0.0001 # else he walks backwards
	_step = fposmod(_step + (far if ahead else -far) / _cycle, 1.0)
	_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-dt * (5.0 if _gait > 0.2 else 3.4)))
	rotation.y = _yaw
	_sit = lerpf(_sit, 1.0 if sits else 0.0, 1.0 - exp(-dt * 4.2))

	_down = false
	_nod = Vector3.ZERO
	_lean = Vector3.ZERO
	_elbows = Vector3.ZERO
	arms.clear()
	arms.shake = 0.0
	_play(pose, pose_for, dt)
	if talking:
		face.gape = maxf(face.gape, 0.34 * maxf(0.0, sin(_real * 12.5) * sin(_real * 4.3 + 1.0)))
		_nod.x += 0.035 * sin(_real * 5.2)

	var p := BodyRig.mix(_stands(), _sits(), _sit)
	_kneel = lerpf(_kneel, 1.0 if _down else 0.0, 1.0 - exp(-dt * 4.0))
	p = BodyRig.mix(p, _kneels(), _kneel)
	p[BodyRig.PELVIS_TURN].x += _lean.x * 0.45
	p[BodyRig.CHEST_TURN] += Vector3(_lean.x * 0.55, _lean.y, _lean.z)
	p[BodyRig.ELBOWS] += _elbows
	var breath := sin(_time * 1.55) * (1.0 - still)
	p[BodyRig.CHEST_TURN].x -= breath * 0.012
	if _p.is_empty():
		_p = p
	for i in BodyRig.PARTS:
		var quick := 6.0
		if i == BodyRig.FOOT_L or i == BodyRig.FOOT_R or i == BodyRig.TOES or i == BodyRig.PELVIS:
			quick = lerpf(9.0, 60.0, smoothstep(0.1, 0.5, _gait))
		_p[i] = _p[i].lerp(p[i], 1.0 - exp(-dt * quick))
	_aim(look, dt)
	var q := _p.duplicate()
	rig.shoulder.y = _shoulder() + breath * 0.004
	rig.set_back(q)
	arms.settle(q, dt)
	rig.set_limbs(q)
	arms.turn(dt)
	face.act(dt)
	var middle := rig.head.global_transform * Vector3(0, 0.145, 0.0)
	_face_mat.set_shader_parameter("head", Vector4(middle.x, middle.y, middle.z, 1.0))
	if skirt:
		skirt.hang(rig, Vector3(0, 0, -0.05 * _gait), minf(dt, 0.05))
	_after(dt)
	for t in things:
		t.settle(dt)


## Where the boots are, for the shadows between the boards.
func boots() -> PackedVector3Array:
	return PackedVector3Array([rig.to_global(rig.feet[0].position), rig.to_global(rig.feet[1].position)])


## What a pose does to the hands, the back and the face.
func _play(_pose: StringName, _t: float, _dt: float) -> void:
	pass


func _after(_dt: float) -> void:
	pass


func _shoulder() -> float:
	return 0.3


## A piece of cloth that lies on a body made by a lathe: rows of [y, x from, x to], from the top down.
static func patch(k: MeshKit, body: PackedVector2Array, deep: float, ahead: float, rows: Array, c: Color, out := 0.005) -> void:
	var on := func(x: float, y: float) -> Vector3:
		var r := body[0].x
		for i in body.size() - 1:
			if y >= body[i].y:
				r = lerpf(body[i].x, body[i + 1].x, clampf(inverse_lerp(body[i].y, body[i + 1].y, y), 0.0, 1.0))
		return Vector3(x, y, sqrt(maxf(0.0, r * r - x * x)) * deep + ahead + out)
	for n in rows.size() - 1:
		for i in 4:
			var a: Array = rows[n]
			var b: Array = rows[n + 1]
			k.quad(on.call(lerpf(a[1], a[2], i / 4.0), a[0]), on.call(lerpf(a[1], a[2], (i + 1) / 4.0), a[0]), on.call(lerpf(b[1], b[2], (i + 1) / 4.0), b[0]), on.call(lerpf(b[1], b[2], i / 4.0), b[0]), Vector3.BACK, c)


## Eyes first, then the head, and the back not at all.
func _aim(look: Vector3, dt: float) -> void:
	var to := Vector2.ZERO
	if look.is_finite():
		var at := rig.to_local(look) - (rig.head_at.origin + Vector3(0, 0.13, 0.05))
		to = Vector2(atan2(at.x, at.z), atan2(at.y, Vector2(at.x, at.z).length()))
	if absf(to.x) > 1.9: # behind him: he would have to turn round
		to.x = 1.2 * signf(to.x)
	var want := Vector2(clampf(to.x * _share, -1.15, 1.15), clampf(to.y * _share, -0.85, 0.5))
	_head = _head.lerp(want, 1.0 - exp(-dt * _neck))
	face.look = Vector2(clampf((to.x - _head.x) / 0.62, -1.0, 1.0), clampf((to.y - _head.y) / 0.5, -1.0, 1.0))
	var back := _p[BodyRig.PELVIS_TURN] + _p[BodyRig.CHEST_TURN]
	_p[BodyRig.HEAD_TURN] = Vector3(-_head.y - back.x * 0.85, _head.x - back.y * 0.7, 0) + _nod_now(dt)


var _nod_is := Vector3.ZERO


func _nod_now(dt: float) -> Vector3:
	_nod_is = _nod_is.lerp(_nod, 1.0 - exp(-dt * 7.0))
	return _nod_is


## A foot on its way through one step: z ahead of the hip, y above the ground.
static func _tread(at: float, reach: float, lift: float) -> Vector2:
	at = fposmod(at, 1.0)
	if at < 0.6:
		return Vector2(lerpf(0.5, -0.5, at / 0.6) * reach, 0.0)
	var k := (at - 0.6) / 0.4
	return Vector2(lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, k)) * reach, sin(k * PI) * lift)


func _stands() -> PackedVector3Array:
	var p := BodyRig.pose()
	var a := _step * TAU
	var g := _gait
	var l := _tread(_step, _cycle * 0.6 * g, 0.07 * g)
	var r := _tread(_step + 0.5, _cycle * 0.6 * g, 0.07 * g)
	var apart := rig.hip + 0.012 + _legs.x
	var shift := sin(_time * 0.5) * 0.012 * (1.0 - g)
	p[BodyRig.PELVIS] = Vector3(shift + 0.01 * sin(a) * g, _hip - 0.03 * g + 0.012 * cos(a * 2.0) * g, 0)
	p[BodyRig.PELVIS_TURN] = Vector3(0.02 * g, 0.09 * cos(a) * g, 0.02 * sin(a) * g)
	p[BodyRig.CHEST_TURN] = Vector3(0.03 * g, -0.14 * cos(a) * g, 0)
	var out := rig.shoulder.x + 0.035
	var low := _hip - 0.035
	p[BodyRig.HAND_L] = Vector3(-out, low + 0.03 * absf(cos(a)) * g, 0.03 - 0.13 * cos(a) * g)
	p[BodyRig.HAND_R] = Vector3(out, low + 0.03 * absf(cos(a)) * g, 0.03 + 0.13 * cos(a) * g)
	p[BodyRig.FOOT_L] = Vector3(-apart, ANKLE + l.y, l.x + 0.02 * (1.0 - g))
	p[BodyRig.FOOT_R] = Vector3(apart, ANKLE + r.y, r.x + (0.0 + _legs.y) * (1.0 - g))
	p[BodyRig.TOES] = Vector3(l.y * 4.0, r.y * 4.0, 0.16)
	return p


func _sits() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, seat + 0.045, -0.02)
	p[BodyRig.HAND_L] = Vector3(-0.09, seat + 0.12, 0.2)
	p[BodyRig.HAND_R] = Vector3(0.09, seat + 0.12, 0.2)
	var ahead := rig.thigh * 0.92
	p[BodyRig.FOOT_L] = Vector3(-0.085, ANKLE, ahead - 0.08)
	p[BodyRig.FOOT_R] = Vector3(0.085, ANKLE, ahead + 0.04)
	p[BodyRig.TOES] = Vector3(0, 0, 0.14)
	p[BodyRig.KNEES] = Vector3(0.12, 0.9, 1.0)
	return p


func _kneels() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, 0.27, -0.06)
	p[BodyRig.PELVIS_TURN] = Vector3(0.2, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.4, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.14, 0.14, 0.34)
	p[BodyRig.HAND_R] = Vector3(0.14, 0.14, 0.34)
	p[BodyRig.FOOT_L] = Vector3(-0.1, ANKLE, 0.17)
	p[BodyRig.FOOT_R] = Vector3(0.1, ANKLE + 0.01, -0.3)
	p[BodyRig.TOES] = Vector3(0, 0.9, 0.1)
	return p


func local(name_: StringName) -> Vector3:
	return rig.to_local(lay[name_]) if lay.has(name_) else Vector3(0, 0.7, 0.35)


## 0 to 1 between two moments.
static func span(t: float, from: float, to: float) -> float:
	return smoothstep(from, to, t)
