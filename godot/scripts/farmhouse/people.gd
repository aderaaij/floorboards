class_name FarmPeople
extends Node3D
## The officer, the farmer and the three below. A stub of boxes: the real one follows this contract.

var room: FarmRoom
var officer: MeshInstance3D
var farmer: MeshInstance3D
var folk: Array[MeshInstance3D] = []


func open(room_: FarmRoom) -> void:
	room = room_
	officer = _box(Vector3(0.6, 1.8, 0.5), Color("56647c"))
	farmer = _box(Vector3(0.6, 1.6, 0.5), Color("7a685c"))
	folk = [_box(Vector3(1.8, 0.35, 0.5), Color("79b7e0")), _box(Vector3(1.7, 0.35, 0.5), Color("a9b7bb")), _box(Vector3(1.2, 0.3, 0.4), Color("8fd0b0"))]


## The evening: nobody has come yet. Every frame.
func idle(state: FarmState, _dt: float) -> void:
	officer.visible = false
	farmer.visible = true
	farmer.position = Vector3(FarmRoom.board_x(4), 0.8, FarmRoom.WALK)
	for i in folk.size():
		folk[i].position = room.spot(StringName("folk_%d" % i)) if state else folk[i].position


## The visit as it is now. Every frame, also while the last picture stands still.
func play(v: Visit, _dt: float) -> void:
	officer.visible = v.officer.pose != &"outside"
	var low: bool = v.officer.pose in [&"sit", &"write", &"listen", &"still", &"pen_down", &"glass_up", &"lean", &"look_up"] and is_equal_approx(v.officer.board, v.state.his_chair())
	officer.position = Vector3(FarmRoom.board_x(v.officer.board), 0.65 if low else 0.5 if v.officer.pose == &"stoop" else 0.9, FarmRoom.WALK)
	farmer.position = Vector3(FarmRoom.board_x(v.farmer.board), 0.6 if v.farmer.pose == &"sit" else 0.8, FarmRoom.WALK)
	for i in folk.size():
		var shake := 0.05 * sin(v.t * 40.0) if v.folk[i].cough > 0.85 else 0.0
		folk[i].position = room.spot(StringName("folk_%d" % i)) + Vector3(shake, 0, 0)


func _box(size: Vector3, colour: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	b.material = mat
	m.mesh = b
	add_child(m)
	return m
