extends "res://tests/hideouts.gd"
## The kitchen shows the state it is given, all of it, and a line that is pointed at says no more than the state does.


class Evening extends RefCounted:
	enum Flag { CREAKS = 1, NAILED = 2, RUG = 4, CLUE = 8 }
	var boards := PackedByteArray([0, 0, 0, 0, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0])
	var table := 6
	var folk: Array[int] = [5, 7, 10]
	var blankets: Array[bool] = [false, false, false]
	var clues: Array[StringName] = [&"cup", &"mitten", &"sawdust", &"blanket"]
	var minutes_left := 14.0
	var minutes_total := 14.0


const SIT := {"id": &"sit", "from": 1, "at": 6, "path": [2, 3, 4, 5, 6], "sees": [3, 4, 5, 6, 7, 8, 9], "clues": [&"sawdust", &"blanket"], "listens": 3}
const TURN := {"id": &"turn", "from": 6, "at": 6, "path": [], "sees": [], "clues": [], "listens": 14}


func run() -> bool:
	var room := FarmRoom.new()
	var top := (Engine.get_main_loop() as SceneTree).root
	top.add_child(room)
	var s := Evening.new()
	room.build(s)
	for id in s.clues:
		ok(room.lies(id), "%s lies about" % id)
		ok(room.spot(id).x > 0.0 and room.spot(id).x < 14.0, "%s has a place" % id)
	for b in FarmRoom.BOARDS:
		ok(room.creaks(b) == (b in [4, 7, 11]), "board %d creaks or not" % b)
	room.point(SIT)
	ok(room.found() == [&"creak", &"sawdust", &"blanket", &"breath"], "at first he finds all of it: %s" % [room.found()])
	s.boards[4] |= Evening.Flag.NAILED
	s.clues.clear()
	s.folk = [2, 9, 11]
	room.show_state(s)
	room.point(SIT)
	ok(room.found() == [&"nail", &"breath"], "new nails instead of a creak: %s" % [room.found()])
	for b: int in [3, 4, 5]:
		s.boards[b] |= Evening.Flag.RUG
	s.folk = [2, 10, 11]
	room.show_state(s)
	ok(not room.shows_nails(4) and not room.creaks(4), "a rug over the nails")
	s.boards[7] |= Evening.Flag.NAILED
	room.show_state(s)
	ok(not room.shows_nails(7), "the table stands over them")
	s.table = 8
	room.show_state(s)
	ok(room.shows_nails(7), "and now it does not")
	ok(is_equal_approx(room.spot(&"his_chair").x, 8.27) and room.spot(&"my_chair").x > 10.0, "the chairs go with it")
	room.point(TURN)
	ok(room.found() == [&"breath"], "in the turn he hears everybody")
	room.point({})
	ok(room.found().is_empty(), "and nothing is shown when nothing is pointed at")
	# walking: the board gives, dust falls, and it comes back
	room.feet(0, PackedVector3Array([Vector3(11.5, 0, -1.5), Vector3(11.5, 0, -1.2)]))
	room.tread(Vector3(11.5, 0, -1.5), 1.0)
	for i in 60:
		room._process(1.0 / 60.0)
	ok(room.gives(11) > 0.04 and room.gives(5) < 0.001, "the loose board goes down under him: %.3f" % room.gives(11))
	room.feet(0, PackedVector3Array())
	for i in 90:
		room._process(1.0 / 60.0)
	ok(absf(room.gives(11)) < 0.002, "and comes up again")
	# every board can be pointed at, above the floor and below it
	var cam := Camera3D.new()
	top.add_child(cam)
	cam.position = Vector3(7, 2.2, 24)
	cam.fov = 28.0
	cam.current = true
	for b in FarmRoom.BOARDS:
		for y: float in [2.0, -0.6]:
			ok(room.board_at(cam.unproject_position(Vector3(b + 0.5, y, 0))) == b, "board %d at %.1f" % [b, y])
	for i in 3:
		ok(room.folk_at(cam.unproject_position(room.spot(StringName("folk_%d" % i)) + Vector3(-0.6, 0.3, 0))) == i, "number %d below" % i)
	cam.free()
	room.free()
	return true
