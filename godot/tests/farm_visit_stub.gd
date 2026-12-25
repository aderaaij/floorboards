extends RefCounted
## Stands in for the Visit: a whole evening in a minute, by the clock and without rules. For the demo and for the tests of the sound.

signal spoke(id: StringName)
signal noted(note: Dictionary)
signal heard(kind: StringName, board: float, loud: float)
signal beat_began(id: StringName)
signal turned
signal ended(how: StringName)

const CREAKY: Array[int] = [4, 7, 9]
## When he and the farmer are where, and walk between.
const HIS := [[0.0, 0.0], [4.6, 0.0], [8.4, 6.0], [20.0, 6.0], [25.5, 11.0], [36.5, 11.0], [40.5, 6.0], [52.6, 6.0], [56.6, 0.0]]
const MINE := [[0.0, 5.0], [1.6, 5.0], [3.0, 1.6], [6.0, 1.6], [7.0, 3.0], [11.6, 3.0], [13.4, 5.0], [60.0, 5.0]]
const HAPPENS := [
	[1.2, "door_knock"], [3.1, "door_open"], [4.4, "wipe"], [6.6, "door_shut"], [8.9, "sit"], [10.2, "notebook"], [13.0, "milk"],
	[17.0, "glass"], [18.2, "note"], [20.0, "stand"], [20.4, "@pipe"], [22.0, "kettle"], [26.0, "pipe"], [30.6, "match_drop"], [33.0, "kettle_off"],
	[41.0, "sit"], [42.0, "note"], [44.0, "@turn"], [45.6, "turned"], [51.0, "glass"], [51.15, "cough_swallowed"], [52.4, "stand"],
	[53.2, "@leave"], [56.8, "door_open"], [57.6, "door_shut"], [58.0, "ended"],
]
const HOLDS := [[33.4, 37.6], [48.2, 50.6], [51.6, 54.0]]

var t := 0.0 ## As in a real visit of four minutes.
var now := 0.0
var beat := &"in"
var officer := {"board": 0.0, "pose": &"stand", "looks_at": &"", "mood": 0.0}
var farmer := {"board": 5.0, "pose": &"stand", "carries": &""}
var folk: Array[Dictionary] = []
var cover := 0.0
var how := &"clean"
var _done := 0


func _init() -> void:
	for i in 3:
		folk.append({"breath": 1.0, "cough": 0.0, "state": &"calm"})


static func _at(list: Array, when: float) -> float:
	for i in range(1, list.size()):
		if when < list[i][0]:
			return lerpf(list[i - 1][1], list[i][1], inverse_lerp(list[i - 1][0], list[i][0], when))
	return list[-1][1]


func step(dt: float) -> void:
	var was := roundi(officer.board)
	now += dt
	t = now * 4.0
	officer.board = _at(HIS, now)
	farmer.board = _at(MINE, now)
	var board := roundi(officer.board)
	if board != was and board in CREAKY:
		heard.emit(&"creak", board, 1.0)
	var holding := HOLDS.any(func(h: Array) -> bool: return now > h[0] and now < h[1])
	for i in 3:
		folk[i].state = &"holding" if holding else &"short" if now > 20.0 and now < 56.0 else &"calm"
		folk[i].breath = clampf(1.0 - (now - 18.0) / 30.0, 0.2, 1.0)
	folk[1].cough = clampf((now - 26.0) / 5.0, 0.0, 1.0) if now < 36.6 else 0.0
	cover = 1.0 if now > 22.0 and now < 33.0 else 0.0
	while _done < HAPPENS.size() and now >= HAPPENS[_done][0]:
		_happen(HAPPENS[_done][1])
		_done += 1


func _happen(what: String) -> void:
	if what.begins_with("@"):
		beat = StringName(what.substr(1))
		beat_began.emit(beat)
	elif what in ["sit", "stand", "wipe", "notebook", "pipe"]:
		officer.pose = StringName(what)
	elif what == "note":
		noted.emit({"id": &"cups", "cause": &"cups", "board": 10})
	elif what == "turned":
		turned.emit()
	elif what == "ended":
		ended.emit(how)
	else:
		heard.emit(StringName(what), 6.0, 1.0)
