class_name HayMorning
extends Morning
## The hay moves, and somebody falls out of it. Straw in the hair and everywhere else. And Button is back, without the
## others: the dog knew all along. There is an apple for that, and then they go the same way.

const YARD := Farmyard.GROUND

var _stage := ""
var _stage_for := 0.0
var _shown := -1.0
var _night: Weather
var _day: Weather
var _from := Vector3.ZERO
var _tile := Vector3i.ZERO
var _birds: MorningBirds
var _dog: DogFigure
var _dog_at := Vector3.ZERO
var _dog_gaze := Vector3.RIGHT
var _x := 0.0


func begin(view_: PlaceView, size: float) -> void:
	super(view_, size)
	long = 13.5
	var s := view.state as HaystackState
	_night = Weather.grey(Weather.of_night(s.night))
	_day = Weather.morning()
	_from = view.hider.position
	_tile = s.seat[0]
	_x = clampf(_from.x, 3.0, 13.0)
	_dog = (view as HaystackView).dog
	_dog.visible = false
	view.rig.pace = 0.8
	view.rig.frame(Vector3(_x - 7.0, YARD, 0), Vector3(_x + 4.5, maxf(4.2, _from.y + 2.0), 0), 0.6, 0.14, 0.07)


func _go(dt: float, before: float) -> void:
	var hay := view as HaystackView
	var k := smoothstep(0.3, 9.0, time)
	if absf(k - _shown) > 0.006 or (k == 1.0 and _shown < 1.0):
		_shown = k
		hay.let_in(Weather.mix(_night, _day, k))
	if _birds == null and time > 4.0:
		_birds = MorningBirds.new()
		_birds.from = Vector3(50, 18, -80)
		_birds.to = Vector3(-60, 26, -90)
		add_child(_birds)
	if _now(1.6, before):
		view.audio.cue("rooster")
	if _now(5.0, before) or _now(10.5, before):
		view.audio.cue("birds")
	if time >= long and _stage != "road":
		_to_road()
	_stage_for += dt
	match _stage:
		"":
			var hider := view.hider
			hider.safe = true
			hider.act(dt, 0.0, 0.0, 0.2, "", 0.0, 0.25)
			if _now(0.6, before) or _now(1.2, before):
				hay.shed(_tile)
				view.audio.play("hay", -3.0)
			if time > 1.6:
				hider.visible = false
				walker.visible = true
				walker.creep = 1.0
				walker.put(_from, Vector3(-0.2, 0, 1.0))
				_take_way([_from, Vector3(_from.x, _from.y, 0.9), Vector3(lerpf(_from.x, _x, 0.6), lerpf(_from.y, YARD, 0.75), 1.5), Vector3(_x, YARD, 2.1)])
				view.audio.play("sag", -3.0)
				hay.shed(_tile)
				_next("fall")
		"fall": # slowly out, and then all at once
			if _walk(dt, 2.5 + 9.0 * _stage_for, "", Vector3(-0.2, 0, 1.0)):
				hay.shed(Vector3i(int(_x), 9, 0))
				view.audio.play("hay", -2.0)
				_next("sit")
		"sit":
			walker.creep = 1.0 - smoothstep(0.35, 0.95, _stage_for)
			_stand(dt, Vector3(-0.25, 0, 1.0))
			if _stage_for > 1.0:
				walker.does("shake")
				_next("shake")
		"shake":
			_stand(dt, Vector3(-0.25, 0, 1.0))
			if _now(time - _stage_for + 0.3, before):
				hay.shed(Vector3i(int(_x), 8, 0))
			if _stage_for > 1.2:
				walker.does("straw")
				_next("straw")
		"straw":
			walker.watch_for = _dog_at + Vector3(0, 0.8, 0) if _stage_for > 1.2 else HiderFigure.NOWHERE
			_stand(dt, Vector3(-0.25 if _stage_for < 1.3 else -1.0, 0, 0.8))
			if _stage_for > 2.2:
				_next("apple")
		"apple":
			walker.gives = BodyRig.swell(_stage_for, 2.5, 0.5, 0.5)
			walker.offer(_stage_for > 0.15 and _stage_for < 1.5)
			walker.watch_for = _dog_at + Vector3(0, 0.9, 0)
			_stand(dt, Vector3(-1.0, 0, 0.3))
			if _now(time - _stage_for + 1.5, before):
				view.audio.cue("dog_pant", 2.0)
			if _stage_for > 2.5:
				_to_road()
		"road":
			_walk(dt, 3.4, "step_straw" if time < long else "", Vector3.ZERO, -10.0)
			var small := 1.0 + 0.014 * maxf(0.0, -walker.position.z - 3.0)
			walker.scale = Vector3.ONE * HaystackView.SIZE * small
			_dog.scale = walker.scale
	_move_dog(dt, before)


## Button comes round the stack by itself, sits down, and would like to know what is in the pocket.
func _move_dog(dt: float, before: float) -> void:
	if _now(3.0, before):
		_dog_at = Vector3(_x - 13.0, YARD, 1.2)
		_dog.place(_dog_at)
		_dog.visible = true
		view.audio.play("bark", -6.0)
	if not _dog.visible:
		return
	var to := _dog_at
	if _stage == "road": # at heel, a little ahead when there is something to see
		to = _on_way(maxf(0.0, _gone + 1.6 + 1.2 * sin(time * 0.8))) + Vector3(0, 0, 1.25 if walker.position.z > -8.0 else 0.6)
	else:
		to = Vector3(_x - 1.75, YARD, 2.25)
	var speed := 5.4 if _stage != "road" else 4.6
	var step := (to - _dog_at).limit_length(speed * dt)
	_dog_at += step
	var here := step.length() < 0.5 * dt
	if not here:
		_dog_gaze = step.normalized()
	elif _stage != "road":
		_dog_gaze = Vector3(1, 0, 0.15)
	_dog.master = walker.position + Vector3(0, 2.0, 0)
	_dog.mood = "beg" if here and _stage != "road" else ""
	_dog.act(dt, _dog_at, _dog_gaze, false, false, 1.0)


func _next(what: String) -> void:
	_stage = what
	_stage_for = 0.0


func _to_road() -> void:
	var yard := (view as HaystackView).yard
	if not walker.visible:
		walker.put(Vector3(-3.0, YARD, 1.5), Vector3.LEFT)
		walker.visible = true
	view.hider.visible = false
	walker.creep = 0.0
	walker.gives = 0.0
	walker.offer(false)
	walker._doing = ""
	var way: Array[Vector3] = [walker.position]
	for i in 41:
		way.append(yard.track_at(1.0 - i / 40.0 * 0.7))
	_take_way(way)
	if not _dog.visible:
		_dog_at = walker.position + Vector3(-1.6, 0, 0.6)
		_dog.place(_dog_at)
		_dog.visible = true
	view.rig.pace = 0.55
	view.rig.frame(Vector3(-9.0, YARD, 0), Vector3(17.0, 9.0, 0), 0.4, 0.2, 0.09)
	_next("road")


func finish() -> void:
	super()
	if _stage != "road":
		_to_road()
