extends SceneTree
## The kitchen of the farmhouse in a window of its own, with the state of the rules in it. See test_farm_room.gd.

var _checked := 0


func _initialize() -> void:
	create_timer(40.0).timeout.connect(quit.bind(2))
	_run()


func ok(right: bool, what: String) -> void:
	_checked += 1
	if not right:
		print("WRONG ", what)


func _run() -> void:
	await process_frame
	root.size = Vector2i(1440, 900)
	var room := FarmRoom.new()
	var top := root
	top.add_child(room)
	var s := FarmPlace.new_game()
	room.build(s)
	for id in s.clues:
		ok(room.lies(id), "%s lies about" % id)
		ok(room.spot(id).x > 0.0 and room.spot(id).x < 14.0, "%s has a place" % id)
	for b in FarmRoom.BOARDS:
		ok(room.creaks(b) == s.creaks(b) and room.shows_nails(b) == s.shows_nails(b), "board %d creaks or not" % b)
	room.point(_line(s, &"sit"))
	ok(room.found() == [&"creak", &"sawdust", &"blanket", &"breath"], "at first he finds all of it: %s" % [room.found()])
	s.boards[4] |= FarmState.Flag.NAILED
	s.clues.clear()
	s.folk = [2, 8, 11] # one of them just within reach of his ear
	room.show_state(s)
	room.point(_line(s, &"sit"))
	ok(room.found() == [&"nail", &"breath"], "new nails instead of a creak: %s" % [room.found()])
	for b: int in [3, 4, 5]:
		s.boards[b] |= FarmState.Flag.RUG
	s.folk = [2, 10, 11]
	room.show_state(s)
	ok(not room.shows_nails(4) and not room.creaks(4), "a rug over the nails")
	s.boards[7] |= FarmState.Flag.NAILED
	room.show_state(s)
	ok(not room.shows_nails(7), "the table stands over them")
	s.table = 8
	room.show_state(s)
	ok(room.shows_nails(7), "and now it does not")
	ok(int(room.spot(&"his_chair").x) == s.his_chair() and int(room.spot(&"my_chair").x) == s.my_chair(), "the chairs go with it")
	room.point(_line(s, &"turn"))
	ok(room.found() == [&"breath"], "in the turn he hears everybody")
	# the key of his watch
	room.point(_line(s, &"window"))
	ok(room.found().has(&"key") and room.found().has(&"seen"), "it falls among them: %s" % [room.found()])
	for b in range(FarmState.HOLLOW.x, FarmState.HOLLOW.y): # whoever has a frame round them is whom the rules let him see
		s.folk = [b, 2 if b > 5 else 7, 4 if b > 7 else 9]
		room.show_state(s)
		room.point(_line(s, &"window"))
		var lit := false
		for i in 3:
			lit = lit or s.far(i, FarmPlace.KEY) <= 0.0
		ok(room.found().has(&"seen") == lit, "in the light of the crack with somebody at %d: %s" % [b, room.found()])
	for how: Array in [[&"rolls", 0.0, 2.0], [&"below", -9.0, -0.5], [&"up", 0.0, 1.0]]:
		room.key = how[0]
		for i in 240:
			room._process(1.0 / 60.0)
		var y := room.key_now().y
		ok(y > how[1] and y < how[2], "the key %s: %.2f" % [how[0], y])
	room.key = &"back"
	room._process(0.02)
	ok(not room.key_now().is_finite(), "and he has it again")
	s.folk = [2, 5, 7]
	room.show_state(s)
	room.point(_line(s, &"window"))
	ok(room.found().has(&"key") and not room.found().has(&"seen"), "nobody lies there")
	var kept := s
	s = FarmPlace.apply(FarmPlace.new_game(), FarmPlace.Job.RUG, 9)
	for at: int in [8, 9, 10, 11]:
		s = FarmPlace.apply(FarmPlace.new_game(), FarmPlace.Job.RUG, at)
		room.show_state(s)
		room.point(_line(s, &"window"))
		var kept_up := s.has(FarmPlace.KEY, FarmState.Flag.RUG)
		ok(room.found().has(&"key") != kept_up and (FarmRoom.key_at(1.0, room.crack_covered()).y > 0.0) == kept_up, "the rug at %d" % at)
	s = kept
	room.show_state(s)
	var was := FarmRoom.key_at(0.0, false)
	for i in range(1, 201): # it goes its way without a jump
		var now := FarmRoom.key_at(i / 200.0, false)
		ok(now.distance_to(was) < 0.12, "the key at %d: %s after %s" % [i, now, was])
		was = now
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
	_the_rest(room, s)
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
	print("CHECKED %d" % _checked)
	quit()


## The door, the clock, the table that is carried away, and the morning.
func _the_rest(room: FarmRoom, s: FarmState) -> void:
	var step := 1.0 / 60.0
	var v := Visit.new(s, 1)
	room.evening()
	ok(room.door == 0.0 and room.day == 0.0 and room.bare == 0.0, "in the evening it is shut and dark")
	v.officer.pose = &"outside"
	for i in 60:
		room.watch(v, step)
	ok(room.door == 0.0, "he only knocks")
	v.officer.pose = &"enter"
	var widest := 0.0
	for i in 96:
		room.watch(v, step)
		room._process(step)
		widest = maxf(widest, room.door)
	ok(widest > 0.95 and room.door == 0.0, "it opens for him and shuts behind him: %.2f %.2f" % [widest, room.door])
	ok(absf(room.lamp.position.x - FarmRoom.LAMP.x) > 0.001 and absf(room.lamp.position.x - FarmRoom.LAMP.x) < 0.3, "the lamp feels it: %.3f" % room.lamp.position.x)
	v.beat = &"leave"
	v.officer.pose = &"outside"
	widest = 0.0
	for i in 72:
		room.watch(v, step)
		widest = maxf(widest, room.door)
	ok(widest > 0.95 and room.door == 0.0, "and when he goes")
	# the clock
	room.still = 0.0
	widest = 0.0
	for i in 120:
		room._process(step)
		widest = maxf(widest, absf(room.things.pendulum.rotation.z))
	ok(widest > 0.2, "the pendulum goes")
	room.still = 1.0
	for i in 60:
		room._process(step)
	var hand := room.things.minute.rotation.z
	for i in 60:
		room._process(step)
		ok(room.things.pendulum.rotation.z == 0.0, "it hangs still when the clock has stopped")
	ok(room.things.minute.rotation.z == hand, "and so do the hands")
	room.still = 0.0
	# found: the table is carried away
	v.beat = &"table"
	v.officer.pose = &"point"
	var chairs := [room.things.chairs[0].global_position.x, room.things.chairs[1].global_position.x]
	var highest := 0.0
	for i in 270:
		room.watch(v, step)
		room._process(step)
		highest = maxf(highest, room.things.table.position.y)
	var at := room.things.table.position
	ok(room.bare == 1.0 and absf(at.x - s.table) >= 2.0, "it stands elsewhere: %.1f" % at.x)
	ok(highest > 0.19 and is_zero_approx(at.y), "it was lifted, and is put down")
	for i in 2:
		ok(absf(room.things.chairs[i].global_position.x - chairs[i]) < 2.2, "chair %d stays behind" % i)
	# the morning
	room.evening()
	ok(is_equal_approx(room.things.table.position.x, s.table) and is_equal_approx(room.things.chairs[0].position.x, FarmFurniture.SEAT) and room.things.chairs[0].position.z == 0.0, "everything is back")
	room.wake(0.0)
	ok(room.lifted != null and room.day == 0.0, "the board is ready")
	var under := room.lifted.position
	ok(is_equal_approx(under.x, room.lifted_board() + FarmRoom.GAP * 0.5) and under.y == 0.0, "in its place")
	room.wake(6.0)
	room._process(step)
	ok(room.lifted.position.x > under.x + 1.0 and room.dark == 1.0 and room.door == 1.0 and room.day > 0.6 and room.day < 1.0, "it is up, the lamp is out, the door open")
	ok(room.lamp.light_energy == 0.0, "no light from the lamp")
	room.wake(FarmRoom.AWAY + 1.0)
	ok(room.day == 1.0, "day")
	room.evening()
	room._process(step)
	ok(room.lifted == null and room.lamp.light_energy > 1.0 and room.creaks(room.lifted_board()) == s.creaks(room.lifted_board()), "and evening again")


func _line(s: FarmState, id: StringName) -> Dictionary:
	for b in FarmPlace.plan(s):
		if b.id == id:
			return b
	return {}
