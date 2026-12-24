class_name HorseMorning
extends Morning
## On tiptoe between the sleepers, and it gets light meanwhile. The one who never trusted the horse wakes up, and sees the
## hatch, the rope, and who is standing there. He has been right for four nights. Then he lies down again and says nothing.
## For that he gets a small horse. This one is empty.

const G := HorseBody.GROUND
const STEPS := 3.1 ## On tiptoe,
const AWAY := 4.6 ## and once the last of them is behind.
const DOUBTER_AT := Vector3(-3.4, G + 1.6, -1.6)
const HERE := Vector3(15.0, G, 0.9)
const GIFT := Vector3(14.1, G + 0.26, 1.35)

var _stage := "tiptoe"
var _stage_for := 0.0
var _shown := -1.0
var _night: Weather
var _day: Weather
var _birds: MorningBirds
var _toy: Node3D
var _up := 0.0


func begin(view_: PlaceView, size: float) -> void:
	super(view_, size)
	long = 14.0
	_night = Weather.grey(Weather.of_night(view.state.night))
	_day = Weather.morning()
	walker.visible = true
	# from wherever they had come to on tiptoe. Whoever was past the sleepers comes back once more
	var at := (view as HorseView).walker.position
	var way: Array[Vector3] = [Vector3(8.6, G, 1.4) if at == Vector3.ZERO else Vector3(clampf(at.x, 6.9, 23.5), G, at.z)]
	if way[0].x < 7.5:
		way[0].z = 1.1
	for p: Vector3 in [Vector3(18.6, G, -2.4), Vector3(14.4, G, -2.6)]:
		if at.x > p.x + 0.3:
			way.append(p)
	way.append(HERE)
	walker.put(way[0], way[1] - way[0])
	_take_way(way)
	_toy = walker._props["toy"].duplicate()
	add_child(_toy)
	_toy.scale = Vector3.ONE * size * 2.0
	_toy.position = GIFT
	_toy.rotation.y = PI - 0.35 # it looks at the big one
	_toy.visible = false
	view.rig.pace = 0.8
	view.rig.frame(Vector3(-5.5, G, -1), Vector3(23.0, 7.6, -1), 0.6, 0.22, 0.1)


func _go(dt: float, before: float) -> void:
	var horse := view as HorseView
	var k := smoothstep(0.3, 9.0, time)
	if absf(k - _shown) > 0.006 or (k == 1.0 and _shown < 1.0):
		_shown = k
		horse.let_in(Weather.mix(_night, _day, k))
	if _birds == null and time > 4.5:
		_birds = MorningBirds.new()
		_birds.from = Vector3(60, 15, -80)
		_birds.to = Vector3(-50, 25, -95)
		add_child(_birds)
	if _now(5.2, before) or _now(10.5, before):
		view.audio.cue("birds")
	if _now(9.6, before):
		view.audio.cue("rooster", -4.0)
	if _now(0.7, before) or _now(8.6, before):
		view.audio.cue("horse_snore", -3.0)
	if time >= long and not _stage in ["away", "gone"]:
		_to_road()
	_stage_for += dt
	var woken := false
	match _stage:
		"tiptoe":
			woken = time > 1.7
			if _walk(dt, STEPS, "", Vector3.ZERO):
				_next("seen")
				view.audio.cue("horse_creak", -8.0)
		"seen": # nobody moves
			woken = _stage_for < 2.1
			walker.watch_for = DOUBTER_AT
			_stand(dt, Vector3(-1.0, 0, 0.45))
			if _now(time - _stage_for + 2.1, before):
				view.audio.cue("soldier_grumble", -8.0)
			if _stage_for > 3.4:
				_next("gift")
		"gift":
			walker.gives = BodyRig.swell(_stage_for, 2.0, 0.5, 0.6)
			walker.offer(_stage_for > 0.1 and _stage_for < 1.1)
			_stand(dt, Vector3(-0.8, 0, 0.42))
			if _now(time - _stage_for + 1.1, before):
				_toy.visible = true
				view.audio.play("move", -8.0)
			if _stage_for > 2.0:
				_to_road()
		"away":
			if _walk(dt, AWAY if _gone > 9.0 else STEPS, "step" if _gone > 9.0 and time < long else "", Vector3.ZERO, -14.0):
				walker.visible = false
				_next("gone")
	_up = move_toward(_up, 1.0 if woken else 0.0, dt * 1.1)
	horse.asleep_still(dt, smoothstep(0.0, 1.0, _up), walker.position + Vector3(0, 1.6, 0), 1.0 - smoothstep(4.0, 9.0, time))


func _next(what: String) -> void:
	_stage = what
	_stage_for = 0.0


func _to_road() -> void:
	walker.gives = 0.0
	walker.offer(false)
	_toy.visible = true
	if _stage == "tiptoe":
		walker.put(HERE, Vector3.RIGHT)
	var way: Array[Vector3] = [walker.position]
	for p: Vector3 in [Vector3(15.6, 0, -2.4), Vector3(18.6, 0, -2.6), Vector3(23.5, 0, -3.0), Vector3(34.0, 0, -6.5), Vector3(46.0, 0, -9.0)]:
		way.append(p + Vector3(0, G, 0))
	_take_way(way)
	_next("away")


func finish() -> void:
	super()
	if not _stage in ["away", "gone"]:
		_to_road()
	view.rig.pace = 0.75 # the card lies over the right half
	view.rig.frame(Vector3(-5.5, G, -1), Vector3(29.5, 7.6, -1), 0.6, 0.22, 0.1)
