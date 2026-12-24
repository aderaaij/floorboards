class_name Comrades
extends Node3D
## The friends he brings on the third night. They look for nothing: they stand by the steps with a cup each, and drink. The
## rules know nothing of them.

const WHO: Array[String] = [Cast.THIRSTY, Cast.EAGER]
const STAND: Array[Vector3] = [Vector3(15.0, Cellar.GROUND, -2.3), Vector3(16.9, Cellar.GROUND, -1.7)]
const FOOT := Cellar.FOOT + Vector3(-0.4, 0, 1.3)
const TOP := Cellar.DOOR + Vector3(-0.8, 0, 0.9)
const PACE := 3.4 ## How far they walk in a second.

var _men: Array[SoldierFigure] = []
var _at: Array[Vector3] = []
var _wait: Array[float] = []
var _sip: Array[float] = []
var _there: Array[bool] = []
var _up: Array[bool] = [] ## On the steps again.
var _startled := false


func _ready() -> void:
	for i in WHO.size():
		var man := SoldierFigure.new()
		man.mug = true
		man.who = WHO[i]
		add_child(man)
		man.scale = Vector3.ONE * BarrelView.SIZE
		man.lantern.visible = false
		man.shine(0.0)
		_men.append(man)
	visible = false


func come(yes: bool) -> void:
	visible = yes
	_startled = false
	_at.assign([TOP, TOP])
	_wait.assign([1.1, 2.0])
	_sip.assign([2.0, 3.6])
	_there.assign([false, false])
	_up.assign([false, false])
	for man in _men:
		man.place(TOP)
		man.visible = false


## him: the one who searches. leaves: he is on his way out, and they go first.
func act(dt: float, him: Vector3, found: bool, leaves: bool, speed: float) -> void:
	if not visible:
		return
	for i in _men.size():
		var man := _men[i]
		_wait[i] -= dt * speed
		if _wait[i] > 0.0:
			continue
		var goal := STAND[i]
		if leaves:
			_up[i] = _up[i] or _at[i].distance_to(FOOT) < 0.1 or not _there[i]
			goal = TOP if _up[i] else FOOT
		elif not _there[i] and _at[i].z < FOOT.z - 0.05:
			goal = FOOT
		man.visible = not (leaves and _at[i].distance_to(TOP) < 0.3)
		_at[i] = _at[i].move_toward(goal, PACE * dt * speed)
		_there[i] = _there[i] or _at[i].distance_to(STAND[i]) < 0.05
		var walks := _at[i].distance_to(goal) > 0.05
		var way := goal - man.position
		var other := _men[1 - i].position
		var gaze := Vector3(way.x, 0, way.z) if walks else (him - man.position).lerp(other - man.position, 0.45) * Vector3(1, 0, 1) + Vector3(0, 0, 2.2)
		if gaze.length() < 0.01:
			gaze = Vector3.BACK
		man.easy = not walks and not found
		man.watch_for = him + Vector3(0, 1.4, 0) if found else SoldierFigure.NOWHERE
		if not walks and not found and man.busy_with() == "":
			_sip[i] -= dt * speed
			if _sip[i] <= 0.0:
				man.does("sip")
				_sip[i] = 3.0 + i * 1.3
		if found and not _startled:
			man.does("startle")
		man.act(dt, _at[i], "walk" if walks else "look", gaze.normalized(), false, speed)
	_startled = _startled or found
