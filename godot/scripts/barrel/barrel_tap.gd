class_name BarrelTap
extends Node3D
## The tap in the side of the barrel, what stands under it, and the wine that runs between them.

const BRASS := Color("c9a968")
const OUT := Vector3(11.0, -3.78, 0.14) ## The mouth of the spout.
const KEY := Vector3(10.7, -3.02, 0.14) ## Where a hand turns it.

var _stream: MeshInstance3D
var _stream_mat: ShaderMaterial
var _drops: GPUParticles3D
var _handle: MeshInstance3D
var _vessel: Node3D
var _fill: MeshInstance3D
var _big := false
var _flow := 0.0
var _turned := 0.0


func _ready() -> void:
	var kit := MeshKit.new()
	var at := Vector3(9.0, -3.5, 0.14)
	kit.bar(at, at + Vector3(1.6, 0, 0), 0.15, 0.15, 10, BRASS * 0.8) # through the stave, where the cut shows it
	kit.bar(at + Vector3(0.95, 0, 0), at + Vector3(1.1, 0, 0), 0.29, 0.29, 14, BRASS)
	kit.bar(at + Vector3(1.45, 0, 0), at + Vector3(2.0, 0, 0), 0.19, 0.17, 10, BRASS)
	kit.ball(Transform3D(Basis.IDENTITY, at + Vector3(2.0, 0, 0)), Vector3.ONE * 0.2, 6, 9, BRASS)
	kit.bar(at + Vector3(2.0, 0, 0), OUT + Vector3(0, -0.05, 0), 0.16, 0.13, 10, BRASS * 0.9)
	_add(kit, 0)
	var key := MeshKit.new()
	key.bar(Vector3.ZERO, Vector3(0, 0.3, 0), 0.05, 0.05, 7, BRASS * 0.8)
	key.bar(Vector3(-0.24, 0.32, 0), Vector3(0.24, 0.32, 0), 0.055, 0.055, 7, BRASS * 1.1)
	_handle = _add(key, 0)
	_handle.position = at + Vector3(1.68, 0.16, 0)
	_vessel = Node3D.new()
	add_child(_vessel)
	_stream = MeshInstance3D.new()
	_stream_mat = ShaderMaterial.new()
	_stream_mat.shader = preload("res://shaders/pour.gdshader")
	_stream.material_override = _stream_mat
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stream.visible = false
	add_child(_stream)
	_drops = _make_drops()
	bring(0)


func _add(kit: MeshKit, mask: int, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/matte.gdshader")
	mat.set_shader_parameter("mask_mode", mask)
	mat.set_shader_parameter("rim", Color(0.6, 0.75, 0.9, 0.2))
	m.material_override = mat
	parent.add_child(m)
	return m


func _make_drops() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.45
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 1, 0)
	m.spread = 42.0
	m.initial_velocity_min = 0.8
	m.initial_velocity_max = 2.0
	m.gravity = Vector3(0, -9, 0)
	m.scale_min = 0.4
	m.scale_max = 1.2
	p.process_material = m
	var kit := MeshKit.new()
	kit.ball(Transform3D.IDENTITY, Vector3.ONE * 0.035, 4, 6, Color.WHITE)
	p.draw_pass_1 = kit.mesh()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("b02a40")
	mat.emission_enabled = true
	mat.emission = Color("5c1220")
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## What he brought: a jug for a drink, a cask for a lot. Without a pour that night, the cup that always hangs there.
func bring(amount: int) -> void:
	for c in _vessel.get_children():
		_vessel.remove_child(c)
		c.queue_free()
	_big = amount > 10
	var kit := MeshKit.new()
	var size := _size()
	var wood := Color("8a7560")
	if _big:
		var profile := PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.76, 0.35), Vector2(0.8, 0.7), Vector2(0.76, 1.05), Vector2(0.64, 1.4)])
		kit.lathe(Transform3D.IDENTITY, profile, 14, wood, 1.0, 0.3)
		for y: float in [0.2, 1.12]:
			kit.lathe(Transform3D.IDENTITY, [Vector2(0.745 + 0.01, y - 0.07), Vector2(0.765 + 0.02, y + 0.09)], 14, BarrelBody.IRON)
		kit.lathe(Transform3D.IDENTITY, [Vector2(0.001, 0.12), Vector2(0.68, 0.12)], 14, wood * 0.3)
	else:
		kit.lathe(Transform3D.IDENTITY, [Vector2(0.2, 0.0), Vector2(0.27, 0.2), Vector2(0.24, 0.42), Vector2(0.19, 0.6)], 12, Color("a9b4bd"))
		kit.bar(Vector3(0.24, 0.45, 0), Vector3(0.42, 0.38, 0), 0.035, 0.035, 6, Color("a9b4bd"))
		kit.bar(Vector3(0.42, 0.38, 0), Vector3(0.28, 0.14, 0), 0.035, 0.035, 6, Color("a9b4bd"))
	_add(kit, 0, _vessel)
	# a block to stand it on, so the wine does not fall far
	var block := MeshKit.new()
	var tall := 1.45 if not _big else 0.45
	block.box(Transform3D(Basis.IDENTITY, Vector3(0, -tall * 0.5, 0)), Vector3(size + 0.55, tall, size + 0.5), Color("6b7885"), 0.07, 4)
	_add(block, 0, _vessel)
	_vessel.position = Vector3(OUT.x, Cellar.GROUND + tall, OUT.z)
	var disc := MeshKit.new()
	disc.lathe(Transform3D.IDENTITY, [Vector2(0.001, 0.0), Vector2(1.0, 0.0)], 14, Wine.ICON)
	_fill = _add(disc, 0, _vessel)
	_fill.visible = false
	run(0.0, 0.0)


func _size() -> float:
	return 1.4 if _big else 0.5


## flow: 0 shut, 1 open and running. filled: how full the vessel is.
func run(flow: float, filled: float) -> void:
	_flow = flow
	_fill.visible = filled > 0.01
	var top := lerpf(0.16, 1.28 if _big else 0.52, clampf(filled, 0.0, 1.0))
	_fill.position.y = top
	_fill.scale = Vector3(0.72, 1, 0.72) if _big else Vector3(0.2, 1, 0.2)
	_stream.visible = flow > 0.02
	_drops.emitting = flow > 0.3
	if not _stream.visible:
		return
	var low := _vessel.position.y + maxf(top, 0.1) if filled > 0.0 else _vessel.position.y + 0.1
	_drops.position = Vector3(OUT.x, low + 0.03, OUT.z)
	var wide := 0.085 * sqrt(flow)
	var kit := MeshKit.new()
	var tall := OUT.y - low
	for k in 6: # thinner as it falls faster
		var a := float(k) / 6
		var b := float(k + 1) / 6
		kit.bar(OUT - Vector3(0, tall * a, 0), OUT - Vector3(0, tall * b, 0), wide * (1.0 - 0.35 * a), wide * (1.0 - 0.35 * b), 8, Color.WHITE)
	_stream.mesh = kit.mesh()


## Open or shut, turned by hand.
## Its key is on the move.
func opening() -> bool:
	return absf(_handle.rotation.x - _turned * PI / 2) > 0.1


func turn(open: bool) -> void:
	_turned = 1.0 if open else 0.0


func _process(dt: float) -> void:
	_handle.rotation.x = lerpf(_handle.rotation.x, _turned * PI / 2, 1.0 - exp(-dt * 6.0))
