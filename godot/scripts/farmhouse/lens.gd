class_name FarmLens
extends Node3D
## The camera, and everything that makes hearts beat. A stub: the real one follows this contract.

var camera: Camera3D
var room: FarmRoom
var calm := false
var _at := Vector3(7, 1.0, 11.5)
var _to := Vector3(7, 1.0, 11.5)


func open(room_: FarmRoom) -> void:
	room = room_
	camera = Camera3D.new()
	camera.fov = 34
	add_child(camera)
	camera.make_current()


## Every frame. phase: card, build, visit, result, dawn. v is null outside the visit and its result.
func follow(phase: StringName, v: Visit, dt: float) -> void:
	_to = Vector3(7, 1.0, 14.0)
	if v and phase in [&"visit", &"result"]:
		var close := v.listening != &"" or v.beat in [&"turn", &"table"]
		_to = Vector3(FarmRoom.board_x(v.officer.board), 0.1, 8.0) if close else Vector3(lerpf(7.0, FarmRoom.board_x(v.officer.board), 0.25), 0.7, 13.0)
	_at = _to if calm else _at.lerp(_to, 1.0 - exp(-dt * 1.6))
	camera.position = _at


## Where something in the room is on the screen.
func on_screen(at: Vector3) -> Vector2:
	return camera.unproject_position(at)
