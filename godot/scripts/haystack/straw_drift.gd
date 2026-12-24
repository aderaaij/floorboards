class_name StrawDrift
extends Node3D
## Bits of straw that come off when somebody pulls at hay. They take their time to come down.

var _bits: Array[GPUParticles3D] = []
var _next := 0


func _ready() -> void:
	for i in 5:
		_bits.append(_make())


func _make() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = [8, 18, 30][clampi(Graphics.level, 0, 2)]
	p.lifetime = 2.6
	p.one_shot = true
	p.explosiveness = 0.82
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.4, 0.4, 0.15)
	m.direction = Vector3(0, 0.6, 1)
	m.spread = 70.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.5
	m.gravity = Vector3(0.12, -1.5, 0)
	m.damping_min = 0.4
	m.damping_max = 1.2
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -160.0
	m.angular_velocity_max = 160.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	var thin := Curve.new() # gone before it stops
	thin.add_point(Vector2(0, 1))
	thin.add_point(Vector2(0.75, 1))
	thin.add_point(Vector2(1, 0))
	var fade := CurveTexture.new()
	fade.curve = thin
	m.scale_curve = fade
	p.process_material = m
	var stalk := QuadMesh.new()
	stalk.size = Vector2(0.022, 0.26)
	p.draw_pass_1 = stalk
	var mat := StandardMaterial3D.new()
	mat.albedo_color = HayStack.HAY
	mat.emission_enabled = true
	mat.emission = HayStack.HAY * 0.22
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## From the middle of a tile.
func fall(tile: Vector3i) -> void:
	var p := _bits[_next]
	_next = (_next + 1) % _bits.size()
	p.position = MeshKit.at(tile) * Vector3(1, 1, 0) + Vector3(0, 0, 0.25)
	p.restart()
