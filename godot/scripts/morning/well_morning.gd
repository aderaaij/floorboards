class_name WellMorning
extends Morning
## The rain has stopped. Up the well, over the rim, a good stretch, a look at the rabbit, and off along the road by which
## he always came.

const RIM := 0.86

var _night: Weather
var _day: Weather
var _shown := -1.0
var _stage := ""
var _stage_for := 0.0
var _birds: MorningBirds
var _well := Vector3.ZERO


func begin(view_: PlaceView, size: float) -> void:
	super(view_, size)
	long = 13.0
	var s := view.state
	_night = Weather.grey(Weather.of_night(s.night))
	_day = Weather.morning()
	_well = Vector3(s.well.x + 0.5, 0, -s.well.y - 0.55)
	var tiles := _tunnel(s)
	var points: Array[Vector3] = []
	for t in tiles:
		points.append(MeshKit.at(t) + Vector3(0, -0.47, 0.02))
	_take_way(points)
	view.rig.pace = 0.8
	_look(points[0], 1.5)


## The tiles from where they sat to the bottom of the well. Boards and clay are only in the way of others.
static func _tunnel(s: GameState) -> Array[Vector3i]:
	var from: Dictionary[Vector3i, Vector3i] = {s.player: s.player}
	var next: Array[Vector3i] = [s.player]
	var out: Array[Vector3i] = [s.player]
	while not next.is_empty():
		var p: Vector3i = next.pop_front()
		if p.x == s.well.x and p.z == s.well.y:
			out.clear()
			while p != s.player:
				out.push_front(p)
				p = from[p]
			out.push_front(s.player)
			return out
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
			var q := p + d
			if s.inside(q) and q.y > Sim.SURFACE and not from.has(q) and not s.tile(q) in [Sim.Tile.DIRT, Sim.Tile.STONE]:
				from[q] = p
				next.append(q)
	return out


## Both the one who comes out and the sky.
func _look(at: Vector3, room: float) -> void:
	view.rig.frame(Vector3(minf(at.x, _well.x) - room, minf(at.y, -1.0), _well.z), Vector3(maxf(at.x, _well.x) + room, 6.0, _well.z), 1.0, 0.12, 0.05)


func _go(dt: float, before: float) -> void:
	var k := smoothstep(0.3, 9.0, time)
	if absf(k - _shown) > 0.006 or (k == 1.0 and _shown < 1.0):
		_shown = k
		(view as WellView).world.set_weather(Weather.mix(_night, _day, k))
	if _birds == null and time > 3.0:
		_birds = MorningBirds.new()
		add_child(_birds)
	if _now(3.4, before) or _now(9.0, before):
		view.audio.cue("birds")
	if time >= long and _stage != "road":
		_to_road()
	_stage_for += dt
	match _stage:
		"":
			view.hider.safe = true
			view.hider.watch_for = _well + Vector3(0, 3, 0)
			view.hider.act(dt, 0.0, 0.0, 0.3, "", 0.0, 0.25)
			if time > 1.3:
				walker.put(view.hider.position, Vector3(_well.x - view.hider.position.x, 0, 0.2))
				walker.creep = 1.0
				walker.visible = true
				view.hider.visible = false
				view.audio.cue("cloth")
				_next("creep")
		"creep":
			var there := _walk(dt, maxf(2.2, _way_long() / 2.0), "step_earth", Vector3.ZERO, -16.0)
			if there:
				var foot := walker.position
				_take_way([foot, Vector3(_well.x, foot.y, _well.z), Vector3(_well.x, -0.35, _well.z)])
				view.rig.pace = 0.7
				view.rig.frame(Vector3(_well.x - 6.0, -2.4, _well.z), Vector3(_well.x + 5.0, 5.2, _well.z), 0.4, 0.14, 0.03)
				_next("climb")
		"climb":
			walker.creep = move_toward(walker.creep, 0.0, dt * 4.0)
			walker.climbing = move_toward(walker.climbing, 1.0, dt * 5.0)
			walker.watch_for = _well + Vector3(0, 5, -2)
			if _walk(dt, maxf(2.6, _way_long() / 2.6), "step_wood", Vector3.FORWARD, -13.0):
				_take_way([walker.position, Vector3(_well.x - 0.15, RIM - 0.1, _well.z + 0.1), Vector3(_well.x - 0.75, RIM, _well.z + 0.15), Vector3(_well.x - 1.35, 0.0, _well.z + 0.2)])
				view.audio.cue("cloth")
				_next("rim")
		"rim":
			walker.climbing = move_toward(walker.climbing, 0.0, dt * 2.4)
			if _walk(dt, 2.7, "", Vector3(-1, 0, 0.35)):
				view.audio.play("step_earth", -8.0)
				_next("stretch")
		"stretch":
			walker.stretch = BodyRig.swell(_stage_for - 0.25, 1.5, 0.5, 0.5)
			if _now(time - _stage_for + 0.5, before):
				view.audio.cue("hider_sigh", -3.0)
			walker.watch_for = Vector3(27.0 if _stage_for > 1.9 else 14.0, 1.5, -16.0) if _stage_for > 1.5 else HiderFigure.NOWHERE
			_stand(dt, Vector3(-0.35 if _stage_for < 1.9 else 0.35, 0, 1.0))
			if _stage_for > 2.7:
				view.rig.pace = 0.55
				view.rig.frame(Vector3(3.0, -3.4, _well.z), Vector3(33.0, 9.0, _well.z), 0.6, 0.06, 0.05)
				_to_road()
		"road":
			_walk(dt, 1.75, "step_earth" if time < long else "")
			# the eye loses them more slowly than the road does
			walker.scale = Vector3.ONE * (1.0 + 0.018 * maxf(0.0, -walker.position.z - 5.0))


func _next(what: String) -> void:
	_stage = what
	_stage_for = 0.0


func _to_road() -> void:
	var scenery := (view as WellView).scenery
	var from := walker.position if walker.visible else Vector3(_well.x - 6.0, 0, _well.z)
	walker.visible = true
	walker.creep = 0.0
	walker.climbing = 0.0
	walker.stretch = 0.0
	view.hider.visible = false
	var way: Array[Vector3] = [from]
	for i in range(0, 41):
		var p := scenery.road_at(1.0 - i / 40.0 * 0.75)
		if i == 0: # out of the yard by the side
			way.append(Vector3(maxf(p.x, 4.0), 0, minf(p.z, -3.4)))
		way.append(p)
	_take_way(way)
	_next("road")


func finish() -> void:
	super()
	if _stage != "road":
		walker.put(Vector3(_well.x - 6.0, 0, _well.z), Vector3.LEFT)
		_to_road()
	view.rig.pace = 0.8
	view.rig.frame(Vector3(3.0, -3.4, _well.z), Vector3(33.0, 9.0, _well.z), 0.6, 0.06, 0.05)
