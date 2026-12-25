extends RefCounted
## The camera of the farmhouse may be as slow as it likes, but whoever can still make a sound is in the picture with their ring, for
## as long as the player can do something about it: in every beat, wherever the table stands and wherever the three lie, in a small
## window and in a very wide one. Nothing that has to be seen is behind paper. There is one cut, and with calm on nothing moves.

const DT := 0.08
const WINDOWS: Array[Vector2] = [Vector2(1024, 640), Vector2(1440, 900), Vector2(1920, 1080), Vector2(3440, 1440)]
const RING := 34.0 ## Pixels around the place of a ring.

var passed := 0
var failures: Array[String] = []
var notes: Array[String] = []

var _beats: Dictionary[StringName, bool] = {}
var _closest := INF


func run() -> bool:
	var was: bool = Settings.get_value("calm")
	Settings._values["calm"] = false # only in memory: put() would write in the progress of whoever runs the tests
	var places := _places()
	var n := 0
	# every place of the three, and every table in every window
	for table in range(FarmPlace.TABLE_FROM, FarmPlace.TABLE_TO + 1):
		for window in WINDOWS:
			_watch(window, table, places[n * 7 % places.size()], n)
			n += 1
	for i in range(0, places.size(), 6):
		_watch(WINDOWS[i % 4], FarmPlace.TABLE_FROM + i % 5, places[i], i, i % 2 == 0)
	for beat: StringName in [&"arrive", &"sit", &"milk", &"dresser", &"window", &"stove", &"again", &"turn", &"leave", &"table"]:
		check(_beats.has(beat), "no visit came to the beat " + beat)
	_closer()
	Settings._values["calm"] = true
	_calm()
	Settings._values["calm"] = was
	notes.append("the smallest room around a ring: %.0f pixels" % _closest)
	return true


func check(ok: bool, text: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(text)


func _places() -> Array[Array]:
	var out: Array[Array] = []
	for a in range(FarmState.HOLLOW.x, FarmState.HOLLOW.y):
		for b in range(a + 2, FarmState.HOLLOW.y):
			for c in range(b + 2, FarmState.HOLLOW.y):
				out.append([[a, b, c], [c, a, b], [b, c, a]][out.size() % 3])
	return out


## Where BreathMarks draws it.
func _ring(at: Vector2, window: Vector2, asks: bool) -> Vector2:
	return at.clamp(Vector2(46, 90), Vector2(window.x - 46, window.y - (FarmHud.EARTH + 46.0 if asks else 90.0)))


func _paper(window: Vector2) -> Rect2:
	return Rect2(window.x - 330, 60, 306, 180)


func _begin(window: Vector2, table: int, folk: Array, seed_: int, messy := false) -> Array:
	# a tidy kitchen, so that the visit goes on to the end; or one as it was found, where he has written enough before that
	var s := FarmPlace.new_game()
	s.table = table
	s.folk.assign(folk)
	if not messy:
		s.clues.clear()
		for b in FarmPlace.CREAKING:
			s.boards[b] = 0
		if seed_ % 4 == 3:
			s.boards[FarmPlace.KEY] |= FarmState.Flag.RUG # then the key does not fall
	var bot := FarmBot.new()
	bot.visit = Visit.new(s, seed_)
	var lens := FarmLens.new()
	lens.aspect = window.x / window.y
	lens.begin(bot.visit)
	lens.leave_room(window, _paper(window))
	lens.snap()
	return [bot, lens]


## One visit, and the first thing that was wrong in it. deaf: nobody holds their breath, and it ends badly.
func _watch(window: Vector2, table: int, folk: Array, seed_: int, deaf := false) -> void:
	var name_ := "%d x %d, table %d, folk %s" % [int(window.x), int(window.y), table, folk]
	var both := _begin(window, table, folk, seed_, deaf)
	var bot: FarmBot = both[0]
	var lens: FarmLens = both[1]
	var v := bot.visit
	bot.never_holds = deaf
	var wrong := {}
	var due: Array[float] = [0.0, 0.0, 0.0]
	var hidden := 0.0
	var was := lens.camera.position
	var cuts := 0
	var fastest := 0.0
	var after := 0.0
	while after < 8.0 and v.t < 600.0:
		if not v.answers.is_empty() and v.answer_left < 0.6:
			v.answer(bot._choose())
		v.step(DT * lens.pace, bot._holds())
		lens.leave_room(window, _paper(window))
		lens.watch(v, DT)
		_beats[v.beat] = true
		if lens.cuts == cuts:
			fastest = maxf(fastest, was.distance_to(lens.camera.position) / DT)
		cuts = lens.cuts
		was = lens.camera.position
		if v.over != &"":
			after += DT
			continue
		if v.beat == &"table":
			continue
		var low := FarmHud.EARTH if not v.answers.is_empty() else FarmLens.LOW - 10.0
		var clear := Rect2(0, 0, window.x, window.y - low)
		for i in 3:
			var ring := _ring(lens.on_screen(Vector3(folk[i] + 1.0, -lens.hollow + 0.62, FarmLens.LIE)) * window, window, not v.answers.is_empty())
			var room := minf(minf(ring.x, window.x - ring.x), minf(ring.y - 60.0, clear.end.y - ring.y))
			_closest = minf(_closest, room)
			if room < RING * 0.7:
				wrong["%s: a ring is cut off" % v.beat] = v.t
			var whole := clear.has_point(lens.on_screen(Vector3(folk[i] + 0.1, -0.8, FarmLens.LIE)) * window) and clear.has_point(lens.on_screen(Vector3(folk[i] + 1.9, -0.8, FarmLens.LIE)) * window)
			# only while the key falls may somebody be outside, and not with a cough on its way
			var close: bool = lens.shot == &"key" and lens._back <= 0.0 and v.folk[i].cough <= FarmLens.COMING
			due[i] = 0.0 if whole or close else due[i] + DT
			if due[i] > (1.8 if v.beat == &"window" else 0.0):
				wrong["%s: %s is not in the picture" % [v.beat, v.folk[i].id]] = v.t
		if v.officer.pose in [&"peer", &"listen"] and due.max() > 0.0:
			wrong["%s: he listens, and not all three are there" % v.beat] = v.t
		if v.officer.pose == &"outside" or lens.shot == &"under" or lens.shot == &"key" and lens._back < 1.0:
			hidden = 0.0
			continue
		var head := lens.on_screen(lens._head) * window
		# he may pass behind it, or get up under it, for a moment; he may not stay there
		hidden = hidden + DT if _paper(window).has_point(head) or not clear.has_point(head) or head.y < 60.0 else 0.0
		if hidden > 1.2:
			wrong["%s: his head is behind paper" % v.beat] = v.t
		if not clear.has_point(lens.on_screen(lens._boots()) * window):
			wrong["%s: his boots are not in the picture" % v.beat] = v.t
	check(wrong.is_empty(), "%s: %s" % [name_, wrong])
	check(fastest < 30.0, "%s: the camera jumps, %.1f a second" % [name_, fastest])
	check(lens.cuts == 1, "%s: %d cuts" % [name_, lens.cuts])
	check((lens.black > 0.99) == (v.over == &"found"), "%s: black at the end of %s" % [name_, v.over])
	lens.free()


## The push-in is there, and at no moment fast enough to be noticed.
func _closer() -> void:
	var both := _begin(Vector2(1440, 900), 6, [5, 7, 10], 1)
	var bot: FarmBot = both[0]
	var lens: FarmLens = both[1]
	var from := 0.0
	var to := 0.0
	var fastest := 0.0
	while bot.visit.over == &"" and bot.visit.beat != &"leave":
		if not bot.visit.answers.is_empty() and bot.visit.answer_left < 0.6:
			bot.visit.answer(bot._choose())
		bot.visit.step(DT * lens.pace, bot._holds())
		lens.leave_room(Vector2(1440, 900), _paper(Vector2(1440, 900)))
		lens.watch(bot.visit, DT)
		if bot.visit.beat == &"turn":
			to = lens._now[FarmLens.TALL]
			from = maxf(from, to)
			fastest = maxf(fastest, absf(lens._speed[FarmLens.TALL]) / to)
	check(to < from * 0.82, "the push-in at the turn: from %.2f to %.2f" % [from, to])
	check(fastest < 0.05, "the push-in can be seen: %.3f a second" % fastest)
	notes.append("the turn: from %.2f to %.2f high, at most %.1f %% a second" % [from, to, fastest * 100.0])
	lens.free()


func _calm() -> void:
	for window in WINDOWS:
		var both := _begin(window, 5, [2, 6, 11], 3)
		var bot: FarmBot = both[0]
		var lens: FarmLens = both[1]
		var at := lens.camera.position
		var moved := 0.0
		var time := true
		while bot.visit.over == &"":
			if not bot.visit.answers.is_empty() and bot.visit.answer_left < 0.6:
				bot.visit.answer(bot._choose())
			bot.visit.step(DT, bot._holds())
			lens.leave_room(window, _paper(window))
			lens.watch(bot.visit, DT)
			moved = maxf(moved, at.distance_to(lens.camera.position))
			time = time and lens.pace == 1.0
		check(moved < 0.02, "calm, %s: the camera moves %.2f" % [window, moved])
		check(time, "calm: slow motion")
		check(lens.cuts == 0, "calm: a cut")
		lens.free()
