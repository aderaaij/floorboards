class_name HiderFigure
extends Node3D
## The player: knees up, arms around them, trying to be small. A soft cool rim keeps them readable in the dark.

const COAT := Color("86b4c9")
const COAT_DARK := Color("4c7488")
const FACE := Color("e4ecea")
const HAIR := Color("263344")

var materials: Array[ShaderMaterial] = []
var _body: Node3D
var _head: Node3D
var _eyes: Array[Node3D] = []
var _mouth: Node3D
var _arms: Node3D
var _hands: Node3D
var _light: OmniLight3D
var _xray: ShaderMaterial
var _time := 0.0
var _fear := 0.0
var _turn := 0.35
var _spot := Vector3.ZERO
var _hop := 1.0
var _from := Vector3.ZERO
var lying := false
var _long: Node3D ## The same person stretched out, made when first needed.


func _ready() -> void:
	_xray = ShaderMaterial.new()
	_xray.shader = preload("res://shaders/xray.gdshader")
	_body = _part(self, Vector3.ZERO, func(k: MeshKit) -> void:
		k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0, -0.08)), [Vector2(0.25, 0.0), Vector2(0.245, 0.12), Vector2(0.2, 0.32), Vector2(0.12, 0.45), Vector2(0.01, 0.47)], 10, COAT, 0.86, 0.14)
		for x: float in [-0.1, 0.1]:
			k.bar(Vector3(x, 0.1, 0.02), Vector3(x * 1.05, 0.31, 0.24), 0.085, 0.075, 7, COAT_DARK)
			k.bar(Vector3(x * 1.05, 0.31, 0.24), Vector3(x, 0.05, 0.32), 0.072, 0.06, 7, COAT_DARK * 0.92)
			k.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.04, 0.37)), Vector3(0.1, 0.075, 0.18), HAIR, 0.015, 2))
	_arms = _part(self, Vector3.ZERO, func(k: MeshKit) -> void:
		for x: float in [-1.0, 1.0]:
			k.bar(Vector3(x * 0.17, 0.38, -0.04), Vector3(x * 0.24, 0.24, 0.17), 0.062, 0.056, 7, COAT * 0.94)
			k.bar(Vector3(x * 0.24, 0.24, 0.17), Vector3(x * 0.03, 0.2, 0.34), 0.055, 0.05, 7, COAT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(x * 0.03, 0.2, 0.35)), Vector3.ONE * 0.05, 4, 6, FACE * 0.95))
	_hands = _part(self, Vector3.ZERO, func(k: MeshKit) -> void:
		for x: float in [-1.0, 1.0]:
			k.bar(Vector3(x * 0.17, 0.38, -0.04), Vector3(x * 0.27, 0.34, 0.14), 0.062, 0.056, 7, COAT * 0.94)
			k.bar(Vector3(x * 0.27, 0.34, 0.14), Vector3(x * 0.09, 0.5, 0.2), 0.055, 0.05, 7, COAT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(x * 0.075, 0.53, 0.2)), Vector3.ONE * 0.052, 4, 6, FACE * 0.95))
	_hands.visible = false
	_head = _part(self, Vector3(0, 0.6, 0.0), func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(0.165, 0.17, 0.16), 7, 11, FACE, 0.03, 1)
		var first := k.verts.size()
		k.ball(Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 0.035, -0.022)), Vector3(0.19, 0.185, 0.185), 7, 11, HAIR, 0.09, 5)
		# keep the hair off the face
		for i in range(first, k.verts.size()):
			var v := k.verts[i]
			if v.z > 0.07 and v.y < 0.075:
				k.verts[i] = Vector3(v.x * 0.8, maxf(v.y, 0.075 + absf(v.x) * -0.25), minf(v.z, 0.12)))
	for x: float in [-0.058, 0.058]:
		_eyes.append(_part(_head, Vector3(x, -0.005, 0.15), func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(0.023, 0.03, 0.015), 5, 8, Color("131b24"))))
	_mouth = _part(_head, Vector3(0, -0.075, 0.143), func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(0.022, 0.026, 0.012), 5, 8, Color("3a2a30")))
	_mouth.visible = false
	_light = OmniLight3D.new()
	_light.light_color = Color("8fc4e8")
	_light.omni_range = 2.1
	_light.light_energy = 0.55
	_light.position = Vector3(0, 0.62, 0.55)
	add_child(_light)


func _part(parent: Node3D, at: Vector3, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/matte.gdshader")
	mat.set_shader_parameter("mask_mode", 2)
	materials.append(mat)
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


func place(tile: Vector3i, at_once: bool) -> void:
	place_at(MeshKit.at(tile) + Vector3(0, -0.47, 0.02), at_once)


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


## fear 0 to 1, breath: how hard they breathe, state: "" | "seen" | "cough" | "gasp"
func act(dt: float, fear: float, breath: float, look: float, state: String, exposed: float, rim: float) -> void:
	_time += dt * (1.0 + breath * 2.2)
	_fear = lerpf(_fear, fear, 1.0 - exp(-dt * 4.0))
	_hop = minf(1.0, _hop + dt * 5.0)
	var ease := 1.0 - pow(1.0 - _hop, 3.0)
	position = _from.lerp(_spot, ease) + Vector3(0, sin(_hop * PI) * 0.12, 0)
	_turn = lerp_angle(_turn, look, 1.0 - exp(-dt * 5.0))
	rotation.y = _turn * 0.6
	var b := sin(_time * 1.9)
	_body.scale = Vector3(1.0 + b * 0.012, 1.0 + b * (0.012 + breath * 0.03) - _fear * 0.05, 1.0 + b * 0.012)
	var shake := Vector3.ZERO
	if state == "cough":
		shake = Vector3(0, absf(sin(_time * 5.0)) * -0.05, sin(_time * 9.0) * 0.02)
	elif state == "gasp":
		shake = Vector3(0, sin(_time * 3.5) * 0.02, 0)
	_head.position = Vector3(0, 0.6 + b * (0.006 + breath * 0.012) - _fear * 0.055, 0.0) + shake
	_head.rotation = Vector3(0.28 if state == "cough" else -0.3 if state == "gasp" else _fear * 0.08, _turn * 0.5, 0)
	var blink := fmod(_time, 4.3) < 0.13 and state == ""
	for e in _eyes:
		e.scale = Vector3(1.0 + _fear * 0.3, 0.12 if blink or state == "cough" else 1.0 + _fear * 0.45, 1.0)
	_mouth.visible = state != ""
	_hands.visible = state != ""
	_arms.visible = state == ""
	if lying:
		_hands.visible = false
		_arms.visible = false
		_long.scale = Vector3(1.0, 1.0 + b * 0.02 - _fear * 0.05, 1.0)
		_head.position = Vector3(0.265, 0.225 + b * 0.004 - _fear * 0.03, 0.03) + shake * 0.5
		_head.rotation = Vector3(0.1, _turn * 0.5, 0.12)
		rotation.y = _turn * 0.08
	for m in materials:
		m.set_shader_parameter("exposed", exposed)
		m.set_shader_parameter("rim", Color(0.55, 0.8, 1.0, rim))
	_light.light_energy = 0.16 + rim * 0.5


func set_shadow(on: bool) -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Shows the player through the earth, for when they sit in a deeper layer.
func set_xray(on: bool) -> void:
	for m in materials:
		m.next_pass = _xray if on else null


## Stretched out on one side, head to the right, or sitting up as always.
func lie(on: bool) -> void:
	if on and _long == null:
		_long = _part(self, Vector3.ZERO, func(k: MeshKit) -> void:
			k.bar(Vector3(0.16, 0.155, 0.0), Vector3(-0.12, 0.125, 0.0), 0.135, 0.125, 10, COAT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0.16, 0.155, 0.0)), Vector3(0.12, 0.137, 0.14), 6, 10, COAT, 0.05, 3)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.125, 0.0)), Vector3(0.12, 0.127, 0.13), 6, 10, COAT * 0.94, 0.05, 4)
			for z: float in [0.055, -0.05]: # the legs, a little drawn up
				var knee := Vector3(-0.29, 0.13 if z > 0.0 else 0.2, z + 0.12)
				k.bar(Vector3(-0.13, 0.1, z), knee, 0.085, 0.07, 7, COAT_DARK)
				k.bar(knee, Vector3(-0.43, 0.075, z), 0.068, 0.055, 7, COAT_DARK * 0.92)
				k.box(Transform3D(Basis(Vector3.BACK, 0.25), Vector3(-0.455, 0.07, z + 0.035)), Vector3(0.07, 0.12, 0.17), HAIR, 0.015, 2)
			k.bar(Vector3(0.13, 0.2, 0.1), Vector3(0.05, 0.075, 0.23), 0.06, 0.054, 7, COAT * 0.94)
			k.bar(Vector3(0.05, 0.075, 0.23), Vector3(0.27, 0.05, 0.21), 0.054, 0.048, 7, COAT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0.3, 0.055, 0.2)), Vector3.ONE * 0.05, 4, 6, FACE * 0.95))
	lying = on
	if _long:
		_long.visible = on
	_body.visible = not on
