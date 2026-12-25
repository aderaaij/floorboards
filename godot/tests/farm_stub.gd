extends RefCounted
## A visit without rules, for the camera to look at: every beat of it, in the order of the design, with coughs and held breaths at
## fixed moments. ending: how it ends.

signal spoke(id: StringName)
signal noted(note: Dictionary)
signal heard(kind: StringName, board: float, loud: float)
signal beat_began(id: StringName)
signal turned
signal ended(how: StringName)

## When it begins, the beat, the board he goes to, his pose, and what he looks at.
const PLAN: Array[Array] = [
	[0.0, &"arrive", 1.0, &"wipe", &"floor"],
	[8.0, &"sit", 6.0, &"sit", &"notebook"],
	[34.0, &"milk", 6.0, &"sit", &"farmer"],
	[56.0, &"dresser", 10.0, &"stand", &"dresser"],
	[72.0, &"window", 12.0, &"pipe", &"window"],
	[88.0, &"stove", 3.0, &"warm", &"stove"],
	[102.0, &"again", 6.0, &"sit", &"notebook"],
	[126.0, &"turn", 6.0, &"listen", &"farmer"],
	[140.0, &"leave", 1.0, &"turn_round", &"floor"],
	[149.0, &"", 1.0, &"outside", &"door"],
]
const HOLDS: Array[Vector2] = [Vector2(26, 31), Vector2(62, 67), Vector2(128, 133), Vector2(134, 140)]
const COUGHS: Array[Vector2] = [Vector2(40, 0), Vector2(80, 2), Vector2(110, 1), Vector2(118, 2)]

var state := {"folk": [3, 6, 9] as Array[int], "table": 6}
var ending: StringName = &"clean"
var t := 0.0
var beat: StringName = &"arrive"
var officer := {"board": 0.0, "pose": &"stand", "looks_at": &"", "mood": 0.0}
var farmer := {"board": 4.0, "pose": &"stand", "carries": &""}
var said := {}
var answers: Array = []
var answer_left := 0.0
var folk: Array[Dictionary] = []
var hold := 1.0
var noise := 0.0
var cover := 0.0
var notes: Array = []
var over: StringName = &""
var key: StringName = &"his"

var _row := 0


func _init() -> void:
	for i in 3:
		folk.append({"breath": 0.2, "cough": 0.0, "state": &"calm"})


func step(dt: float, _holding := false) -> void:
	if over != &"":
		return
	t += dt
	while _row + 1 < PLAN.size() and t >= PLAN[_row + 1][0]:
		_row += 1
		if PLAN[_row][1] == &"" or (PLAN[_row][1] == &"leave" and ending == &"found"):
			over = ending
			ended.emit(ending)
			return
		beat = PLAN[_row][1]
		beat_began.emit(beat)
		if beat == &"stove":
			var note := {"id": &"mitten", "cause": &"mitten", "board": 3}
			notes.append(note)
			noted.emit(note)
		if beat == &"turn":
			turned.emit()
	var row := PLAN[_row]
	officer.board = move_toward(officer.board, row[2], dt * 1.5)
	var there: bool = is_equal_approx(officer.board, row[2])
	officer.pose = row[3] if there else &"walk"
	officer.looks_at = row[4] if there else &""
	if beat == &"window":
		key = &"his" if t < 76.0 else &"rolls" if t < 78.6 else &"below" if t < 86.0 else &"back"
		if there and key == &"below":
			officer.pose = &"kneel" if t < 81.6 else &"peer" if t < 83.2 else &"stand"
	officer.mood = 1.0 if beat in [&"turn", &"leave"] else 0.2
	hold = 1.0
	var holds := false
	for h in HOLDS:
		if t >= h.x and t < h.y:
			holds = true
			hold = 1.0 - (t - h.x) / 7.0
	for i in 3:
		folk[i].cough = 0.0
		for c in COUGHS:
			if int(c.y) == i and t > c.x - 3.0 and t < c.x + 1.0:
				folk[i].cough = clampf((t - c.x + 3.0) / 3.0, 0.0, 1.0)
		folk[i].state = &"holding" if holds else &"coughing" if folk[i].cough >= 1.0 else &"short" if folk[i].cough > 0.0 else &"calm"
