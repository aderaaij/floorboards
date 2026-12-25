extends SceneTree
## The four parts of the farmhouse, played without a picture. See test_farm_people.gd. Whatever the rules say, everybody has a body that can do it.

const Bot := preload("res://tests/farm_bot.gd")
const DT := 1.0 / 30.0
const HIS: Array[StringName] = [&"enter", &"wipe", &"walk", &"shift", &"sit", &"write", &"look_up", &"wait", &"stand", &"still", &"listen", &"watch", &"wind", &"slip", &"kneel",
	&"peer", &"bend", &"look_out", &"warm", &"pen_down", &"glass_up", &"watch_up", &"lean", &"point", &"turn_round", &"nod", &"outside"]
const MINE: Array[StringName] = [&"stand", &"think", &"walk", &"pump", &"reach", &"wire", &"kettle", &"sit"]


## A visit in which nothing happens but what is asked.
class Stub extends RefCounted:
	signal heard(kind: StringName, board: int, loud: float)
	var beat: StringName = &"sit"
	var officer := {"board": 6.0, "pose": &"sit", "looks_at": &"farmer", "mood": 0.1}
	var farmer := {"board": 4.0, "pose": &"stand", "carries": &""}
	var said := {"id": &"", "who": &""}
	var folk: Array[Dictionary] = []
	var notes: Array[Dictionary] = []
	var over: StringName = &""
	var state := FarmPlace.new_game()

	func _init() -> void:
		for i in 3:
			folk.append({"breath": 1.0, "cough": 0.0, "state": &"calm"})


var _checked := 0


func _initialize() -> void:
	create_timer(120.0).timeout.connect(quit.bind(2))
	_run()


func ok(right: bool, what: String) -> bool:
	_checked += 1
	if not right:
		print("WRONG ", what)
	return right


func _run() -> void:
	await process_frame
	_poses()
	_faces()
	_turn()
	for how: StringName in [&"wire", &"gone", &"own_key", &"look_there", &"rug"]:
		_key(how)
	_morning()
	print("CHECKED %d" % _checked)
	quit()


func _people() -> FarmPeople:
	var p := FarmPeople.new()
	root.add_child(p)
	p.open(null)
	return p


func _whole(p: FarmPeople) -> bool:
	var all: Array[Node3D] = [p.officer.rig.head, p.farmer.rig.head]
	for h in p.officer.hands + p.farmer.hands:
		all.append(h)
	for t in p.officer.things + p.farmer.things:
		all.append(t)
	for f in p.folk:
		all.append_array([f._rig.head, f.fingers[0], f.fingers[1]])
	return all.all(func(n: Node3D) -> bool: return n.global_transform.is_finite() and n.global_position.length() < 60.0 and n.global_basis.get_scale().length() < 12.0)


func _poses() -> void:
	var p := _people()
	var v := Stub.new()
	for his in HIS:
		v.officer.pose = his
		v.officer.board = 12.0 if his in [&"watch", &"wind", &"slip", &"kneel", &"peer", &"bend", &"look_out"] else 3.0 if his == &"warm" else 6.0
		var right := true
		for i in 75:
			p.play(v, DT)
			right = right and _whole(p)
		ok(right, "he can %s" % his)
		if p.officer.visible and his != &"walk":
			for b in p.officer.boots():
				ok(b.y > 0.0 and b.y < 0.5, "his boots are on the floor when he does %s: %.2f" % [his, b.y])
	v.officer.pose = &"sit"
	v.officer.board = 6.0
	for my in MINE:
		v.farmer.pose = my
		v.farmer.board = {&"pump": 9.0, &"reach": 10.0, &"wire": 11.0, &"sit": 8.0}.get(my, 4.0)
		var right := true
		for i in 90:
			p.play(v, DT)
			right = right and _whole(p)
		ok(right, "the farmer can %s" % my)
	p.free()


## Both eyes for us, whatever happens, and a hand at the mouth only when it has a reason.
func _faces() -> void:
	var p := _people()
	for places: Array in [[5, 7, 10], [2, 4, 6], [11, 9, 3], [3, 11, 5]]:
		var v := Stub.new()
		v.state.folk.assign(places)
		v.farmer.pose = &"sit"
		v.farmer.board = 8.0
		for state: StringName in [&"calm", &"short", &"holding", &"coughing"]:
			for f in v.folk:
				f.state = state
				f.breath = 0.3 if state == &"short" else 0.8
				f.cough = 0.8 if state == &"coughing" else 0.0
			for board: float in [1.0, 6.0, 12.0]:
				v.officer.board = board
				v.officer.pose = &"stand"
				for i in 60:
					p.play(v, DT)
				for f in p.folk:
					var face := f._rig.head.global_basis.z.normalized()
					ok(face.z > 0.8, "a face is seen: %s %s, he at %d: %.2f" % [state, FarmBelow.Who.find_key(f.who), board, face.z])
					var near := minf(f.hand_at(0).distance_to(f.mouth_at()), f.hand_at(1).distance_to(f.mouth_at()))
					if state in [&"calm", &"short"]:
						ok(near > 0.25, "no hand on the face when %s: %.2f" % [state, near])
					else:
						ok(near < 0.35, "a hand at the mouth when %s: %.2f" % [state, near])
	p.free()


## He does not move, and you cannot help it.
func _turn() -> void:
	var p := _people()
	var v := Stub.new()
	v.farmer.pose = &"sit"
	v.farmer.board = 8.0
	v.officer.pose = &"write"
	for i in 900:
		p.play(v, DT)
	ok(p.officer.book_out and p.officer.pose_now == &"writes", "he has unpacked and writes: %s" % p.officer.pose_now)
	var bent := p.officer.eye_at().y
	v.beat = &"turn"
	v.officer.pose = &"pen_down"
	for i in 90:
		p.play(v, DT)
	ok(p.officer.eye_at().y > bent + 0.02, "he sits up: %.3f after %.3f" % [p.officer.eye_at().y, bent])
	ok(absf(p.officer.pen.global_basis.y.normalized().x) > 0.999, "the pen lies straight")
	for i in 60:
		p.play(v, DT)
	var his := 0.0
	var mine := 0.0
	var his_was := p.officer.hands[0].global_position + p.officer.rig.head.global_position
	var mine_was := p.farmer.hands[1].global_position + p.farmer.rig.head.global_position
	for i in 90:
		p.play(v, DT)
		var his_is := p.officer.hands[0].global_position + p.officer.rig.head.global_position
		var mine_is := p.farmer.hands[1].global_position + p.farmer.rig.head.global_position
		his += his_is.distance_to(his_was)
		mine += mine_is.distance_to(mine_was)
		his_was = his_is
		mine_was = mine_is
	ok(his < 0.02 and mine > 0.2, "he is still, the farmer is not: %.3f and %.3f" % [his, mine])
	p.free()


## A whole real visit, with each of the answers about the key.
func _key(how: StringName) -> void:
	var s := FarmPlace.new_game()
	s.clues.clear()
	s.folk.assign([5, 7, 10])
	s.blankets.assign([true, true, true])
	for b in FarmState.BOARDS: # a good evening's work, so that he does not find them before the window
		s.boards[b] &= ~FarmState.Flag.CREAKS
	if how == &"rug":
		s = FarmPlace.apply(s, FarmPlace.Job.RUG, 9)
	var v := Visit.new(s, 5)
	v.times = FarmTalk.time_of
	var bot := Bot.new()
	bot.visit = v
	bot.plan = {&"key": how}
	var p := _people()
	var whole := true
	var where := ""
	var was: Dictionary = {}
	var worst := 0.0
	var saw := {}
	var lowest := 1.0
	var farthest := 0.0
	var kept_kneeling := false
	var back_for := 0.0
	var asked := false
	var guard := 0
	while v.over == &"" and guard < 12000:
		guard += 1
		if not v.answers.is_empty() and v.answer_left < 0.86:
			asked = asked or v.question == &"key"
			v.answer(bot._choose())
		v.step(DT, bot._holds())
		p.play(v, DT)
		whole = whole and _whole(p)
		saw[p.officer.pose_now] = true
		saw[p.farmer.pose_now] = true
		if v.key in [&"below", &"up", &"back"]:
			lowest = minf(lowest, p.officer.key.global_position.y)
		if v.key == &"rolls" and p.officer.key.visible:
			farthest = maxf(farthest, absf(p.officer.key.global_position.x - FarmPlace.KEY))
		if v.key == &"back":
			back_for += DT
		if v.beat == &"stove" and v.said.id != &"" and p.officer.pose_now in [&"kneels"]:
			kept_kneeling = true
		for h in p.officer.hands + p.farmer.hands:
			var at := h.global_position
			if was.has(h) and p.officer.visible and at.distance_to(was[h]) > worst:
				worst = at.distance_to(was[h])
				where = "%s %.1f / %s %.1f, %s %s" % [p.officer.pose_now, p.officer.pose_for, p.farmer.pose_now, p.farmer.pose_for, v.beat, "his" if h in p.officer.hands else "mine"]
			was[h] = at
	ok(whole, "%s: nobody falls apart" % how)
	ok(worst < 0.6, "%s: no hand jumps: %.2f at %s" % [how, worst, where])
	ok(farthest < 2.5, "%s: it rolls from his hand to the crack, not from anywhere: %.2f" % [how, farthest])
	ok(not kept_kneeling, "%s: he does not stay on his knees" % how)
	if v.over == &"found" and v.key == &"his":
		print("%s: found before the window" % how)
		p.free()
		return
	ok(how == &"rug" or asked and saw.has(&"kneels") and lowest < -1.0, "%s: he looks after it, %.2f deep: %s" % [how, lowest, v.over])
	if v.key == &"back" and back_for > 6.0:
		ok(saw.has(&"finds") and p.officer.has_key, "%s: he has it again" % how)
	elif how in [&"gone", &"own_key"]:
		ok(not p.officer.has_key and p.officer.key.global_position.y < -1.0, "%s: it still lies there" % how)
	if how == &"wire":
		ok(saw.has(&"fishes"), "the farmer goes on his knees for it")
	print("%s: %s, key %s, worst step of a hand %.2f" % [how, v.over, v.key, worst])
	p.free()


func _morning() -> void:
	var p := _people()
	var s := FarmPlace.new_game()
	for i in 60:
		p.idle(s, DT)
	ok(not p.officer.visible, "nobody has come yet")
	var right := true
	for i in 200:
		p.morning(s, i * DT, DT)
		right = right and _whole(p)
	ok(right and p.farmer.board.global_position.y > 0.2, "the board is up: %.2f" % p.farmer.board.global_position.y)
	p.free()
