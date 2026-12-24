class_name JobGhost
extends Node3D
## A hint, drawn on the tile under the mouse, of what the job would leave there.

var _shown := []
var _mesh: MeshInstance3D
var _mat := ShaderMaterial.new()
var _made: Dictionary[int, ArrayMesh] = {}
var _in := 0.0


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	_mat.shader = preload("res://shaders/mark.gdshader")
	_mat.render_priority = 5
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_mesh.visible = false


## Null for nothing.
func show_job(job: int, at: Variant) -> void:
	var ask := [job, at]
	if ask == _shown:
		return
	if at == null:
		_shown = ask
		_mesh.visible = false
		return
	if _shown.is_empty() or _shown[0] != job or _shown[1] == null:
		_in = 0.0
	_shown = ask
	if not _made.has(job):
		_made[job] = _draw(job)
	_mesh.mesh = _made[job]
	_mesh.visible = _made[job].get_surface_count() > 0
	_mesh.position = MeshKit.at(at) + Vector3(0, 0, 0.51)


func _process(dt: float) -> void:
	if _mesh.visible:
		_in = minf(1.0, _in + dt * 7.0)
		var breath := 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.004)
		_mat.set_shader_parameter("colour", Color(1, 1, 1, _in * breath))
		_mesh.scale = Vector3.ONE * lerpf(0.8, 1.0, 1.0 - pow(1.0 - _in, 3.0))


static func _plate(k: MeshKit, x: float, y: float, wide: float, tall: float, c: Color) -> void:
	k.quad(Vector3(x - wide / 2, y - tall / 2, 0), Vector3(x + wide / 2, y - tall / 2, 0), Vector3(x + wide / 2, y + tall / 2, 0), Vector3(x - wide / 2, y + tall / 2, 0), Vector3.BACK, c)


static func _draw(job: int) -> ArrayMesh:
	var k := MeshKit.new()
	match job:
		Place.Job.DIG, Place.Job.PULL: # a hollow: darker towards its roof
			_plate(k, 0, 0, 0.86, 0.86, Color(0.02, 0.03, 0.05, 0.42))
			_plate(k, 0, 0.3, 0.86, 0.26, Color(0.0, 0.01, 0.02, 0.35))
		Place.Job.REMOVE: # what is there, crossed out
			for way: float in [-1.0, 1.0]:
				var a := Vector2(1, way).normalized()
				var n := Vector2(-a.y, a.x) * 0.035
				var e := a * 0.36
				k.quad(Vector3(-e.x - n.x, -e.y - n.y, 0), Vector3(e.x - n.x, e.y - n.y, 0), Vector3(e.x + n.x, e.y + n.y, 0), Vector3(-e.x + n.x, -e.y + n.y, 0), Vector3.BACK, Color(Marks.MOON, 0.7))
		Place.Job.BOARDS, Place.Job.WALL:
			for i in 4:
				_plate(k, -0.33 + i * 0.22, 0, 0.19, 0.88, Color(Works.WOOD * (0.85 + 0.15 * MeshKit.rnd(i, 4)), 0.62))
		Place.Job.BOARD:
			_plate(k, 0, 0.1, 0.92, 0.22, Color(Works.WOOD, 0.7))
			for x: float in [-0.34, 0.34]:
				_plate(k, x, -0.22, 0.12, 0.42, Color(Works.WOOD_DARK, 0.7))
		Place.Job.CLAY:
			_plate(k, 0, 0, 0.88, 0.88, Color(Works.CLAY_LIGHT, 0.55))
		Place.Job.PIPE, Place.Job.HOSE:
			var c := Works.PIPE if job == Place.Job.PIPE else BarrelWorks.HOSE
			_plate(k, 0, 0, 0.96, 0.24, Color(c * 0.6, 0.6))
			_plate(k, 0, 0.03, 0.96, 0.12, Color(c, 0.75))
		Place.Job.STUFF, Place.Job.COMB:
			for i in 11:
				var y := -0.4 + i * 0.08
				var wild := (MeshKit.rnd(i, 3) - 0.5) * (0.35 if job == Place.Job.STUFF else 0.05)
				var half := 0.24 + 0.18 * MeshKit.rnd(i, 5)
				var x := (MeshKit.rnd(i, 7) - 0.5) * 0.2
				k.quad(Vector3(x - half, y - wild, 0), Vector3(x + half, y + wild, 0), Vector3(x + half, y + wild + 0.035, 0), Vector3(x - half, y - wild + 0.035, 0), Vector3.BACK, Color(HayStack.HAY, 0.75))
	return k.mesh()
