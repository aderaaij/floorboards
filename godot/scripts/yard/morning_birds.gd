class_name MorningBirds
extends Node3D
## The first birds over the fields, a loose string of them, small and dark against the light.

const COUNT := 9

var from := Vector3(60, 16, -70)
var to := Vector3(-40, 24, -90)
var long := 15.0 ## Seconds for the whole way.
var size := 1.5
var _time := 0.0
var _birds: Array[Node3D] = []
var _wings: Array[Node3D] = []


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("3b4358")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	for i in COUNT:
		var bird := Node3D.new()
		add_child(bird)
		var body := MeshKit.new()
		body.ball(Transform3D.IDENTITY, Vector3(0.07, 0.06, 0.26), 4, 6, Color.WHITE)
		_part(body, mat, bird)
		for side: float in [-1.0, 1.0]:
			var wing := MeshKit.new()
			wing.tri(Vector3(0, 0, 0.14), Vector3(side * 0.62, 0.02, -0.04), Vector3(0, 0, -0.12), Vector3.UP, Color.WHITE)
			_wings.append(_part(wing, mat, bird))
		_birds.append(bird)


static func _part(kit: MeshKit, mat: Material, parent: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _process(dt: float) -> void:
	_time += dt
	visible = _time < long
	var way := to - from
	for i in COUNT:
		var late := i * 0.018 + 0.012 * MeshKit.rnd(i, 3)
		var t := clampf(_time / long * 1.2 - late, 0.0, 1.0)
		var b := _birds[i]
		var side := 1.0 if i % 2 else -1.0
		b.position = from + way * t + Vector3(0, sin(t * PI) * 3.0 + side * i * 0.32 + 0.5 * sin(_time * 0.9 + i), side * i * 0.8)
		b.scale = Vector3.ONE * size * (0.85 + 0.3 * MeshKit.rnd(i, 5))
		b.rotation.y = atan2(way.x, way.z)
		var flaps := smoothstep(-0.5, 0.2, sin(_time * 0.8 + i * 1.3)) # a few beats, and then they let it carry them
		var beat := sin(_time * (10.0 + MeshKit.rnd(i, 6) * 2.0) + i) * 0.75 * flaps + 0.18
		_wings[i * 2].rotation.z = -beat
		_wings[i * 2 + 1].rotation.z = beat
