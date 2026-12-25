extends RefCounted
## The camera of the farmhouse may be as slow and as close as it likes, but what the player has to act on is in the picture, there is
## one cut, and with calm on nothing moves.

const Stub := preload("res://tests/farm_stub.gd")
const DT := 1.0 / 30.0

var passed := 0
var failures: Array[String] = []
var notes: Array[String] = []


func run() -> bool:
	for aspect: float in [1.6, 16.0 / 9.0, 4.0 / 3.0, 21.0 / 9.0]:
		for folk: Array in [[2, 6, 11], [3, 5, 7], [7, 9, 11]]:
			for ending: StringName in [&"clean", &"suspicious", &"found"]:
				_watch(aspect, folk, ending, Rect2(0, 0, 1, 1))
	_watch(1.6, [2, 6, 11], &"clean", Rect2(0.0, 0.08, 0.76, 0.8))
	_closer()
	var was: bool = Settings.get_value("calm")
	Settings.put("calm", true)
	_calm()
	Settings.put("calm", was)
	return true


func check(ok: bool, text: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(text)


func _visit(folk: Array, ending: StringName) -> Stub:
	var v := Stub.new()
	var list: Array[int] = []
	list.assign(folk)
	v.state.folk = list
	v.ending = ending
	return v


func _in(lens: FarmLens, at: Vector3, open: Rect2) -> bool:
	return open.grow(0.002).has_point(lens.on_screen(at))


func _watch(aspect: float, folk: Array, ending: StringName, open: Rect2) -> void:
	var name_ := "%.2f %s %s" % [aspect, folk, ending]
	var lens := FarmLens.new()
	lens.aspect = aspect
	lens.open = open
	var v := _visit(folk, ending)
	lens.begin(v)
	var boots := true
	var below := true
	var crack := true
	var smooth := true
	var fastest := 0.0
	var due: Array[float] = [0.0, 0.0, 0.0]
	var was := lens.camera.position
	var cuts := 0
	var after := 0.0
	while after < 8.0:
		v.step(DT * lens.pace)
		lens.watch(v, DT)
		if v.over != &"":
			after += DT
		else:
			var at := lens._boots()
			boots = boots and lens.shot == &"key" or boots and _in(lens, at + Vector3(-0.3, 0.0, 0.2), open) and _in(lens, at + Vector3(0.3, 0.6, 0.0), open)
			if v.officer.pose == &"peer":
				crack = crack and _in(lens, Vector3(FarmLens.CRACK, 0.0, FarmLens.CRACK_Z), open)
			for i in 3:
				# from the moment that a cough begins to be dangerous there is a second for the camera to get there
				var in_light: bool = v.officer.pose == &"peer" and lens._far_from_crack(v.state.folk[i]) <= FarmLens.HEARS
				due[i] = due[i] + DT if v.folk[i].cough > FarmLens.COMING or in_light else 0.0
				if due[i] > 1.0 or in_light:
					below = below and _in(lens, Vector3(v.state.folk[i] + 0.1, -0.7, FarmLens.LIE), open) and _in(lens, Vector3(v.state.folk[i] + 1.9, -0.7, FarmLens.LIE), open)
		if lens.cuts == cuts:
			fastest = maxf(fastest, was.distance_to(lens.camera.position) / DT)
		cuts = lens.cuts
		was = lens.camera.position
		smooth = smooth and lens.camera.position.is_finite()
	check(boots, name_ + ": his boots left the picture")
	check(below, name_ + ": somebody coughed outside the picture")
	check(crack, name_ + ": his eye at the crack left the picture")
	check(smooth and fastest < 14.0, name_ + ": the camera jumps, %.1f a second" % fastest)
	check(lens.cuts == 1, name_ + ": %d cuts" % lens.cuts)
	check((lens.black > 0.99) == (ending == &"found"), name_ + ": black at the end")
	lens.free()


## The push-in is there, and at no moment fast enough to be noticed.
func _closer() -> void:
	var lens := FarmLens.new()
	lens.aspect = 1.6
	var v := _visit([5, 7, 9], &"clean")
	lens.begin(v)
	var from := 0.0
	var least := INF
	var fastest := 0.0
	while v.beat != &"leave":
		v.step(DT)
		lens.watch(v, DT)
		if v.beat == &"again" and v.t > 110.0 and from == 0.0:
			from = lens._now[FarmLens.TALL]
		if from > 0.0 and v.beat != &"leave":
			var tall: float = lens._now[FarmLens.TALL]
			fastest = maxf(fastest, absf(lens._speed[FarmLens.TALL]) / tall)
			least = minf(least, tall)
	check(least < from * 0.8, "the push-in at the turn: from %.2f to %.2f" % [from, least])
	check(fastest < 0.06, "the push-in can be seen: %.3f a second" % fastest)
	lens.free()


func _calm() -> void:
	var lens := FarmLens.new()
	lens.aspect = 1.6
	var v := _visit([2, 6, 11], &"suspicious")
	lens.begin(v)
	var at := lens.camera.position
	var still := true
	var time := true
	while v.over == &"":
		v.step(DT)
		lens.watch(v, DT)
		still = still and at.distance_to(lens.camera.position) < 0.02
		time = time and lens.pace == 1.0
	check(still, "calm: the camera moves")
	check(time, "calm: slow motion")
	check(lens.cuts == 0, "calm: a cut")
	lens.free()
