class_name Ink
extends RefCounted
static func on(camera: Camera3D) -> void:
	if Graphics.old_renderer() or DisplayServer.get_name() == "headless": return
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	sheet.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = shader()
	mat.render_priority = -120
	sheet.material_override = mat
	sheet.position.z = -2.0
	sheet.extra_cull_margin = 16384.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(sheet)


## The renderer for phones keeps no directions of what it draws, so it has an ink of its own.
static func shader() -> Shader:
	return load("res://shaders/mobile/farm_ink.gdshader" if RenderingServer.get_current_rendering_method() == "mobile" else "res://shaders/forward/farm_ink.gdshader")
