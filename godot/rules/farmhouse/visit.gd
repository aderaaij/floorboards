class_name Visit
extends RefCounted
## The visit, while it goes on: the officer above, the three below, and one pair of hands between them. Everybody else only
## reads it and listens to its signals. The same state, seed and input always give the same visit: chance is only in which of his
## lines he says.
##
## He goes through a row of small acts, one after another (_acts), and the farmer has a row too (_chores). An answer puts new ones in
## front. What is loud is a noise with an end; the loudest of those that do not come from below is the cover.

signal spoke(id: StringName)
signal noted(note: Dictionary)
signal heard(kind: StringName, board: int, loud: float) ## Any noise, from above and from below, covered or not.
signal beat_began(id: StringName)
signal turned
signal ended(how: StringName)

const LINES := 3 ## This many notes, and the turn goes wrong.
const REACH := 2 ## He hears a breath, or a cough in a blanket, up to this many boards from the one he stands on, which is 0. With two whole
## boards between him and them he does not. In the turn he hears everywhere. Counted by FarmState.far, here, in the plan and in the picture.
const RING := 9.0
const RING_CALM := 15.0
const BREATH := 7.0 ## Seconds that it can be held.
const RECOVER := 0.2 ## Of a whole breath, per second. Under cover they can gulp.
const GULP := 0.36
const SHORT := 0.12 ## Let go with less than this, and it is heard. The line on the bar.
const SWALLOW := 0.06 ## What it costs to hold back a cough,
const AIR := 0.24 ## but it never leaves less than this: two coughs on one breath can always be got through.
const COVERS := 0.6 ## As loud as this, and they clear their throats by themselves.
const COMING := 0.6 ## From here on a cough is on its way, and it takes at least three seconds.
const FASTEST := 0.13
const WARNING := 3.0 ## Before he listens he goes still.
const OPEN := 0.8 ## Seconds of breathing before he hears it: time to press the key.
const UNDER_WOOL := 0.4 ## How loud a cough is into a blanket. Further away than REACH he does not hear it.
const PATIENT := 0.3 ## While there is something new to read all goes slower under the floor: coughs, breath spent and breath won back.
const PACE := 1.0 ## Boards per second.
const SMALL := 2 ## Which of the three is the child.
const NEAR: Array[float] = [1.0, 0.72, 0.38, 0.14, 0.0]

## How many ways there are to say each of his lines. The words are in data/farmhouse_talk.json, as id_1, id_2 and so on.
const WAYS: Dictionary[StringName, int] = {
	&"greet": 3, &"sits": 3, &"ask_alone": 3, &"ask_milk": 3, &"thanks_milk": 3, &"no_milk": 3, &"ask_dresser": 3, &"at_dresser": 3, &"ask_cups": 3,
	&"brought": 3, &"clock": 3, &"key": 2, &"key_rug": 2, &"ask_key": 2, &"key_back": 2, &"ask_kettle": 3, &"at_stove": 3, &"back": 3, &"ask_floor": 3, &"turn": 3,
	&"laughs": 2, &"not_funny": 2, &"silence": 3, &"clean": 3, &"suspicious": 2, &"found": 2, &"creak": 3, &"cough": 3, &"breath": 2, &"gasp": 2, &"aside": 4, &"praise": 2,
	&"to_alone": 3, &"to_sister": 2, &"to_one_glass": 2, &"to_two_glasses": 2, &"to_mother": 2, &"to_mice": 2, &"to_old_house": 2,
	&"to_wire": 2, &"to_gone": 2, &"to_own_key": 2, &"to_look_there": 2,
}

var t := 0.0
var beat: StringName = &""
var officer := {"board": 0.0, "pose": &"outside", "looks_at": &"door", "mood": 0.1}
var farmer := {"board": 4.0, "pose": &"stand", "carries": &""}
var said := {"id": &"", "who": &""}
var answers: Array[Dictionary] = []
var answer_left := 0.0
var folk: Array[Dictionary] = []
var hold := 1.0
var noise := 0.0 ## The loudest thing that comes from below or from a board, now.
var cover := 0.0
var notes: Array[Dictionary] = []
var over: StringName = &""

var state: FarmState
var question: StringName = &"" ## What is being asked, while answers is not empty.
var holding := false
var listening: StringName = &"" ## soon, or now: a breath is heard then.
var listen_left := 0.0 ## Seconds until he does, or until he stops.
var reach := 0 ## How many boards away he hears a breath while he listens.
var kettle := false ## It sings.
var glass := false ## He has something to put down.
var key: StringName = &"his" ## The small key of his watch: his, rolls, below, rug, up (on the floor again), or back, with him.
var clock_runs := true ## The farmer's clock. It stops at the turn, and earlier when its own key was given away.
var reads := Callable() ## The ids of the answers to the seconds it takes to read them all. Until then the ring stays open.
var reading := 0.0 ## Seconds that are left of it. He is patient then, and under the floor all goes slower.
var times := Callable() ## A line's id to the seconds it takes to read. The words are not known here; without it every line is as long.
var calm := false ## Set before the first step: longer rings.
var known: Dictionary = {} ## Lines that were heard in an earlier try: he says them faster. id -> true
var log_: Array[Array] = [] ## [t, what, which], for the tests and for the morning after.

var _rng := RandomNumberGenerator.new()
var _acts: Array[Dictionary] = []
var _act: Dictionary = {}
var _act_for := 0.0
var _chores: Array[Dictionary] = []
var _chore: Dictionary = {}
var _chore_for := 0.0
var _noises: Array[Dictionary] = [] ## {kind, loud, from, till, rise, below}
var _creaked: Dictionary[int, int] = {}
var _ring := RING
var _winded := false
var _said_alone := false ## And nothing has shown yet that it is not so.
var _cup_gone := false
var _last_heard := -9.0
var _breath_told := false
var _open_for := 0.0
var _done := false ## After the turn nothing is written down any more.
var caught := false ## The third line is written. Nothing counts any more, and he hears nothing new.
var _hurried := false
var _quick := false ## He has been seen coming in before: until he sits.
var _poked := false
var _talks_till := 0.0
var _cover_kind: StringName = &""


func _init(state_: FarmState, seed_: int = 0) -> void:
	state = state_
	_rng.seed = seed_
	for i in FarmPlace.FOLK.size():
		folk.append({"id": FarmPlace.FOLK[i].id, "breath": 1.0, "cough": 0.0, "state": &"calm"})
	var seat := state.his_chair()
	_acts = [
		_beat(&"arrive"), _noise(&"knock", 0.7, 1.0, 1), _pose(&"outside", 2.6, &"door"), _pose(&"enter", 1.6, &"farmer"),
		_noise(&"wipe", 0.5, 3.0, 1), _pose(&"wipe", 3.0, &"floor"), _say(&"greet"),
		_beat(&"sit"), _walk(seat), _noise(&"chair", 0.75, 1.0, seat), _pose(&"sit", 1.4, &"notebook"), _look(range(seat - 3, seat + 4), [&"sawdust", &"blanket"]),
		_say(&"sits"), _ask(&"alone"), _listen(2.6),
		_beat(&"milk"), _ask(&"milk"),
		_beat(&"dresser"), _ask(&"dresser"),
		_beat(&"window"), _walk(FarmState.WINDOW), _pose(&"watch", 2.2, &"clock"), _say(&"clock"), _pose(&"wind", 2.4, &"watch"), _call(_slips), _pose(&"slip", 2.6, &"floor"), {"do": &"key"},
		_beat(&"stove"), _noise(&"kettle", 0.85, 999.0, FarmState.STOVE, 3.0), _pose(&"stand", 1.5, &"stove"), _ask(&"kettle"),
		_beat(&"again"), _walk(seat), _noise(&"chair", 0.75, 1.0, seat), _pose(&"sit", 1.6, &"notebook"), _say(&"back"), _ask(&"floor"), _pose(&"write", 1.0, &"notebook"), _say(&"aside"), _pose(&"write", 2.0, &"notebook"),
		{"do": &"turn"},
	]


# --- What he can be made to do ---------------------------------------------------------------------------------------

static func _beat(id: StringName) -> Dictionary:
	return {"do": &"beat", "id": id}

static func _pose(pose: StringName, secs: float, looks: StringName) -> Dictionary:
	return {"do": &"pose", "pose": pose, "secs": secs, "looks": looks}

static func _walk(to: int) -> Dictionary:
	return {"do": &"walk", "to": to}

static func _say(id: StringName) -> Dictionary:
	return {"do": &"say", "id": id}

static func _ask(id: StringName) -> Dictionary:
	return {"do": &"ask", "id": id}

static func _listen(secs: float) -> Dictionary:
	return {"do": &"listen", "secs": secs}

static func _noise(kind: StringName, loud: float, secs: float, board: int, rise := 0.0) -> Dictionary:
	return {"do": &"noise", "kind": kind, "loud": loud, "secs": secs, "board": board, "rise": rise}

static func _look(floor_: Array, clues: Array) -> Dictionary:
	return {"do": &"look", "floor": floor_, "clues": clues}

static func _call(what: Callable) -> Dictionary:
	return {"do": &"call", "what": what}


# --- The questions ----------------------------------------------------------------------------------------------------

## What can be said to a question now: {id, does}.
func _choices(ask: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seated: bool = farmer.pose == &"sit"
	var loud := {"id": &"scrape", "does": &"scrape"} if seated else {"id": &"poke", "does": &"poke"}
	match ask:
		&"alone":
			out = [{"id": &"alone", "does": &"at_once"}, {"id": &"sister", "does": &"slow"}, loud]
		&"milk":
			out = [{"id": &"one_glass", "does": &"fetch"}, {"id": &"sour", "does": &"at_once"}]
			if state.clues.has(&"cup"):
				out.insert(1, {"id": &"two_glasses", "does": &"fetch"})
		&"dresser":
			out = [{"id": &"go_on", "does": &"at_once"}, {"id": &"bring", "does": &"fetch"}, {"id": &"dust", "does": &"slow"}]
		&"cups":
			out = [{"id": &"joke", "does": &"at_once"}, {"id": &"mother", "does": &"slow"}, loud]
		&"key":
			out = [{"id": &"wire", "does": &"fetch"}, {"id": &"gone", "does": &"at_once"}, {"id": &"own_key", "does": &"slow"}]
			if state.far(SMALL, FarmPlace.KEY) <= 1.0:
				out.append({"id": &"look_there", "does": &"look_there"})
		&"kettle":
			out = [{"id": &"leave_it", "does": &"at_once"}, {"id": &"take_off", "does": &"fetch"}]
		&"floor":
			out = [{"id": &"mice", "does": &"at_once"}, {"id": &"old_house", "does": &"slow"}, loud]
	return out


## What an answer will do, before it is given: {path: boards the farmer walks over, creaks: those of them that will be heard,
## him: boards the officer walks over, cover: how loud, secs: for how long, against: a clue that proves it a lie, or &""}.
func foresee(index: int) -> Dictionary:
	var f := {"path": [], "creaks": [], "him": [], "cover": 0.0, "secs": 0.0, "against": &""}
	if index < 0 or index >= answers.size():
		return f
	var me := roundi(farmer.board)
	match answers[index].id:
		&"alone":
			f.against = _against()
		&"mice", &"gone":
			f.against = _heard_them()
		&"wire":
			f.path = _boards(me, FarmState.DRESSER) + _boards(FarmState.DRESSER, state.my_chair())
			f.cover = 0.65
			f.secs = 5.0
		&"look_there":
			f.cover = 0.72
			f.secs = 5.0
			f.against = &"cough" if folk[SMALL].cough >= COMING else &"" # she cannot do it now
		&"scrape", &"poke":
			f.cover = 0.8
			f.secs = 3.0
		&"joke":
			f.cover = 0.8 if officer.mood < 0.5 else 0.0
			f.secs = 2.4
		&"one_glass", &"two_glasses":
			f.path = _boards(me, FarmState.MILK) + _boards(FarmState.MILK, state.my_chair())
			f.cover = 0.85
			f.secs = 5.0 if answers[index].id == &"one_glass" else 8.0
		&"go_on", &"dust":
			f.him = _boards(state.his_chair(), FarmState.DRESSER)
		&"bring":
			f.path = _boards(me, FarmState.DRESSER) + _boards(FarmState.DRESSER, state.my_chair())
		&"leave_it":
			f.him = _boards(FarmState.WINDOW, FarmState.STOVE)
			f.cover = 0.85
			f.secs = 9.0
		&"take_off":
			f.path = _boards(me, FarmState.STOVE + 1) + _boards(FarmState.STOVE + 1, state.my_chair())
			f.him = _boards(FarmState.WINDOW, state.his_chair())
	var trodden: Array = f.path + f.him
	if answers[index].id == &"leave_it":
		trodden = [] # the kettle is louder
	elif answers[index].id == &"take_off":
		trodden = _boards(FarmState.STOVE + 1, state.my_chair())
	for b: int in trodden:
		if state.creaks(b) and not state.has(b, FarmState.Flag.RUG) and not f.creaks.has(b):
			f.creaks.append(b)
	return f


## What he has heard from below and written down, or &"".
func _heard_them() -> StringName:
	for n in notes:
		if n.id in [&"cough", &"gasp", &"breath"]:
			return n.id
	return &""


## The clue that shows he does not live alone: whatever still lies about.
func _against() -> StringName:
	for c: StringName in [&"cup", &"mitten", &"blanket"]:
		if state.clues.has(c) and not (c == &"cup" and _cup_gone):
			return c
	return &""


static func _boards(from: int, to: int) -> Array:
	var out := []
	while from != to:
		from += signi(to - from)
		out.append(from)
	return out


## Gives one of the answers. To say nothing: let the ring close.
func answer(index: int) -> void:
	if index < 0 or index >= answers.size() or over != &"":
		return
	var id: StringName = answers[index].id
	var does: StringName = answers[index].does
	answers = []
	question = &""
	answer_left = 0.0
	log_.append([t, "answer", id])
	var heard_them := _heard_them() != &"" # what he had heard when it was said, not a moment later
	var seat := state.his_chair()
	var mine := state.my_chair()
	var next: Array[Dictionary] = []
	var wait := {"do": &"wait"}
	if does == &"slow":
		farmer.pose = &"think" if farmer.pose != &"sit" else &"sit"
		next.append(_pose(&"wait", 2.4, &"farmer"))
		_feel(0.05)
	next.append({"do": &"reply", "id": id})
	if WAYS.has(StringName("to_" + id)) and not id in [&"wire", &"look_there"]:
		next.append(_say(StringName("to_" + id)))
	match id:
		&"alone":
			_said_alone = true
			next.append(_call(_doubt))
		&"mice":
			next.append(_call(func() -> void:
				if heard_them:
					_note(&"lie", &"mice", roundi(officer.board))))
		&"wire":
			_feel(-0.04)
			_chores = [_walk(FarmState.DRESSER), _pose(&"reach", 1.4, &"dresser"), _noise(&"wire", 0.65, 5.0, FarmPlace.KEY), _pose(&"wire", 5.0, &"floor"), _call(_key_back)]
			_chores.append_array([_walk(mine), _noise(&"chair", 0.65, 0.9, mine), _pose(&"sit", 0.2, &"officer")])
			next.append_array([_say(&"to_wire"), {"do": &"until_key"}, _say(&"key_back")])
		&"gone":
			next.append(_call(func() -> void:
				if heard_them:
					_note(&"lie", &"gone", FarmPlace.KEY)))
			_feel(0.14)
		&"own_key":
			_feel(-0.1)
			clock_runs = false
		&"look_there":
			next.append_array([_noise(&"rain", 0.72, 5.0, FarmState.WINDOW), _pose(&"look_out", 3.0, &"window"), _call(_push_up), _say(&"to_look_there"), {"do": &"key_up"}])
		&"poke", &"scrape":
			_feel(0.16 if _poked else 0.08) # he looks up, and the second time he keeps looking
			_poked = true
			var board := roundi(farmer.board)
			next.append(_noise(id, 0.8, 3.0, board))
			next.append(_pose(&"look_up", 3.0, &"farmer"))
		&"joke":
			if officer.mood < 0.5:
				next.append(_noise(&"laugh", 0.8, 2.4, roundi(officer.board)))
				next.append(_say(&"laughs"))
				_feel(-0.05)
			else:
				next.append(_say(&"not_funny"))
				_feel(0.08)
		&"one_glass", &"two_glasses":
			glass = true
			_feel(-0.08)
			_chores = [_walk(FarmState.MILK), _pose(&"pump", 5.0 if id == &"one_glass" else 8.0, &"milk"), _walk(mine), _pose(&"sit", 0.2, &"officer")]
			_chores.insert(1, _noise(&"pump", 0.85, 5.0 if id == &"one_glass" else 8.0, FarmState.MILK))
			_chores.insert(4, _noise(&"chair", 0.65, 0.9, mine))
			if id == &"two_glasses":
				_cup_gone = true
			next.append_array([wait, _say(&"thanks_milk")])
		&"sour":
			_feel(0.18)
			next.append(_say(&"no_milk"))
		&"go_on", &"dust":
			next.append_array([_walk(FarmState.DRESSER), _pose(&"stand", 1.2, &"dresser"), _look([], [&"cup"]), _noise(&"rain", 0.72, 7.0, FarmState.WINDOW, 3.0),
				_say(&"at_dresser"), _ask(&"cups"), _listen(3.0)])
		&"bring":
			_feel(0.06)
			_chores = [_walk(FarmState.DRESSER), _pose(&"reach", 1.6, &"dresser"), _walk(mine), _noise(&"chair", 0.65, 0.9, mine), _pose(&"sit", 0.2, &"officer")]
			next.append_array([wait, _say(&"brought"), _noise(&"rain", 0.72, 7.0, FarmState.WINDOW, 3.0), _say(&"aside"), _pose(&"write", 3.0, &"notebook"), _listen(3.0)])
		&"leave_it":
			next.append_array([_walk(FarmState.STOVE), _call(_kettle_off), _pose(&"warm", 2.0, &"stove"), _look(range(2, 6), [&"mitten"]), _say(&"at_stove"), _listen(3.0)])
		&"take_off":
			_chores = [_walk(FarmState.STOVE + 1), _call(_kettle_off), _pose(&"kettle", 1.4, &"stove"), _walk(mine), _noise(&"chair", 0.65, 0.9, mine), _pose(&"sit", 0.2, &"officer")]
			next.append(wait)
	_go_first(next)
	_act = {}


## To give no answer, without waiting for the ring to close.
func say_nothing() -> void:
	if not answers.is_empty() and over == &"":
		_silence()


## The key rolls from the window to the loose board, and falls through the crack beside it. On the rug it only lies down.
func _slips() -> void:
	key = &"rolls"
	heard.emit(&"key", FarmState.WINDOW, 0.3)


func _falls() -> void:
	if state.has(FarmPlace.KEY, FarmState.Flag.RUG):
		key = &"rug"
		heard.emit(&"key_rug", FarmPlace.KEY, 0.1)
		_go_first([_pose(&"bend", 1.8, &"floor"), _look(range(9, FarmState.BOARDS), []), _call(_key_back), _say(&"key_rug")])
		return
	key = &"below"
	heard.emit(&"key_falls", FarmPlace.KEY, 0.4)
	_go_first([_say(&"key"), {"do": &"listen", "secs": 4.6, "kneel": true}, _look(range(9, FarmState.BOARDS), []), _ask(&"key")])


func _key_back() -> void:
	key = &"back"


## The small one, while he looks out of the window. With a cough on its way she cannot.
func _push_up() -> void:
	if folk[SMALL].cough < COMING:
		key = &"up"
		heard.emit(&"key_up", FarmPlace.KEY, 0.2)


func _silence() -> void:
	var was := question
	answers = []
	question = &""
	log_.append([t, "answer", &"silence"])
	_feel(0.12)
	var next: Array[Dictionary] = [_say(&"silence")]
	match was: # he does as he likes
		&"dresser":
			next.append_array([_walk(FarmState.DRESSER), _pose(&"stand", 1.2, &"dresser"), _look([], [&"cup"]), _noise(&"rain", 0.72, 7.0, FarmState.WINDOW, 3.0),
				_say(&"at_dresser"), _ask(&"cups"), _listen(3.0)])
		&"kettle":
			next.append_array([_walk(FarmState.STOVE), _call(_kettle_off), _pose(&"warm", 2.0, &"stove"), _look(range(2, 6), [&"mitten"]), _say(&"at_stove"), _listen(3.0)])
	_go_first(next)
	_act = {}


func _go_first(next: Array[Dictionary]) -> void:
	next.append_array(_acts)
	_acts = next


func _feel(by: float) -> void:
	officer.mood = clampf(officer.mood + by, 0.0, 1.0)


func _kettle_off() -> void:
	kettle = false
	for n in _noises:
		if n.kind == &"kettle":
			n.till = t


## "I live alone", and there it lies: once he has seen it, both are written down.
func _doubt() -> void:
	for n in notes:
		if n.id in [&"cup", &"mitten", &"blanket"]:
			_said_alone = false
			_note(&"lie", n.id, n.board)
			return


# --- What he notices --------------------------------------------------------------------------------------------------

func _note(id: StringName, cause: StringName, board: int) -> void:
	if _done or over != &"" or notes.size() >= LINES:
		return
	var n := {"id": id, "cause": cause, "board": board, "t": t}
	notes.append(n)
	log_.append([t, "note", id])
	_feel(0.12)
	noted.emit(n)
	if WAYS.has(id) and listening == &"" and not beat in [&"arrive", &"turn"]:
		_aside(id)
	if notes.size() >= LINES:
		_caught()


## Something he says by the way, while he goes on with what he does.
func _aside(id: StringName) -> void:
	if t < _talks_till or _act.get("do", &"") == &"ask": # a question stays until it is answered
		return
	said = {"id": StringName("%s_%d" % [id, _rng.randi_range(1, WAYS[id])]), "who": &"officer"}
	_talks_till = t + _seconds(said.id, 3.6)
	spoke.emit(said.id)


func _seconds(id: StringName, otherwise: float) -> float:
	var secs: float = times.call(id) if times.is_valid() else otherwise
	return secs * (0.55 if known.has(id) else 1.0)


func _see(floor_: Array, clues: Array) -> void:
	for c: StringName in clues:
		if not state.clues.has(c) or (c == &"cup" and _cup_gone) or (c == &"sawdust" and state.has(FarmPlace.SAWDUST, FarmState.Flag.RUG)):
			continue
		_note(c, c, state.clue_at(c))
		if _said_alone and c != &"sawdust":
			_said_alone = false
			_note(&"lie", c, state.clue_at(c))
	for b: int in floor_:
		if state.shows_nails(b):
			_note(&"nails", &"nails", b)
			return


## Something from below. Does it reach him?
func _from_below(kind: StringName, loud: float, who: int) -> void:
	var board := state.folk[who]
	heard.emit(kind, board, loud)
	noise = maxf(noise, loud)
	_noises.append({"kind": kind, "loud": loud, "from": t, "till": t + 0.6, "rise": 0.0, "below": true})
	log_.append([t, kind, folk[who].id])
	if loud * (1.0 - 0.05 * state.far(who, officer.board)) > maxf(cover, 0.28) and officer.pose != &"outside" and t - _last_heard > 2.5:
		_last_heard = t
		_note(kind, folk[who].id, board)


## Boots on a board. The first time it gives he stops for a moment; the second time he writes it down.
func _tread(board: int, his: bool) -> void:
	heard.emit(&"step", board, 0.3)
	if not state.creaks(board):
		return
	var soft := state.has(board, FarmState.Flag.RUG)
	heard.emit(&"creak", board, 0.3 if soft else 0.6)
	var hid := cover >= COVERS
	_noises.append({"kind": &"creak", "loud": 0.3 if soft else 0.6, "from": t, "till": t + 0.6, "rise": 0.0, "below": true})
	for i in folk.size():
		if state.far(i, board) <= 1.0 and folk[i].cough < COMING:
			folk[i].cough = minf(COMING, folk[i].cough + (0.05 if soft else 0.12))
	if soft or hid or _done:
		return
	_creaked[board] = _creaked.get(board, 0) + 1
	log_.append([t, "creak", board])
	if _creaked[board] == 2:
		_note(&"board", &"board", board)
	elif his:
		_act["pause"] = 1.0
		_aside(&"creak")


## They have just gasped, and cannot hold it again yet.
func winded() -> bool:
	return _winded


func creaked(board: int) -> int:
	return _creaked.get(board, 0)


# --- The turn and the end ------------------------------------------------------------------------------------------------

## The third line. He finishes nothing any more: he sits down where he sat, and the pen lies still.
func _caught() -> void:
	caught = true
	holding = false
	noise = 0.0
	answers = []
	question = &""
	listening = &""
	_chores = []
	_chore = {}
	_act = {}
	_acts = [_pose(&"write", 1.6, &"notebook"), _walk(state.his_chair()), _beat(&"turn"), _call(func() -> void:
			clock_runs = false
			turned.emit()), _pose(&"pen_down", 3.0, &"farmer"),
		_say(&"turn"), _pose(&"lean", 3.0, &"floor"), _beat(&"table"), _say(&"found"), _pose(&"point", 5.0, &"floor"), {"do": &"over", "how": &"found"}]


func _the_turn() -> void:
	var long := 10.0 + 2.0 * float(officer.mood) + (0.0 if clock_runs else 0.8)
	_go_first([_beat(&"turn"), _say(&"turn"), _call(func() -> void:
		clock_runs = false
		turned.emit()), _pose(&"pen_down", 1.6, &"farmer"), {"do": &"listen", "secs": long, "turn": true}, _call(func() -> void:
		_done = true
		_the_end())])


func _the_end() -> void:
	var how := &"clean" if notes.is_empty() else &"suspicious"
	_feel(-1.0)
	var praise: Array[Dictionary] = [_beat(&"leave")]
	if glass:
		praise.append(_say(&"praise"))
	praise.append_array([_say(how), _walk(FarmState.DOOR), _pose(&"turn_round" if how == &"suspicious" else &"nod", 2.6, &"floor" if how == &"suspicious" else &"farmer"),
		_pose(&"outside", 1.4, &"door"), {"do": &"over", "how": how}])
	_go_first(praise)


# --- Time ---------------------------------------------------------------------------------------------------------------

## holding: the breath key is down.
func step(dt: float, hold_: bool) -> void:
	while dt > 0.0001 and over == &"":
		var d := minf(dt, 0.1)
		dt -= d
		_tick(d, hold_)


## Who has seen him come in before does not have to watch him wipe his boots again.
func _hurry() -> void:
	if not known.keys().any(func(k: StringName) -> bool: return String(k).begins_with("greet_")):
		return
	for a in _acts:
		if a.do == &"ask":
			break
		if a.has("secs"):
			a.secs *= 0.3
	_quick = true


## Does anything still count? Not after the third line, and not when the turn is over.
func counts() -> bool:
	return not caught and not _done and over == &""


## Would he hear a cough of this one, if it came now?
func hears(i: int) -> bool:
	var loud := UNDER_WOOL if state.blankets[i] else 0.85
	if state.blankets[i] and state.far(i, officer.board) > REACH:
		return false
	return officer.pose != &"outside" and loud * (1.0 - 0.05 * state.far(i, officer.board)) > maxf(cover, 0.28)


## The noise that covers a cough now, or &"".
func covered_by() -> StringName:
	return _cover_kind if cover >= COVERS and counts() else &""


## Are the words that were said last still to be read? A question stays until it is answered.
func speaks() -> bool:
	return t < _talks_till + 1.0 or not answers.is_empty() or _act.get("do", &"") == &"ask"


func _tick(dt: float, hold_: bool) -> void:
	if not _hurried:
		_hurried = true
		_hurry()
	t += dt
	_run_noises(dt)
	_run_ring(dt)
	_run_acts(dt)
	if over != &"":
		return
	_run_chores(dt)
	_run_below(dt, hold_)


func _run_noises(_dt: float) -> void:
	cover = 0.0
	noise = 0.0
	for i in range(_noises.size() - 1, -1, -1):
		var n := _noises[i]
		if t >= n.till:
			_noises.remove_at(i)
			continue
		var loud: float = n.loud * (clampf((t - n.from) / n.rise, 0.0, 1.0) if n.rise > 0.0 else 1.0)
		if n.below:
			noise = maxf(noise, loud)
		else:
			if loud > cover:
				cover = loud
				_cover_kind = n.kind


func _run_ring(dt: float) -> void:
	if answers.is_empty():
		return
	if reading > 0.0:
		reading -= dt
		return
	answer_left -= dt / _ring
	if answer_left <= 0.0:
		answer_left = 0.0
		_silence()


func _run_acts(dt: float) -> void:
	for guard in 40:
		if _act.is_empty():
			if _acts.is_empty():
				return
			_act = _acts.pop_front()
			_act_for = 0.0
			_begin(_act, officer)
			if over != &"":
				return
			if _act.is_empty(): # what he saw was the third line
				continue
		if not _goes_on(_act, officer, dt):
			_act = {}
			dt = 0.0
			continue
		return


func _run_chores(dt: float) -> void:
	for guard in 20:
		if _chore.is_empty():
			if _chores.is_empty():
				return
			_chore = _chores.pop_front()
			_chore_for = 0.0
			_begin(_chore, farmer)
		_chore_for += dt
		match _chore.do:
			&"walk":
				if _go(farmer, _chore.to, dt, false):
					return
			&"pose":
				if _chore_for < _chore.secs:
					return
		_chore = {}
		dt = 0.0


func _begin(a: Dictionary, who: Dictionary) -> void:
	match a.do:
		&"beat":
			beat = a.id
			log_.append([t, "beat", a.id])
			beat_began.emit(a.id)
		&"pose":
			who.pose = a.pose
			if who == officer:
				officer.looks_at = a.looks
		&"walk":
			if roundi(who.board) != a.to:
				who.pose = &"walk"
			if who == officer:
				officer.looks_at = &"ahead"
		&"say":
			var id := StringName("%s_%d" % [a.id, _rng.randi_range(1, WAYS.get(a.id, 1))])
			said = {"id": id, "who": &"officer"}
			a["secs"] = _seconds(id, 3.6)
			_talks_till = t + a.secs
			spoke.emit(id)
		&"reply":
			said = {"id": a.id, "who": &"farmer"}
			a["secs"] = _seconds(a.id, 2.4)
			spoke.emit(a.id)
		&"ask":
			var id := StringName("ask_%s_%d" % [a.id, _rng.randi_range(1, WAYS.get(StringName("ask_" + a.id), 1))])
			said = {"id": id, "who": &"officer"}
			a["known"] = known.keys().any(func(k: StringName) -> bool: return String(k).begins_with("ask_" + a.id)) # these answers were read in another try
			officer.looks_at = &"farmer"
			a["secs"] = _seconds(id, 3.0)
			_talks_till = t + a.secs
			spoke.emit(id)
		&"listen":
			listening = &"soon"
			listen_left = WARNING
			reach = FarmState.BOARDS if a.has("turn") else REACH
			_breath_told = false
			_open_for = 0.0
			officer.pose = &"pen_down" if a.has("turn") else &"kneel" if a.has("kneel") else &"still"
			officer.looks_at = &"key" if a.has("kneel") else officer.looks_at
		&"noise":
			_noises.append({"kind": a.kind, "loud": a.loud, "from": t, "till": t + a.secs, "rise": a.rise, "below": false})
			if a.kind == &"kettle":
				kettle = true
			heard.emit(a.kind, a.board, a.loud)
		&"look":
			_see(a.floor, a.clues)
		&"key":
			_falls()
		&"key_up":
			if key == &"up":
				_feel(-0.14)
				_go_first([_pose(&"bend", 1.8, &"key"), _call(_key_back), _say(&"key_back")])
			else:
				_feel(0.14)
		&"call":
			(a.what as Callable).call()
		&"turn":
			_the_turn()
		&"over":
			over = a.how
			log_.append([t, "over", over])
			ended.emit(over)


## False when it is done.
func _goes_on(a: Dictionary, who: Dictionary, dt: float) -> bool:
	if a != _act: # something else came between
		return false
	_act_for += dt
	match a.do:
		&"pose", &"say", &"reply":
			return _act_for < a.secs
		&"walk":
			return _go(who, a.to, dt, true)
		&"until_key":
			officer.pose = &"stand"
			officer.looks_at = &"key"
			return key != &"back"
		&"wait":
			officer.pose = &"write"
			officer.looks_at = &"farmer"
			return not (_chores.is_empty() and _chore.is_empty())
		&"ask":
			if not a.has("open") and _act_for >= a.secs:
				a["open"] = true
				question = a.id
				answers = _choices(a.id)
				_ring = RING_CALM if calm else RING
				answer_left = 1.0
				reading = 0.0
				if reads.is_valid():
					reading = reads.call(answers.map(func(x: Dictionary) -> StringName: return x.id)) * (0.35 if a.get("known", false) else 1.0)
			return not a.has("open") or not answers.is_empty()
		&"listen":
			return _listens(a, dt)
	return false


func _go(who: Dictionary, to: int, dt: float, his: bool) -> bool:
	if his and _act.get("pause", 0.0) > 0.0:
		_act.pause -= dt
		officer.pose = &"shift"
		officer.looks_at = &"floor"
		return true
	var before := roundi(who.board)
	who.pose = &"walk"
	who.board = move_toward(who.board, float(to), dt * PACE * (1.3 if not his else 2.0 if _quick and beat in [&"arrive", &"sit"] else 1.0))
	var now := roundi(who.board)
	if now != before:
		_tread(now, his)
	return not is_equal_approx(who.board, float(to))


## First he goes still, so that it can be seen. Then he hears whoever breathes near him. In the turn there is one noise to breathe under.
func _listens(a: Dictionary, dt: float) -> bool:
	var into := _act_for - WARNING
	if into < 0.0:
		listen_left = -into
		return true
	listening = &"now"
	listen_left = a.secs - into
	officer.pose = &"peer" if a.has("kneel") else &"listen"
	officer.looks_at = &"key" if a.has("kneel") else &"floor"
	if a.has("turn"):
		officer.looks_at = &"farmer"
		var down: float = a.secs * 0.46
		if into > down - 1.6 and into < down:
			officer.pose = &"glass_up" if glass else &"watch_up"
		if into >= down and not a.has("put"):
			a["put"] = true
			_noises.append({"kind": &"glass", "loud": 0.8, "from": t, "till": t + (2.0 if glass else 1.3) + (0.6 if calm else 0.0), "rise": 0.0, "below": false})
			heard.emit(&"glass" if glass else &"watch", state.his_chair(), 0.8)
	_open_for = 0.0 if holding or cover >= COVERS else _open_for + dt
	if _open_for > OPEN and not _breath_told:
		for i in folk.size():
			if a.has("kneel") and state.far(i, FarmPlace.KEY) <= 0.0: # the light has a face in it, and the face moved
				_breath_told = true
				_note(&"light", folk[i].id, FarmPlace.KEY)
				break
			if state.far(i, officer.board) <= reach:
				_breath_told = true
				_from_below(&"breath", 0.9, i)
				break
	if listen_left <= 0.0:
		listening = &""
		return false
	return a == _act


func _run_below(dt: float, hold_: bool) -> void:
	if not counts():
		holding = false
		hold = minf(1.0, hold + dt * RECOVER)
		for f in folk:
			f.cough = maxf(0.0, f.cough - dt)
			f.breath = hold
			f.state = &"calm"
		return
	if reading > 0.0 and not answers.is_empty():
		dt *= PATIENT
	var was := holding
	holding = hold_ and not _winded and hold > 0.0
	if holding:
		hold = maxf(0.0, hold - dt / BREATH)
		if hold <= 0.0:
			holding = false
			_winded = true
			_from_below(&"gasp", 0.95, _nearest())
	else:
		if was and hold < SHORT and hold > 0.0:
			_winded = true
			_from_below(&"gasp", 0.6, _nearest())
		elif _winded and hold >= 0.3: # and only then once more
			_winded = false
		hold = minf(1.0, hold + dt * (GULP if cover >= COVERS else RECOVER))
	for i in folk.size():
		var f := folk[i]
		var who := FarmPlace.FOLK[i]
		var far := state.far(i, officer.board) if officer.pose != &"outside" else 9.0
		var near := lerpf(NEAR[mini(int(far), 4)], NEAR[mini(int(far) + 1, 4)], far - floorf(far))
		f.cough += dt * minf(FASTEST, (who.dust + who.fear * near) * (1.0 + 0.5 * float(officer.mood)))
		if cover >= COVERS and not holding and f.cough >= 0.35:
			heard.emit(&"cough", state.folk[i], 0.2)
			log_.append([t, "cleared", f.id])
			f.cough = 0.0
		elif f.cough >= 1.0:
			if holding: # swallowed. It comes back
				f.cough = 0.35
				hold = maxf(AIR, hold - SWALLOW)
				log_.append([t, "swallowed", f.id])
			else:
				f.cough = 0.0
				if state.blankets[i] and not hears(i):
					heard.emit(&"cough", state.folk[i], UNDER_WOOL) # only they hear it
					log_.append([t, "muffled", f.id])
				else:
					_from_below(&"cough", UNDER_WOOL if state.blankets[i] else 0.85, i)
				for j in folk.size():
					if j != i and folk[j].cough < COMING:
						folk[j].cough = minf(COMING, folk[j].cough + 0.08)
		f.breath = hold if holding else minf(hold, 1.0 - 0.6 * near)
		f.state = &"coughing" if f.cough >= COMING else &"holding" if holding else &"short" if near > 0.3 or hold < 0.4 else &"calm"


func _nearest() -> int:
	var best := 0
	for i in folk.size():
		if state.far(i, officer.board) < state.far(best, officer.board):
			best = i
	return best
