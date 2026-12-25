class_name FarmOfficer
extends FarmFigure
## A polite man with all the time in the world. Slender, brushed, no badge, no weapon: what there is to be afraid of is how closely
## he looks at things. He is delighted with everything. Then, once, he stops moving.

## How long each piece of acting takes from its first moment to where it could go on for ever, in seconds.
const LONG := {&"boots": 3.2, &"cap": 2.6, &"gloves": 8.6, &"opens": 3.6, &"writes": 5.0, &"drinks": 5.2, &"lip": 2.0, &"winds": 7.0, &"slips": 3.0, &"kneels": 5.0,
	&"finds": 3.4, &"pulls_on": 2.0, &"cup": 6.0, &"listens": 2.2, &"down": 3.4, &"still": 1.2, &"laughs": 2.4, &"asks": 2.0, &"thanks": 2.4, &"table": 3.0, &"dresses": 5.0,
	&"glass": 2.4, &"shuts": 2.4, &"lays_pen": 2.0, &"clears": 4.4, &"carries": 3.0}
const COAT := Color("4a5260")
const DARK := Color("2c3038")
const SHIRT := Color("cfcbbd")
const SKIN := Color("dcb8a4")
const HAIR := Color("6b5a48")
const LEATHER := Color("7a6552")
const BOOT := Color("1f1e21")

signal wound ## One turn of the key.
signal swallowed
signal tugged(finger: int) ## At his glove.

var mood := 0.0 ## 0: kind, 1: cold.
var near := 1 ## Which hand is on the side of the camera: that one does the work.

var cap: FarmThing
var gloves: Array[FarmThing] = []
var book: FarmThing
var pen: FarmThing
var glass: FarmThing
var watch: FarmThing ## On a chain, from his second button.
var key: FarmThing ## Small enough for a crack.
var cup: FarmThing

var cap_on := true
var gloves_on := true
var book_out := false
var gloves_along := false ## In his hand, when he leaves the table.
var has_key := true

var _milk: Node3D
var pen_straight := false
var given := 0.0 ## His glass, pushed back over the table.
var _pen_off := 0.0
var winding := false ## With the watch in his hand: the key is in it.
var _wound := 0.0
var _was_low := false
var _low := 0.0 ## With his cheek on the boards.
var _on_lip := 0.0
var _with_cap := Transform3D.IDENTITY
var _had := false
var _chain: Array[Node3D] = []


func _measure() -> void:
	rig.hip = 0.062
	rig.thigh = 0.29
	rig.shin = 0.29
	rig.waist = 0.08
	rig.neck = 0.375
	rig.shoulder = Vector3(0.142, 0.3, 0.0)
	rig.upper_arm = 0.215
	rig.fore_arm = 0.21
	_hip = 0.632
	_cycle = 1.18
	_neck = 3.2


func _dress() -> void:
	part(rig.chest, func(k: MeshKit) -> void:
		var body := PackedVector2Array([Vector2(0.118, -0.07), Vector2(0.114, 0.0), Vector2(0.137, 0.15), Vector2(0.143, 0.24), Vector2(0.125, 0.318), Vector2(0.06, 0.368), Vector2(0.01, 0.37)])
		k.lathe(Transform3D.IDENTITY, body, 16, COAT, 0.72, 0.05)
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.122, -0.05), Vector2(0.12, -0.016)]), 16, DARK, 0.74)
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.033, 0.09)), Vector3(0.034, 0.03, 0.008), Color("8d8a82"))
		patch(k, body, 0.72, 0.0, [[0.338, -0.035, 0.035], [0.3, -0.032, 0.032], [0.24, -0.018, 0.018], [0.2, -0.002, 0.002]], SHIRT, 0.004)
		patch(k, body, 0.72, 0.0, [[0.338, -0.011, 0.011], [0.3, -0.007, 0.007], [0.24, -0.009, 0.009], [0.208, -0.003, 0.003]], DARK * 0.8, 0.007) # a narrow tie
		for side: float in [-1.0, 1.0]:
			patch(k, body, 0.72, 0.0, [[0.35, side * 0.03, side * 0.052], [0.3, side * 0.026, side * 0.082], [0.272, side * 0.022, side * 0.07], [0.19, side * 0.0, side * 0.03]], COAT * 1.3, 0.009)
			for i in 4: # two rows, all of them done up
				var y := 0.02 + 0.052 * i
				var x := side * (0.03 + 0.006 * i)
				var r := lerpf(0.114, 0.137, minf(y / 0.15, 1.0))
				k.ball(Transform3D(Basis.IDENTITY, Vector3(x, y, sqrt(r * r - x * x) * 0.72 + 0.003)), Vector3(0.0085, 0.0085, 0.005), 4, 7, Color("a5a096"))
		patch(k, body, 0.72, 0.0, [[0.19, 0.0, 0.003], [0.1, 0.004, 0.007], [-0.012, 0.006, 0.009]], COAT * 0.55, 0.003)
		for side: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.BACK, side * 0.28), Vector3(side * 0.095, 0.33, 0)), Vector3(0.09, 0.013, 0.05), COAT * 0.86)
			k.box(Transform3D(Basis(Vector3.BACK, side * -0.05), Vector3(side * 0.077, -0.0, 0.086)), Vector3(0.06, 0.01, 0.012), COAT * 0.8))
	part(rig.head, func(k: MeshKit) -> void: # the neck and a stiff collar
		k.bar(Vector3(0, -0.05, -0.004), Vector3(0, 0.05, 0.004), 0.043, 0.045, 10, SKIN * 0.9)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, -0.032, 0.002)), PackedVector2Array([Vector2(0.056, -0.012), Vector2(0.053, 0.034), Vector2(0.047, 0.034)]), 12, SHIRT))
	part(rig.pelvis, func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(0.112, 0.09, 0.09), 6, 10, COAT * 0.85))
	for i in 2:
		part(rig.upper[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(0.054, 0.05, 0.052), 6, 9, COAT * 0.98)
			k.bar(Vector3.ZERO, Vector3(0, -rig.upper_arm, 0), 0.05, 0.042, 10, COAT * 0.97))
		part(rig.fore[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.0425, 5, 8, COAT * 0.95)
			k.bar(Vector3.ZERO, Vector3(0, -rig.fore_arm + 0.03, 0), 0.0415, 0.04, 10, COAT)
			k.bar(Vector3(0, -rig.fore_arm + 0.075, 0), Vector3(0, -rig.fore_arm + 0.02, 0), 0.0455, 0.047, 10, DARK)
			k.bar(Vector3(0, -rig.fore_arm + 0.03, 0), Vector3(0, -rig.fore_arm + 0.008, 0), 0.034, 0.033, 9, SHIRT))
		part(rig.thighs[i], func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(0, -rig.thigh, 0), 0.066, 0.05, 10, DARK * 1.25))
		part(rig.shins[i], func(k: MeshKit) -> void: # boots up to the knee
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.05, 5, 9, DARK * 1.25)
			k.lathe(Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), PackedVector2Array([Vector2(0.05, 0.03), Vector2(0.058, 0.035), Vector2(0.056, 0.12), Vector2(0.043, 0.22), Vector2(0.041, rig.shin)]), 12, BOOT, 1.05, 0.12)
			k.lathe(Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), PackedVector2Array([Vector2(0.0595, 0.036), Vector2(0.0595, 0.05)]), 12, BOOT * 1.8, 1.05))
		part(rig.feet[i], func(k: MeshKit) -> void: _boot(k, BOOT, 0.88, 0.024))
	_give_hands(SKIN, LEATHER, {"palm": 0.064, "wide": 0.056, "thick": 0.023, "finger": 0.068, "bone": 0.0078})
	part(rig.head, func(k: MeshKit) -> void:
		var mid := Vector3(0, 0.152, 0.008)
		var size := Vector3(0.098, 0.138, 0.112)
		Folk.head(k, mid, size, 0.72, 0.1, SKIN, HAIR, 0.5, 1.75, 0.035)
		for side: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.35), mid + Vector3(side * 0.098, -0.012, 0.0)), Vector3(0.011, 0.028, 0.018), 5, 8, SKIN * 0.95)
		k.bar(mid + Vector3(0, 0.012, 0.108), mid + Vector3(0, -0.034, 0.133), 0.0075, 0.0115, 7, SKIN * 1.02) # a thin nose
		k.ball(Transform3D(Basis.IDENTITY, mid + Vector3(0, -0.037, 0.126)), Vector3(0.0135, 0.009, 0.012), 5, 8, SKIN * 0.98)
		# combed to one side, with water
		k.ball(Transform3D(Basis(Vector3.BACK, -0.16), mid + Vector3(0.014, 0.062, -0.008)), Vector3(0.095, 0.083, 0.112), 7, 14, HAIR))
	face = FarmFace.make(rig.head, part, eye_part, Vector3(0, 0.161, 0.12), {"skin": SKIN, "iris": Color("6f8ea0"), "brow": HAIR * 0.72, "lips": Color("94605a"),
		"apart": 0.038, "size": 0.0165, "bend": 4.2, "mouth": -0.063, "wide": 0.056, "brow_thick": 0.75})
	_milk = part(face, func(k: MeshKit) -> void:
		for i in 5:
			var x := (i - 2) * 0.0085
			k.ball(Transform3D(Basis.IDENTITY, Vector3(x, -0.0565 - 0.3 * absf(x) * 0.5, 0.001 - 4.2 * x * x)), Vector3(0.0062, 0.0036, 0.0026), 4, 6, Color("f6f4ea")))
	_milk.visible = false
	skirt = Skirt.new()
	skirt.colour = COAT
	skirt.long = 0.43
	skirt.wide = 0.205
	skirt.top = 0.119
	skirt.deep = 0.78
	skirt.leg = 0.066
	skirt.material_override = _mat
	rig.add_child(skirt)
	_pack()


## A boot or a shoe with a sole, a heel and a seam: the camera will lie on the floor beside it.
static func _boot(k: MeshKit, c: Color, wide: float, heel: float) -> void:
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.041, 0.03), Vector2(0.043, -0.02)]), 12, c, 1.05)
	k.ball(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, -0.017, 0.05)), Vector3(0.042 * wide, 0.034, 0.078), 7, 12, c * 1.1)
	k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.025, 0.1)), Vector3(0.043 * wide, 0.026, 0.045), 6, 12, c * 1.35)
	k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.02, -0.012)), Vector3(0.04 * wide, 0.034, 0.04), 6, 10, c)
	for i in 7: # the sole, and the welt round it
		var z := -0.036 + 0.0265 * i
		var w := (0.021 + 0.018 * sin((i + 0.9) / 7.6 * PI)) * wide
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.046, z)), Vector3(w * 2.0, 0.009, 0.0268), c * 0.55)
		for side: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis.IDENTITY, Vector3(side * w, -0.0405, z)), Vector3(0.003, 0.003, 0.016), Color("6d5f50"))
	k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.06 + heel * 0.35, -0.022)), Vector3(0.068 * wide, heel * 0.7, 0.054), c * 0.45)
	k.bar(Vector3(-0.034 * wide, 0.0, 0.055), Vector3(0.034 * wide, 0.0, 0.055), 0.004, 0.004, 5, c * 0.7)


## Everything he has with him.
func _pack() -> void:
	cap = FarmThing.cap(part, DARK * 1.45)
	gloves = [FarmThing.glove(part, LEATHER, 1.0), FarmThing.glove(part, LEATHER * 0.96, -1.0)]
	book = FarmThing.book(part)
	pen = FarmThing.pen(part)
	glass = FarmThing.glass(part)
	watch = FarmThing.watch(part)
	var gleam := _material(0.1) # the smallest thing in the house, and everybody has to be able to see it
	gleam.set_shader_parameter("glow", Color(0.75, 0.78, 0.72, 0.28))
	key = FarmThing.key(func(parent: Node3D, make: Callable) -> Node3D: return _mesh(parent, make, gleam))
	cup = FarmThing.cup(part)
	for t: FarmThing in [cap, gloves[0], gloves[1], book, pen, glass, watch, key, cup]:
		own(t)
	key.size *= 1.45
	cap.visible = true
	for i in 7:
		var link := part(self, func(k: MeshKit) -> void: k.bar(Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), 0.0021, 0.0021, 4, Color("c9c6b8")))
		link.top_level = true
		link.visible = false
		_chain.append(link)


## As he comes in, or as he is when the scene starts later.
func start(cap_: bool, gloves_: bool, book_: bool) -> void:
	cap_on = cap_
	gloves_on = gloves_
	book_out = book_
	gloves_along = false
	has_key = true
	pen_straight = false
	given = 0.0
	winding = false
	_wound = 0.0
	_on_lip = 0.0
	for h in hands:
		h.gloved = gloves_


## x counts from his middle to the side of the camera.
func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x if near == 1 else -x, y, z)


func _far() -> int:
	return 1 - near


func _seated() -> bool:
	return _sit > 0.5


func _play(pose: StringName, t: float, dt: float) -> void:
	var kind := 1.0 - mood
	face.smile = 0.8 * kind - 0.06
	face.brow = 0.25 * kind
	face.open = 0.92 - 0.16 * mood
	face.worry = -0.25 * mood
	face.press = 0.35 * mood
	face.gape = 0.0
	face.squeeze = 0.0
	face.lift = 0.0
	face.blinks = mood < 0.75
	_neck = 3.2
	_share = 0.75
	_legs = Vector2(0.0, 0.03)
	still = move_toward(still, 1.0 if pose == &"still" else 0.0, dt * (2.5 if pose == &"still" else 1.0))
	var before := t - dt
	_low = 0.0
	_idle(pose, t)
	match pose:
		&"boots": _wipes_boots(t)
		&"cap": _cap_off(t)
		&"gloves": _gloves_off(t, before)
		&"opens": _opens(t)
		&"writes": _writes(t)
		&"glass": _takes_glass(t)
		&"drinks": _drinks(t, before)
		&"lip": _wipes_lip(t)
		&"winds": _winds(t, before)
		&"shuts": _shuts(t)
		&"lays_pen": _lays_pen(t)
		&"clears": _clears(t)
		&"carries": _carries(t)
		&"slips": _slips(t)
		&"kneels": _kneels_down(t)
		&"finds": _finds(t)
		&"pulls_on": _pulls_on(t)
		&"cup": _looks_at_cup(t)
		&"listens":
			var w := span(t, 0.0, 1.1)
			_nod = Vector3(0.02, 0.0, 0.3 * w) if near == 1 else Vector3(0.02, 0.0, -0.3 * w)
			_share = 0.3
			_neck = 2.0
			face.lift = 0.6 * w
			face.smile *= 1.0 - 0.6 * w
			face.blinks = false
		&"down", &"leans": # the eyes go first, and the head follows as if it had nothing to do with it
			_neck = lerpf(0.05, 1.6, span(t, 0.7, 1.8))
			_share = 0.8
			_lean = Vector3((0.34 if pose == &"leans" else 0.1) * span(t, 1.0, 3.0), 0, 0)
			face.smile *= 1.0 - 0.7 * span(t, 1.6, 3.0)
			face.blinks = false
		&"still": # nothing. That is all he does
			_upright(1.0)
			face.smile = lerpf(face.smile, -0.08, span(t, 0.0, 0.9))
			face.brow = 0.0
			face.worry = -0.12
			face.press = 0.5
			face.open = 0.88
			face.blinks = false
			_neck = 1.4
			_share = 0.9
		&"laughs":
			var w := BodyRig.swell(t, 2.4, 0.25, 0.7)
			face.smile = 1.3
			face.squeeze = 0.35 * w
			face.gape = 0.45 * w * (0.7 + 0.3 * sin(t * 22.0))
			_nod = Vector3(-0.16 * w + 0.025 * sin(t * 22.0) * w, 0, 0)
			_lean = Vector3(-0.08 * w + 0.018 * sin(t * 22.0) * w, 0, 0)
			if _seated():
				arms.reach(near, local(&"rest") + Vector3(0, 0.022 + 0.03 * maxf(0.0, sin(t * 9.0)) * w, 0), _v(-0.25, 0.0, 1.0), Vector3.DOWN, &"flat")
		&"asks", &"speaks": # a hand held open, as if the answer were a present
			var w := span(t, 0.0, 0.6)
			_lean = Vector3(0.13 * w, 0, 0)
			_nod = Vector3(0.05 * sin(t * 2.1), 0, 0.07 * w)
			face.gape = 0.32 * maxf(0.0, sin(t * 12.0) * sin(t * 4.3 + 1.0)) * (1.0 - span(t, 2.0, 2.4))
			face.lift = 0.5 * w * kind
			var at := local(&"rest") + Vector3(0, 0.05 + 0.012 * sin(t * 2.6), -0.02) if _seated() else _v(0.2, rig.chest_at.origin.y + 0.05, 0.27)
			arms.reach(near, at, _v(0.3, 0.12, 1.0), Vector3.UP, &"open")
		&"thanks":
			var w := BodyRig.swell(t, 2.4, 0.5, 0.8)
			_lean = Vector3(0.24 * w, 0, 0)
			_nod = Vector3(0.12 * w, 0, 0)
			face.smile = 0.7
			arms.reach(near, Vector3(0.02, 0.19, 0.125) * Vector3(1.0 if near == 1 else -1.0, 1, 1), _v(-1.0, 0.25, 0.0), Vector3(0, 0, -1), &"flat", &"chest")
		&"table": # would you be so kind
			var w := span(t, 0.2, 1.1)
			face.smile = 0.45
			face.blinks = false
			_lean = Vector3(0.09 * w, 0, 0)
			_nod = Vector3(0, 0, 0.12 * w * (1.0 if near == 1 else -1.0))
			arms.reach(near, local(&"rest") + Vector3(0, 0.11 + 0.02 * sin(t * 2.0), 0.03) if _seated() else _v(0.17, rig.chest_at.origin.y - 0.02, 0.3), _v(0.12, -0.18, 1.0), Vector3.UP + _v(-0.4, 0, 0), &"open")
		&"dresses": _dresses(t)
		&"warms": # at somebody else's stove
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				var rub := 0.02 * sin(t * 4.0) * span(t, 1.2, 1.6)
				arms.reach(i, rig.chest_at * Vector3(side * (0.09 - 0.045 * span(t, 1.2, 1.6)), 0.0 + side * rub, 0.27), Vector3(-side * 0.2, 0.25, 1.0), Vector3(0, -0.9, 0.3), &"open")
			_nod = Vector3(0.05, 0, 0)
		&"looks_up": # with the pen still on the paper
			_neck = 9.0
			face.lift = 0.5
			face.blinks = false
			face.smile *= 0.4
			if book_out and _seated():
				arms.reach(near, local(&"book") + _v(0.05, 0.05, -0.05), _v(-0.28, -0.42, 0.86), _v(-0.75, -0.66, 0), &"pen")
	_keep(pose, t)


func _idle(pose: StringName, t: float) -> void:
	if _seated():
		var tap := 0.0 if pose in [&"still", &"down", &"listens"] or mood > 0.5 else maxf(0.0, sin(_time * 5.2)) * float(fmod(_time, 6.0) < 1.8)
		arms.reach(_far(), local(&"rest_far") + Vector3(0, 0.021, 0), _v(0.45, 0.0, 1.0), Vector3.DOWN, &"flat")
		arms.reach(near, local(&"rest") + Vector3(0, 0.021, 0), _v(-0.35, 0.0, 1.0), Vector3.DOWN, &"flat")
		hands[near].tap[0] = -0.12 * tap
		hands[near].tap[1] = -0.05 * tap
		_lean = Vector3(0.1 * (1.0 - mood), 0, 0) # all attention
	elif _gait < 0.75: # behind his back, one in the other
		arms.reach(0, Vector3(-0.02, _hip + 0.04, -0.135), Vector3(0.7, -0.7, 0), Vector3(0, 0, -1), &"cup")
		arms.reach(1, Vector3(0.025, _hip + 0.03, -0.165), Vector3(-0.7, -0.7, 0), Vector3(0, 0, -1), &"cup")
		_lean = Vector3(-0.03, 0, 0)
	if _gait > 0.4 or t < 0.0:
		_lean.x += 0.02


func _wipes_boots(t: float) -> void:
	# done in _stands: here only the hands and a look round
	_nod = Vector3(0.0, 0.16 * sin(t * 1.3), 0)


func _stands() -> PackedVector3Array:
	var p := super()
	if pose_now == &"boots": # first one, then the other, on the mat, with care
		var t := pose_for
		var one := t < 1.6
		var w := BodyRig.swell(fmod(t, 1.6), 1.6, 0.25, 0.3) * (1.0 - span(t, 3.1, 3.3))
		var i := BodyRig.FOOT_R if one else BodyRig.FOOT_L
		p[i] += Vector3(0, 0.012 * w, 0.075 * sin(t * 12.0) * w)
		p[BodyRig.TOES][1 if one else 0] = -0.12 * w
		p[BodyRig.PELVIS].x += (-0.03 if one else 0.03) * w
	return p


func _sits() -> PackedVector3Array:
	var p := super()
	p[BodyRig.FOOT_R] = Vector3(0.075, ANKLE, 0.3)
	p[BodyRig.FOOT_L] = Vector3(-0.08, ANKLE, 0.17)
	if mood < 0.5 and pose_now not in [&"still", &"down", &"listens"]:
		p[BodyRig.TOES].y = -0.16 * maxf(0.0, sin(_time * 3.1)) # a boot that beats time, over somebody's head
	return p


func _cap_off(t: float) -> void:
	var up := span(t, 0.0, 0.6)
	var off := span(t, 0.75, 1.35)
	var down := span(t, 1.35, 2.1)
	if t < 2.35:
		var on_head := rig.head_at * _v(0.118, 0.225, 0.085)
		var front := _v(0.16, rig.chest_at.origin.y + 0.2, 0.33)
		var there := local(&"cap") + _v(0.13, 0.02, 0.0)
		var at := on_head.lerp(front, off).lerp(there, down)
		arms.reach(near, at, (_v(-0.35, 0.75, 0.3) if t < 0.9 else _v(-0.8, -0.1, 0.75)), _v(-1.0, -0.1, -0.1) if t < 0.9 else Vector3(0, -1, 0), &"claw" if up > 0.6 else &"open")
	_nod = Vector3(0.12 * BodyRig.swell(t, 1.4), 0, 0)
	if t > 0.72 and cap_on:
		_with_cap = hands[near].global_transform.affine_inverse() * cap.global_transform
		cap_on = false
		_had = true
	if _had and t < 2.15:
		cap.carry(hands[near].global_transform * _with_cap)
	elif _had:
		_had = false
	if t > 1.5 and t < 2.6: # the hair, with the other hand
		var w := BodyRig.swell(t - 1.5, 1.1)
		if w > 0.2:
			arms.reach(_far(), _v(-0.075, 0.27 - 0.03 * sin(t * 5.0), 0.05), _v(0.55, 0.5, -0.5), _v(0.6, -0.7, 0), &"flat", &"head")


## Little finger, ring finger, middle finger, index, thumb. Nobody has ever been in less of a hurry.
func _gloves_off(t: float, before: float) -> void:
	face.smile = 0.5 * (1.0 - mood)
	if not gloves_on and not hands[0].gloved and not hands[1].gloved and t < 0.1:
		return
	var second := t > 5.3
	var worn := _far() if not second else near
	var free := 1 - worn
	var s := t if not second else t - 5.3
	var order: Array = [3, 2, 1, 0, 4] if not second else [1, 4]
	var each := 0.72 if not second else 0.5
	var start_ := 0.7 if not second else 0.5
	var all_done := start_ + each * order.size()
	var side := -1.0 if not second else 1.0
	var gone := s > all_done + 0.42
	if s < all_done + 0.7:
		arms.reach(worn, _v(side * 0.05, 0.175, 0.27), _v(-side * 0.42, 0.85, 0.2), Vector3(0, -0.1, -1.0), &"open", &"chest")
	var step_ := clampi(int((s - start_) / each), 0, order.size() - 1)
	var finger: int = order[step_]
	var part_ := clampf((s - start_) / each - step_, 0.0, 1.0)
	var pull := BodyRig.swell(part_, 1.0, 0.45, 0.4) if s > start_ else 0.0
	for n in order.size():
		if s > start_ + each * (n + 0.4):
			hands[worn].slip[order[n]] = move_toward(hands[worn].slip[order[n]], 1.0, 0.08)
		if before - (5.3 if second else 0.0) < start_ + each * (n + 0.4) and s >= start_ + each * (n + 0.4):
			tugged.emit(order[n])
	var thing := gloves[1 if second else 0]
	var way := hands[worn].global_basis.y * -1.0
	if s < all_done:
		var at := rig.to_local(hands[worn].tip(finger)) + rig.global_basis.inverse() * way * (0.018 + 0.03 * pull)
		arms.reach(free, at + _v(side * -0.012, 0.045, 0.02), _v(side * 0.25, -0.9, -0.25), _v(side * 0.5, 0.0, -0.8), &"pinch")
	elif s < all_done + 0.45:
		var w := span(s, all_done, all_done + 0.45)
		arms.reach(free, rig.to_local(hands[worn].tip(1)) + Vector3(0, 0.06 + 0.15 * w, 0.05 * w), _v(side * 0.25, -0.9, -0.25), _v(side * 0.5, 0.0, -0.8), &"pinch")
	elif s < all_done + 1.25:
		var there := local(&"gloves") + Vector3(0, 0.055, 0)
		arms.reach(free, there, _v(0, -0.5, 0.85), Vector3(0, -0.85, -0.5), &"pinch")
	if gone:
		hands[worn].gloved = false
		thing.visible = true
		if s < all_done + 1.1:
			var b := hands[free].global_basis.orthonormalized()
			thing.carry(Transform3D(Basis(b.y, -b.x, b.z) , hands[free].pinched().origin - b.y * 0.09 * big()))
		if s > all_done + 0.42 and s < all_done + 1.4:
			hands[worn].tap[1] = 0.25 * sin(s * 9.0) # it is good to have fingers
	if second and gone:
		gloves_on = false


## From the inside of his coat. The page has to lie flat before he can use it.
func _opens(t: float) -> void:
	var take := span(t, 0.0, 0.6)
	if t < 1.0:
		arms.reach(near, _v(-0.035 * take, 0.17, 0.11), _v(-0.9, 0.1, -0.2), Vector3(0, 0, -1), &"flat", &"chest")
	elif t < 1.9:
		arms.reach(near, local(&"book") + _v(0.02, 0.03, -0.05), _v(-0.2, -0.2, 1.0), Vector3.DOWN, &"cup")
	else:
		_smooth_page(t - 1.9)
	if t > 0.8:
		book.visible = true
		book_out = true
	if t > 0.8 and t < 1.7:
		var b := hands[near].global_transform
		book.carry(Transform3D(book.rest.basis, b.origin - b.basis.y * 0.05 - rig.global_basis.y * 0.018))
	book.scale = Vector3.ONE


func _smooth_page(t: float) -> void:
	var over := span(fmod(t, 1.7), 0.1, 1.1)
	arms.reach(near, local(&"book") + _v(0.08 - 0.13 * over, 0.024, -0.03 + 0.02 * sin(over * PI)), _v(-0.35, 0.0, 1.0), Vector3.DOWN, &"flat")
	arms.reach(_far(), local(&"book") + _v(-0.13, 0.022, -0.045), _v(0.5, 0.0, 1.0), Vector3.DOWN, &"flat")
	_lean = Vector3(0.1, 0, 0)
	_nod = Vector3(0.08, 0, 0.05 * sin(over * PI))


func _writes(t: float) -> void:
	if t < 1.2: # first the page is smoothed, every time
		_smooth_page(t)
		return
	var s := t - 1.2
	_lean = Vector3(0.15, 0, 0)
	arms.reach(_far(), local(&"book") + _v(-0.13, 0.022, -0.03), _v(0.5, 0.0, 1.0), Vector3.DOWN, &"flat")
	var line := int(s / 2.6)
	var along := fmod(s, 2.6)
	var up := span(along, 2.15, 2.5)
	var x := lerpf(-0.045, 0.045, clampf(along / 2.1, 0.0, 1.0))
	var tip := local(&"book") + _v(0.055, 0.009, -0.02) + _v(x, 0.0, 0.03 - 0.018 * (line % 4))
	if up < 0.1:
		tip += Vector3(0.0018 * sin(s * 21.0), 0.0012 * maxf(0.0, sin(s * 8.0)), 0.0045 * sin(s * 27.0) + 0.002 * sin(s * 11.0))
	else:
		tip.y += 0.02 * up
	pen.visible = true
	arms.reach(near, tip + _v(0.022, 0.05, -0.062), _v(-0.28, -0.42, 0.86), _v(-0.75, -0.66, 0), &"pen")
	var world := rig.to_global(tip)
	var y := (hands[near].pinched().origin + rig.global_basis.y * 0.012 - world).normalized()
	var z := (rig.global_basis.z - y * rig.global_basis.z.dot(y)).normalized()
	pen.carry(Transform3D(Basis(y.cross(z), y, z), world))
	face.smile *= 0.7
	face.open = 0.85


## The end of the friendliness: the pen goes down beside the book, one finger puts it straight, and that is the last thing that moves.
func _lays_pen(t: float) -> void:
	_upright(span(t, 1.0, 1.9))
	face.smile *= 1.0 - span(t, 0.2, 1.2)
	face.blinks = false
	pen.visible = true
	pen_straight = true
	_pen_off = 0.3 * (1.0 - span(t, 1.0, 1.4))
	var there := rig.to_local(pen.rest * Vector3(0, 0.08 * big(), 0))
	if t < 0.75:
		arms.reach(near, there + Vector3(0, 0.05 + 0.05 * (1.0 - span(t, 0.0, 0.6)), -0.03), _v(-0.2, -0.45, 0.86), _v(-0.6, -0.75, 0), &"pinch")
		pen.carry(Transform3D(pen.rest.basis, hands[near].pinched().origin - rig.global_basis.x * 0.05))
	elif t < 1.5:
		arms.reach(near, there + _v(0.03, 0.035, -0.03), _v(-0.25, -0.35, 0.9), Vector3.DOWN, &"point")


## The table is all he needs. The glass goes back to whose it is, with one finger, and then he strokes the wood, as if to guess its weight.
func _clears(t: float) -> void:
	_upright(1.0)
	face.smile = -0.05
	face.blinks = false
	_neck = 2.2
	if glass.visible and t < 1.9:
		given = maxf(given, span(t, 0.7, 1.6))
		arms.reach(near, local(&"glass") + _v(0.0, 0.0, -0.085), _v(-0.1, -0.15, 1.0), Vector3.DOWN, &"point")
		return
	var s := t - (1.9 if glass.visible else 0.3)
	var out := span(s, 0.0, 1.2) * (1.0 - span(s, 1.4, 2.4))
	arms.reach(near, local(&"rest") + _v(0.02, 0.021, 0.12 * out), Vector3(0, 0, 1.0), Vector3.DOWN, &"flat")
	_lean.x += 0.1 * out


## One end of it. He is stronger than he looks, and he does not look at what he carries.
func _carries(t: float) -> void:
	var w := span(t, 0.0, 0.8)
	face.smile = 0.12
	face.blinks = false
	_lean = Vector3(0.24 * w, 0, 0)
	_neck = 2.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var edge := local(&"end")
		arms.reach(i, Vector3(side * 0.17, edge.y, edge.z + 0.04), Vector3(0, 0.05, 1.0), Vector3.UP, &"grip" if t > 0.6 else &"open")


## Both hands flat, the back straight, as if somebody had put him there.
func _upright(w: float) -> void:
	_lean = Vector3(lerpf(0.1, -0.07, w), 0, 0)
	if _seated() and w > 0.5:
		arms.reach(near, local(&"rest") + _v(0.075, 0.021, 0), Vector3(0, 0, 1.0), Vector3.DOWN, &"flat")
		arms.reach(_far(), local(&"rest_far") + Vector3(0, 0.021, 0), Vector3(0, 0, 1.0), Vector3.DOWN, &"flat")


func _hold_glass(at: Vector3, tilt: float, space: StringName = &"rig") -> void:
	arms.grasp(near, at, _v(-0.35, sin(tilt), cos(tilt)), _v(-1.0, 0, -0.35 * cos(tilt)), 0.034, space)
	glass.carry(hands[near].held(0.034, 0.0))


func _takes_glass(t: float) -> void:
	glass.visible = true
	var there := local(&"glass")
	if t < 0.55:
		arms.grasp(near, there + _v(0.02, 0, -0.02), _v(-0.35, 0, 1.0), _v(-1.0, 0, -0.35), 0.045, &"rig", &"open")
	elif t < 1.75: # up as if to drink, and he thinks better of it. It comes down at 1.6
		_hold_glass(there.lerp(Vector3(there.x * 0.8, rig.head_at.origin.y + 0.02, 0.3), span(t, 0.45, 0.95) * (1.0 - smoothstep(1.2, 1.6, t))), 0.0)
	else:
		arms.grasp(near, there + _v(0.02, 0, -0.02), _v(-0.35, 0, 1.0), _v(-1.0, 0, -0.35), 0.045, &"rig", &"open")


func _drinks(t: float, before: float) -> void:
	glass.visible = true
	var there := local(&"glass")
	var lift := span(t, 0.55, 1.35)
	var back := span(t, 3.7, 4.5)
	var tilt := 1.12 * span(t, 1.25, 2.0) * (1.0 - span(t, 3.3, 3.9))
	if t < 0.5:
		arms.grasp(near, there + _v(0.02, 0, -0.02), _v(-0.35, 0, 1.0), _v(-1.0, 0, -0.35), 0.045, &"rig", &"open")
	elif t < 4.75:
		var lips := rig.head_at * (Vector3(0, 0.1, 0.128) + Vector3(0, -0.056 * cos(tilt), 0.012 + 0.03 * cos(tilt) + 0.056 * sin(tilt)))
		_hold_glass(there.lerp(lips, lift * (1.0 - back)), tilt)
	_nod = Vector3(-0.3 * span(t, 1.3, 2.1) * (1.0 - span(t, 3.3, 3.8)), 0, 0)
	_share = 0.4
	if t > 1.4 and t < 3.4:
		face.squeeze = 0.65 # he enjoys it
		face.smile = 0.2
		face.press = 0.6
		glass.level = maxf(0.12, glass.level - (t - before) * 0.17)
		_on_lip = 1.0
		_nod.x += 0.03 * sin(t * 7.0)
		if int(t / 0.62) != int(before / 0.62):
			swallowed.emit()
	elif t >= 3.6:
		face.smile = 1.0
		face.brow = 0.5
		_nod.x = 0.07 * BodyRig.swell(t - 3.9, 1.2)


func _wipes_lip(t: float) -> void:
	var w := BodyRig.swell(t, 2.0, 0.45, 0.45)
	var over := span(t, 0.5, 1.4)
	if w > 0.1:
		arms.reach(near, _v(0.085 - 0.05 * over, 0.072, 0.158), _v(-0.93, 0.32, -0.15), Vector3(0, -0.45, -0.9), &"point", &"head")
	_on_lip = minf(_on_lip, 1.0 - span(t, 0.7, 1.3))
	face.press = 0.5 * w
	face.smile = 0.3
	_nod = _v(0.0, 0.0, 0.0) + Vector3(0.05 * w, 0, 0)


## By the farmer's clock, which is right. The watch lies open in one hand, and the other turns the key: a quarter, and a quarter.
func _winds(t: float, before: float) -> void:
	var at := rig.chest_at * _v(-0.03, 0.15, 0.25)
	watch.visible = true
	_hold_watch(at, span(t, 0.0, 0.8))
	_wound = _wound + t - before if winding else 0.0
	key.visible = has_key and winding
	if not winding: # what time is it really
		_nod = Vector3(0.0, 0, 0.06)
		face.lift = 0.4
	else:
		_nod = Vector3(0.1, 0, 0)
	var turned := fmod(_wound, 0.9) / 0.9
	var twist := 0.7 * (smoothstep(0.0, 0.55, turned) - smoothstep(0.6, 1.0, turned))
	var on := (rig.global_transform.affine_inverse() * watch.global_transform).origin + _v(0.05, 0.03, 0.0)
	if winding:
		arms.reach(near, on + _v(0.03, 0.025, -0.012), Vector3(-0.7 if near == 1 else 0.7, -0.45, 0.35 + 0.3 * twist), _v(-0.3, -0.75 + twist, -0.5), &"pinch")
	if key.visible:
		if _wound < 0.1:
			key.taken = 1.0 # from his pocket, in his hand
		key.carry(_key_held())
		key.rest = _key_held() # it falls from here
	if winding and _wound > 0.8 and int(_wound / 0.9) != int((_wound - t + before) / 0.9):
		wound.emit()


func _hold_watch(at: Vector3, up: float) -> void:
	var pocket := rig.chest_at * _v(-0.05, 0.03, 0.12)
	arms.reach(_far(), pocket.lerp(at, up) + _v(-0.01, -0.022, -0.01), _v(0.72, 0.1, 0.6), _v(0.15, 0.95, -0.3), &"cup")
	var h := hands[_far()].global_transform
	var flat := (rig.global_basis * Basis(Vector3.RIGHT, 0.45)).orthonormalized()
	watch.rest = Transform3D(flat, h.origin)
	watch.carry(Transform3D(flat, h * Vector3(0, -0.055, 0) + rig.global_basis.y * 0.024))


## Its bit points out of the fingers.
func _key_held() -> Transform3D:
	var h := hands[near].pinched()
	var way := (hands[near].global_basis * Vector3(0, -1, 0)).normalized()
	var x := way.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x, -way, x.cross(-way)), h.origin)


## Without a glass there is the watch: out of its pocket, not looked at, and shut with a thumb at 1.6. He goes on looking at you.
func _shuts(t: float) -> void:
	watch.visible = t > 0.15 and t < 2.35
	var up := span(t, 0.0, 0.7) * (1.0 - span(t, 1.8, 2.3))
	_hold_watch(rig.chest_at * _v(-0.03, 0.2, 0.25), up)
	if t > 0.7 and t < 2.0:
		var on := (rig.global_transform.affine_inverse() * watch.global_transform).origin
		arms.reach(near, on + _v(0.03, 0.06 - 0.035 * smoothstep(1.45, 1.6, t), 0.02), _v(-0.8, -0.2, 0.4), Vector3.DOWN, &"flat")


## A glove is a glove. He looks at his empty fingers first, and only then where it went.
func _slips(t: float) -> void:
	watch.visible = true
	_hold_watch(rig.chest_at * _v(-0.03, 0.15, 0.25), 1.0)
	arms.reach(near, rig.chest_at * _v(0.05, 0.17 + 0.03 * span(t, 0.0, 0.3), 0.28), _v(-0.6, -0.3, 0.5), _v(-0.4, -0.6, -0.4), &"pinch" if t < 0.16 else &"open")
	if t < 0.16:
		key.taken = 1.0
		key.carry(_key_held())
		key.rest = _key_held()
	has_key = false
	face.lift = 0.8 * span(t, 0.1, 0.4) * (1.0 - span(t, 1.0, 1.6))
	face.smile *= 1.0 - 0.5 * span(t, 0.2, 0.8)
	face.blinks = false
	_neck = 5.0
	_share = 0.8


## One knee, then the hands, then his cheek almost on the boards. In the end there is only an eye, and a crack.
func _kneels_down(t: float) -> void:
	watch.visible = t < 0.8
	if t < 0.8:
		_hold_watch(rig.chest_at * _v(-0.03, 0.15, 0.25), 1.0 - span(t, 0.0, 0.7))
	_down = true
	_was_low = true
	_low = span(t, 0.9, 2.2)
	var eye := span(t, 2.9, 4.0)
	_share = 0.75 * (1.0 - _low)
	_neck = 3.0
	_nod = Vector3(lerpf(0.35, 1.2, eye), 0.0, _v(1.05 * (1.0 - eye) + 0.12 * eye, 0, 0).x) * _low
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		arms.reach(i, Vector3(side * 0.2, 0.024, 0.38 + 0.05 * i), Vector3(-side * 0.25, 0.0, 1.0), Vector3.DOWN, &"flat")
	face.blinks = false
	face.open = 1.0 + 0.2 * eye
	face.smile *= 1.0 - _low
	still = move_toward(still, _low, 0.05)


## There it lies. How very convenient.
func _finds(t: float) -> void:
	var up := span(t, 1.2, 2.4)
	_down = t < 1.5
	_low = 1.0 - span(t, 0.0, 0.8) if _was_low else 0.0
	_share = 0.6
	var there := local(&"key")
	if t < 1.25:
		arms.reach(near, there + Vector3(0, 0.045, -0.03), _v(-0.1, -0.8, 0.5), _v(-0.5, -0.3, -0.6), &"pinch" if t > 0.8 else &"claw")
	else:
		arms.reach(near, rig.chest_at * _v(0.06, 0.2, 0.28), _v(-0.4, 0.55, 0.4), _v(-0.5, 0.2, -0.6), &"pinch")
	if t < 1.1:
		arms.reach(_far(), _v(-0.2, 0.024, 0.38), _v(0.25, 0, 1.0), Vector3.DOWN, &"flat")
	elif t < 2.2: # and up, by the knee
		arms.reach(_far(), _v(-0.1, 0.42, 0.2), _v(0.1, -0.5, 1.0), Vector3.DOWN, &"cup")
	if t > 0.9:
		has_key = true
	if has_key:
		key.visible = true
		key.carry(_key_held())
	face.smile = lerpf(0.1, 0.85, span(t, 0.7, 1.3))
	face.lift = 0.6 * span(t, 0.2, 0.8)
	_nod = Vector3(0.2 * BodyRig.swell(t - 2.3, 0.8, 0.3, 0.4), 0, 0.05 * up) # one small nod, to nobody


## On the way to the window.
func _pulls_on(t: float) -> void:
	var second := t > 1.0
	var worn := _far() if not second else near
	var side := -1.0 if worn == 0 else 1.0
	var s := fmod(t, 1.0)
	if t < 2.0:
		arms.reach(worn, Vector3(side * 0.05, 0.12, 0.26), Vector3(-side * 0.5, 0.75, 0.3), Vector3(0, 0, -1), &"open", &"chest")
		arms.reach(1 - worn, Vector3(side * 0.045, 0.17 - 0.09 * span(s, 0.3, 0.9), 0.275), Vector3(side * 0.7, -0.5, 0), Vector3(0, 0, -1), &"grip", &"chest")
	if s > 0.4:
		hands[worn].gloved = true
		hands[worn].slip.fill(0.0)
	if second and s > 0.4:
		gloves_along = false
		gloves_on = true


func _kneels() -> PackedVector3Array:
	var p := super()
	var q := p.duplicate()
	q[BodyRig.PELVIS] = Vector3(0, 0.27, -0.1)
	q[BodyRig.PELVIS_TURN] = Vector3(1.05, 0, 0)
	q[BodyRig.CHEST_TURN] = Vector3(0.78, 0, 0)
	q[BodyRig.FOOT_L] = Vector3(-0.09, ANKLE, -0.36)
	q[BodyRig.FOOT_R] = Vector3(0.09, ANKLE, -0.4)
	q[BodyRig.TOES] = Vector3(0.9, 0.9, 0.1)
	return BodyRig.mix(p, q, _low)


## The end of him that matters, while he is down there.
func eye_at() -> Vector3:
	return rig.head_at * Vector3(0.038 if near == 1 else -0.038, 0.155, 0.12)


## One cup too many, or a cup that is still warm. He turns it round in his fingers for longer than a cup is worth.
func _looks_at_cup(t: float) -> void:
	cup.visible = true
	var there := local(&"cup")
	var up := rig.chest_at * _v(0.05, 0.22, 0.29)
	var hold := span(t, 0.7, 1.7)
	if t < 0.6:
		arms.grasp(near, there, _v(-0.35, 0, 1.0), _v(-1.0, 0, -0.35), 0.05, &"rig", &"open")
	else:
		var turn_ := span(t, 2.2, 4.4)
		arms.grasp(near, there.lerp(up, hold), _v(-0.45, 0.15 + 0.3 * turn_, 0.9), _v(-0.95, 0.35 * turn_, -0.4), 0.036)
		var b := hands[near].held(0.038)
		cup.carry(b * Transform3D(Basis(Vector3.UP, 2.4 * turn_ * (1.0 if near == 1 else -1.0)), Vector3.ZERO))
		if t > 1.6:
			arms.reach(_far(), there.lerp(up, hold) + _v(-0.058, -0.015, 0.012), _v(0.45, 0.35, 0.8), _v(1.0, 0.1, -0.2), &"pinch")
	_share = 0.9
	_nod = Vector3(0, 0, -0.16 * span(t, 2.4, 4.0) * (1.0 if near == 1 else -1.0))
	face.smile *= 1.0 - 0.75 * span(t, 2.6, 4.2)
	face.lift = 0.7 * span(t, 3.2, 4.2)
	face.blinks = t < 2.0


## Gloves and cap, in the other order.
func _dresses(t: float) -> void:
	if t < 1.5:
		arms.reach(near, local(&"gloves") + Vector3(0, 0.03, 0), _v(-0.1, -0.3, 1.0), Vector3.DOWN, &"claw")
		if t > 0.8:
			for i in 2:
				gloves[i].visible = false
				hands[i].gloved = true
				hands[i].slip.fill(0.0)
			gloves_on = true
	elif t < 3.8:
		var up := span(t, 2.2, 3.0)
		var there := local(&"cap") + _v(0.13, 0.02, 0.0)
		var on_head := rig.head_at * _v(0.118, 0.225, 0.085)
		arms.reach(near, there.lerp(on_head, up), _v(-0.8, -0.1, 0.75).lerp(_v(-0.35, 0.75, 0.3), up), Vector3.DOWN.lerp(_v(-1, -0.1, -0.1), up), &"claw")
		if t > 2.15 and not cap_on:
			cap.carry(_cap_worn().interpolate_with(cap.rest, 1.0 - up))
		if t > 3.1:
			cap_on = true
	else: # two fingers along the peak
		arms.reach(near, _v(0.05 - 0.04 * span(t, 3.9, 4.5), 0.235, 0.175), _v(-0.9, 0.2, -0.3), Vector3(0, -0.3, -0.9), &"point", &"head")
	if t > 1.6:
		book.visible = false
		book_out = false
		pen.visible = false


func _cap_worn() -> Transform3D:
	return rig.head.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, 0.245, 0.004))


## What stays with him, whatever he does.
func _keep(pose: StringName, _t: float) -> void:
	if cap_on:
		cap.carry(_cap_worn())
		cap.taken = 1.0
	if pose not in [&"winds", &"slips", &"kneels", &"shuts"]:
		watch.visible = false
	if pose not in [&"kneels", &"finds"]:
		_was_low = false
	if has_key and pose not in [&"winds", &"finds"]:
		key.visible = false
	if gloves_along:
		for i in 2:
			gloves[i].visible = true
			var h := hands[_far()].global_transform
			gloves[i].carry(Transform3D(h.basis.orthonormalized() * Basis(Vector3.BACK, PI / 2 + 0.15 * i) * Basis(Vector3.RIGHT, PI / 2), h * Vector3(0, -0.06, 0.012 * i)))
	elif gloves_on:
		for g in gloves:
			g.visible = false
	_milk.visible = _on_lip > 0.03
	_milk.scale = Vector3(maxf(_on_lip, 0.05), 1, 1)


## Where everything lies when nobody holds it.
func lay_out() -> void:
	var up := Vector3.UP * big()
	var ahead := PI / 2 # he sits at the left end, so all of it is turned to him
	cap.put(lay.cap + up * 0.03, ahead + 0.35)
	gloves[0].put(lay.gloves + up * 0.012, ahead + 1.9)
	gloves[1].put(lay.gloves + up * 0.03 + Vector3(0.02, 0, 0.02), ahead + 1.65)
	book.put(lay.book + up * 0.008, ahead)
	if pen_straight: # beside the book, along its edge, to the millimetre
		pen.rest = Transform3D(Basis(Vector3.UP, _pen_off) * Basis(Vector3.BACK, -PI / 2), lay.book + up * 0.007 + Vector3(-0.13, 0, 0.3))
	else:
		pen.rest = Transform3D(Basis(Vector3.UP, ahead + 0.9) * Basis(Vector3.RIGHT, PI / 2 - 0.02), lay.pen + up * 0.014)
	if watch.is_inside_tree() and not watch.visible:
		watch.taken = 1.0 # it comes out of a pocket, not from the table


func _after(_dt: float) -> void:
	var from := rig.chest.to_global(_v(0.02, 0.09, 0.1))
	var to := watch.global_transform * Vector3(0, 0, -0.045)
	var sag := maxf(0.0, 0.3 * big() - from.distance_to(to)) * 0.6
	for i in _chain.size():
		var a := i / float(_chain.size())
		var b := (i + 1.0) / _chain.size()
		var p := from.lerp(to, a) + Vector3.DOWN * sag * sin(a * PI)
		var q := from.lerp(to, b) + Vector3.DOWN * sag * sin(b * PI)
		_chain[i].visible = watch.visible and p.distance_to(q) > 0.0001
		if _chain[i].visible:
			var z := (q - p)
			var x := z.cross(Vector3.UP if absf(z.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
			_chain[i].global_transform = Transform3D(Basis(x * big(), z.cross(x).normalized() * big(), z), (p + q) * 0.5)
