class_name Farmer
extends FarmFigure
## You. Broad, tired, up since four, with big hands that do not know where to go: they show how things stand before the face does.

const LONG := {&"wipes": 2.6, &"wrings": 3.0, &"pumps": 5.0, &"brings": 1.6, &"pushes": 1.8, &"takes": 1.6, &"scrapes": 3.0, &"pokes": 3.0, &"speaks": 2.4, &"quiet": 2.4,
	&"glances": 1.8, &"lifts": 4.6, &"helps": 2.0, &"hoists": 2.0, &"lets": 1.6, &"holds": 3.0, &"carries": 3.0, &"bowed": 3.0, &"kettle": 1.4, &"nods": 1.4, &"table": 2.6, &"fishes": 5.0, &"frets": 4.0}
const SHIRT := Color("a9aca0")
const VEST := Color("5a5752")
const TROUSERS := Color("4a4f58")
const SKIN := Color("c89c84")
const HAIR := Color("8e8a82")
const BOOT := Color("4b3d33")

var nerves := 0.0 ## 0 to 1: how it stands.
var near := 1
var glass: FarmThing ## What he has in his hands on the way to the table. It is the officer's.
var own_glass: FarmThing ## And his own, when he took two.
var has: StringName = &"" ## glass, two, cup or nothing.
var cup: FarmThing
var poker: FarmThing
var wire: FarmThing ## With a hook in it.
var help_at := NOWHERE ## Whose hand he takes, the morning after.
var piece := Vector3.ZERO ## The edge of the board that he lifts, in the world.

var _stream: Node3D
var _flows := false
var _idle_for := 0.0
var _swallow := 0.0
var _lift := 0.0


func _measure() -> void:
	rig.hip = 0.082
	rig.thigh = 0.25
	rig.shin = 0.245
	rig.waist = 0.07
	rig.neck = 0.355
	rig.shoulder = Vector3(0.198, 0.275, 0.0)
	rig.upper_arm = 0.21
	rig.fore_arm = 0.205
	_hip = 0.546
	_cycle = 0.92
	_neck = 6.0


func _shoulder() -> float:
	return 0.268 + 0.022 * nerves


func _dress() -> void:
	part(rig.chest, func(k: MeshKit) -> void:
		var body := PackedVector2Array([Vector2(0.166, -0.07), Vector2(0.186, 0.02), Vector2(0.19, 0.13), Vector2(0.186, 0.23), Vector2(0.15, 0.305), Vector2(0.075, 0.345), Vector2(0.01, 0.35)])
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.012)), body, 16, VEST, 0.76, 0.05)
		patch(k, body, 0.76, 0.012, [[0.34, -0.06, 0.06], [0.28, -0.075, 0.075], [0.2, -0.045, 0.045], [0.11, -0.002, 0.002]], SHIRT, 0.007) # where the waistcoat stands open
		patch(k, body, 0.76, 0.012, [[0.11, 0.0, 0.004], [-0.06, 0.004, 0.009]], VEST * 0.55, 0.004)
		patch(k, body, 0.76, 0.012, [[0.3, -0.004, 0.004], [0.12, -0.003, 0.003]], SHIRT * 0.75, 0.009)
		for side: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.BACK, side * -0.5) * Basis(Vector3.RIGHT, -0.5), Vector3(side * 0.045, 0.335, 0.078)), Vector3(0.07, 0.035, 0.012), SHIRT * 1.06)
			k.box(Transform3D(Basis(Vector3.UP, side * 0.5), Vector3(side * 0.105, 0.045, 0.134)), Vector3(0.062, 0.008, 0.01), VEST * 0.7)
		for i in 3: # the fourth is somewhere in the yard
			if i != 1:
				k.ball(Transform3D(Basis.IDENTITY, Vector3(0.012, -0.03 + 0.058 * i, 0.148 + 0.006 * i)), Vector3(0.011, 0.011, 0.006), 4, 7, Color("c2b8a4")))
	part(rig.pelvis, func(k: MeshKit) -> void:
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.005)), PackedVector2Array([Vector2(0.03, -0.09), Vector2(0.15, -0.07), Vector2(0.168, 0.0), Vector2(0.16, 0.05)]), 14, TROUSERS, 0.78, 0.08)
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.005)), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.168, 0.028)]), 14, BOOT * 1.1, 0.78))
	for i in 2:
		part(rig.upper[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(0.07, 0.064, 0.068), 6, 9, SHIRT * 0.97, 0.04, i)
			k.bar(Vector3.ZERO, Vector3(0, -rig.upper_arm, 0), 0.065, 0.058, 10, SHIRT * 0.95))
		part(rig.fore[i], func(k: MeshKit) -> void: # sleeves rolled up
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.058, 5, 8, SHIRT * 0.92)
			k.bar(Vector3.ZERO, Vector3(0, -0.055, 0), 0.058, 0.056, 10, SHIRT * 0.94)
			k.bar(Vector3(0, -0.035, 0), Vector3(0, -0.075, 0), 0.063, 0.061, 10, SHIRT * 1.05, )
			k.bar(Vector3(0, -0.06, 0), Vector3(0, -rig.fore_arm, 0), 0.049, 0.032, 10, SKIN * 0.95))
		part(rig.thighs[i], func(k: MeshKit) -> void:
			k.bar(Vector3(0, 0.02, 0), Vector3(0, -rig.thigh, 0), 0.088, 0.07, 10, TROUSERS))
		part(rig.shins[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.07, 5, 9, TROUSERS * 0.96, 0.04, i)
			k.bar(Vector3.ZERO, Vector3(0, -rig.shin + 0.05, 0), 0.068, 0.062, 10, TROUSERS * 0.93)
			k.box(Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.0, 0.0, 0.062)), Vector3(0.07, 0.075, 0.018), TROUSERS * (1.3 if i == 0 else 0.98), 0.006, i)
			k.bar(Vector3(0, -rig.shin + 0.075, 0), Vector3(0, -rig.shin, 0), 0.056, 0.05, 10, BOOT))
		part(rig.feet[i], func(k: MeshKit) -> void: FarmOfficer._boot(k, BOOT, 1.25, 0.014))
	_give_hands(SKIN, Color.TRANSPARENT, {"palm": 0.078, "wide": 0.08, "thick": 0.037, "finger": 0.07, "bone": 0.0122})
	part(rig.head, func(k: MeshKit) -> void:
		k.bar(Vector3(0, -0.05, -0.005), Vector3(0, 0.05, 0.002), 0.064, 0.062, 10, SKIN * 0.9)
		var mid := Vector3(0, 0.145, 0.01)
		Folk.head(k, mid, Vector3(0.122, 0.138, 0.124), 0.94, 0.07, SKIN, HAIR, 0.72, 1.5, 0.045)
		for side: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.4), mid + Vector3(side * 0.123, -0.014, 0.0)), Vector3(0.015, 0.033, 0.022), 5, 8, SKIN * 0.94)
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.6), mid + Vector3(side * 0.07, -0.036, 0.088)), Vector3(0.026, 0.018, 0.014), 5, 8, SKIN.lerp(Color("bb7a68"), 0.35)) # wind and weather
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.45), mid + Vector3(side * 0.045, -0.02, 0.11)), Vector3(0.021, 0.008, 0.008), 4, 7, SKIN * 0.84) # he has not slept
			for n in 3: # hair over the ears
				k.ball(Transform3D(Basis(Vector3.BACK, side * 0.3), mid + Vector3(side * (0.11 + 0.004 * n), 0.045 - 0.032 * n, -0.03 - 0.018 * n)), Vector3(0.026, 0.03, 0.036), 5, 7, HAIR * (0.92 + 0.07 * n), 0.12, n)
		k.ball(Transform3D(Basis.IDENTITY, mid + Vector3(0, -0.024, 0.125)), Vector3(0.022, 0.024, 0.023), 6, 9, SKIN * 1.02)
		k.bar(mid + Vector3(0, 0.02, 0.112), mid + Vector3(0, -0.02, 0.128), 0.012, 0.016, 7, SKIN * 1.02)
		for side: float in [-1.0, 1.0]: # a moustache nobody trims any more
			for n in 3:
				Folk.lock(k, mid + Vector3(side * (0.004 + 0.012 * n), -0.048, 0.128 - 0.004 * n), mid + Vector3(side * (0.026 + 0.016 * n), -0.072 - 0.004 * n, 0.12 - 0.01 * n), 0.0125, HAIR * (0.95 + 0.07 * n))
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.2), mid + Vector3(0, -0.075, 0.012)), PackedVector2Array([Vector2(0.105, 0.0), Vector2(0.095, -0.03), Vector2(0.07, -0.052)]), 14, SKIN.lerp(HAIR, 0.42), 1.04, 0.1)) # stubble
	face = FarmFace.make(rig.head, part, eye_part, Vector3(0, 0.155, 0.13), {"skin": SKIN, "iris": Color("5d5348"), "brow": HAIR * 0.82, "lips": Color("8a5b50"),
		"apart": 0.045, "size": 0.0165, "bend": 3.4, "mouth": -0.074, "wide": 0.056, "brow_thick": 1.35})
	own_glass = own(FarmThing.glass(part))
	wire = own(FarmThing.make(part, func(k: MeshKit) -> void: # held at 0, bent with two fingers, so not straight
		var last := Vector3(0, -0.05, 0)
		for p: Vector3 in [Vector3(0.004, 0.2, 0.0), Vector3(-0.004, 0.46, 0.0), Vector3(0, 0.7, 0), Vector3(0.012, 0.715, 0), Vector3(0.016, 0.7, 0)]:
			k.bar(last, p, 0.003, 0.003, 5, Color("7d8187"))
			last = p))
	poker = own(FarmThing.make(part, func(k: MeshKit) -> void: # held at 0, the hook is far away
		k.bar(Vector3(0, -0.09, 0), Vector3(0, 0.36, 0), 0.007, 0.006, 6, Color("3c4047"))
		k.bar(Vector3(0, 0.35, 0), Vector3(0.03, 0.375, 0), 0.006, 0.004, 5, Color("3c4047"))
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.095, 0)), Vector3.ONE * 0.012, 5, 7, Color("8c8778"))))
	_stream = part(self, func(k: MeshKit) -> void: k.bar(Vector3.ZERO, Vector3(0, -1, 0), 0.006, 0.0042, 7, Color("f3f1e6")))
	_stream.top_level = true
	_stream.visible = false


func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x if near == 1 else -x, y, z)


func _play(pose: StringName, t: float, dt: float) -> void:
	face.smile = -0.15
	face.worry = 0.35 + 0.5 * nerves
	face.brow = 0.1 * nerves
	face.open = 0.82 + 0.3 * nerves
	face.press = 0.25 + 0.4 * nerves
	face.gape = 0.0
	face.squeeze = 0.0
	face.lift = 0.0
	_lean = Vector3(0.09 + 0.03 * nerves, 0, 0)
	_nod = Vector3(0.05, 0, 0)
	_legs = Vector2(0.018, 0.0)
	_share = 0.7
	_neck = 6.0
	_lift = 0.0
	arms.shake = nerves * nerves * 0.9
	still = 0.0
	# every so often he swallows, more often when it matters
	_swallow += dt * (0.12 + 0.3 * nerves)
	var gulp := BodyRig.swell(fmod(_swallow, 1.0) * 4.0, 0.7, 0.25, 0.3)
	_nod.x -= 0.05 * gulp
	face.press = maxf(face.press, gulp)
	_flows = false
	match pose:
		&"wipes": _wipes(t)
		&"wrings": _wrings(t)
		&"pumps": _pumps(t, dt)
		&"brings": _brings()
		&"pushes": _pushes(t)
		&"takes": # down from the hook, with two fingers, as if it might ring
			arms.reach(near, local(&"cups") + Vector3(0, 0.0, -0.05), _v(-0.1, 0.35, 1.0), _v(-0.5, -0.8, 0), &"pinch" if t > 0.7 else &"open")
			_share = 0.8
		&"scrapes": # half out of the chair, and down again, all of it on the floor
			var w := BodyRig.swell(t, 3.0, 0.2, 0.3)
			var shove := maxf(0.0, sin(t * 6.4)) * w
			_lift = 0.05 * w
			_lean = Vector3(0.16 + 0.12 * shove, 0, 0)
			for i in 2:
				arms.reach(i, Vector3(-0.16 if i == 0 else 0.16, 0.725, 0.27), Vector3(0, 0.0, 1.0), Vector3.DOWN, &"claw")
			face.worry = 0.2
			face.open = 1.25 * w + 0.8 * (1.0 - w)
		&"pokes": # the fire is quite all right as it is
			var stab := maxf(0.0, sin(t * 7.5)) * BodyRig.swell(t, 3.0, 0.15, 0.2)
			_lean = Vector3(0.3, 0, 0)
			_share = 0.4
			poker.visible = true
			arms.reach(near, _v(0.09, _hip + 0.06, 0.24 + 0.07 * stab), _v(-0.35, -0.3, 0.9), _v(-0.9, -0.2, -0.3), &"fist")
			var grip_ := hands[near].held(0.008)
			var way := (rig.global_basis * _v(-0.12, -0.42, 0.9)).normalized()
			var x := way.cross(rig.global_basis.x).normalized()
			poker.carry(Transform3D(Basis(x, way, x.cross(way)), grip_.origin))
			face.open = 1.2
		&"speaks":
			var w := BodyRig.swell(t, 2.0, 0.35, 0.6)
			face.gape = 0.35 * maxf(0.0, sin(t * 11.0) * sin(t * 3.7 + 0.8)) * (1.0 - span(t, 1.4, 1.8))
			_idles(t)
			if w > 0.15: # one hand says it with him, and comes back at once
				arms.reach(near, rig.chest_at * _v(0.17, 0.02, 0.24), _v(0.15, -0.1, 1.0), Vector3.UP + _v(-0.5, 0, 0), &"cup")
			_nod.x += 0.06 * sin(t * 5.0) * w
		&"quiet": # it is a long time to say nothing in
			_idles(1.0)
			_nod.x += 0.16 * span(t, 0.3, 1.2)
			_share = 0.5
			face.press = 0.8
		&"glances": # at the floor, and away from it as fast as he can
			_idles(1.0)
			_neck = 11.0
			face.open = 1.3
		&"nods":
			_idles(1.0)
			_nod.x += 0.14 * maxf(0.0, sin(t * 7.0)) * (1.0 - span(t, 1.0, 1.4))
		&"kettle":
			var there := local(&"kettle")
			_lean.x += 0.2
			_elbows = Vector3(0, -2.5, 0)
			arms.reach(near, there + Vector3(0, 0.03, 0), _v(-0.2, -0.2, 1.0), Vector3.DOWN, &"grip")
		&"lifts", &"helps", &"hoists": _kneeling(pose, t)
		&"lets": _lets(t)
		&"holds": # as if it could still be kept where it is
			_at_table()
			face.worry = 0.9
			face.press = 0.9
			_share = 0.45
			_nod.x += 0.1 * span(t, 0.6, 1.8)
			_lean.x += 0.05
			for i in 2:
				arms.reach(i, Vector3(-0.13 if i == 0 else 0.13, 0.728, 0.36), Vector3(0.1 if i == 0 else -0.1, 0, 1.0), Vector3.DOWN, &"flat")
			arms.shake = 0.6
		&"carries": _carries(t)
		&"bowed": # it is done, and he did half of it
			face.squeeze = 0.8 * span(t, 0.3, 1.2)
			face.worry = 1.0
			_nod.x += 0.4 * span(t, 0.2, 1.6)
			_lean.x += 0.12 * span(t, 0.2, 1.6)
			_share = 0.2
			arms.shake = 0.5
		&"fishes": _fishes(t)
		&"sits": _at_table()
		&"frets": # one of the two has to move
			_at_table()
			arms.shake = 0.5 + 0.6 * nerves
			arms.reach(0, Vector3(-0.02, 0.745, 0.33 + 0.012 * sin(t * 5.0)), Vector3(0.75, 0.0, 0.7), Vector3(0.2, -1.0, 0), &"cup")
			arms.reach(1, Vector3(0.035 + 0.03 * sin(t * 3.7), 0.775, 0.345), Vector3(-0.8, -0.1, 0.5), Vector3(-0.1, -1.0, 0), &"grip")
			_nod += Vector3(0.05 * sin(t * 1.9), 0.09 * sin(t * 1.3), 0.0)
			_lean.x += 0.05 * sin(t * 1.1)
			_swallow += dt * 0.5
		_: _idles(t)
	_stream.visible = _flows
	if pose != &"pokes":
		poker.visible = false
	if pose != &"fishes":
		wire.visible = false


func _idles(_t: float) -> void:
	if _sit > 0.5:
		_at_table()
		return
	if _gait > 0.6:
		return
	# nothing to hold: down the seams, a thumb over the fingers, then the trousers again
	_idle_for += 0.016
	var c := fmod(_time + 1.0, lerpf(9.0, 4.6, nerves))
	if c < 2.4:
		_wipes(c)
		return
	for i in 2:
		hands[i].tap[0] = 0.2 * sin(_time * 5.0 + i)
		hands[i].tap[4] = 0.35 * sin(_time * 3.3 + i * 2.0)
		hands[i].tap[2] = 0.12 * sin(_time * 4.1 + i)


func _wipes(t: float) -> void:
	var w := BodyRig.swell(t, 2.4, 0.3, 0.4)
	if w < 0.05:
		return
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var down := 0.5 - 0.5 * cos(t * 5.2 + i * 0.4)
		arms.reach(i, Vector3(side * 0.165, _hip - 0.02 - 0.13 * down, 0.055), Vector3(-side * 0.1, -1.0, 0.18), Vector3(-side, 0, -0.35), &"flat")
	_nod.x += 0.08 * w


func _wrings(t: float) -> void:
	var a := t * 3.4
	arms.reach(0, rig.chest_at * Vector3(-0.03, -0.02 + 0.012 * sin(a), 0.225), Vector3(0.8, 0.12, 0.35), Vector3(0.3, 0.1, -1.0), &"cup")
	arms.reach(1, rig.chest_at * Vector3(0.03 + 0.03 * sin(a), 0.0 + 0.02 * cos(a), 0.262), Vector3(-0.85, -0.1 + 0.2 * sin(a), 0.1), Vector3(-0.25, -0.1, -1.0), &"grip")
	_nod.x += 0.05


## Far too carefully. A man who does it like that is thinking about something else. He has his back to him all the while, and it shows
## in the shoulders.
func _pumps(t: float, dt: float) -> void:
	var stroke := sin(t * 3.0)
	var spout := local(&"spout")
	var under := spout + Vector3(0, -0.088, 0)
	_lean.x += 0.12
	_elbows = Vector3(0, -2.5, 0)
	_share = 0.85
	face.press = 0.9
	face.worry = 0.6
	arms.reach(1 - near, local(&"pump") + Vector3(0, 0.025 + 0.05 * stroke, 0), Vector3(0, -0.1, 1.0), Vector3.DOWN, &"fist")
	arms.grasp(near, under, _v(-0.45, 0.0, 0.9), _v(-0.9, 0, -0.45), 0.034)
	if glass:
		if not glass.visible:
			glass.visible = true
			glass.level = 0.0
			glass.taken = 1.0
		glass.carry(hands[near].held(0.034))
		if t > 0.7 and stroke * cos(t * 3.0) <= 0.05 and glass.level < 0.93:
			_flows = true
			glass.level = minf(0.93, glass.level + dt * 0.42)
	var top: Vector3 = lay.get(&"spout", rig.to_global(spout))
	var long := 0.145 * big()
	_stream.global_transform = Transform3D(Basis.from_scale(Vector3(big(), long, big())), top)


## Both hands round it, and his eyes on the rim. He walks as if the glass were asleep.
func _brings() -> void:
	var at := rig.chest_at * Vector3(0, 0.03, 0.27)
	if has == &"two":
		at.x += 0.075 * (1.0 if near == 1 else -1.0)
	var thing := cup if has == &"cup" else glass
	arms.grasp(near, at, _v(-0.5, 0.0, 0.85), _v(-0.85, 0, -0.5), 0.034)
	if has == &"two":
		arms.grasp(1 - near, at + _v(-0.15, 0, 0), _v(0.5, 0.0, 0.85), _v(0.85, 0, -0.5), 0.034)
		own_glass.visible = true
		own_glass.carry(hands[1 - near].held(0.034))
	else:
		arms.reach(1 - near, at + _v(-0.012, -0.07, 0.0), _v(0.8, 0.0, 0.55), Vector3.UP, &"cup")
	if thing:
		thing.visible = true
		thing.carry(hands[near].held(0.034))
	_nod.x += 0.1
	_share = 0.6


## Over the table to the other side, further than was asked.
func _pushes(t: float) -> void:
	_at_table()
	var w := BodyRig.swell(t, 1.8, 0.35, 0.5)
	_lean.x += 0.3 * w
	arms.reach(near, local(&"rest") + Vector3(0, 0.06, 0.13 * w), _v(-0.3, 0.1, 1.0), _v(-0.9, 0, -0.3), &"cup")


func _at_table() -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var rub := 0.012 * sin(_time * 4.0 + i)
		arms.reach(i, Vector3(side * (0.035 + rub), 0.735, 0.33 + 0.02 * i), Vector3(-side * 0.75, 0.0, 0.7), Vector3(-side * 0.4, -1.0, 0), &"cup")
	_lean.x += 0.12
	if absf(_yaw) < 0.8: # sideways on the chair: on his knees then
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			arms.reach(i, Vector3(side * 0.12, seat + 0.125, 0.2 + 0.01 * sin(_time * 4.0 + i)), Vector3(-side * 0.2, -0.2, 1.0), Vector3.DOWN, &"cup")


## Beside the hole, the morning after: up with the board, and then a hand for whoever comes out.
func _kneeling(pose: StringName, t: float) -> void:
	_down = true
	face.worry = 0.55
	face.press = 0.2
	_share = 0.8
	if pose == &"lifts":
		var at := rig.to_local(piece)
		at = Vector3(clampf(at.x, -0.3, 0.3), clampf(at.y, 0.02, 0.6), clampf(at.z, 0.2, 0.5))
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			arms.reach(i, at + Vector3(side * 0.15, 0.0, 0.0), Vector3(0, -0.4, 0.9), Vector3(0, -1.0, -0.2), &"claw")
		face.press = 0.6
		return
	face.smile = 0.25
	if not help_at.is_finite():
		return
	var to := rig.to_local(help_at)
	if pose == &"hoists": # under the arms, as one lifts a child out of a cart
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			arms.reach(i, to + Vector3(side * 0.12, 0, -0.02), Vector3(-side * 0.25, 0.1, 1.0), Vector3(-side, 0, 0), &"cup")
		_lean.x += 0.15
	else:
		arms.reach(near, to, _v(-0.2, -0.2, 1.0), Vector3(0, -0.8, 0.2), &"grip")
		arms.reach(1 - near, _v(-0.16, 0.024, 0.34), _v(0.2, 0, 1.0), Vector3.DOWN, &"flat")


## After you. In his own kitchen.
func _lets(t: float) -> void:
	if _sit > 0.5: # only the knees, then, and the elbows
		_at_table()
		_lean = Vector3(-0.04, 0, 0)
		_share = 0.85
		return
	var w := span(t, 0.0, 0.7)
	_nod.x += 0.14 * w
	_lean.x += 0.08 * w
	_share = 0.85
	if _gait < 0.6:
		arms.reach(near, _v(0.23, _hip + 0.13, 0.16), _v(0.75, -0.25, 0.6), Vector3.UP + _v(-0.3, 0, 0.2), &"open")
		arms.reach(1 - near, rig.chest_at * _v(-0.05, -0.04, 0.2), _v(0.9, 0.1, 0.2), Vector3(0, 0, -1), &"cup")


## On his knees over the crack, with a pair of boots beside him that are not his.
func _fishes(t: float) -> void:
	_down = true
	face.worry = 0.7
	face.press = 0.8
	_share = 0.85
	var hook: Vector3 = lay.get(&"hook", rig.to_global(Vector3(0, -0.5, 0.4)))
	var seeks := 1.0 - span(t, 1.8, 2.5) # round the key first, and then through the ring
	hook += Vector3(0.09 * sin(t * 4.1), 0.05 + 0.05 * sin(t * 6.3), 0.05 * sin(t * 2.9)) * seeks
	var hand := rig.to_local(hook + Vector3(0, 0.69 * big(), 0))
	hand = Vector3(hand.x, minf(hand.y, 0.46), lerpf(hand.z, 0.34, 0.5)) # it slides through his fingers
	arms.reach(near, hand, _v(-0.35, -0.75, 0.5), _v(-0.8, 0.0, -0.4), &"pinch")
	arms.reach(1 - near, _v(-0.2, 0.024, 0.4), _v(0.2, 0, 1.0), Vector3.DOWN, &"flat")
	wire.visible = t > 0.4
	var from := hands[near].pinched().origin
	var way := (hook - from).normalized()
	var x := way.cross(Vector3.BACK).normalized()
	wire.carry(Transform3D(Basis(x, way, x.cross(way)), hook - way * 0.7 * big()))


## Both hands under the edge. There is nothing else he can do any more.
func _carries(t: float) -> void:
	_lean = Vector3(0.36, 0, 0)
	_nod.x += 0.25
	face.squeeze = 0.35
	face.worry = 1.0
	face.press = 0.9
	_share = 0.3
	var edge := local(&"end")
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		arms.reach(i, Vector3(side * 0.2, edge.y, edge.z + 0.04), Vector3(0, 0.05, 1.0), Vector3.UP, &"grip" if t > 0.6 else &"open")


func _sits() -> PackedVector3Array:
	var p := super()
	p[BodyRig.PELVIS].y += _lift
	p[BodyRig.FOOT_L].x -= 0.03
	p[BodyRig.FOOT_R].x += 0.03
	if pose_now == &"lets": # his feet under his own chair
		p[BodyRig.FOOT_L].z -= 0.16
		p[BodyRig.FOOT_R].z -= 0.2
	return p

