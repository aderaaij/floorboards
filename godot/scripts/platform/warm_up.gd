class_name WarmUp
extends Node
## The first time the game runs on a computer, every shader has to be made fit for its graphics card, which can hold up the
## picture for seconds when a place is opened. So this begins on it while the title is up. Later the results are there.
##
## Forward+ makes them ready on other threads as soon as a material asks for them, so asking is enough: it costs the title
## nothing, and halves the waiting afterwards. (Drawing them too would take away the rest, but the title then stutters for
## twenty seconds.) OpenGL only does it for what is drawn, so there each is shown once, on a speck in a view of its own.

const PAUSE := 0.12

var _left: PackedStringArray = []
var _held: Array[ShaderMaterial] = []
var _in := 1.0
var _view: SubViewport ## Its own small world: behind the title the big one draws nothing.


func _ready() -> void:
	for f in ResourceLoader.list_directory("res://shaders/"):
		if f.ends_with(".gdshader"):
			_left.append("res://shaders/" + f)
	if not Graphics.old_renderer():
		return
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = Vector2i(32, 32)
	_view.msaa_3d = get_viewport().msaa_3d
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_view.add_child(Camera3D.new())
	var moon := DirectionalLight3D.new()
	moon.shadow_enabled = true
	_view.add_child(moon)
	var lamp := OmniLight3D.new()
	lamp.shadow_enabled = true
	_view.add_child(lamp)


func _process(dt: float) -> void:
	_in -= dt
	if _in > 0.0 or (_view and not get_viewport().disable_3d): # not while somebody plays
		return
	_in = PAUSE
	for c in _view.get_children() if _view else []:
		if c is MeshInstance3D or c is MultiMeshInstance3D:
			c.queue_free()
	if _left.is_empty():
		if _view:
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false) # stays, and holds on to the shaders
		return
	var s: Shader = load(_left[-1])
	_left.remove_at(_left.size() - 1)
	var m := ShaderMaterial.new()
	m.shader = s
	m.get_rid()
	_held.append(m)
	if _view and s.get_mode() == Shader.MODE_SPATIAL:
		_show(m, false)
		_show(m, true)


## The two ways things are drawn here: a mesh of its own, and hundreds of the same.
func _show(m: ShaderMaterial, many: bool) -> void:
	var kit := MeshKit.new()
	kit.verts.append_array([Vector3.ZERO, Vector3(0.0004, 0, 0), Vector3(0, 0.0004, 0)])
	kit.normals.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	kit.colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
	kit.uvs.append_array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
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
	speck.position.z = -2.0
	_view.add_child(speck)
