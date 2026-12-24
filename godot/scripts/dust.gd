class_name Dust
extends Node3D
## Chips and crumbs that fly up from the work.

var _bits: Array[GPUParticles3D] = []
var _next := 0


func _ready() -> void:
	for i in 8:
		_bits.append(_make())


func _make() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.35, 0.3, 0.2)
	m.direction = Vector3(0, 0.8, 1)
	m.spread = 50.0
	m.initial_velocity_min = 1.0
	m.initial_velocity_max = 2.8
	m.gravity = Vector3(0, -9, 0)
	m.scale_min = 0.5
	m.scale_max = 1.5
	m.angle_max = 360.0
	p.process_material = m
	var kit := MeshKit.new()
	kit.box(Transform3D.IDENTITY, Vector3.ONE * 0.075, Color.WHITE, 0.03, 2)
	p.draw_pass_1 = kit.mesh()
	var mat := StandardMaterial3D.new()
	mat.roughness = 1.0
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func burst(tile: Vector3i, colour: Color) -> void:
	var p := _bits[_next]
	_next = (_next + 1) % _bits.size()
	p.position = MeshKit.at(tile) + Vector3(0, 0, 0.45)
	(p.material_override as StandardMaterial3D).albedo_color = colour
	p.restart()
	p.emitting = true
