class_name BarrelMorning
extends Morning
## Up through the wine, out of the hatch, and a hiccup. Nobody spends four nights in there for nothing. Down the ladder, past
## the cat, up the steps into the light, and by the windows from the other side.

const LID := BarrelView.LID_Y

var _stage := ""
var _stage_for := 0.0
var _shown := -1.0
var _hatch := 4.5
var _from := Vector3.ZERO


func begin(view_: PlaceView, size: float) -> void:
	super(view_, size)
	long = 13.5
	var b := view.state as BarrelState
	@warning_ignore("integer_division")
	_hatch = b.hatch[b.hatch.size() / 2] + 0.5
	_from = view.hider.position
	view.rig.pace = 0.9
	view.rig.frame(Vector3(minf(_from.x, _hatch) - 2.0, minf(_from.y, 4.0), -1), Vector3(maxf(_from.x, _hatch) + 4.0, 11.0, -1), 1.0, 0.2, 0.12)


func _hic() -> void:
	walker.hiccup = 0.0
	view.audio.cue("soldier_hiccup", -1.0)


func _go(dt: float, before: float) -> void:
	var barrel := view as BarrelView
	var k := lerpf(0.16, 1.0, smoothstep(0.3, 9.5, time))
	if absf(k - _shown) > 0.004 or (time > 9.6 and _shown < 1.0):
		_shown = k
		barrel.let_in(k)
	if _now(4.0, before) or _now(9.5, before):
		view.audio.cue("birds", -5.0)
	if time >= long and not _stage in ["street", "gone"]:
		_to_street()
	_stage_for += dt
	barrel.cellar.show_visitor(CellarLife.NOBODY, walker.position if _stage in ["floor", "steps"] else CellarLife.NOBODY)
	match _stage:
		"":
			var hider := view.hider
			hider.safe = true
			if time > 1.0: # they let go of the floor, and the wine does the rest
				var t := smoothstep(1.0, 2.5, time)
				hider.lying = false
				hider.afloat = true
				var over := smoothstep(0.35, 1.0, t)
				hider.place_at(Vector3(lerpf(_from.x, _hatch, over), lerpf(_from.y, 5.75, smoothstep(0.0, 0.75, t)), lerpf(_from.z, -1.7, over)), true)
				if _now(1.9, before):
					view.audio.play("bail", -4.0)
					barrel.wine.disturb(_hatch, 2.6)
			hider.act(dt, 0.0, 0.0, 0.2, "", 0.0, 0.25)
			if time > 2.6:
				hider.visible = false
				walker.visible = true
				walker.climbing = 1.0
				walker.put(Vector3(_hatch, 5.6, -1.75), Vector3.FORWARD)
				_take_way([walker.position, Vector3(_hatch, LID - 0.5, -1.85), Vector3(_hatch + 0.2, LID, -2.6), Vector3(_hatch + 1.5, LID, -2.4)])
				view.audio.cue("cloth")
				view.rig.pace = 1.1
				view.rig.frame(Vector3(_hatch - 4.0, 4.6, -2), Vector3(_hatch + 6.5, 11.0, -2), 0.5, 0.2, 0.08)
				_next("out")
		"out":
			walker.climbing = move_toward(walker.climbing, 0.0, dt * 1.3)
			if _walk(dt, 4.4, "", Vector3.FORWARD if _stage_for < 0.55 else Vector3(1, 0, 0.8)):
				_next("lid")
		"lid":
			walker.tipsy = move_toward(walker.tipsy, 1.0, dt * 2.0)
			if _now(time - _stage_for + 0.35, before):
				_hic()
			_stand(dt, Vector3(0.45, 0, 1.0))
			if _stage_for > 1.9:
				view.rig.pace = 0.75
				view.rig.frame(Vector3(3.0, Cellar.GROUND, -3), Vector3(23.0, 9.0, -3), 0.6, 0.26, 0.12)
				_take_way([walker.position, Vector3(8.2, LID, -2.9), Vector3(10.3, LID, -1.8)])
				_next("ladder top")
		"ladder top":
			if _walk(dt, 5.0, "step_wood", Vector3.ZERO, -8.0):
				var foot := Cellar.LADDER_FOOT + Vector3(0.35, 0, 0)
				_take_way([walker.position, Vector3(11.0, LID - 0.4, -1.7), foot])
				_next("ladder")
		"ladder":
			walker.climbing = move_toward(walker.climbing, 1.0, dt * 6.0)
			walker.tipsy = 0.4
			if _walk(dt, 8.5, "creak", Vector3.LEFT, -10.0):
				_take_way([walker.position, Vector3(15.6, Cellar.GROUND, -2.4), Cellar.FOOT + Vector3(-0.6, 0, 1.3)])
				_next("floor")
		"floor":
			walker.climbing = move_toward(walker.climbing, 0.0, dt * 5.0)
			walker.tipsy = move_toward(walker.tipsy, 1.0, dt * 2.0)
			walker.watch_for = Cellar.CAT + Vector3(0, 0.6, 0)
			if _now(time - _stage_for + 0.45, before):
				_hic()
			if _walk(dt, 5.2, "step_stone", Vector3.ZERO, -10.0):
				_take_way([walker.position, Cellar.DOOR + Vector3(-0.9, 0, 1.0), Cellar.DOOR + Vector3(0.0, 0, -0.6), Cellar.DOOR + Vector3(0.6, 0, -3.4)])
				_next("steps")
		"steps":
			walker.tipsy = 0.5
			if _walk(dt, 5.0, "step_stone", Vector3.ZERO, -10.0):
				_to_street()
		"street": # and home, on the side of the bars where they belong
			walker.tipsy = 0.5
			if _walk(dt, 3.6, ""):
				walker.visible = false
				_next("gone")


func _next(what: String) -> void:
	_stage = what
	_stage_for = 0.0


func _to_street() -> void:
	view.hider.visible = false
	walker.visible = true
	walker.climbing = 0.0
	walker.scale = Vector3.ONE * Cellar.MEN * 1.25
	var y := Cellar.SILL - 0.42
	walker.put(Vector3(21.0, y, Cellar.STREET.z - 0.65), Vector3.LEFT)
	_take_way([walker.position, Vector3(-8.5, y, Cellar.STREET.z - 0.65)])
	_next("street")


func finish() -> void:
	super()
	if not _stage in ["street", "gone"]:
		_to_street()
	view.rig.pace = 0.75
	view.rig.frame(Vector3(-3.0, Cellar.GROUND, -3), Vector3(23.0, 10.5, -3), 0.4, 0.26, 0.12)
