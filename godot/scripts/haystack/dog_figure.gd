class_name DogFigure
extends Node3D
## The dog: long nose, long ears, and it means no harm. It looks along +z, like the people.

const FUR := Color("7a6a5c")
const FUR_DARK := Color("463c36")

var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _mat: ShaderMaterial
var _spot := Vector3.ZERO
var _turn := 0.0
var _stride := 0.0
var _sniff := 0.0
var _sit := 0.0
var _walk := 0.0
var _time := 0.0


func _ready() -> void:
	_mat = HayProps.matte()
	_mat.set_shader_parameter("rim", Color(0.45, 0.62, 0.78, 0.26))
	_body = _part(self, Vector3(0, 0.33, 0), func(k: MeshKit) -> void:
		k.bar(Vector3(0, 0.02, 0.2), Vector3(0, 0.0, -0.02), 0.105, 0.088, 9, FUR)
		k.bar(Vector3(0, 0.0, -0.02), Vector3(0, 0.015, -0.24), 0.088, 0.08, 9, FUR * 0.94)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.015, 0.2)), Vector3(0.105, 0.115, 0.1), 6, 9, FUR, 0.06, 3)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.01, -0.23)), Vector3(0.082, 0.092, 0.08), 6, 9, FUR_DARK, 0.06, 4))
	_head = _part(_body, Vector3(0, 0.08, 0.24), func(k: MeshKit) -> void:
		k.bar(Vector3(0, -0.05, -0.04), Vector3(0, 0.1, 0.1), 0.075, 0.058, 8, FUR)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.13, 0.14)), Vector3(0.07, 0.068, 0.085), 6, 9, FUR, 0.05, 6)
		k.bar(Vector3(0, 0.115, 0.18), Vector3(0, 0.09, 0.32), 0.045, 0.032, 7, FUR * 1.12)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.325)), Vector3(0.022, 0.02, 0.018), 4, 6, Color("15171b"))
		for x: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis(Vector3.BACK, x * 0.25), Vector3(x * 0.075, 0.085, 0.12)), Vector3(0.02, 0.075, 0.045), 5, 7, FUR_DARK, 0.05, 7)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(x * 0.042, 0.15, 0.205)), Vector3.ONE * 0.012, 3, 6, Color("15171b"))
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, -0.005, 0.0)), [Vector2(0.078, -0.012), Vector2(0.078, 0.012)], 9, Color("8d8168")))
	_tail = _part(_body, Vector3(0, 0.06, -0.3), func(k: MeshKit) -> void:
		k.bar(Vector3.ZERO, Vector3(0, 0.1, -0.1), 0.024, 0.02, 6, FUR_DARK)
		k.bar(Vector3(0, 0.1, -0.1), Vector3(0, 0.23, -0.13), 0.02, 0.008, 6, FUR))
	for i in 4:
		var front := i < 2
		_legs.append(_part(_body, Vector3(-0.06 if i % 2 else 0.06, -0.02, 0.2 if front else -0.23), func(k: MeshKit) -> void:
			if front:
				k.bar(Vector3.ZERO, Vector3(0, -0.29, 0), 0.036, 0.022, 6, FUR)
			else:
				k.bar(Vector3(0, 0.02, 0), Vector3(0, -0.13, 0.03), 0.052, 0.032, 6, FUR_DARK)
				k.bar(Vector3(0, -0.13, 0.03), Vector3(0, -0.29, -0.01), 0.028, 0.021, 6, FUR)
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.297, 0.015)), Vector3(0.05, 0.026, 0.075), FUR_DARK)))


func _part(parent: Node3D, at: Vector3, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	var m := HayProps.instance(kit, _mat, parent)
	m.position = at
	return m


func place(at: Vector3) -> void:
	_spot = at
	position = at
	_sit = 0.0


## Where the leash is tied.
func collar() -> Vector3:
	return _head.global_position


## to: where it should be. sniffing: nose down. found: it sits down and says so.
func act(dt: float, to: Vector3, gaze: Vector3, sniffing: bool, found: bool, speed: float) -> void:
	_time += dt
	var before := _spot
	_spot = _spot.lerp(to, 1.0 - exp(-dt * 11.0 * speed))
	position = _spot
	var moved := before.distance_to(_spot) / scale.x
	_stride += moved * 13.0
	var ease := 1.0 - exp(-dt * 7.0 * speed)
	_walk = lerpf(_walk, clampf(moved / maxf(dt, 0.001) * 1.4, 0.0, 1.0), ease)
	_sniff = lerpf(_sniff, 1.0 if sniffing and not found else 0.0, ease)
	_sit = lerpf(_sit, 1.0 if found else 0.0, ease)
	_turn = lerp_angle(_turn, atan2(gaze.x, gaze.z), ease)
	rotation.y = _turn
	_body.position = Vector3(0, 0.33 + absf(sin(_stride)) * 0.012 * _walk - 0.05 * _sit, 0)
	_body.rotation.x = -0.62 * _sit
	for i in 4:
		var swing := sin(_stride + (0.0 if i == 0 or i == 3 else PI)) * 0.55 * _walk
		_legs[i].rotation.x = swing + _sit * (0.62 if i < 2 else -0.85)
	# nose to the ground, going to and fro; when it has found something, up with it
	var bark := maxf(0.0, sin(_time * 9.0)) * _sit
	_head.position = Vector3(0, 0.08 - 0.05 * _sniff, 0.24)
	_head.rotation = Vector3(1.0 * _sniff + sin(_time * 14.0) * 0.045 * _sniff + 0.45 * _sit - 0.3 * bark, sin(_time * 2.6) * 0.32 * _sniff, 0)
	_tail.rotation = Vector3(0.35 * _sniff, 0, sin(_time * (9.0 + 9.0 * _sit)) * (0.25 + 0.4 * _sit))
