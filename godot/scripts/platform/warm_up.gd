class_name WarmUp
extends Node3D
## For the OpenGL renderer only. There every shader is made fit for the graphics card at the moment it is first seen, and
## that can hold up the picture for more than a second, in the middle of a search too. So while the first screen is up,
## each shader is shown once, on a speck nobody can see. The Forward+ renderer does this by itself: there it was measured to
## make no difference.

const PAUSE := 0.12

var _left: PackedStringArray = []
var _held: Array[Shader] = []
var _in := 1.0


func _ready() -> void:
	for f in ResourceLoader.list_directory("res://shaders/"):
		if f.ends_with(".gdshader"):
			_left.append("res://shaders/" + f)


func _process(dt: float) -> void:
	_in -= dt
	if _in > 0.0:
		return
	_in = PAUSE
	for c in get_children():
		c.queue_free()
	if _left.is_empty():
		set_process(false) # stays, and holds on to the shaders
		return
	var s: Shader = load(_left[-1])
	_left.remove_at(_left.size() - 1)
	_held.append(s)
	if s.get_mode() != Shader.MODE_SPATIAL:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_position = camera.global_position - camera.global_basis.z * (camera.near + 3.0)
	_show(s, false)
	_show(s, true)


## The two ways things are drawn here: a mesh of its own, and hundreds of the same.
func _show(s: Shader, many: bool) -> void:
	var kit := MeshKit.new()
	kit.verts.append_array([Vector3.ZERO, Vector3(0.0004, 0, 0), Vector3(0, 0.0004, 0)])
	kit.normals.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	kit.colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
	kit.uvs.append_array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	var m := ShaderMaterial.new()
	m.shader = s
	var speck: GeometryInstance3D
	if many:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = kit.mesh()
		mm.instance_count = 1
		speck = MultiMeshInstance3D.new()
		(speck as MultiMeshInstance3D).multimesh = mm
	else:
		speck = MeshInstance3D.new()
		(speck as MeshInstance3D).mesh = kit.mesh()
	speck.material_override = m
	add_child(speck)
