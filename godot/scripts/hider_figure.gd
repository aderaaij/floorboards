class_name HiderFigure
extends Node3D
## The player: small, in a coat that is too big and a scarf somebody knitted. They sit with their knees up, listen, and look
## at whatever there is to be afraid of. A soft cool rim keeps them readable in the dark.

const COAT := Color("86b4c9")
const COAT_DARK := Color("4c7488")
const FACE := Color("e4ecea")
const HAIR := Color("263344")
const SCARF := Color("c78e98")
const SCARF_PALE := Color("e8dcd6")
const BOOT := Color("4d4742")
const STRAW := Color("cbbd8c")
const EARTH := Color("6b5a5a")
const WINE := Color("8a3f52")
const NOWHERE := Vector3(INF, INF, INF)

var materials: Array[ShaderMaterial] = []
var lying := false
var afloat := false ## Up to the chest in wine.
var watch_for := NOWHERE ## Something in the world that they look at.
var safe := false ## He has gone.
var carrying := false ## Both arms are full.

var _rig: BodyRig
var _face: Face
var _light: OmniLight3D
var _xray: ShaderMaterial
var _mat: ShaderMaterial
var _head_mat: ShaderMaterial ## The head is lit as one round thing, or every lock throws a stain over a cheek.
var _tail: Array[Node3D] = [] ## Of the scarf.
var _tail_at := Vector3.ZERO
var _rig_swing := Vector3.ZERO
var _tail_speed := Vector3.ZERO
var _dirt: Array[Node3D] = [] ## What the work leaves on them, more with every job.
var _props: Dictionary[String, Node3D] = {}
var _place := "well"
var _keeps := "letter"

var _time := 0.0
var _real := 0.0
var _fear := 0.0
var _hush := 0.0
var _turn := 0.35
var _yaw := 0.0
var _head := Vector2.ZERO
var _spot := Vector3.ZERO
var _hop := 1.0
var _from := Vector3.ZERO
var _lie := 0.0
var _kneel := 0.0
var _float := 0.0
var _state := ""
var _state_for := 0.0
var _safe_for := 0.0

var _loose := Loose.new()
var _press := 0.0 ## Squashed below 0, stretched above it. A spring.
var _press_speed := 0.0
var _head_size := 1.0
var _acts := HiderActs.new()
var _doing := ""
var _for := 0.0
var _next_in := 2.0
var _way := 0
var _worked := 0
var _then: Array[String] = []
var _work_at := Vector3(1, 0, 0)


func _ready() -> void:
	_xray = ShaderMaterial.new()
	_xray.shader = preload("res://shaders/xray.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/matte.gdshader")
	_mat.set_shader_parameter("mask_mode", 2)
	materials.append(_mat)
	_head_mat = _mat.duplicate()
	materials.append(_head_mat)
	_rig = BodyRig.new()
	_rig.hip = 0.07
	_rig.thigh = 0.245
	_rig.shin = 0.225
	_rig.waist = 0.05
	_rig.neck = 0.285
	_rig.shoulder = Vector3(0.115, 0.215, 0.0)
	_rig.upper_arm = 0.165
	_rig.fore_arm = 0.165
	_rig.give = 1.2
	add_child(_rig)
	_rig.build()
	_build()
	_light = OmniLight3D.new()
	_light.light_color = Color("8fc4e8")
	_light.omni_range = 2.1
	_light.light_energy = 0.55
	_light.position = Vector3(0, 0.62, 0.55)
	add_child(_light)


func _part(parent: Node3D, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = _head_mat if parent == _rig.head or _rig.head.is_ancestor_of(parent) else _mat
	parent.add_child(m)
	return m


func _build() -> void:
	_part(_rig.pelvis, func(k: MeshKit) -> void:
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3.ZERO), PackedVector2Array([Vector2(0.02, -0.095), Vector2(0.15, -0.09), Vector2(0.178, -0.03), Vector2(0.155, 0.075)]), 12, COAT * 0.9, 0.92, 0.12))
	_part(_rig.chest, func(k: MeshKit) -> void:
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.155, -0.03), Vector2(0.158, 0.05), Vector2(0.148, 0.14), Vector2(0.125, 0.225), Vector2(0.07, 0.275), Vector2(0.01, 0.28)]), 12, COAT, 0.84, 0.12)
		for i in 2: # buttons that do not match
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0.006, 0.05 + 0.085 * i, 0.132 - 0.008 * i)), Vector3(0.015, 0.015, 0.008), 4, 6, [Color("e9e4d6"), Color("5b7f90")][i])
		k.box(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.078, 0.035, 0.112)), Vector3(0.07, 0.05, 0.02), COAT * 0.82)) # a pocket
	_part(_rig.chest, func(k: MeshKit) -> void: # round the neck, twice
		for i in 3:
			k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.BACK, 0.09 * (1 - i)), Vector3(0, 0.232 + 0.026 * i, 0.012)),
				PackedVector2Array([Vector2(0.07, -0.004), Vector2(0.108 - 0.006 * i, 0.004), Vector2(0.11 - 0.006 * i, 0.022), Vector2(0.08, 0.034)]), 12, SCARF if i != 1 else SCARF_PALE, 0.95, 0.14))
	var from: Node3D = _rig.chest
	for i in 3: # and the end of it, that never stays where it is put
		var joint := Node3D.new()
		from.add_child(joint)
		joint.position = Vector3(0.062, 0.24, 0.098) if i == 0 else Vector3(0, -0.066, 0)
		_part(joint, func(k: MeshKit) -> void:
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.034, 0)), Vector3(0.062, 0.072, 0.02), SCARF if i != 1 else SCARF_PALE, 0.005, i)
			if i == 2:
				for n in 4:
					k.bar(Vector3(-0.024 + 0.016 * n, -0.066, 0), Vector3(-0.026 + 0.0175 * n, -0.094, 0.002), 0.006, 0.004, 4, SCARF * 0.9))
		_tail.append(joint)
		from = joint
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_part(_rig.upper[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(0.056, 0.052, 0.056), 5, 8, COAT * 0.96, 0.04, i)
			k.bar(Vector3.ZERO, Vector3(0, -_rig.upper_arm, 0), 0.052, 0.049, 8, COAT * 0.95))
		_part(_rig.fore[i], func(k: MeshKit) -> void: # sleeves over half the hand
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.049, 4, 7, COAT * 0.93)
			k.bar(Vector3.ZERO, Vector3(0, -_rig.fore_arm + 0.035, 0), 0.047, 0.051, 8, COAT)
			k.bar(Vector3(0, -_rig.fore_arm + 0.045, 0), Vector3(0, -_rig.fore_arm + 0.012, 0), 0.057, 0.054, 8, COAT * 0.8))
		_part(_rig.hands[i], func(k: MeshKit) -> void:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0)), Vector3(0.034, 0.042, 0.028), 5, 7, FACE * 0.95, 0.03, 2)
			k.bar(Vector3(-side * 0.015, 0.0, 0.015), Vector3(-side * 0.03, -0.028, 0.034), 0.013, 0.01, 5, FACE * 0.92))
		_part(_rig.thighs[i], func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(0, -_rig.thigh, 0), 0.078, 0.062, 8, COAT_DARK))
		_part(_rig.shins[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.063, 5, 8, COAT_DARK, 0.03, 3)
			k.bar(Vector3.ZERO, Vector3(0, -_rig.shin + 0.03, 0), 0.06, 0.054, 8, COAT_DARK * 0.93)
			if i == 1: # mended
				k.box(Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0, -0.02, 0.054)), Vector3(0.062, 0.06, 0.022), COAT * 0.72))
		_part(_rig.feet[i], func(k: MeshKit) -> void:
			k.bar(Vector3(0, 0.05, 0), Vector3(0, -0.01, 0), 0.057, 0.054, 8, SCARF_PALE * 0.82) # a sock
			k.bar(Vector3(0, 0.015, 0), Vector3(0, -0.03, 0), 0.055, 0.056, 8, BOOT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.018, 0.065)), Vector3(0.05, 0.036, 0.07), 5, 8, BOOT)
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.044, 0.035)), Vector3(0.094, 0.014, 0.18), BOOT * 0.7))
	_part(_rig.head, func(k: MeshKit) -> void:
		var mid := Vector3(0, 0.142, 0.012)
		k.bar(Vector3(0, -0.04, -0.005), Vector3(0, 0.05, 0.0), 0.05, 0.055, 8, FACE * 0.85)
		Folk.head(k, mid, Vector3(0.152, 0.152, 0.146), 0.8, 0.04, FACE, HAIR, 0.5, 1.5, 0.1)
		for side: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.4), mid + Vector3(side * 0.153, -0.022, 0.012)), Vector3(0.018, 0.034, 0.025), 4, 7, FACE * 0.93)
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.55), mid + Vector3(side * 0.085, -0.052, 0.112)), Vector3(0.026, 0.016, 0.008), 4, 7, Color("e6c6c2")) # cold cheeks
		k.ball(Transform3D(Basis.IDENTITY, mid + Vector3(0, -0.028, 0.147)), Vector3(0.015, 0.013, 0.014), 4, 6, Color("e2c4c0"))
		# hair that was cut in a kitchen
		for n: Array in [[Vector3(-0.09, 0.105, 0.09), Vector3(-0.125, 0.035, 0.142), 0.036], [Vector3(-0.03, 0.125, 0.1), Vector3(-0.062, 0.05, 0.168), 0.04],
				[Vector3(0.04, 0.125, 0.1), Vector3(0.012, 0.062, 0.172), 0.036], [Vector3(0.1, 0.1, 0.085), Vector3(0.092, 0.04, 0.15), 0.036],
				[Vector3(0.0, 0.15, -0.02), Vector3(0.055, 0.215, -0.05), 0.03], [Vector3(-0.06, 0.14, -0.03), Vector3(-0.1, 0.195, -0.075), 0.026],
				[Vector3(-0.145, 0.03, -0.01), Vector3(-0.165, -0.065, 0.02), 0.03], [Vector3(0.145, 0.03, -0.01), Vector3(0.165, -0.06, 0.02), 0.03],
				[Vector3(0.05, -0.05, -0.135), Vector3(0.075, -0.125, -0.14), 0.036], [Vector3(-0.05, -0.05, -0.135), Vector3(-0.06, -0.13, -0.145), 0.036]]:
			Folk.lock(k, mid + n[0], mid + n[1], n[2], HAIR * (1.0 + 0.25 * MeshKit.rnd(int(n[2] * 1000.0), int((n[0] as Vector3).x * 100.0)))))
	_face = Face.make(_rig.head, _part, Vector3(0, 0.137, 0.158), 0.056, 0.021, 3.0, Color("131b24"), HAIR, Color("4a3238"), true)
	_props.letter = _part(_rig, func(k: MeshKit) -> void:
		for i in 3:
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.3 * (i - 1)), Vector3(0, 0.05 - 0.045 * i, 0.008 * absf(i - 1))), Vector3(0.115, 0.046, 0.005), Color("f0ead8") * (1.0 - 0.06 * (i % 2)))
		for i in 6:
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.3 * (i / 2 - 1)), Vector3(-0.006, 0.06 - 0.0225 * i, 0.007 + 0.008 * absf(i / 2 - 1))), Vector3(0.07 + 0.02 * (i % 2), 0.005, 0.003), Color("71808d")))
	_props.harmonica = _part(_rig, func(k: MeshKit) -> void:
		k.box(Transform3D.IDENTITY, Vector3(0.115, 0.034, 0.03), Color("c2ccd2"))
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.016)), Vector3(0.105, 0.014, 0.006), Color("33403f")))
	_props.apple = _part(_rig, func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(0.043, 0.039, 0.043), 6, 8, Color("93a86a"), 0.05, 3)
		k.bar(Vector3(0, 0.03, 0), Vector3(0.008, 0.058, 0), 0.005, 0.004, 4, BOOT))
	_props.toy = _part(_rig, func(k: MeshKit) -> void: # carved with a kitchen knife, and it knows its big brother
		var wood := Color("a08a6b")
		k.bar(Vector3(-0.035, 0.0, 0), Vector3(0.035, 0.0, 0), 0.02, 0.022, 7, wood)
		k.bar(Vector3(0.03, 0.005, 0), Vector3(0.052, 0.05, 0), 0.015, 0.012, 6, wood)
		k.bar(Vector3(0.046, 0.05, 0), Vector3(0.08, 0.036, 0), 0.013, 0.01, 6, wood * 1.08)
		k.bar(Vector3(-0.034, 0.006, 0), Vector3(-0.056, -0.022, 0), 0.006, 0.004, 4, Color("4d5663"))
		for x: float in [-0.026, 0.026]:
			for z: float in [-0.011, 0.011]:
				k.bar(Vector3(x, -0.01, z), Vector3(x, -0.045, z), 0.007, 0.006, 5, wood * 0.9))
	_props.straw = _part(_rig, func(k: MeshKit) -> void: k.bar(Vector3(0, -0.02, 0), Vector3(0.02, 0.14, 0.01), 0.006, 0.004, 4, STRAW))
	for n: Node3D in _props.values():
		n.visible = false


## What the work of this place leaves on them. id: well, barrel, haystack or horse.
func belong(id: String) -> void:
	_place = id
	_keeps = {"well": "letter", "barrel": "harmonica", "horse": "toy"}.get(id, "apple")
	for n in _dirt:
		n.queue_free()
	_dirt.clear()
	match id:
		"haystack", "horse":
			for i in 5:
				_dirt.append(_part(_rig.head if i % 2 == 0 else _rig.chest, func(k: MeshKit) -> void:
					for n in 2:
						var a := MeshKit.rnd(i, n, 2) * TAU
						var root := Vector3(cos(a) * 0.09, 0.27, 0.03 + sin(a) * 0.08) if i % 2 == 0 else Vector3(cos(a) * 0.12, 0.2 + 0.03 * n, sin(a) * 0.1)
						var way := Vector3(MeshKit.rnd(i, n, 4) - 0.5, 0.25 + MeshKit.rnd(i, n, 5) * 0.4, MeshKit.rnd(i, n, 6) - 0.4)
						k.bar(root - way * 0.05, root + way * 0.13, 0.0065, 0.004, 4, STRAW * (0.85 + 0.3 * MeshKit.rnd(i, n, 8)))))
		"barrel": # wine up to the knees, and not from drinking
			for i in 2:
				_dirt.append(_part(_rig.feet[i], func(k: MeshKit) -> void:
					k.bar(Vector3(0, 0.056, 0), Vector3(0, 0.008, 0), 0.0585, 0.0585, 8, WINE)
					k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.017, 0.066)), Vector3(0.052, 0.037, 0.072), 5, 8, BOOT.lerp(WINE, 0.6))))
				_dirt.append(_part(_rig.shins[i], func(k: MeshKit) -> void:
					k.bar(Vector3(0, -0.09, 0), Vector3(0, -_rig.shin + 0.02, 0), 0.0605, 0.058, 8, COAT_DARK.lerp(WINE, 0.65))))
		_:
			for i in 5:
				_dirt.append(_part([_rig.head, _rig.shins[1], _rig.head, _rig.chest, _rig.shins[0]][i], func(k: MeshKit) -> void: _smudge(k, i)))
	_worked = 0
	_show_dirt()


static func _smudge(k: MeshKit, i: int) -> void:
	match i:
		0:
			k.ball(Transform3D(Basis(Vector3.UP, 0.62) * Basis(Vector3.BACK, 0.5), Vector3(0.094, 0.102, 0.125)), Vector3(0.036, 0.013, 0.008), 4, 7, EARTH.lerp(FACE, 0.35))
		2:
			k.ball(Transform3D(Basis(Vector3.UP, -0.3) * Basis(Vector3.BACK, -0.4), Vector3(-0.05, 0.198, 0.143)), Vector3(0.03, 0.01, 0.01), 4, 7, EARTH.lerp(FACE, 0.3))
		3:
			k.ball(Transform3D(Basis(Vector3.UP, -0.5), Vector3(-0.07, 0.09, 0.115)), Vector3(0.04, 0.05, 0.012), 4, 7, EARTH.lerp(COAT, 0.35), 0.3, 2)
		_:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0.05)), Vector3(0.045, 0.05, 0.018), 4, 7, EARTH, 0.3, i)


func _show_dirt() -> void:
	for i in _dirt.size():
		_dirt[i].visible = _worked > i or (_place == "barrel" and _worked > 0)


## They have just done a job in this direction, seen in the world. hard: something was pushed home rather than taken away.
func works(at: Vector3, hard: bool) -> void:
	_work_at = at - to_global(Vector3(0, 0.35, 0))
	_worked += 1
	_show_dirt()
	if afloat:
		return
	if _doing in ["dig", "press"]: # one long pull while the jobs follow each other
		_for = minf(_for, 0.22)
	else:
		_does("press" if hard else "dig")
	_press_speed -= 3.0
	_then.clear()
	if _worked % 3 == 0:
		var ways: Array = HiderActs.AFTER[_place]
		_then.append(ways[(_worked / 3) % ways.size()])


func _does(what: String) -> void:
	_doing = what
	_for = 0.0


func place(tile: Vector3i, at_once: bool) -> void:
	place_at(MeshKit.at(tile) + Vector3(0, -0.47, 0.02), at_once)


## Drawn larger than life, for a place that is seen from far.
func bold(by: float, head: float) -> void:
	scale = Vector3.ONE * by
	_head_size = head


## The same figure in a roomier place.
func grow(by: float) -> void:
	scale = Vector3.ONE * by
	_light.omni_range *= by


func place_at(to: Vector3, at_once: bool) -> void:
	if at_once or to.distance_to(_spot) > 30.0:
		_spot = to
		_from = to
		_hop = 1.0
		position = to
	elif to != _spot:
		_from = position
		_spot = to
		_hop = 0.0
		_doing = ""


var holding := 0.0 ## How hard they hold on to the walls, while the place they are in is on its way somewhere.
var thrown := 0.0 ## To which side it throws them, -1 to 1.


## fear 0 to 1, breath: how hard they breathe, state: "" | "seen" | "cough" | "gasp"
func act(dt: float, fear: float, breath: float, look: float, state: String, exposed: float, rim: float) -> void:
	_real += dt
	_time += dt * (1.0 + breath * 2.2)
	_fear = lerpf(_fear, fear, 1.0 - exp(-dt * 4.0))
	var was := _hop
	_hop = minf(1.0, _hop + dt * 3.4)
	# down on the haunches, off, and landing with all of their weight
	var ease := smoothstep(0.2, 0.86, _hop)
	position = _from.lerp(_spot, ease) + Vector3(0, sin(ease * PI) * 0.05, 0)
	if was < 1.0:
		_press_speed += (-9.0 if _hop < 0.2 else 3.0 if _hop < 0.55 else 0.0) * dt * 10.0
		if was < 0.86 and _hop >= 0.86:
			_press_speed -= 5.5
	for n in 4:
		_press_speed += (-_press * 420.0 - _press_speed * 15.0) * minf(dt, 0.05) / 4.0
		_press += _press_speed * minf(dt, 0.05) / 4.0
	_press = clampf(_press, -0.3, 0.3)
	_rig.scale = Vector3(1.0 - _press * 0.55, 1.0 + _press, 1.0 - _press * 0.55)
	if _hop < 0.86 and absf(_spot.x - _from.x) > 0.3: # they look where they are going
		_turn = lerp_angle(_turn, 1.5 * signf(_spot.x - _from.x), 1.0 - exp(-dt * 16.0))
	else:
		_turn = lerp_angle(_turn, look, 1.0 - exp(-dt * 5.0))
	_state_for = _state_for + dt if state == _state else 0.0
	_state = state
	_safe_for = _safe_for + dt if safe and state == "" else 0.0

	_think(dt, state)
	_acts.clear()
	if _doing != "":
		_acts.play(_doing, _for, _work_near())
	_hush = lerpf(_hush, 1.0 if _fear > 0.66 and state == "" and _safe_for == 0.0 else 0.0, 1.0 - exp(-dt * 5.0))
	if state != "":
		_acts.clear()
		_acts.found(state, _state_for, _real)
	elif _safe_for > 0.0:
		_acts.relief(_safe_for, _real, _keeps)
	elif _hush > 0.01:
		_acts.hush(_hush, _real)
	if holding > 0.01 and state == "" and _hush < 0.5:
		_acts.hold(holding * (1.0 - _hush), thrown, _real)

	var slow := 1.0 - exp(-dt * 9.0)
	_lie = lerpf(_lie, 1.0 if lying else 0.0, slow)
	_float = lerpf(_float, 1.0 if afloat else 0.0, slow)
	_kneel = _acts.kneel * (1.0 - _lie)
	var yaw := lerpf(_turn * 0.6, _turn * 0.08, _lie)
	if _kneel > 0.01:
		yaw = lerpf(yaw, clampf(_work_at.x * 1.4, -1.15, 1.15), _kneel)
	_yaw = yaw
	rotation.y = yaw

	var b := sin(_time * 1.9) * (1.0 - _hush) # nothing moves while the breath is held
	var p := _sits()
	p = BodyRig.mix(p, _kneels(), _kneel)
	p = BodyRig.mix(p, _treads(), _float)
	p = BodyRig.mix(p, _lies(), _lie)
	_rig.feet_follow = maxf(_lie, _float * 0.6)
	p[BodyRig.PELVIS].y -= _acts.sink * (1.0 - _lie)
	p[BodyRig.CHEST_TURN] += _acts.chest * (1.0 - 0.6 * _lie) + Vector3(-0.012 * b - breath * 0.05 * b, 0, 0)
	_aim_head(p, dt)
	p = _loose.follow(p, dt)
	_rig.shoulder.y = 0.215 + _acts.shrug + b * (0.003 + breath * 0.01)
	_rig.chest.scale = Vector3.ONE
	_rig.set_back(p)
	_rig.head.position.y -= _acts.shrug * 0.5 + _fear * 0.02
	_rig.head_at = _rig.chest_at * _rig.head.transform
	if carrying and _acts.kneel < 0.1:
		p[BodyRig.HAND_L] = p[BodyRig.HAND_L].lerp(Vector3(-0.15, 0.24, 0.3), 1.0 - _lie)
		p[BodyRig.HAND_R] = p[BodyRig.HAND_R].lerp(Vector3(0.15, 0.24, 0.3), 1.0 - _lie)
	p[BodyRig.HAND_L] = _hand(p[BodyRig.HAND_L], _acts.left, _acts.left_in, _acts.left_w)
	p[BodyRig.HAND_R] = _hand(p[BodyRig.HAND_R], _acts.right, _acts.right_in, _acts.right_w)
	var up := maxf(_acts.left_w if _acts.left_in == "head" else 0.0, _acts.right_w if _acts.right_in == "head" else 0.0)
	p[BodyRig.ELBOWS] = p[BodyRig.ELBOWS].lerp(Vector3(0.45, -1.0, 0.15), minf(up, 1.0)) # elbows in, or they hide the face
	_rig.set_limbs(p)
	_rig.chest.scale = Vector3(1.0 + b * (0.014 + breath * 0.02), 1.0, 1.0 + b * (0.02 + breath * 0.035))
	_rig.head.scale = Vector3.ONE * _head_size / _rig.chest.scale
	_make_face(dt)
	_hang_scarf(dt)
	_show_things()
	for m in materials:
		m.set_shader_parameter("exposed", exposed)
		m.set_shader_parameter("rim", Color(0.55, 0.8, 1.0, maxf(rim * 0.7, 0.01)))
	var middle := _rig.head.global_transform * Vector3(0, 0.142, 0.012)
	_head_mat.set_shader_parameter("head", Vector4(middle.x, middle.y, middle.z, 1.0))
	_light.light_energy = 0.16 + rim * 0.5


func _think(dt: float, state: String) -> void:
	if state != "" or _fear > 0.45 or safe:
		_doing = ""
		_then.clear()
		_next_in = 2.5
		return
	if _doing != "":
		_for += dt
		if _for >= HiderActs.LONG[_doing]:
			_doing = ""
			_next_in = randf_range(2.2, 5.0)
			if not _then.is_empty():
				_does(_then.pop_front())
		return
	_next_in -= dt
	if _next_in < 0.0 and _hop >= 1.0:
		var ways: Array = HiderActs.WAYS[_place]
		_does(ways[_way % ways.size()])
		_way += 1
		if afloat and _doing in ["feet", "shoe", "drum", "nod"]:
			_doing = "up"


func _work_near() -> Vector3:
	return (_work_at.normalized()).rotated(Vector3.UP, -_yaw)


func _hand(from: Vector3, to: Vector3, space: String, w: float) -> Vector3:
	if w <= 0.0:
		return from
	match space:
		"head":
			to = _rig.head_at * to
		"chest":
			to = _rig.chest_at * to
	return from.lerp(to, minf(w, 1.0))


## The head goes first, the eyes go further, and both are quicker when it matters.
func _aim_head(p: PackedVector3Array, dt: float) -> void:
	var to := Vector2(_turn * 0.5, 0.05 - 0.1 * _fear)
	if watch_for.is_finite():
		var at := to_local(watch_for) - Vector3(0, 0.6, 0.0)
		if _lie > 0.5:
			at = to_local(watch_for) - Vector3(0.3, 0.2, 0.0)
		to = Vector2(atan2(at.x, maxf(at.z, 0.0) + 0.9), atan2(at.y, Vector2(at.x, at.z).length() + 0.6))
	if _lie > 0.5: # with the cheek on an arm, up is another way for the head than for us, and the face stays in sight
		to = to.rotated(0.79) * 0.6
	_acts.eyes += Vector2(clampf(to.x * 1.3, -1, 1), clampf(to.y * 1.4, -1, 1)) * _acts.follow
	to = Vector2(clampf(to.x, -0.7, 0.7), clampf(to.y, -0.45, 0.5)) * _acts.follow
	_head = _head.lerp(to, 1.0 - exp(-dt * (3.5 + 5.0 * _fear)))
	p[BodyRig.HEAD_TURN] += Vector3(-_head.y * 0.8, _head.x, 0) + _acts.head * (1.0 - 0.4 * _lie)


func _make_face(dt: float) -> void:
	_face.open = _acts.lids * (1.0 + _fear * 0.25)
	_face.brow = _acts.brow + _fear * 0.4
	_face.worry = maxf(_acts.worry, _fear * 0.9) if _acts.worry >= 0.0 else _acts.worry
	_face.gape = _acts.gape
	_face.grin = _acts.grin
	_face.look = _acts.eyes.limit_length(1.0)
	_face.act(dt)


# --- Poses -------------------------------------------------------------------------------------------------------

## Knees up, arms around them. The more there is to fear, the smaller.
func _sits() -> PackedVector3Array:
	var p := BodyRig.pose()
	var f := _fear
	p[BodyRig.PELVIS] = Vector3(0, 0.1, -0.09 + 0.02 * f)
	p[BodyRig.PELVIS_TURN] = Vector3(-0.1, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.2 + 0.14 * f, 0, 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.12 - 0.1 * f, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.045, 0.245 - 0.03 * f, 0.3 - 0.03 * f)
	p[BodyRig.HAND_R] = Vector3(0.045, 0.215 - 0.03 * f, 0.315 - 0.03 * f)
	var shake := _acts.foot_shake
	p[BodyRig.FOOT_L] = Vector3(-0.085, 0.055 + _acts.foot, 0.27 - 0.05 * f + _acts.foot * 1.1)
	p[BodyRig.FOOT_R] = Vector3(0.085, 0.055, 0.25 - 0.05 * f)
	p[BodyRig.TOES] = Vector3(-_acts.foot * 3.0 + 0.4 * shake, 0, 0.12 - 0.16 * f)
	p[BodyRig.KNEES] = Vector3(0.16 - 0.16 * f, 1.0, 0.7)
	p[BodyRig.ELBOWS] = Vector3(1.0, -0.5, -0.3)
	return p


func _kneels() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, 0.235, -0.1)
	p[BodyRig.PELVIS_TURN] = Vector3(0.12, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.1, 0, 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.1, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.1, 0.3, 0.3)
	p[BodyRig.HAND_R] = Vector3(0.1, 0.3, 0.3)
	p[BodyRig.FOOT_L] = Vector3(-0.09, 0.07, -0.24)
	p[BodyRig.FOOT_R] = Vector3(0.09, 0.07, -0.24)
	p[BodyRig.TOES] = Vector3(1.3, 1.3, 0)
	p[BodyRig.KNEES] = Vector3(0.15, -0.6, 1.0)
	return p


## Treading wine, with the arms out over it.
func _treads() -> PackedVector3Array:
	var p := BodyRig.pose()
	var a := sin(_real * 2.6)
	var c := cos(_real * 2.6)
	p[BodyRig.PELVIS] = Vector3(0, 0.12 + 0.012 * a, -0.03)
	p[BodyRig.CHEST_TURN] = Vector3(0.06, 0.06 * c, 0.03 * c)
	p[BodyRig.HEAD_TURN] = Vector3(-0.1, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.27 + 0.03 * c, 0.33 + 0.015 * a, 0.17 + 0.05 * a)
	p[BodyRig.HAND_R] = Vector3(0.27 - 0.03 * c, 0.33 - 0.015 * a, 0.17 - 0.05 * a)
	p[BodyRig.FOOT_L] = Vector3(-0.08, -0.26 + 0.04 * a, 0.02 + 0.13 * c)
	p[BodyRig.FOOT_R] = Vector3(0.08, -0.26 - 0.04 * a, 0.02 - 0.13 * c)
	p[BodyRig.TOES] = Vector3(0.7, 0.7, 0)
	return p


## Stretched out on one side, head to the right, on an arm.
func _lies() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(-0.2, 0.125, -0.03)
	p[BodyRig.PELVIS_TURN] = Vector3(0, 0, -1.45)
	p[BodyRig.CHEST_TURN] = Vector3(0.05, 0.12, -0.06)
	p[BodyRig.HEAD_TURN] = Vector3(-0.04, 0, 0.72)
	p[BodyRig.HAND_L] = Vector3(0.05, 0.085, 0.23)
	p[BodyRig.HAND_R] = Vector3(0.2, 0.045, 0.2)
	p[BodyRig.FOOT_L] = Vector3(-0.4, 0.14 + _acts.foot, 0.02)
	p[BodyRig.FOOT_R] = Vector3(-0.42, 0.06, 0.08)
	p[BodyRig.KNEES] = Vector3(0.0, 0.0, 1.0)
	p[BodyRig.ELBOWS] = Vector3(0.6, -0.8, 0.5)
	return p


# --- Things ------------------------------------------------------------------------------------------------------

func _hang_scarf(dt: float) -> void:
	var at := _rig.chest.global_position / maxf(scale.x, 0.01)
	var moved := (_tail_at - at) if _tail_at != Vector3.ZERO else Vector3.ZERO
	_tail_at = at
	moved = moved.limit_length(0.2)
	var h := minf(dt, 0.03)
	_tail_speed += (moved * 260.0 - _rig_swing * 60.0 - _tail_speed * 6.0) * h
	_rig_swing = (_rig_swing + _tail_speed * h).limit_length(0.8)
	# the chest leans, but the scarf hangs straight down
	var down := (_rig.chest_at.basis.inverse() * Vector3.DOWN).normalized()
	var lean := Vector3(-atan2(down.z, -down.y), 0, atan2(down.x, -down.y))
	lean.x = clampf(lean.x, -1.3, 0.06)
	lean.z = clampf(lean.z, -1.5, 1.5)
	var idle := sin(_time * 1.3) * 0.03
	for i in 3:
		_tail[i].rotation = Vector3(lean.x * (0.7 if i == 0 else 0.15) - 0.2 * (1 if i == 0 else 0) - _rig_swing.z * 0.6, 0, lean.z * (0.7 if i == 0 else 0.15) + _rig_swing.x * (0.5 + 0.3 * i) + idle)


func _show_things() -> void:
	for name_: String in _props:
		var n := _props[name_]
		n.visible = _acts.prop == name_ and _acts.right_w > 0.4
		if not n.visible:
			continue
		var r := _rig.hands[1].position
		if name_ == "straw":
			n.position = r + Vector3(0, 0.02, 0.02)
			continue
		var at := r if name_ in ["apple", "toy"] or _acts.left_w < 0.5 else (r + _rig.hands[0].position) * 0.5
		var eyes := (_rig.head_at * Vector3(0, 0.12, 0.1) - at).normalized()
		var x := Vector3.UP.cross(eyes).normalized()
		n.transform = Transform3D(Basis(x, eyes.cross(x), eyes), at + Vector3(0, 0.035 if name_ != "letter" else 0.045, 0.012))


func set_shadow(on: bool) -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Shows the player through the earth, for when they sit in a deeper layer.
func set_xray(on: bool) -> void:
	for m in materials:
		m.next_pass = _xray if on else null


## Stretched out on one side, head to the right, or sitting up as always.
func lie(on: bool) -> void:
	lying = on
