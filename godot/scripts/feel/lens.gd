class_name Lens
extends CanvasLayer
## How a search looks through the camera: darkness at the edges, a grade, a far background out of focus, and the heart as a soft
## pulse. It works on whatever Environment the place has, and leaves it as it was.

var tense := 0.0 ## 0 to 1. How close it is.
var film := 0.0 ## 1 while a search runs.
var unrest := 0.0 ## 0 to 1, while building: the minutes run out.
var spent := 0.0 ## 1: it is over, he found something. The colour goes.
var centre := Vector2(0.5, 0.5) ## Where to look, in parts of the window.
var focus := 40.0 ## How far away the scene is.

var _tense := 0.0
var _film := 0.0
var _unrest := 0.0
var _spent := 0.0
var _centre := Vector2(0.5, 0.5)
var _pulse := 0.0
var _warm := 0.0
var _rect: ColorRect
var _mat := ShaderMaterial.new()
var _env: Environment
var _was := Vector3.ONE ## Brightness, contrast and saturation as the place set them.
var _blur := CameraAttributesPractical.new()


func _init() -> void:
	layer = 0


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = preload("res://shaders/lens.gdshader")
	_rect.material = _mat
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false


## One beat of the heart.
func beat(strength: float) -> void:
	_pulse = maxf(_pulse, strength * (0.35 if Settings.get_value("calm") else 1.0))


## The moment he finds something. No flash for those who asked for calm.
func shock() -> void:
	spent = 1.0
	if not Settings.get_value("calm"):
		_warm = 1.0


## Everything back as it was, at once.
func clear() -> void:
	tense = 0.0
	film = 0.0
	spent = 0.0


func _process(dt: float) -> void:
	_tense = lerpf(_tense, tense, 1.0 - exp(-dt * 2.6))
	_film = move_toward(_film, film, dt * 0.9)
	_unrest = lerpf(_unrest, unrest, 1.0 - exp(-dt * 1.5))
	_spent = lerpf(_spent, spent, 1.0 - exp(-dt * (9.0 if spent > _spent else 2.0)))
	_centre = _centre.lerp(centre, 1.0 - exp(-dt * 2.2))
	_pulse = maxf(0.0, _pulse - dt * 1.7)
	_warm = maxf(0.0, _warm - dt * 1.5)
	var dark := maxf(_film * (0.62 + 0.36 * _tense), _unrest * 0.5)
	_rect.visible = dark > 0.005 or _warm > 0.0
	if _rect.visible:
		var size := _rect.get_viewport_rect().size
		_mat.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
		_mat.set_shader_parameter("centre", Vector2(0.5, 0.5).lerp(_centre, 0.35 + 0.65 * _tense))
		_mat.set_shader_parameter("open", lerpf(0.52, 0.2, _tense * _film) - _pulse * 0.05 * (0.4 + _tense))
		_mat.set_shader_parameter("soft", lerpf(0.75, 0.5, _tense))
		_mat.set_shader_parameter("dark", clampf(dark + _pulse * 0.07, 0.0, 0.97))
		_mat.set_shader_parameter("warm", _warm * _warm * 0.42)
	_grade()


func _grade() -> void:
	var env := get_viewport().find_world_3d().environment
	if env != _env:
		_env = env
		if env:
			_was = Vector3(env.adjustment_brightness, env.adjustment_contrast, env.adjustment_saturation) if env.adjustment_enabled else Vector3.ONE
	var rig := get_viewport().get_camera_3d() as CameraRig
	if rig:
		var sharp := Graphics.level >= Graphics.HIGH and _film > 0.02
		rig.attributes = _blur if sharp else null
		if sharp:
			_blur.dof_blur_far_enabled = true
			_blur.dof_blur_far_distance = rig.distance + 7.0
			_blur.dof_blur_far_transition = 26.0
			_blur.dof_blur_amount = 0.075 * _film
	if _env == null or Graphics.level == Graphics.LOW:
		return
	# set once and left on: switching it would stop the picture to build another shader
	_env.adjustment_enabled = true
	_env.adjustment_brightness = _was.x
	_env.adjustment_contrast = _was.y * (1.0 + 0.06 * _film + 0.08 * _tense * _film)
	_env.adjustment_saturation = _was.z * lerpf(1.0, 0.8, _tense * _film) * lerpf(1.0, 0.55, _spent * _film)
