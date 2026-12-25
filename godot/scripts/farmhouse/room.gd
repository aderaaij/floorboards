class_name FarmRoom
extends Node3D
## The kitchen and the hollow under it, cut open. A stub of boxes: the real one follows this contract.
##
## One board is one metre wide: board b lies from x = b to b + 1. The floor is at y = 0, the hollow goes down to -1.25. The back wall
## is at z = -4, the cut at z = 0. People walk along z = WALK, and lie along z = LIE.

const WALK := -1.6
const LIE := -1.2
const DEEP := 1.25
const TALL := 3.6

var state: FarmState
var _made: Node3D
var _marks: Node3D


static func board_x(board: float) -> float:
	return board + 0.5


func build(s: FarmState) -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("10151e")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("7d90a8")
	we.environment.ambient_light_energy = 0.5
	add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 25, 0)
	add_child(light)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(6.5, 2.8, -1.5)
	lamp.omni_range = 9.0
	add_child(lamp)
	_marks = Node3D.new()
	add_child(_marks)
	show_state(s)


## The room as it is now. At once: whoever wants to see the job done does it before this.
func show_state(s: FarmState) -> void:
	state = s
	if _made:
		_made.queue_free()
	_made = Node3D.new()
	add_child(_made)
	var wood := Color("5b5a5c")
	_box(Vector3(7, TALL / 2, -4.1), Vector3(14, TALL, 0.2), Color("3b4350"))
	_box(Vector3(7, -DEEP - 0.1, -2), Vector3(14, 0.2, 4), Color("2a2622"))
	_box(Vector3(1, -DEEP / 2 - 0.05, -2), Vector3(2, DEEP - 0.1, 4), Color("2a2622"))
	_box(Vector3(13.5, -DEEP / 2 - 0.05, -2), Vector3(1, DEEP - 0.1, 4), Color("2a2622"))
	for b in FarmState.BOARDS:
		var up := 0.05 if s.creaks(b) else 0.0
		_box(Vector3(board_x(b), -0.06 + up, -2), Vector3(0.95, 0.12, 4), wood.lightened(0.05 * (b % 2)))
		if s.has(b, FarmState.Flag.NAILED):
			for z: float in [-0.4, -2.0, -3.4]:
				_box(Vector3(board_x(b), 0.02, z), Vector3(0.09, 0.05, 0.09), Color("dfe7ea"))
		if s.has(b, FarmState.Flag.RUG):
			_box(Vector3(board_x(b), 0.03, -1.9), Vector3(1.0, 0.05, 3.2), Color("6d4a55"))
	_box(Vector3(s.table + 1.5, 0.95, -1.7), Vector3(1.9, 0.1, 1.3), Color("7b6a58"))
	for c in [s.his_chair(), s.my_chair()]:
		_box(Vector3(board_x(c), 0.3, WALK), Vector3(0.5, 0.6, 0.5), Color("66584a"))
	_box(Vector3(board_x(FarmState.STOVE), 0.6, -3.3), Vector3(1, 1.2, 1), Color("30343c"))
	_box(Vector3(board_x(FarmState.DRESSER), 1.1, -3.5), Vector3(1.2, 2.2, 0.8), Color("665544"))
	_box(Vector3(board_x(FarmState.WINDOW), 2.0, -3.98), Vector3(1.1, 1.3, 0.1), Color("8fa6bb"))
	_box(Vector3(1, 1.2, -3.98), Vector3(1.2, 2.4, 0.1), Color("4a3f36"))
	_box(Vector3(board_x(FarmState.MILK), 0.45, -3.2), Vector3(0.5, 0.9, 0.5), Color("9aa7ad"))
	for c in s.clues:
		_box(spot(c), Vector3(0.3, 0.2, 0.3), Color("d9d2b0"))


## A line of the list: his path, and the boards he looks at. {} for nothing.
func point(beat: Dictionary) -> void:
	for c in _marks.get_children():
		c.queue_free()
	if beat.is_empty():
		return
	for b: int in beat.path:
		_box(Vector3(board_x(b), 0.1, -0.5), Vector3(0.5, 0.06, 0.2), GameTheme.MOON, _marks)
	for b: int in beat.sees:
		_box(Vector3(board_x(b), 0.09, -2.6), Vector3(0.8, 0.05, 1.4), Color("9db0bb"), _marks)
	_box(Vector3(board_x(beat.at), 1.0, -0.5), Vector3(0.12, 1.8, 0.12), GameTheme.MOON, _marks)


## The board under the mouse, or -1: above the floor and in the hollow alike.
func board_at(mouse: Vector2) -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return -1
	var hit: Variant = Plane(Vector3.BACK, WALK).intersects_ray(cam.project_ray_origin(mouse), cam.project_ray_normal(mouse))
	if hit == null or hit.x < 0.0 or hit.x >= FarmState.BOARDS or hit.y < -DEEP or hit.y > TALL:
		return -1
	return int(hit.x)


## Where something is: door, his_chair, my_chair, stove, dresser, window, milk, kettle, cup, mitten, sawdust, blanket, and folk_0 to folk_2.
func spot(name_: StringName) -> Vector3:
	match name_:
		&"door":
			return Vector3(board_x(FarmState.DOOR), 0, WALK)
		&"his_chair":
			return Vector3(board_x(state.his_chair()), 0, WALK)
		&"my_chair":
			return Vector3(board_x(state.my_chair()), 0, WALK)
		&"stove", &"kettle":
			return Vector3(board_x(FarmState.STOVE), 1.3, -3.2)
		&"dresser", &"cup":
			return Vector3(board_x(FarmState.DRESSER), 1.6, -3.0)
		&"window":
			return Vector3(board_x(FarmState.WINDOW), 1.6, -3.8)
		&"milk":
			return Vector3(board_x(FarmState.MILK), 0.8, -3.0)
		&"mitten":
			return Vector3(board_x(FarmState.STOVE) + 0.3, 0.12, -2.4)
		&"sawdust":
			return Vector3(board_x(FarmPlace.SAWDUST), 0.05, -0.9)
		&"blanket":
			return Vector3(board_x(state.my_chair()), 1.0, WALK - 0.3)
		&"folk_0", &"folk_1", &"folk_2":
			return Vector3(state.folk[int(String(name_).right(1))] + 1.0, -DEEP + 0.3, LIE)
	return Vector3(7, 1, -2)


func _box(at: Vector3, size: Vector3, colour: Color, under: Node3D = null) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	b.material = mat
	m.mesh = b
	m.position = at
	(under if under else _made).add_child(m)
