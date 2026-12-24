class_name SmallWalker
extends Node3D
## The player on foot: seen for a few seconds a night, from far away, on tiptoe.

var _legs: Array[Node3D] = []
var _body: Node3D
var _time := 0.0
var materials: Array[ShaderMaterial] = []


func _ready() -> void:
	_body = _part(self, Vector3.ZERO, func(k: MeshKit) -> void:
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.42, 0)), [Vector2(0.17, 0.0), Vector2(0.16, 0.2), Vector2(0.14, 0.4), Vector2(0.02, 0.48)], 9, HiderFigure.COAT, 0.8, 0.14)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 1.03, 0.07)), Vector3(0.145, 0.15, 0.14), 6, 10, HiderFigure.FACE, 0.03, 1)
		k.ball(Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 1.075, 0.04)), Vector3(0.165, 0.155, 0.155), 6, 10, HiderFigure.HAIR, 0.09, 5)
		for x: float in [-1.0, 1.0]: # Arms held a little out, for balance.
			k.bar(Vector3(x * 0.14, 0.82, 0.03), Vector3(x * 0.28, 0.62, 0.1), 0.055, 0.05, 6, HiderFigure.COAT * 0.94)
			k.bar(Vector3(x * 0.28, 0.62, 0.1), Vector3(x * 0.3, 0.5, 0.24), 0.05, 0.045, 6, HiderFigure.COAT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(x * 0.3, 0.48, 0.27)), Vector3.ONE * 0.05, 4, 6, HiderFigure.FACE))
	for x: float in [-0.075, 0.075]:
		_legs.append(_part(self, Vector3(x, 0.44, 0), func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(0, -0.36, 0), 0.075, 0.06, 7, HiderFigure.COAT_DARK)
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, -0.39, 0.05)), Vector3(0.1, 0.07, 0.19), HiderFigure.HAIR, 0.015, 2)))


func _part(parent: Node3D, at: Vector3, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	var mat := HayProps.matte()
	mat.set_shader_parameter("rim", Color(0.55, 0.8, 1.0, 0.5))
	var m := HayProps.instance(kit, mat, parent)
	m.position = at
	return m


## moving: 0 standing, 1 walking. climbing: he hangs on a rope.
func act(dt: float, moving: float, climbing: bool) -> void:
	_time += dt * (5.2 if not climbing else 7.0) * moving
	for i in 2:
		_legs[i].rotation.x = sin(_time + PI * i) * (0.5 if not climbing else 0.3) * moving - (0.5 if climbing else 0.0)
	_body.position.y = absf(sin(_time)) * 0.035 * moving
	_body.rotation.x = 0.1 * moving if not climbing else 0.0
	_body.rotation.z = sin(_time * 0.5) * 0.05 * moving
