class_name FarmPeople
extends Node3D
## Everybody in the farmhouse: the officer, the farmer, and the three under the floor. It reads the Visit and plays it. The rules say
## that he sits; what he does with his gloves meanwhile is his own affair, and is thought up here: small business that begins when there
## is time for it, stops dead when he listens, and goes on afterwards where it was.

const PATH := -1.45 ## Where people walk.
const APART := 1.0 ## As near as this two men do not come to each other, middle to middle.
const DOOR := Vector2(1.05, -5.2)
const TABLE_Z := -2.8
const TABLE_TOP := 1.42
const FOLK_AT := Vector3(1.0, -1.18, -1.2)
const MAN := 2.0
const BESIDE := Vector2(-0.12, -0.8) ## Where he kneels to pick something up.
const CRACK := float(FarmPlace.KEY) ## The left edge of that board.
const KEY_Z := -1.15 ## Along the crack, where the key goes through.
const KEY_LOW := Vector2(-1.1, -0.8) ## How deep it ends, and where: it slides off whoever lies there, to the front.
const SITTING: Array[StringName] = [&"sit", &"write", &"listen", &"still", &"pen_down", &"look_up", &"lean", &"wait", &"point", &"glass_up", &"watch_up"]
const BUSY: Array[StringName] = [&"sit", &"write", &"wait"] ## Poses in which there is time for something else.

signal cued(id: StringName, at: Vector3) ## A small sound that belongs to a movement.

var room: Node3D ## A FarmRoom.
var officer: FarmOfficer
var farmer: Farmer
var folk: Array[FarmBelow] = []

var _visit: Object
var _table := 6.0
var _time := 0.0
var _his_z := -4.6
var _my_z := PATH
var _to_do: Array[StringName] = [] ## His business, in this order.
var _busy: StringName = &""
var _busy_for := 0.0
var _said: StringName = &""
var _said_for := 0.0
var _posed: StringName = &""
var _posed_for := 0.0
var _mine: StringName = &""
var _mine_for := 0.0
var _startled := 9.0 ## Since something was heard from below.
var _pushed := 9.0
var _fetched: StringName = &""
var _feet: Dictionary[int, PackedVector3Array] = {}
var _heads := [1.0, -1.0, 1.0]
var _tabled := 0.0 ## Since he asked for the other end of the table.
var _table_by := 0.0 ## How far it went just now: whoever holds it goes along.
var _carried := 0.0 ## Since they got up to lift it.
var _lets := 0.0 ## For as long as he still makes room.
var _dawn: FarmClimb
var _day: SpotLight3D ## What falls on them when the floor is open.
var _key: StringName = &"" ## Where the little key is: nowhere yet, rolls, below, up, found.
var _key_for := 0.0
var _asked_key := false ## He is on his feet again.
var _key_from := Transform3D.IDENTITY
var _crack := CRACK
var _knee := Vector2.ZERO ## Where he has to kneel to have his eye over it, x and z.
var _pulled := 9.0
var _push := 0.0 ## How far a finger has the key up.


func open(room_: Node3D) -> void:
	room = room_
	officer = FarmOfficer.new()
	farmer = Farmer.new()
	for who: FarmFigure in [officer, farmer]:
		who.scale = Vector3.ONE * MAN
		add_child(who)
	for i in 3:
		var f := FarmBelow.new()
		f.who = i as FarmBelow.Who
		add_child(f)
		folk.append(f)
	farmer.glass = officer.glass
	farmer.cup = officer.cup
	officer.wound.connect(func() -> void: cued.emit(&"farm_wind", officer.global_position))
	officer.swallowed.connect(func() -> void: cued.emit(&"farm_swallow", officer.global_position))
	officer.tugged.connect(func(_finger: int) -> void: cued.emit(&"farm_glove", officer.global_position))
	_day = SpotLight3D.new()
	_day.light_color = Color(0.93, 0.95, 1.0)
	_day.spot_range = 5.0
	_day.spot_angle = 52.0
	_day.light_energy = 0.0
	_day.visible = false
	add_child(_day)
	if room:
		if room.has_method("wear"):
			room.call("wear", self)
		var covers: Variant = room.get("_covers")
		if covers is Array: # the blankets here breathe with whoever is under them
			for c: VisualInstance3D in covers:
				c.layers = 0
		for own: String in ["_key", "_glint"]: # and the key is in somebody's hand here
			var it: Variant = room.get(own)
			if it is Node3D:
				for m: VisualInstance3D in [it] if it is VisualInstance3D else it.find_children("*", "VisualInstance3D", true, false):
					m.layers = 0
	_reset()


func _reset() -> void:
	_visit = null
	_to_do.assign([&"cap", &"gloves", &"opens"])
	_busy = &""
	_said = &""
	_posed = &""
	_mine = &""
	_his_z = -6.0
	_startled = 9.0
	_pushed = 9.0
	_fetched = &""
	_tabled = 0.0
	_carried = 0.0
	_lets = 0.0
	_dawn = null
	for f in folk:
		f.visible = true
	_key = &""
	_asked_key = false
	_key_for = 0.0
	_pulled = 9.0
	farmer.has = &""
	officer.start(true, true, false)
	for t: FarmThing in officer.things + farmer.things:
		t.visible = false
	officer.cap.visible = true
	officer.glass.level = 0.0
	officer.place(Vector3(1.0, 0, _his_z), 0.0)
	officer.visible = false


# --- The evening, the visit, the morning -----------------------------------------------------------------------------------

## The evening: nobody has come yet. Every frame.
func idle(state: Object, dt: float) -> void:
	if _visit or _dawn:
		_reset()
	_time += dt
	_furnish(state)
	officer.visible = false
	farmer.nerves = 0.25
	_go_farmer(dt, 4.0, PATH, &"idle", false, _at_lamp())
	_down_there(state, null, dt)


func _the_table() -> Vector3:
	var things: Variant = room.get("things") if room else null
	return things.table.position if things is Node and things.get("table") is Node3D else Vector3(_table, 0, TABLE_Z)


## The third line is written: from now on it is only about the table.
func _lost(v: Object) -> bool:
	return (v.notes as Array).size() >= Visit.LINES or v.beat == &"table" or v.over == &"found"


## One step on the way from here to there, round the table and not through it.
func _round(from: Vector2, to: Vector2, seat: bool, step: float) -> Vector2:
	var left := _table - 0.15
	var right := _table + 3.15
	var in_x := from.x > left and from.x < right
	var behind := from.y < -3.6
	var before := from.y > -1.8
	var go := to
	if seat:
		if absf(from.x - to.x) > 0.3 and not before and not (behind and not in_x):
			go = Vector2(from.x, PATH)
		elif absf(from.x - to.x) > 0.3:
			go = Vector2(to.x, PATH)
	elif to.x > left and to.x < right and to.y < -3.3: # something behind the table
		if not behind:
			go = Vector2(from.x, PATH) if in_x and not before else Vector2(right + 0.5, PATH) if from.x < right + 0.4 else Vector2(right + 0.5, to.y - 0.2)
	elif behind and from.x > left and from.x < right + 0.45:
		go = Vector2(right + 0.5, from.y)
	elif not before and (in_x or (from.x < left) != (to.x < left)):
		go = Vector2(from.x, PATH)
	elif before and to.y < -1.8 and (from.x < left) != (to.x < left) and from.x < right:
		go = Vector2(to.x, from.y)
	elif from.y < -2.6 and to.y > from.y + 0.6: # away from the wall first, and to it last
		go = Vector2(from.x, to.y)
	elif before and to.y < -2.6 and absf(from.x - to.x) > 0.3:
		go = Vector2(to.x, from.y)
	return from.move_toward(go, step)


## The morning after: he lifts a board, and they come out, all three. t: seconds since it began. At FarmClimb.GONE they have left.
func morning(state: Object, t: float, dt: float) -> void:
	if _dawn == null:
		_reset()
		_dawn = FarmClimb.new()
		_dawn.begin(state.get("folk"), room.call("lifted_board") if room and room.has_method("lifted_board") else state.get("folk")[0] + 1)
		_my_z = -1.6
		if _dawn.hole > 11:
			_my_z = -2.5
		farmer.place(Vector3(_dawn.hole + (0.3 if _dawn.hole > 11 else -0.75), 0, _my_z), 0.9)
	_time += dt
	_furnish(state)
	officer.visible = false
	for thing: FarmThing in officer.things:
		thing.visible = false
	farmer.nerves = 0.0
	farmer.talking = false
	_day.position = Vector3(_dawn.hole + 0.5, 2.2, -0.4)
	_day.rotation = Vector3(-1.3, 0, 0)
	_day.light_energy = 2.4 * smoothstep(3.0, FarmClimb.OPEN, t)
	_day.visible = _day.light_energy > 0.01
	var early := t < 3.3 # nobody has stirred
	if early:
		_down_there(state, null, dt, 1.0)
	for i in 3:
		var f := folk[i]
		var how := _dawn.how(i, t)
		if how == &"lies":
			continue
		f.visible = not _dawn.gone(i, t)
		var look := farmer.position + Vector3(0, 1.7, 0)
		if how == &"crawls":
			look = Vector3(_dawn.hole + 0.5, 0.2, -0.3)
		elif t > FarmClimb.OUT + 0.6:
			look = f.position + Vector3(sin(_dawn.yaw(i, t)), 0.8, cos(_dawn.yaw(i, t))) * 2.0
		elif i == 0 and t > 7.4:
			look = folk[1 if t < 11.2 else 2].eyes_at()
		elif i == 1 and t > 11.2 and t < 13.8:
			look = folk[2].eyes_at()
		f.hold_to = _holds_on(i, t)
		f.go(dt, _dawn.at(i, t), _dawn.yaw(i, t), how, look, _dawn.up(i, t), Vector3(_dawn.hole, 0, FarmClimb.EXIT))
	if not early:
		for i in 3:
			if _dawn.how(i, t) == &"lies":
				_lie_awake(i, state, dt)
	_farmer_at_dawn(t, dt)


## Hand in hand: the first one and the old one while she climbs, she and the child from then on.
func _holds_on(i: int, t: float) -> Array[Vector3]:
	var out: Array[Vector3] = [FarmBelow.NOWHERE, FarmBelow.NOWHERE]
	var high := Vector3(0, 0.95, 0)
	if i < 2 and t > FarmClimb.CLIMB[1].x and t < FarmClimb.CLIMB[1].y + 0.3:
		var between := (_dawn.at(0, t) + _dawn.at(1, t)) * 0.5 + Vector3(0, 0.95 if _dawn.at(1, t).y > -0.5 else 0.75, 0.1)
		out[1 if i == 0 else 0] = between
	elif i > 0 and t > FarmClimb.CLIMB[2].y + 0.3:
		var her := _dawn.at(1, t)
		var it := _dawn.at(2, t)
		if her.distance_to(it) < 1.7:
			var between := (her + it) * 0.5 + high * 0.9
			var side := (it - her).dot(Vector3(cos(folk[1]._rig.rotation.y), 0, -sin(folk[1]._rig.rotation.y)))
			out[(1 if side > 0.0 else 0) if i == 1 else (0 if side > 0.0 else 1)] = between
	return out


func _lie_awake(i: int, state: Object, dt: float) -> void:
	var f := folk[i]
	f.free = true
	f.state = &"calm"
	f.covered = bool(state.blankets[i])
	f.hold_to = [FarmBelow.NOWHERE, FarmBelow.NOWHERE]
	f.lie_low(dt, Vector3(state.folk[i], 0, 0) + FOLK_AT, Vector3(_dawn.hole + 0.5, 0.0, -0.6))


func _farmer_at_dawn(t: float, dt: float) -> void:
	var does := &"idle"
	var who := 0 if t < 8.2 else 1 if t < 11.2 else 2
	var look := folk[who].eyes_at()
	farmer.help_at = FarmFigure.NOWHERE
	var k := _dawn.up(who, t)
	if t < FarmClimb.OPEN + 0.2:
		does = &"lifts"
		var lifted: Variant = room.get("lifted") if room else null
		farmer.piece = lifted.global_position if lifted is Node3D else Vector3(_dawn.hole + 0.05, 0.05 + 0.5 * BodyRig.swell(t - 2.8, 1.8, 0.8, 0.8), -1.3)
		look = farmer.piece
	elif t < FarmClimb.CLIMB[2].y + 0.2:
		does = &"hoists" if who == 2 else &"helps"
		if k > 0.0 and k < 0.97:
			farmer.help_at = folk[who].chest_at() + (Vector3(-0.05, 0.0, -0.1) if who == 2 else Vector3(-0.12, 0.05, -0.3))
	elif t < FarmClimb.OUT + 0.9:
		does = &"nods" if t > FarmClimb.OUT - 0.3 else &"idle"
	else:
		look = folk[2].position + Vector3(0, 1.4, 0) if not _dawn.gone(2, t) else Vector3(DOOR.x, 1.4, DOOR.y)
	var at := Vector3(_dawn.hole - 0.75, 0, -1.9 if t < FarmClimb.OUT else -2.3)
	var corner := _dawn.hole > 11 # there the board goes to the left, and he kneels behind the hole
	if corner:
		at = Vector3(_dawn.hole + 0.3, 0, -2.5)
	_my_z = move_toward(_my_z, at.z, dt * 0.9)
	at.z = _my_z
	farmer.near = 0
	var kneels := does in [&"lifts", &"helps", &"hoists"]
	farmer.act(dt, at, 0.0 if corner and kneels else 1.0 if does == &"lifts" else 0.75 if kneels else _towards(at, look, 2.3), does, false, look)
	_boots(1, farmer, true)


## The visit as it is now. Every frame, also while the last picture stands still.
func play(v: Object, dt: float) -> void:
	if dt <= 0.0:
		return
	if v != _visit or _dawn:
		_reset()
		_visit = v
		if v.has_signal("heard"):
			v.connect("heard", _on_heard)
	_time += dt
	_furnish(v.state)
	var id: StringName = v.said.id
	_said_for = _said_for + dt if id == _said else 0.0
	_said = id
	_asked_key = _asked_key or _says("ask_key")
	_play_officer(v, dt)
	_play_farmer(v, dt)
	_down_there(v.state, v, dt)


func _on_heard(kind: StringName, board: int, loud: float) -> void:
	if kind in [&"cough", &"gasp", &"breath"] and loud > 0.3:
		_startled = 0.0
	if kind == &"cough":
		for i in 3:
			if _visit and _visit.state.folk[i] == board:
				folk[i].burst(loud)


func _says(what: String) -> bool:
	return String(_said).begins_with(what)


## Who is talking now, and for as long as the words take.
func _talks(v: Object, who: StringName) -> bool:
	return v.said.who == who and _said != &"" and _said_for < (2.4 if who == &"officer" else 1.6) and v.over == &""


# --- Where things are ---------------------------------------------------------------------------------------------------------

func _furnish(state: Object) -> void:
	var table_was := _table
	_table = lerpf(_table, float(state.table), 0.12) if _visit == null else float(state.table)
	var top := TABLE_TOP
	if _tabled > 0.0: # it goes where the room says
		var it := _the_table()
		_table_by = it.x - table_was if _carried > 0.0 else 0.0
		_table = it.x
		top += it.y
	var o := officer.lay
	o[&"rest"] = Vector3(_table + 0.86, top, TABLE_Z + 0.36)
	o[&"rest_far"] = Vector3(_table + 0.86, top, TABLE_Z - 0.34)
	o[&"book"] = Vector3(_table + 0.98, top, TABLE_Z + 0.04)
	o[&"pen"] = Vector3(_table + 1.0, top, TABLE_Z + 0.02)
	o[&"cap"] = Vector3(_table + 1.12, top, TABLE_Z - 0.52)
	o[&"gloves"] = Vector3(_table + 0.92, top, TABLE_Z + 0.62)
	o[&"end"] = Vector3(_table + 0.68, top - 0.12, TABLE_Z)
	farmer.lay[&"end"] = Vector3(_table + 2.32, top - 0.12, TABLE_Z)
	o[&"glass"] = Vector3(_table + 1.16 + 0.3 * officer.given, top + 0.058 * MAN, TABLE_Z + 0.44)
	o[&"key"] = officer.key.global_position
	o[&"cup"] = Vector3(10.0, 2.75, -4.75)
	var one := _spare_cup()
	if one:
		if _fetched != &"cup" and officer.cup.taken < 0.02:
			officer.cup.visible = false
		one.visible = (not officer.cup.visible or _fetched == &"cup" or farmer.has == &"cup" or _mine == &"reach") and (state.clues as Array).has(&"cup")
		if (state.clues as Array).has(&"cup"):
			o[&"cup"] = one.global_position + Vector3(0, 0.07, 0)
	var hook := _hook()
	if hook: # the one that he fetches is not on the dresser any more
		hook.visible = farmer.has != &"cup" and _fetched != &"cup" and not (_mine == &"reach" and _mine_for > 0.8)
		if _mine == &"reach" and _mine_for <= 0.8 or not hook.visible and officer.cup.taken < 0.02 and _fetched != &"cup":
			o[&"cup"] = hook.global_position + Vector3(0, 0.07, 0)
	officer.lay_out()
	var f := farmer.lay
	f[&"rest"] = Vector3(_table + 1.95, top, TABLE_Z + 0.3)
	f[&"pump"] = Vector3(8.88, 1.9, -4.27)
	f[&"spout"] = Vector3(9.41, 1.49, -4.28)
	f[&"kettle"] = Vector3(3.13, 2.05, -4.1)
	f[&"cups"] = o[&"cup"]
	f[&"hook"] = o[&"key"]
	if officer.cup.taken < 0.02:
		var there: Vector3 = o[&"cup"]
		if _fetched == &"cup":
			there = Vector3(_table + 1.3, top + 0.07, TABLE_Z + 0.36)
			o[&"cup"] = there
		officer.cup.put(there)
	# the glass slides the last bit by itself
	var from := Vector3(_table + 1.9, o[&"glass"].y, TABLE_Z + 0.34)
	officer.glass.put(from.lerp(o[&"glass"], smoothstep(0.5, 1.2, _pushed)))
	farmer.own_glass.put(Vector3(_table + 2.0, o[&"glass"].y, TABLE_Z - 0.12))


## The one that he takes from its hook when he brings a cup himself.
func _hook() -> Node3D:
	var things: Variant = room.get("things") if room else null
	return things.cups[1] if things is Node and things.get("cups") is Array and things.cups.size() > 1 else null


## The one that is too many, when it still stands on the dresser.
func _spare_cup() -> Node3D:
	var things: Variant = room.get("things") if room else null
	if things is Node and things.get("clues") is Dictionary:
		return things.clues.get(&"cup")
	return null


func _at_lamp() -> Vector3:
	return Vector3(6.0 + 3.0 * sin(_time * 0.21), 1.6, -0.6)


## What somebody looks at, by the names that the visit uses.
func spot(what: StringName) -> Vector3:
	match what:
		&"farmer": return farmer.rig.to_global(farmer.rig.head_at * Vector3(0, 0.15, 0.05))
		&"officer": return officer.rig.to_global(officer.rig.head_at * Vector3(0, 0.15, 0.05))
		&"floor": return Vector3(officer.position.x + 1.1, 0.0, officer.position.z + 1.5)
		&"notebook", &"book": return officer.lay[&"book"]
		&"glass": return officer.glass.global_position
		&"milk": return farmer.lay[&"spout"]
		&"clock": return Vector3(6.05, 3.6, -5.0)
		&"watch": return officer.watch.global_position
		&"key", &"crack": return officer.key.global_position if officer.key.visible else Vector3(_crack, 0, KEY_Z)
		&"cup", &"cups": return officer.cup.global_position if officer.cup.visible else officer.lay[&"cup"]
		&"stove", &"kettle": return Vector3(3.2, 1.7, -4.1)
		&"dresser": return Vector3(10.3, 2.6, -4.6)
		&"window": return Vector3(12.6, 2.5, -5.2)
		&"door": return Vector3(1.0, 1.9, -5.0)
		&"mitten": return Vector3(4.1, 0.1, -3.2)
		&"table": return Vector3(_table + 1.5, TABLE_TOP, TABLE_Z)
	return FarmFigure.NOWHERE


## He turns to what he looks at, and yet never quite away from us.
static func _towards(from: Vector3, to: Vector3, limit: float) -> float:
	if not to.is_finite():
		return 0.0
	return clampf(atan2(to.x - from.x, to.z - from.z), -limit, limit)


# --- The officer ----------------------------------------------------------------------------------------------------------------

func _play_officer(v: Object, dt: float) -> void:
	var pose: StringName = v.officer.pose
	if pose != _posed:
		_posed = pose
		_posed_for = 0.0
	else:
		_posed_for += dt
	var board: float = v.officer.board
	var seated: bool = pose in SITTING and is_equal_approx(board, float(v.state.table)) and v.beat not in [&"arrive"]
	var leaving: bool = v.beat == &"leave"
	_tabled = _tabled + dt if v.beat == &"table" or v.over == &"found" else 0.0
	_carried = _carried + dt if v.over == &"found" or _tabled > 0.0 and pose == &"point" else 0.0
	var carries := _carried > 0.0 # the chairs go back in the same moment
	if carries:
		seated = false
	var goes: bool = pose == &"outside" and (leaving or v.over != &"")
	officer.mood = lerpf(officer.mood, 1.0 if v.beat in [&"turn", &"table"] else float(v.officer.mood), 1.0 - exp(-dt * 1.5))
	officer.talking = _talks(v, &"officer")
	var z := PATH
	var x := board + 0.5
	if seated:
		z = TABLE_Z
		x = _table + 0.3
	elif carries:
		z = TABLE_Z
		x = _table + 0.12
	elif goes:
		z = -6.2 if _posed_for > 0.2 else -3.6
		x = DOOR.x
	elif pose in [&"outside", &"enter", &"wipe", &"turn_round", &"nod"]:
		z = -6.0 if pose == &"outside" or pose == &"enter" and _posed_for < 0.25 else -3.6
		x = DOOR.x
	elif pose == &"walk" and board < 1.0:
		z = -2.6
	elif pose == &"shift":
		pass # only a board that gave: he stops where he is
	elif pose != &"walk" and absf(board - 10.0) < 0.6:
		z = -3.45 if _table < 7.5 else -3.95 # there his chair is in the way
	elif pose != &"walk" and absf(board - 3.0) < 0.6:
		z = -3.35
		x = board + (1.25 if _table > 5.5 else -1.3) # beside it, so that it lights his face
	elif pose != &"walk" and absf(board - 12.0) < 0.6:
		z = -2.9
	var stoops := _fetches(v, pose) != &""
	if not stoops and not _peers(pose):
		_knee = Vector2(x, z)
	elif stoops and officer.pose_now not in [&"finds", &"kneels"]:
		_knee = _knee.move_toward(Vector2(_crack, KEY_Z) + BESIDE, dt * 1.8)
	elif not stoops and officer.pose_now == &"kneels" and officer.pose_for > 0.9: # wherever that puts the rest of him, the eye comes over the crack
		var eye := officer.rig.to_global(officer.eye_at())
		_knee += (Vector2(_crack, KEY_Z) - Vector2(eye.x, eye.z)).limit_length(0.5) * (1.0 - exp(-dt * 4.0)) * smoothstep(1.4, 2.4, officer.pose_for)
	elif not stoops:
		_knee = _knee.move_toward(Vector2(_crack + 0.1, KEY_Z - 1.05), dt * 1.8)
	x = _knee.x
	z = _knee.y
	var was := Vector2(officer.position.x + (_table_by if carries else 0.0), _his_z)
	var on := was.move_toward(Vector2(x, z), dt * (3.1 if pose == &"enter" or goes else 1.8))
	var there := was.distance_to(Vector2(x, z)) < 0.6
	if carries and not there:
		on = _round(was, Vector2(x, z), true, dt * 2.4)
	elif not (stoops or _peers(pose) or carries or pose == &"enter" or goes):
		on = _round(was, Vector2(x, z), seated, dt * 2.2)
	var you := Vector2(farmer.position.x, farmer.position.z)
	if not seated and not carries and v.farmer.pose != &"sit" and was.distance_to(you) < APART and on.distance_to(you) < was.distance_to(you):
		on = was.lerp(on, 0.3) # he waits until there is room, and does not say so
	_his_z = on.y
	var at := Vector3(on.x, 0, on.y)
	officer.visible = pose != &"outside" and _his_z > -5.95 or goes and _his_z > -5.9
	var look := spot(v.officer.looks_at)
	var does := _his_business(v, pose, seated, dt)
	match does:
		&"writes", &"opens": look = spot(&"book")
		&"gloves": look = officer.hands[0].global_position.lerp(officer.hands[1].global_position, 0.5)
		&"cap": look = officer.cap.global_position
		&"drinks": look = spot(&"glass")
		&"cup": look = spot(&"cup")
		&"winds": look = spot(&"watch") if officer.winding or fmod(officer.pose_for, 3.4) > 1.8 else spot(&"clock")
		&"slips": look = officer.hands[officer.near].global_position if _posed_for < 0.7 else spot(&"key")
		&"kneels": look = spot(&"crack")
		&"finds": look = spot(&"key") if officer.pose_for < 2.2 else spot(&"farmer")
		&"pulls_on": look = officer.hands[0].global_position
		&"clears": look = officer.hands[officer.near].global_position if officer.pose_for < 4.0 else spot(&"farmer")
		&"carries": look = spot(&"farmer") if _posed_for < 4.2 or pose != &"point" else spot(&"floor") + Vector3(-1.5, 0, 0)
		&"asks", &"laughs", &"thanks", &"looks_up", &"lip", &"table", &"glass", &"shuts": look = spot(&"farmer")
		&"lays_pen": look = officer.pen.global_position if _posed_for < 1.5 else spot(&"farmer")
	if does == &"cup" and _said_for > 4.4 or does == &"table" and _posed_for > 3.0:
		look = spot(&"farmer") if does == &"cup" else spot(&"floor")
	var yaw := 0.0
	var walks := on.distance_to(was) > 0.004 and Vector2(x, z).distance_to(on) > 0.1
	if _lets > 0.0 and walks:
		look = spot(&"farmer")
	if seated and at.distance_to(Vector3(x, 0, z)) < 0.5 or carries and there:
		yaw = 1.32
	elif goes:
		yaw = PI
	elif walks:
		yaw = atan2(on.x - was.x, (on.y - was.y) * 0.8 + dt * 0.25)
	elif pose in [&"enter", &"wipe", &"nod", &"turn_round"]:
		yaw = 0.35
	elif absf(board - 10.0) < 0.6 and does != &"cup" or does == &"warms":
		yaw = _towards(at, look, 1.9) if does != &"warms" else -1.75 if _table > 5.5 else 1.75
	elif does in [&"kneels", &"finds"]:
		yaw = 0.0
	elif pose == &"look_out":
		yaw = 2.8
	elif does == &"slips":
		yaw = 0.2
	else:
		yaw = _towards(at, look, 0.75)
	if not officer.lay.is_empty() and officer._gait < 0.5:
		officer.near = 0 if yaw > 0.0 else 1
	officer.act(dt, at, yaw, does, seated and absf(TABLE_Z - _his_z) < 0.5 and absf(x - at.x) < 0.35, look)
	_boots(0, officer, officer.visible and _his_z > DOOR.y)
	_run_key(v, does, dt)
	if leaving and pose == &"walk":
		officer.book.visible = false


## What he really does, while the rules say that he sits, or stands, or asks.
func _his_business(v: Object, pose: StringName, seated: bool, dt: float) -> StringName:
	_poll_glass(v)
	if seated and officer.book_out and not officer.gloves_on:
		officer.gloves_along = false
	elif pose == &"walk" and v.beat in [&"dresser", &"window"] and officer.gloves[1].visible and not officer.gloves_on:
		officer.gloves_along = true
	var talk := officer.talking
	if _carried > 0.0 and Vector2(officer.position.x, _his_z).distance_to(Vector2(_table + 0.12, TABLE_Z)) > 0.5:
		return &"walks"
	if _tabled > 0.0:
		return &"table" if _carried <= 0.0 else &"carries" if v.officer.pose != &"point" or _posed_for < 4.3 else &"down"
	var fetch := _fetches(v, pose)
	if fetch != &"":
		return fetch
	if _says("to_own_key"):
		return &"thanks"
	officer.winding = pose == &"wind"
	match pose:
		&"outside", &"enter": return &"stands"
		&"wipe": return &"boots" if _posed_for < 3.2 else &"asks" if talk else &"stands"
		&"walk":
			if v.beat == &"window" and officer.gloves_along:
				_pulled = 0.0
			_pulled += dt
			return &"pulls_on" if _pulled < 2.0 else &"walks"
		&"shift": return &"down"
		&"watch", &"wind": return &"winds"
		&"slip": return &"slips"
		&"kneel", &"peer":
			if _peers(pose):
				return &"kneels"
		&"glass_up": return &"glass"
		&"watch_up": return &"shuts"
		&"warm": return &"warms"
		&"pen_down":
			if _posed_for < 2.0 and officer.book_out:
				return &"lays_pen"
			return &"clears" if _lost(v) and _posed_for < 6.4 else &"still"
		&"lean": return &"leans"
		&"point": return &"table"
		&"turn_round": return &"down"
		&"nod": return &"thanks"
		&"look_up": return &"looks_up"
		&"still": return &"listens"
		&"listen":
			if v.beat == &"turn":
				return officer.pose_now if officer.pose_now in [&"glass", &"shuts"] and officer.pose_for < 2.4 else &"still"
			if v.officer.looks_at == &"floor": # he may have begun to ask something since
				return &"down"
	if v.beat == &"leave" and seated:
		return &"dresses"
	if _says("laughs"):
		return &"laughs"
	if not seated:
		if _says("at_dresser") or _says("ask_cups") and v.farmer.pose != &"think":
			return &"cup"
		return &"asks" if talk else &"stands"
	if pose in BUSY and officer._sit > 0.8:
		if _busy == &"" and not _to_do.is_empty():
			_busy = _to_do.pop_front()
			_busy_for = 0.0
		if _busy != &"":
			_busy_for += dt
			if _busy_for < FarmOfficer.LONG[_busy]:
				return _busy
			_busy = &""
			return officer.pose_now
	if talk:
		return &"asks"
	if pose == &"write" and officer.book_out:
		return &"writes"
	return &"sits"


## Down there for as long as he looks, and up again to ask.
func _peers(pose: StringName) -> bool:
	return pose in [&"kneel", &"peer"] and _key != &"found" and not _asked_key


## It lies on the boards again: he goes there and picks it up, as if he had only tied a boot. Nothing while there is nothing to fetch.
func _fetches(v: Object, pose: StringName) -> StringName:
	if _key == &"found":
		return &"finds" if _key_for < 2.5 else &""
	if _key != &"up" or not (pose in [&"kneel", &"peer", &"bend"] or v.get("key") == &"back"):
		return &""
	if officer.pose_now == &"finds":
		return &"finds"
	if officer.pose_now == &"kneels":
		return &"kneels" if _key_for < 0.8 else &"finds"
	var there := Vector2(officer.position.x, _his_z).distance_to(Vector2(_crack, KEY_Z) + BESIDE) < 0.25
	return &"finds" if there and not v.farmer.pose == &"wire" else &"stands"


## From his fingers over the boards, through the crack, and with any luck back again. The rules say when, with the "key" of the visit.
## Without one (a visit that is only played for show) the child does it when he has knelt there long enough.
func _run_key(v: Object, does: StringName, dt: float) -> void:
	var k := officer.key
	_key_for += dt
	var places: Array = v.state.folk
	if does == &"slips" and _key == &"" and officer.pose_for > 0.16:
		_key_from = Transform3D(k.global_basis.orthonormalized(), k.global_position)
		_key_is(&"rolls")
		k.visible = true
	var wish: Variant = v.get("key")
	var rug: bool = v.state.has(FarmPlace.KEY, FarmState.Flag.RUG)
	var there := Vector3(_crack + (0.2 if rug else -0.015), 0.05 if rug else 0.0, KEY_Z)
	var wire: bool = v.farmer.pose == &"wire" or wish == &"back"
	match _key:
		&"rolls":
			var fall := 0.42
			var roll := maxf(1.0, Vector2(_key_from.origin.x - _crack, _key_from.origin.z - KEY_Z).length() / 1.5)
			var land := Vector3(lerpf(_key_from.origin.x, _crack, 0.12), 0.03, lerpf(_key_from.origin.z, KEY_Z, 0.12))
			var at := land
			var turn := Basis(Vector3.RIGHT, 7.0 * _key_for)
			if _key_for < fall:
				at = _key_from.origin.lerp(land, _key_for / fall)
				at.y = lerpf(_key_from.origin.y, land.y, pow(_key_for / fall, 2.0))
			elif _key_for < fall + roll:
				var r := (_key_for - fall) / roll
				var on := 1.0 - (1.0 - r) * (1.0 - r) * (1.0 - 0.25 * r)
				at = land.lerp(there, on)
				at.x += 0.22 * sin(on * PI)
				at.y = 0.036 + 0.16 * absf(cos(r * 11.0)) * pow(1.0 - r, 4.0)
				turn = Basis(Vector3.UP, 0.6 + 0.9 * on) * Basis(Vector3.FORWARD, 16.0 * on)
				if _key_for - dt < fall and wish == null: # else the rules say it
					cued.emit(&"farm_key_falls", at)
			elif _key_for < fall + roll + 0.35: # for a moment it thinks about it
				at = there + Vector3(0, 0.03, 0)
				turn = Basis(Vector3.UP, 1.5) * Basis(Vector3.FORWARD, 16.0 + 0.3 * sin(_key_for * 20.0))
			elif rug:
				at = there + Vector3(0, 0.02, 0)
				_key_is(&"up")
			else:
				var d := _key_for - fall - roll - 0.35
				at = there + Vector3(0, 0.02 - 4.5 * d * d, 0)
				at.z = lerpf(KEY_Z, KEY_LOW.y, smoothstep(0.0, KEY_LOW.x, at.y))
				turn = Basis(Vector3.RIGHT, 9.0 * d)
				if at.y < KEY_LOW.x:
					_key_is(&"below")
					if wish == null:
						cued.emit(&"farm_key_down", at)
			k.rest = Transform3D(turn, at)
			if _key_for < 0.05:
				k.taken = 0.0
		&"below":
			var low := Vector3(_crack, KEY_LOW.x, KEY_LOW.y)
			var lying := Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI / 2 - 0.2)
			var who := _by_the_key(places)
			var may: bool = wish == &"up" or wire and (_mine_for > 2.5 or wish == &"back") or wish == null and who >= 0 and does == &"kneels" and officer.pose_for > 4.6
			_push = move_toward(_push, 1.0 if may else 0.0, dt * 0.42)
			var up := smoothstep(0.25, 1.0, _push)
			k.rest = Transform3D(Basis(lying.get_rotation_quaternion().slerp(Basis(Vector3.UP, 1.5).get_rotation_quaternion(), minf(1.0, up * 2.0))), Vector3(_crack, lerpf(low.y, 0.02, up), lerpf(low.z, KEY_Z, smoothstep(0.65, 0.95, up))))
			if _push >= 1.0:
				_key_is(&"up")
				if wish == null:
					cued.emit(&"farm_key_up", there)
		&"up":
			_push = move_toward(_push, 0.0, dt)
			k.rest = k.rest.interpolate_with(Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.RIGHT, PI / 2), there + Vector3(0.1, 0.012, 0.03)), 1.0 - exp(-dt * 8.0))
			if officer.has_key:
				_key_is(&"found")


func _key_is(now: StringName) -> void:
	_key = now
	_key_for = 0.0
	if now == &"below":
		_push = 0.0


## Who lies where the key fell, the child first. -1: nobody.
func _by_the_key(places: Array) -> int:
	for i in [2, 1, 0]:
		if _crack >= places[i] - 0.3 and _crack <= places[i] + 2.3:
			return i
	return -1


func _poll_glass(v: Object) -> void:
	if not _says("thanks_milk") or _fetched != &"glass":
		return
	_fetched = &"drunk"
	_busy = &"" if _busy == &"" else _busy
	for item: StringName in [&"lip", &"drinks"]:
		_to_do.push_front(item)
	v.get("notes") # nothing is asked of it: he drinks whatever has been written down


# --- The farmer -------------------------------------------------------------------------------------------------------------------

func _play_farmer(v: Object, dt: float) -> void:
	_startled += dt
	_pushed += dt
	var pose: StringName = v.farmer.pose
	if pose != _mine:
		if pose == &"sit" and farmer.has != &"":
			_fetched = &"cup" if farmer.has == &"cup" else &"glass"
			_pushed = 0.0
			farmer.has = &""
		elif _mine == &"pump":
			farmer.has = &"two" if _two else &"glass"
			farmer.own_glass.level = 0.9
		elif _mine == &"reach":
			farmer.has = &"cup"
		_mine = pose
		_mine_for = 0.0
	else:
		_mine_for += dt
	if _says("two_glasses") or _says("one_glass"):
		_two = _says("two_glasses")
	var board: float = v.farmer.board
	var seated := pose == &"sit"
	var bad := 0.25 + 0.2 * (v.notes as Array).size() + 0.35 * float(v.officer.mood) + 0.35 * (1.0 - smoothstep(0.0, 3.0, _startled))
	farmer.nerves = lerpf(farmer.nerves, clampf(bad, 0.0, 1.0), 1.0 - exp(-dt * 1.5))
	farmer.talking = _talks(v, &"farmer")
	var does := &"idle"
	var look := spot(&"officer")
	var z := PATH
	var limit := 1.75 # he turns to whoever speaks to him
	if not seated and pose in [&"stand", &"think"] and v.officer.pose in SITTING and absf(board - 4.0) < 1.6:
		z = -2.3 # so that he need not do it over his shoulder
	var seen: bool = officer.talking or v.officer.looks_at in [&"farmer", &"ahead"] or v.get("question") not in [null, &""] or v.beat == &"turn"
	_unseen = 0.0 if seen else _unseen + dt
	match pose:
		&"walk":
			does = &"brings" if farmer.has != &"" else &"walks"
			if farmer.has != &"":
				look = officer.cup.global_position if farmer.has == &"cup" else officer.glass.global_position
			else:
				look = FarmFigure.NOWHERE
		&"think": does = &"wrings"
		&"pump":
			does = &"pumps"
			z = -3.44
			look = spot(&"milk")
		&"reach":
			does = &"takes"
			z = -3.95
			look = spot(&"cups")
			officer.cup.visible = _mine_for > 0.8
		&"wire":
			does = &"fishes"
			z = KEY_Z - 0.72
			look = spot(&"key")
		&"kettle":
			does = &"kettle"
			z = -3.42
			look = spot(&"stove")
	if _carried > 0.15:
		does = &"carries" if v.officer.pose != &"point" or _posed_for < 4.4 else &"bowed"
		seated = false
		look = Vector3(_table + 1.5, 0, -1.4)
	elif v.beat in [&"turn", &"table"] and _lost(v) and not seated and not farmer.talking:
		does = &"wrings"
	elif v.beat in [&"turn", &"table"] and _lost(v) and seated and _posed_for > 1.5:
		does = &"holds"
		look = officer.hands[officer.near].global_position
	elif seated and _pushed < 1.8:
		does = &"pushes"
		look = spot(&"glass")
	elif farmer.talking and does in [&"idle", &"wrings"]:
		does = &"speaks"
	elif _says("poke") and _said_for < 5.4:
		does = &"pokes"
	elif _says("scrape") and _said_for < 5.4 and seated:
		does = &"scrapes"
	elif _says("silence") and does == &"idle":
		does = &"quiet"
	elif v.beat == &"turn" and seated:
		does = &"frets"
	elif _unseen > 0.8 and does == &"idle" and (_startled < 6.0 or fmod(_unseen, 7.5) > 5.8): # only when he believes that nobody sees it
		does = &"glances"
		look = Vector3(farmer.position.x - 0.8, 0, farmer.position.z + 1.2)
	elif _startled < 1.8 and does == &"idle":
		does = &"quiet"
	# There is one way through this kitchen, and he is not the one who gets it
	var off := officer.position - farmer.position
	var comes: bool = officer.visible and officer._gait > 0.25 and v.officer.pose in [&"walk", &"enter", &"shift"]
	var over := signf(off.x) == signf(float(v.officer.board) + 0.5 - officer.position.x) and absf(off.x) > 1.0 # past him, and going on
	if comes and absf(off.x) < 2.3 and not over and does not in [&"pumps", &"takes", &"kettle", &"fishes", &"carries"]:
		_lets = 0.5
	_lets = maxf(0.0, _lets - dt)
	if _lets > 0.0 and does not in [&"pumps", &"takes", &"kettle", &"fishes", &"carries", &"pushes"]:
		look = spot(&"officer")
		if seated:
			does = &"lets"
		else:
			if does not in [&"brings", &"walks"]:
				does = &"lets"
			z = -2.75 if v.beat != &"stove" and farmer.position.x < _table - 0.4 or v.beat != &"stove" and farmer.position.x > _table + 3.4 else -0.42
			board = farmer.position.x - 0.5 # and he waits there
	if v.beat in [&"turn", &"table"] and _lost(v) and not seated and _carried <= 0.0: # he knows what he will be asked, and comes
		board = _table + 2.75
		z = PATH
	_go_farmer(dt, board, z, does, seated, look, limit if does != &"pumps" else 3.0)


var _two := false
var _unseen := 0.0 ## For how long nobody has looked at him.


func _go_farmer(dt: float, board: float, z: float, does: StringName, seated: bool, look: Vector3, limit := 1.25) -> void:
	var x := board + 0.5
	if seated:
		x = _table + 2.7
		z = TABLE_Z
	elif does in [&"carries", &"bowed"]:
		x = _table + 2.88
		z = TABLE_Z
	elif does == &"takes":
		x = 9.75
	elif does == &"pumps":
		x = 9.3
	elif does == &"kettle":
		x = 3.4
	elif does == &"fishes":
		x = CRACK - 0.25
	var was := Vector2(farmer.position.x if farmer._spot.is_finite() else x, _my_z)
	if does in [&"carries", &"bowed"]:
		was.x += _table_by
	var on := was.move_toward(Vector2(x, z), dt * 2.2) if _lets > 0.0 or does == &"fishes" or does in [&"carries", &"bowed"] and was.distance_to(Vector2(x, z)) < 0.6 else _round(was, Vector2(x, z), seated or does in [&"carries", &"bowed"], dt * 2.4)
	if does in [&"carries", &"bowed"] and on.distance_to(Vector2(x, z)) > 0.6:
		does = &"walks"
	if _visit and officer.visible and not seated and does not in [&"carries", &"bowed", &"fishes"]: # whatever else happens, not through each other
		var gap := on - Vector2(officer.position.x, officer.position.z)
		if gap.length() < APART:
			var out := Vector2(gap.x * 0.4, gap.y if absf(gap.y) > 0.05 else 0.05).normalized()
			var free := Vector2(officer.position.x, officer.position.z) + out * APART
			on = was.move_toward(Vector2(free.x, clampf(free.y, -3.0, -0.4)), dt * 3.0)
	_my_z = on.y
	var at := Vector3(on.x, 0, on.y)
	if does in [&"pumps", &"takes", &"kettle", &"fishes"] and on.distance_to(Vector2(x, z)) > 0.45:
		does = &"brings" if farmer.has != &"" else &"walks" # not yet there
	var yaw := _towards(at, look, limit)
	var walks := does in [&"walks", &"brings"] or on.distance_to(was) > 0.004 and does not in [&"lets", &"carries", &"bowed"]
	if seated and does == &"lets":
		yaw = -1.32
	elif seated and officer.position.x > at.x + 0.6 and does not in [&"pushes", &"scrapes"]:
		yaw = 0.25 # sideways on his chair, to keep an eye on him
	elif seated or does in [&"carries", &"bowed"]:
		yaw = -1.32
	elif walks:
		yaw = atan2(on.x - was.x, (on.y - was.y) * 0.8 + dt * 0.25) if on.distance_to(was) > 0.004 else farmer._yaw
	elif does == &"pumps":
		yaw = 3.0
	elif does == &"takes":
		yaw = 2.6
	elif does == &"kettle":
		yaw = -2.75
	elif does == &"fishes":
		yaw = 0.0
	elif does == &"pokes":
		yaw = -1.7
	if farmer._gait < 0.5 and does not in [&"brings", &"pumps"]:
		farmer.near = 0 if yaw > 0.0 else 1
	elif does == &"pumps":
		farmer.near = 0 # the glass is under the spout, on that side
	farmer.act(dt, at, yaw, does, seated and absf(TABLE_Z - _my_z) < 0.6, look)
	_boots(1, farmer, true)


## Tells the floor where the boots are, and when one comes down.
func _boots(who: int, f: FarmFigure, there: bool) -> void:
	var now := f.boots() if there else PackedVector3Array()
	var was: PackedVector3Array = _feet.get(who, PackedVector3Array())
	if room and room.has_method("feet"):
		room.call("feet", who, now)
	if was.size() == 2 and now.size() == 2 and room and room.has_method("tread"):
		var low := (FarmFigure.ANKLE + 0.012) * MAN
		for i in 2:
			if was[i].y > low and now[i].y <= low:
				room.call("tread", now[i], 0.6 if who == 0 else 0.45)
	_feet[who] = now


# --- Under the floor -----------------------------------------------------------------------------------------------------------

## Whoever lies next to somebody lies with the heads together. They hold on to each other, and if it is the child, somebody keeps a
## hand over its mouth when it matters.
func _down_there(state: Object, v: Object, dt: float, light := 0.0) -> void:
	var places: Array = state.folk
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return places[a] < places[b])
	_heads = [1.0, 1.0, 1.0]
	var with := [-1, -1, -1]
	var pairs := [[0, 1], [1, 2]]
	if order[2] == 2: # nobody lets the child lie at somebody's feet, if there is a choice
		pairs.reverse()
	for p: Array in pairs:
		var a: int = order[p[0]]
		var b: int = order[p[1]]
		if with[a] < 0 and with[b] < 0 and places[b] - places[a] <= 2:
			with[a] = b
			with[b] = a
			_heads[a] = 1.0
			_heads[b] = -1.0
	for i in 3:
		if with[i] < 0 and places[i] >= 10:
			_heads[i] = -1.0
	var bare: Variant = room.get("bare") if room else null
	var open := 0.0 if v == null or _tabled <= 0.0 else float(bare) if bare is float else 1.0 if v.over == &"found" else smoothstep(1.2, 4.0, _posed_for) if v.officer.pose == &"point" else 0.0
	var found := open > 0.3
	var middle: float = places[0] + 1.0 if light > 0.0 else (places[0] + places[1] + places[2]) / 3.0 + 1.0
	_day.light_energy = move_toward(_day.light_energy, maxf(5.0 * open, 3.4 * light), dt * 3.0)
	_day.visible = _day.light_energy > 0.01
	_day.position = Vector3(middle, 2.6, FOLK_AT.z + 0.9)
	_day.rotation = Vector3(-1.3, 0, 0)
	var who_has := _by_the_key(places) if v and _key == &"below" else -1
	for i in 3:
		var f := folk[i]
		var id: Dictionary = v.folk[i] if v else {}
		f.head_to = _heads[i]
		f.state = id.get("state", &"calm")
		f.breath = id.get("breath", 1.0)
		f.cough = id.get("cough", 0.0)
		f.covered = bool(state.blankets[i])
		f.free = light > 0.0 or v != null and v.over in [&"clean", &"suspicious"]
		f.lit = 1.0 if found else 0.0
		var here := Vector3(places[i], 0, 0) + FOLK_AT
		var look := Vector3(here.x + 0.5 * f.head_to + 0.5 * sin(_time * 0.23 + i * 2.0), -0.1, FOLK_AT.z + 0.4)
		f.near_boots = 0.0
		f.hushed = false
		if v and v.officer.pose != &"outside":
			var far := absf(officer.position.x - here.x)
			f.near_boots = 1.0 - smoothstep(0.6, 3.4, far)
			if far < 5.0:
				look = Vector3(officer.position.x, 0.0, officer.position.z + 0.6)
		f.hold_to = [FarmBelow.NOWHERE, FarmBelow.NOWHERE]
		f.hush_other = FarmBelow.NOWHERE
		if with[i] >= 0:
			var other := folk[with[i]]
			var between := Vector3((places[i] + places[with[i]]) * 0.5, FOLK_AT.y + 0.1, FOLK_AT.z + 0.42) + Vector3(FOLK_AT.x, 0, 0) # low, in front of their faces and never over them
			if f.near_boots < 0.3 and int(_time / 7.0 + i) % 2 == 0 and f.state == &"calm":
				look = other.eyes_at()
			var hand := 1 if f.head_to > 0.0 else 0
			f.hold_to[hand] = between
			if f.who != FarmBelow.Who.CHILD and other.who == FarmBelow.Who.CHILD and (other.state in [&"holding", &"coughing"] or other.cough > 0.5):
				f.hush_other = other.mouth_at()
				other.hushed = true
		f.finger_at = FarmBelow.NOWHERE
		if who_has >= 0 and (i == who_has or i == 2 and absf(here.x - _crack) < 2.5):
			look = officer.key.global_position if _push > 0.05 or fmod(_key_for, 5.0) < 3.4 else Vector3(_crack, 0.0, KEY_Z)
			if i == who_has and _push > 0.02 and not (v.farmer.pose == &"wire" or v.get("key") == &"back"):
				f.finger_at = officer.key.global_position + Vector3(0, -0.05, 0)
		if found:
			look = Vector3(here.x + 0.4, 1.0, -1.0)
		f.lie_low(dt, here, look)
