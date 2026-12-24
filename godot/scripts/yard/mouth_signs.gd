class_name MouthSigns
extends Node3D
## While building at the well: which bush stands in this layer, and whether the end of a pipe shows. An open eye over a
## mouth in the grass, a shut one over a mouth in a bush. What it says comes from WellPlace, so it is what he will find.

const BARE := Color("ffd28a")
const HIDDEN := Color("a9d6c4")

var _eyes: Array[Node3D] = []
var _time := 0.0


func show_state(s: GameState, layer: int, on: bool) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_eyes.clear()
	visible = on
	if not on:
		return
	for b in s.bushes:
		if b.y == layer:
			_add(Marks._frame_mesh(0.62, 0.022), HIDDEN, 0.75, Vector3(b.x + 0.5, 0.5, -b.y - 0.5))
	for p in WellPlace.mouths(s):
		var hidden := WellPlace.in_bush(s, p)
		var here := p.z == layer
		var eye := _add(_eye(hidden), HIDDEN if hidden else BARE, 1.0 if here else 0.45, Vector3(p.x + 0.5, 1.75, -p.z - 0.5))
		_eyes.append(eye)
		if hidden or not here:
			continue
		for b in s.bushes: # the bush it was meant for stands further in, or nearer
			if b.x == p.x:
				_add(_dots(-p.z - 0.5, -b.y - 0.5), BARE, 0.8, Vector3(p.x + 0.5, 0.12, 0))


func _add(mesh: Mesh, colour: Color, strength: float, at: Vector3) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/mark.gdshader")
	mat.set_shader_parameter("colour", Color(colour, strength))
	mat.render_priority = 7
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	add_child(m)
	return m


static func _dots(from: float, to: float) -> ArrayMesh:
	var kit := MeshKit.new()
	var n := maxi(2, int(absf(to - from) / 0.25))
	for i in n:
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0, lerpf(from, to, float(i) / (n - 1)))), Vector3.ONE * 0.045, 4, 6, Color.WHITE)
	return kit.mesh()


static func _eye(shut: bool) -> ArrayMesh:
	var kit := MeshKit.new()
	var lid := func(k: int, up: float) -> Vector3:
		var t := k / 10.0
		return Vector3(lerpf(-0.42, 0.42, t), sin(PI * t) * 0.24 * up, 0)
	for k in 10:
		kit.bar(lid.call(k, -1.0), lid.call(k + 1, -1.0), 0.03, 0.03, 5, Color.WHITE)
		if not shut:
			kit.bar(lid.call(k, 1.0), lid.call(k + 1, 1.0), 0.03, 0.03, 5, Color.WHITE)
	if shut:
		for k: int in [2, 4, 6, 8]:
			var a: Vector3 = lid.call(k, -1.0)
			kit.bar(a, a + Vector3((k - 5) * 0.03, -0.13, 0), 0.026, 0.02, 5, Color.WHITE)
	else:
		kit.ball(Transform3D.IDENTITY, Vector3(0.12, 0.12, 0.03), 8, 14, Color.WHITE)
	return kit.mesh()


func _process(dt: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if _eyes.is_empty() or eye == null:
		return
	_time += dt
	for e in _eyes:
		e.basis = eye.global_basis
		e.position.y = 1.75 if Settings.get_value("calm") else 1.75 + 0.05 * sin(_time * 1.6)
