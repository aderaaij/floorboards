class_name FarmBelow
extends HiderFigure
## One of the three under the floor. The hider that we know, somebody old, and a child who has lost a mitten. They lie on their
## backs, half turned to us, with their eyes open. They are small and they are careful, and they are never funny.

enum Who {HIDER, OLD, CHILD}

const OLD_COAT := Color("75727f")
const OLD_SKIN := Color("d9d3cc")
const OLD_HAIR := Color("c9ced2")
const SHAWL := Color("8d9c93")
const KERCHIEF := Color("5b4a55") ## Dark, so that a pale face stands out against it.
const CHILD_COAT := Color("9a7f8e")
const CHILD_SKIN := Color("ecdfd9")
const CHILD_HAIR := Color("6d5747")
const MITTEN := Color("b9606c")
const QUILT := Color("7d8a94")

signal coughed
signal gasped

var who := Who.HIDER
var arms := FarmArms.new()
var fingers: Array[FarmHand] = []
var eyes_: FarmFace
var head_to := 1.0 ## The head lies at this end, along x.
var roll := 0.95 ## How far they are turned to us: 0 flat on the back.
var covered := false ## Has the blanket.

var breath := 0.0
var cough := 0.0
var state: StringName = &"calm"
var near_boots := 0.0 ## 0 to 1: how close he stands.
var lit := 0.0 ## The floor is open.
var free := false ## He has gone.
var hold_to: Array[Vector3] = [NOWHERE, NOWHERE] ## Something for each hand to hold on to, in the world: another hand, or a child.
var finger_at := NOWHERE ## Something small that they reach for, with one finger.
var hush_other := NOWHERE ## A mouth that is not their own.
var hushed := false ## Somebody else has a hand over theirs.

var _shine: ShaderMaterial
var _quilt: Node3D
var _tear: Node3D
var _coming := 0.0 ## A cough: they roll up round it.
var _out := 0.0 ## And there it is.
var _head_is := Quaternion.IDENTITY
var _head_set := false
var _tight := 0.0
var _jerk := 0.0
var _jerk_v := 0.0
var _hitch := 0.0
var _state_age := 0.0
var _was: StringName = &"calm"
var _flip := 1.0
var _look_is := Vector2.ZERO
var _q := PackedVector3Array()
var _cover := 0.0
var _rise := 0.0 ## Up on an elbow.
var _pace := 0.0
var _stride := 0.0
var _up_for := 0.0


func _ready() -> void:
	super()
	_light.visible = false
	_mat.set_shader_parameter("mask_mode", 0)
	arms.rig = _rig
	arms.hands = fingers
	arms.quick = 7.0
	grow([2.05, 2.1, 1.5][who])


func _eye_part(parent: Node3D, make: Callable) -> Node3D:
	if _shine == null:
		_shine = ShaderMaterial.new()
		_shine.shader = preload("res://shaders/matte.gdshader")
		_shine.set_shader_parameter("mask_mode", 0)
		_shine.set_shader_parameter("rim", Color(0.55, 0.78, 0.95, 0.0))
		_shine.set_shader_parameter("glow", Color(0.5, 0.62, 0.72, 0.1))
		materials.append(_shine)
	var n := _part(parent, make)
	(n as MeshInstance3D).material_override = _shine
	return n


func _build() -> void:
	match who:
		Who.HIDER:
			super()
			for h in _rig.hands:
				for c in h.get_children():
					c.queue_free()
			_face.visible = false
			_give(FACE * 0.95, Color.TRANSPARENT, false)
			eyes_ = FarmFace.make(_rig.head, _part, _eye_part, Vector3(0, 0.137, 0.158), {"skin": FACE, "iris": Color("33475c"), "brow": HAIR, "lips": Color("8a6a70"),
				"apart": 0.058, "size": 0.0295, "bend": 3.0, "mouth": -0.066, "wide": 0.05, "brow_thick": 0.75})
		Who.OLD:
			_build_old()
		Who.CHILD:
			_build_child()
	_tear = _part(eyes_, func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(0.0055, 0.009, 0.005), 5, 7, Color("e9f6fb")))
	_tear.visible = false
	_quilt = Node3D.new()
	_rig.add_child(_quilt)
	_make_quilt()


func _give(skin: Color, wool: Color, mitten_left: bool) -> void:
	for i in 2:
		var h := FarmHand.new()
		h.side = -1.0 if i == 0 else 1.0
		h.palm = 0.055
		h.wide = 0.052
		h.thick = 0.024
		h.finger = 0.05 if who == Who.CHILD else 0.056
		h.bone = 0.0083 if who != Who.OLD else 0.0078
		_rig.hands[i].add_child(h)
		h.build(_part, skin, wool, mitten_left and i == 0)
		fingers.append(h)


## The body that the old one and the child have in common: a coat, sleeves, legs and shoes.
func _body(coat: Color, legs: Color, shoe: Color, wide: float) -> void:
	_part(_rig.pelvis, func(k: MeshKit) -> void:
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.02, -0.13), Vector2(0.15 * wide, -0.12), Vector2(0.165 * wide, -0.04), Vector2(0.148 * wide, 0.075)]), 14, coat * 0.92, 0.86, 0.08))
	_part(_rig.chest, func(k: MeshKit) -> void:
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.148 * wide, -0.03), Vector2(0.15 * wide, 0.05), Vector2(0.142 * wide, 0.14), Vector2(0.12, 0.225), Vector2(0.065, 0.275), Vector2(0.01, 0.28)]), 14, coat, 0.82, 0.08)
		for i in 3:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02 + 0.07 * i, 0.124 * wide - 0.007 * i)), Vector3(0.012, 0.012, 0.007), 4, 7, coat * 0.55)
		k.bar(Vector3(0.014, -0.03, 0.124 * wide), Vector3(0.014, 0.21, 0.1), 0.0025, 0.0025, 4, coat * 0.7))
	for i in 2:
		_part(_rig.upper[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.051, 5, 8, coat * 0.96)
			k.bar(Vector3.ZERO, Vector3(0, -_rig.upper_arm, 0), 0.047, 0.043, 9, coat * 0.95))
		_part(_rig.fore[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.0435, 4, 8, coat * 0.94)
			k.bar(Vector3.ZERO, Vector3(0, -_rig.fore_arm + 0.02, 0), 0.042, 0.044, 9, coat)
			k.bar(Vector3(0, -_rig.fore_arm + 0.035, 0), Vector3(0, -_rig.fore_arm + 0.008, 0), 0.048, 0.047, 9, coat * 0.75))
		_part(_rig.thighs[i], func(k: MeshKit) -> void: k.bar(Vector3.ZERO, Vector3(0, -_rig.thigh, 0), 0.07, 0.056, 9, legs))
		_part(_rig.shins[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.057, 5, 8, legs)
			k.bar(Vector3.ZERO, Vector3(0, -_rig.shin + 0.02, 0), 0.054, 0.046, 9, legs * 0.95))
		_part(_rig.feet[i], func(k: MeshKit) -> void:
			k.bar(Vector3(0, 0.045, 0), Vector3(0, -0.02, 0), 0.046, 0.048, 9, shoe * 1.3)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.018, 0.055)), Vector3(0.044, 0.034, 0.072), 6, 10, shoe)
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.043, 0.03)), Vector3(0.082, 0.012, 0.165), shoe * 0.6))


func _build_old() -> void:
	_body(OLD_COAT, Color("55535c"), Color("3f3a3a"), 0.95)
	_part(_rig.chest, func(k: MeshKit) -> void: # a shawl, crossed and pinned
		for i in 2:
			k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, 0.1 * (1 - 2 * i)), Vector3(0, 0.2 + 0.03 * i, 0.004)),
				PackedVector2Array([Vector2(0.142 - 0.02 * i, -0.045), Vector2(0.136 - 0.02 * i, 0.01), Vector2(0.08, 0.055)]), 14, SHAWL * (1.0 - 0.08 * i), 0.86, 0.12)
		for side: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.BACK, side * 0.45), Vector3(side * 0.035, 0.12, 0.122)), Vector3(0.07, 0.15, 0.012), SHAWL * (0.95 + 0.05 * side), 0.006, 2)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.185, 0.128)), Vector3(0.012, 0.012, 0.006), 5, 8, Color("a8b4b8")))
	_give(OLD_SKIN * 0.97, Color.TRANSPARENT, false)
	_part(_rig.head, func(k: MeshKit) -> void:
		var mid := Vector3(0, 0.138, 0.01)
		k.bar(Vector3(0, -0.04, -0.005), Vector3(0, 0.05, 0.0), 0.043, 0.046, 9, OLD_SKIN * 0.86)
		Folk.head(k, mid, Vector3(0.13, 0.145, 0.135), 0.74, 0.07, OLD_SKIN, KERCHIEF, 0.55, 1.5, 0.03)
		for side: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.4), mid + Vector3(side * 0.13, -0.02, 0.008)), Vector3(0.015, 0.034, 0.022), 5, 8, OLD_SKIN * 0.94)
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.5), mid + Vector3(side * 0.05, -0.022, 0.12)), Vector3(0.024, 0.009, 0.008), 4, 8, OLD_SKIN * 0.88) # the years under the eyes
			k.bar(mid + Vector3(side * 0.03, -0.035, 0.137), mid + Vector3(side * 0.048, -0.075, 0.12), 0.0035, 0.002, 4, OLD_SKIN * 0.82)
		k.bar(mid + Vector3(0, 0.012, 0.13), mid + Vector3(0, -0.03, 0.152), 0.011, 0.015, 7, OLD_SKIN * 1.01)
		k.ball(Transform3D(Basis.IDENTITY, mid + Vector3(0, 0.12, -0.085)), Vector3(0.055, 0.052, 0.052), 6, 10, KERCHIEF * 0.9, 0.05, 2) # hair in a knot, a kerchief over it
		for side: float in [-1.0, 1.0]: # and round the face, down to the chin
			var last := mid + Vector3(side * 0.03, 0.122, 0.088)
			for p: Vector3 in [Vector3(0.085, 0.09, 0.085), Vector3(0.124, 0.02, 0.06), Vector3(0.115, -0.065, 0.045), Vector3(0.06, -0.125, 0.055), Vector3(0.0, -0.142, 0.07)]:
				var next := mid + Vector3(side * p.x, p.y, p.z)
				k.bar(last, next, 0.022, 0.022, 7, KERCHIEF * (1.06 if side > 0.0 else 0.98))
				last = next
		for i in 3: # what has slipped out
			Folk.lock(k, mid + Vector3(-0.03 + 0.032 * i, 0.105, 0.098), mid + Vector3(-0.055 + 0.05 * i, 0.07, 0.122), 0.013, OLD_HAIR))
	eyes_ = FarmFace.make(_rig.head, _part, _eye_part, Vector3(0, 0.142, 0.14), {"skin": OLD_SKIN, "iris": Color("6b7f8a"), "brow": OLD_HAIR * 0.8, "lips": Color("97797a"),
		"apart": 0.053, "size": 0.029, "bend": 3.2, "mouth": -0.068, "wide": 0.05, "brow_thick": 0.7})
	_face = Face.make(_rig.head, _part, Vector3.ZERO, 0.05, 0.01, 3.0, HAIR, HAIR, HAIR)
	_face.visible = false


func _build_child() -> void:
	_body(CHILD_COAT, Color("6d7683"), Color("57483f"), 0.98)
	_part(_rig.chest, func(k: MeshKit) -> void:
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, 0.235, 0.006)), PackedVector2Array([Vector2(0.075, -0.01), Vector2(0.102, 0.004), Vector2(0.1, 0.035), Vector2(0.075, 0.045)]), 12, Color("d9d2c2"), 0.95, 0.12)
		k.box(Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.07, 0.03, 0.116)), Vector3(0.06, 0.055, 0.012), Color("7d8f8c"), 0.004, 3)) # a patch
	_part(_rig.pelvis, func(k: MeshKit) -> void: # the string that the other mitten was on
		k.bar(Vector3(0.09, 0.05, 0.1), Vector3(0.13, -0.03, 0.09), 0.004, 0.004, 4, MITTEN * 0.8))
	_give(CHILD_SKIN * 0.97, MITTEN, true)
	_part(_rig.head, func(k: MeshKit) -> void:
		var mid := Vector3(0, 0.15, 0.012)
		k.bar(Vector3(0, -0.04, -0.005), Vector3(0, 0.05, 0.0), 0.042, 0.046, 9, CHILD_SKIN * 0.88)
		Folk.head(k, mid, Vector3(0.168, 0.162, 0.158), 0.8, 0.02, CHILD_SKIN, CHILD_HAIR, 0.48, 1.45, 0.06)
		for side: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.4), mid + Vector3(side * 0.168, -0.03, 0.01)), Vector3(0.017, 0.031, 0.024), 5, 8, CHILD_SKIN * 0.94)
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.55), mid + Vector3(side * 0.095, -0.058, 0.118)), Vector3(0.03, 0.021, 0.009), 5, 8, Color("e5b7b0"))
		k.ball(Transform3D(Basis.IDENTITY, mid + Vector3(0, -0.034, 0.157)), Vector3(0.014, 0.012, 0.012), 5, 8, Color("e4bfb8"))
		for n: Array in [[Vector3(-0.1, 0.11, 0.095), Vector3(-0.135, 0.03, 0.142), 0.036], [Vector3(-0.045, 0.13, 0.11), Vector3(-0.07, 0.045, 0.175), 0.038], [Vector3(0.02, 0.13, 0.112), Vector3(0.012, 0.055, 0.182), 0.036],
				[Vector3(0.085, 0.115, 0.1), Vector3(0.09, 0.04, 0.165), 0.036], [Vector3(0.0, 0.16, -0.03), Vector3(-0.045, 0.225, -0.045), 0.024],
				[Vector3(-0.155, 0.02, -0.02), Vector3(-0.172, -0.09, 0.01), 0.032], [Vector3(0.155, 0.02, -0.02), Vector3(0.175, -0.085, 0.01), 0.032]]:
			Folk.lock(k, mid + n[0], mid + n[1], n[2], CHILD_HAIR * (0.95 + 0.2 * MeshKit.rnd(int(n[2] * 1000.0), int((n[0] as Vector3).x * 100.0)))))
	eyes_ = FarmFace.make(_rig.head, _part, _eye_part, Vector3(0, 0.137, 0.169), {"skin": CHILD_SKIN, "iris": Color("4c3c33"), "brow": CHILD_HAIR * 0.85, "lips": Color("a06f70"),
		"apart": 0.062, "size": 0.034, "bend": 2.7, "mouth": -0.068, "wide": 0.044, "brow_thick": 0.6})
	_face = Face.make(_rig.head, _part, Vector3.ZERO, 0.05, 0.01, 3.0, HAIR, HAIR, HAIR)
	_face.visible = false


## Tucked in from the feet to the chest. It lies over them like snow over a hedge.
func _make_quilt() -> void:
	_part(_quilt, func(k: MeshKit) -> void:
		var rows := 9
		var sides := 9
		var at: Array[Vector3] = []
		for r in rows + 1:
			var y := lerpf(0.66, -0.06, float(r) / rows)
			var bulge := 0.02 * sin(r * 1.7) + 0.06 * exp(-pow((r - 5.2) * 0.7, 2.0))
			for i in sides + 1:
				var a := lerpf(-1.75, 1.75, float(i) / sides)
				var wide := 0.215 + 0.012 * sin(i * 2.2 + r)
				at.append(Vector3(sin(a) * wide, y, cos(a) * (0.165 + bulge) + 0.012 * sin(r * 2.3 + i * 1.7)))
		for r in rows:
			for i in sides:
				var a := at[r * (sides + 1) + i]
				var b := at[r * (sides + 1) + i + 1]
				var c := at[(r + 1) * (sides + 1) + i + 1]
				var d := at[(r + 1) * (sides + 1) + i]
				var tone: Color = [QUILT, QUILT * 0.88, Color("9aa29c"), QUILT * 1.08][(r / 2 + i / 2 * 3) % 4]
				if r == 0:
					tone = Color("b9bfbd")
				k.quad(a, b, c, d, Vector3((a.x + b.x), 0, 0.2), tone * (1.0 - 0.06 * MeshKit.rnd(r, i, 4))))
	_quilt.visible = false


## at: the middle of the place where they lie, on the ground of the hollow. look: what they look at, in the world.
func lie_low(dt: float, at: Vector3, look: Vector3) -> void:
	if dt <= 0.0:
		return
	_real += dt
	_up_for = 0.0
	_state_age = _state_age + dt if state == _was else 0.0
	if state == &"coughing" and _was != &"coughing":
		_jerk_v += 9.0
		coughed.emit()
	if _was == &"holding" and state != &"holding":
		gasped.emit()
	_was = state
	_coming = lerpf(_coming, 1.0 if state == &"coughing" else 0.6 * smoothstep(0.35, 0.6, cough), 1.0 - exp(-dt * 3.0))
	_out = maxf(0.0, _out - dt)
	var holds := state == &"holding"
	var coughs := state == &"coughing"
	var afraid := clampf(maxf(near_boots, maxf(0.75 if holds else 0.0, lit)), 0.0, 1.0)
	if free:
		afraid = 0.0
	_fear = lerpf(_fear, afraid, 1.0 - exp(-dt * 3.5))
	_tight = lerpf(_tight, 1.0 if holds else 0.0, 1.0 - exp(-dt * 7.0))
	# the breath: deep and slow, or short and high; and none at all
	var short := 1.0 - breath
	_time += dt * (1.3 + 3.6 * short) * (1.0 - _tight)
	var b := sin(_time) * (0.4 + 0.6 * short) * (1.0 - _tight)
	# a cough on its way: the chest jumps, further apart at first, then closer and closer
	_hitch += dt * (0.7 + 3.2 * cough * cough)
	if cough > 0.18 and _hitch > 1.0:
		_hitch = 0.0
		_jerk_v += 1.0 + 3.0 * cough
	if coughs and fmod(_state_age, 0.8) < dt: # swallowed, and swallowed again
		_jerk_v += 5.5
	_jerk_v += (-_jerk * 190.0 - _jerk_v * 17.0) * dt
	_jerk = clampf(_jerk + _jerk_v * dt, -0.6, 1.0)

	_flip = lerpf(_flip, head_to, 1.0 - exp(-dt * 6.0))
	var turned := _flip if absf(_flip) > 0.05 else 0.05
	var up := Vector3(turned, 0, sqrt(maxf(0.0, 1.0 - turned * turned)) * 0.6).normalized()
	var r := roll + 0.12 * _fear * (1.0 if who == Who.HIDER else 0.4)
	var front := (Vector3.UP * cos(r) + Vector3.BACK * sin(r))
	front = (front - up * front.dot(up)).normalized()
	position = at + Vector3(0, 0.3 * _rise, 0)
	rotation = Vector3.ZERO
	var long := 0.62
	_rig.transform = Transform3D(Basis(up.cross(front), up, front), Vector3(0, 0.15, 0) - up * long)

	# calm lies loose, a held breath lies as straight as a board, and a cough rolls them up
	var curl := ((0.3 if who == Who.CHILD else 0.12) + 0.1 * _fear) * (1.0 - 0.8 * _tight) + 0.85 * _coming
	var p := _stretched(curl * (1.0 - 0.6 * _cover)) # a blanket holds them down
	p[BodyRig.CHEST_TURN] += Vector3(0.05 * _fear + 0.13 * _jerk - 0.1 * _tight, 0, 0)
	if _q.is_empty():
		_q = p
	for i in BodyRig.PARTS:
		_q[i] = _q[i].lerp(p[i], 1.0 - exp(-dt * (5.0 if i != BodyRig.CHEST_TURN and i != BodyRig.HEAD_TURN else 16.0)))
	var q := _q.duplicate()
	_looks(q, look, dt)
	_rig.feet_follow = 1.0
	_rig.shoulder.y = 0.215 + 0.035 * _tight + 0.02 * _coming + 0.014 * maxf(0.0, _jerk) + 0.022 * b * short
	_rig.chest.scale = Vector3.ONE
	_rig.set_back(q)
	arms.clear()
	arms.shake = 0.35 * _fear + 0.5 * cough + 0.4 * _tight * (1.0 - breath)
	_hands(p)
	arms.settle(q, dt)
	_rig.set_limbs(q)
	arms.turn(dt)
	var full := 0.1 * _tight + 0.025 * b + 0.06 * short * b
	_rig.chest.scale = Vector3(1.0 + full * 0.7, 1.0, 1.0 + full * 1.3)
	_rig.head.scale = Vector3.ONE / _rig.chest.scale
	_feels(dt)
	if who == Who.HIDER:
		_hang_scarf(dt)
	_cover = lerpf(_cover, 1.0 if covered else 0.0, 1.0 - exp(-dt * 6.0))
	_quilt.visible = _cover > 0.02
	_quilt.position = Vector3(0, -0.02, -0.3 * (1.0 - _cover))
	_quilt.scale = Vector3(1.0 + 0.4 * full, 1.0, 1.0 + 1.2 * full + 0.12 * maxf(0.0, _jerk))
	_mat.set_shader_parameter("rim", Color(0.55, 0.8, 1.0, 0.24))
	_shine.set_shader_parameter("glow", Color(0.5, 0.62, 0.72, 0.2 + 0.08 * _fear))


## Lying down, but told as if they stood: the figure is turned over afterwards.
func _stretched(curl: float) -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, 0.5, -0.0)
	p[BodyRig.PELVIS_TURN] = Vector3(0.03 + 0.2 * curl, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.03 + 0.36 * curl, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.17, 0.5, 0.1)
	p[BodyRig.HAND_R] = Vector3(0.17, 0.5, 0.1)
	p[BodyRig.FOOT_L] = Vector3(-0.075, 0.07 + 0.26 * curl, 0.02 + 0.1 * curl)
	p[BodyRig.FOOT_R] = Vector3(0.08, 0.055 + 0.34 * curl, 0.0 + 0.14 * curl)
	p[BodyRig.KNEES] = Vector3(0.25, 0.3, 1.0)
	p[BodyRig.ELBOWS] = Vector3(0.7, -0.8, -0.15)
	return p


## Out of there. at: where they stand, crawl or climb, on whatever is under them. how: crawls, stands (or walks) or climbs. k: how far
## the climb is. edge: of the floor, where hands and feet find a hold.
func go(dt: float, at: Vector3, yaw: float, how: StringName, look: Vector3, k := 0.0, edge := Vector3.ZERO) -> void:
	if dt <= 0.0:
		return
	_real += dt
	_time += dt * 1.6
	_state_age += dt
	covered = false
	free = true
	state = &"calm"
	cough = 0.0
	near_boots = 0.0
	var moved := (at - position) * Vector3(1, 0, 1) / scale.x
	position = at
	rotation = Vector3.ZERO
	_pace = lerpf(_pace, smoothstep(0.05, 0.5, moved.length() / dt), 1.0 - exp(-dt * 8.0))
	_stride = fposmod(_stride + moved.length() / (0.5 if how == &"crawls" else 0.8), 1.0)
	var to := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	var is_ := _rig.transform
	_up_for += dt
	var e := 1.0 - exp(-dt * minf(4.5, 0.6 + 4.0 * _up_for)) # nobody jumps up who has lain still for a night
	_rig.transform = Transform3D(Basis(is_.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), e)), is_.origin.lerp(to.origin, e))
	var p := _crawls() if how == &"crawls" else _walks()
	var here := _rig.global_transform.affine_inverse()
	if how == &"climbs": # one foot on the floor, and the other after it
		p[BodyRig.PELVIS_TURN].x += 0.3 * BodyRig.swell(k, 1.0, 0.3, 0.3)
		p[BodyRig.CHEST_TURN].x += 0.45 * BodyRig.swell(k, 1.0, 0.3, 0.35)
		for i in 2:
			var up := smoothstep(0.28, 0.5, k) if i == 0 else smoothstep(0.58, 0.82, k)
			var on := here * (edge + Vector3(-0.2 - 0.15 * i, 0, 0.16 if i == 0 else -0.16)) + Vector3(0, 0.06, 0)
			p[BodyRig.FOOT_L + i] = p[BodyRig.FOOT_L + i].lerp(on, up * (1.0 - smoothstep(0.85, 1.0, k))) + Vector3(0, 0.1 * sin(up * PI), 0)
	if _q.is_empty():
		_q = p
	for i in BodyRig.PARTS:
		_q[i] = _q[i].lerp(p[i], 1.0 - exp(-dt * minf(1.0 + 9.0 * _up_for, 22.0 if i in [BodyRig.FOOT_L, BodyRig.FOOT_R] and how != &"crawls" and _state_age > 0.5 else 7.0)))
	var q := _q.duplicate()
	_rig.feet_follow = move_toward(_rig.feet_follow, 1.0 if how == &"crawls" else 0.0, dt * 3.0)
	_rig.shoulder.y = 0.215
	_rig.chest.scale = Vector3.ONE
	_rig.head.scale = Vector3.ONE
	var body := (_rig.global_basis.orthonormalized() * Basis.from_euler(q[BodyRig.PELVIS_TURN]) * Basis.from_euler(q[BodyRig.CHEST_TURN])).orthonormalized()
	var there := body.inverse() * (look - _rig.to_global(_rig.head_at.origin + Vector3(0, 0.14, 0.05)))
	var turn := Vector2(clampf(atan2(there.x, maxf(there.z, 0.01)), -1.0, 1.0), clampf(atan2(there.y, Vector2(there.x, there.z).length()), -0.6, 1.1))
	_look_is = _look_is.lerp(turn, 1.0 - exp(-dt * 5.0))
	q[BodyRig.HEAD_TURN] = Vector3(-_look_is.y, _look_is.x, 0) * 0.85
	eyes_.look = Vector2(clampf(turn.x - _look_is.x * 0.85, -0.8, 0.8), clampf(turn.y - _look_is.y * 0.85, -0.8, 0.8))
	_head_set = false
	_rig.set_back(q)
	arms.clear()
	arms.shake = 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		if hold_to[i].is_finite():
			var hand := here * hold_to[i]
			arms.reach(i, hand, (hand - _rig.chest_at * Vector3(side * 0.1, 0.2, 0)).normalized() + Vector3(0, 0, 0.2), Vector3(0, -1, 0), &"grip")
		elif how == &"climbs" and k < 0.62:
			arms.reach(i, here * (edge + Vector3(-0.18, 0.03, 0.42 * -side)), Vector3(0, 0, 1), Vector3.DOWN, &"flat")
	arms.settle(q, dt)
	_rig.set_limbs(q)
	arms.turn(dt)
	_feels(dt)
	if who == Who.HIDER:
		_hang_scarf(dt)
	_cover = lerpf(_cover, 0.0, 1.0 - exp(-dt * 6.0))
	_quilt.visible = _cover > 0.02
	_quilt.position = Vector3(0, -0.02, -0.3 * (1.0 - _cover))


func _walks() -> PackedVector3Array:
	var p := BodyRig.pose()
	var a := _stride * TAU
	var g := _pace
	var stoop := 0.22 if who == Who.OLD else 0.05
	p[BodyRig.PELVIS] = Vector3(0.01 * sin(a) * g, 0.505 - 0.02 * g + 0.012 * cos(a * 2.0) * g, 0)
	p[BodyRig.PELVIS_TURN] = Vector3(0.03 + 0.3 * stoop, 0.08 * cos(a) * g, 0)
	p[BodyRig.CHEST_TURN] = Vector3(stoop + 0.06 * g, -0.12 * cos(a) * g, 0)
	p[BodyRig.HAND_L] = Vector3(-0.2, 0.47, 0.05 - 0.12 * cos(a) * g)
	p[BodyRig.HAND_R] = Vector3(0.2, 0.47, 0.05 + 0.12 * cos(a) * g)
	for i in 2:
		var step := FarmFigure._tread(_stride + 0.5 * i, 0.46 * g, 0.07 * g)
		p[BodyRig.FOOT_L + i] = Vector3(-0.085 if i == 0 else 0.085, 0.055 + step.y, step.x)
	p[BodyRig.TOES] = Vector3(0, 0, 0.14)
	return p


## On hands and knees: there is no room for anything else.
func _crawls() -> PackedVector3Array:
	var p := BodyRig.pose()
	var a := _stride * TAU
	p[BodyRig.PELVIS] = Vector3(0, 0.235, -0.2)
	p[BodyRig.PELVIS_TURN] = Vector3(1.22, 0, 0.05 * sin(a) * _pace)
	p[BodyRig.CHEST_TURN] = Vector3(0.12, 0, 0)
	for i in 2:
		var s := sin(a + PI * i) * _pace
		p[BodyRig.HAND_L + i] = Vector3(-0.13 if i == 0 else 0.13, 0.035 + 0.04 * maxf(0.0, cos(a + PI * i)) * _pace, 0.24 + 0.09 * s)
		p[BodyRig.FOOT_L + i] = Vector3(-0.09 if i == 0 else 0.09, 0.05, -0.44 - 0.08 * s)
	p[BodyRig.KNEES] = Vector3(0.1, 0.0, 1.0)
	p[BodyRig.ELBOWS] = Vector3(0.6, 0.0, -0.8)
	return p


## Out it comes, as loud as this.
func burst(loud: float) -> void:
	_jerk_v += 5.0 + 9.0 * loud
	_out = 0.3 + 0.5 * loud


## Hands: at the mouth only when it matters. A flat one keeps a breath in, a fist keeps a cough in. Otherwise the face is free.
func _hands(_p: PackedVector3Array) -> void:
	var fist := state == &"coughing" or _out > 0.0
	var own := (_tight > 0.35 or fist) and not (hushed and not fist)
	var mouth := eyes_.position + Vector3(0, -0.066, 0.022)
	var here := _rig.global_transform.affine_inverse()
	var held := [false, false]
	_rise = lerpf(_rise, 1.0 if finger_at.is_finite() else 0.0, 0.07)
	if finger_at.is_finite():
		var i := 1 if _flip < 0.0 or who == Who.CHILD else 0 # the arm on top. The child has only one hand with fingers
		var to := here * finger_at
		var way := (to - _rig.chest_at * Vector3(-0.1 if i == 0 else 0.1, 0.2, 0)).normalized()
		arms.reach(i, to - way * 0.075, way, Vector3(0.6 if i == 0 else -0.6, 0, -0.5), &"point")
		held[i] = true
	for i in 2:
		if hold_to[i].is_finite() and not held[i]:
			var to := here * hold_to[i]
			if to.distance_to(_rig.chest_at.origin + Vector3(0, 0.2, 0)) < 0.62:
				var way := (to - _rig.chest_at * Vector3(-0.1 if i == 0 else 0.1, 0.2, 0)).normalized()
				arms.reach(i, to, way + Vector3(0, 0, 0.2), Vector3(0, 0, -1), &"grip")
				held[i] = true
	if hush_other.is_finite():
		var to := here * hush_other
		var i := 0 if to.x < 0.0 else 1
		if to.distance_to(_rig.chest_at.origin + Vector3(0, 0.2, 0)) < 0.6:
			arms.reach(i, to, Vector3(0.5 if i == 0 else -0.5, 0.6, 0), Vector3(0, 0, -1), &"cup")
			held[i] = true
	if own:
		var first := 1 if not held[1] or held[0] else 0
		var side := 1.0 if first == 1 else -1.0
		if fist:
			arms.reach(first, mouth + Vector3(side * 0.02, -0.016 - 0.05 * minf(1.0, _out * 3.0), 0.03), Vector3(-side * 0.8, 0.5, -0.2), Vector3(-side * 0.3, 0.1, -1), &"fist", &"head")
		else:
			arms.reach(first, mouth + Vector3(side * 0.012, -0.012, 0.0), Vector3(-side * 0.97, 0.12, -0.1), Vector3(0, 0.05, -1), &"flat", &"head")
		held[first] = true
		if fist and not held[1 - first]: # and the other arm round the ribs
			arms.reach(1 - first, Vector3(side * 0.09, 0.02, 0.15), Vector3(side * 0.95, 0.1, 0), Vector3(0, 0, -1), &"claw", &"chest")
			held[1 - first] = true
	for i in 2:
		if held[i]:
			continue
		var side := -1.0 if i == 0 else 1.0
		if state == &"short" and i == 1 and not free: # as if that would slow it down
			arms.reach(1, Vector3(0.01, 0.13, 0.16), Vector3(-0.9, 0.35, 0), Vector3(0, 0, -1), &"claw", &"chest")
		else: # on the belly, out of the way of the face
			arms.reach(i, Vector3(side * 0.06, -0.035 + 0.03 * i, 0.165), Vector3(-side * 0.97, 0.1, 0), Vector3(0, 0, -1), &"rest", &"chest")


## However they lie, the face is for us, with both eyes: that is what this place is about. What they look at pulls it a little that
## way, and the eyes do the rest. The head lies raised, on an arm or on straw.
func _looks(q: PackedVector3Array, look: Vector3, dt: float) -> void:
	var side := 1.0 if _flip >= 0.0 else -1.0
	var body := (_rig.global_basis.orthonormalized() * Basis.from_euler(q[BodyRig.PELVIS_TURN]) * Basis.from_euler(q[BodyRig.CHEST_TURN])).orthonormalized()
	var from := _rig.to_global(_rig.head_at.origin + Vector3(0, 0.14, 0.05))
	var to := (look - from).normalized() if look.is_finite() else Vector3(0, 0.3, 1)
	var share := 0.42 * (1.0 - 0.7 * _tight) # who holds their breath moves only the eyes
	_look_is = _look_is.lerp(Vector2(clampf(to.x * share, -0.36, 0.36), clampf(to.y * share, -0.2, 0.32)), 1.0 - exp(-dt * 3.0))
	var raised := 0.62 - 0.15 * _coming
	var up := Vector3(side * cos(raised), sin(raised), 0.0)
	var face := Vector3(_look_is.x, 0.12 + _look_is.y, 1.0).normalized() - up * (0.22 * _coming + 0.12 * _jerk) # chin on the chest
	face = (face - up * face.dot(up) * 0.5).normalized()
	var x := up.cross(face).normalized()
	var want := Basis(x, face.cross(x), face).get_rotation_quaternion()
	if not _head_set:
		_head_set = true
		_head_is = want
	_head_is = _head_is.slerp(want, 1.0 - exp(-dt * 9.0)).normalized()
	q[BodyRig.HEAD_TURN] = (body.inverse() * Basis(_head_is)).get_euler()
	var at := Basis(_head_is).inverse() * to
	eyes_.look = Vector2(clampf(atan2(at.x, maxf(0.15, at.z)) / 0.7, -0.85, 0.85), clampf(atan2(at.y, maxf(0.15, at.z)) / 0.6, -0.8, 0.85))


func _feels(dt: float) -> void:
	var coughs := state == &"coughing"
	eyes_.open = 1.0 + 0.55 * _fear + 0.2 * _tight - 0.1 * float(free)
	eyes_.worry = 0.45 + 0.55 * maxf(_fear, cough)
	eyes_.brow = 0.15 + 0.35 * _fear
	eyes_.press = maxf(_tight, _coming)
	eyes_.smile = -0.35 * _fear - 0.4 * cough
	eyes_.gape = 0.0
	eyes_.squeeze = 0.0
	eyes_.blinks = _tight < 0.5
	if _out > 0.0:
		eyes_.squeeze = 1.0
		eyes_.gape = 0.8
		eyes_.press = 0.0
	elif coughs: # it nearly wins
		eyes_.squeeze = 0.62 + 0.2 * smoothstep(0.6, 1.0, cough) + 0.1 * sin(_real * 5.0)
	elif state == &"short" and not free:
		eyes_.gape = 0.32 + 0.2 * sin(_time)
	elif state == &"calm" and _fear < 0.4:
		eyes_.open = 0.86
	if lit > 0.5:
		eyes_.squeeze = 0.35
	if free: # it takes a while before anybody believes it
		eyes_.open = 0.9
		eyes_.squeeze = BodyRig.swell(_state_age - 1.0, 2.2, 0.6, 0.8)
		eyes_.gape = 0.3 * BodyRig.swell(_state_age - 1.2, 1.6, 0.4, 0.6)
	if who == Who.CHILD:
		_tear.visible = cough > 0.4 or coughs or lit > 0.5
		var run := fmod(_real * 0.35, 1.0)
		_tear.position = Vector3(0.064 + 0.018 * run, -0.028 - 0.05 * run, 0.0 - 0.02 * run)
	eyes_.act(dt)


## Their hand, their mouth and the middle of the chest, for the others and for the camera.
func hand_at(i: int) -> Vector3:
	return fingers[i].to_global(Vector3(0, -0.045, 0))


func mouth_at() -> Vector3:
	return _rig.head.to_global(Vector3(0, 0.07, 0.17))


func eyes_at() -> Vector3:
	return _rig.head.to_global(Vector3(0, 0.14, 0.16))


func chest_at() -> Vector3:
	return _rig.chest.to_global(Vector3(0, 0.15, 0.13))
