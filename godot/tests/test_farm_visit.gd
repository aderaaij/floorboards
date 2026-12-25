extends "res://tests/test_case.gd"
## The visit to the farmhouse, played by a bot. What is easy, what is possible, and that nothing comes out of the blue.

const Bot := preload("res://tests/farm_bot.gd")
const J := FarmPlace.Job


func run() -> bool:
	_words()
	_same()
	_ways()
	_lost()
	_scrapes()
	_foretold()
	_no_trap()
	_end_counts_nothing()
	_again()
	return true


# --- Different ways to come through -----------------------------------------------------------------------------------------

const TIDY := [[J.TIDY, &"cup"], [J.TIDY, &"mitten"], [J.TIDY, &"sawdust"]]
const ALL := [[J.TIDY, &"cup"], [J.TIDY, &"mitten"], [J.TIDY, &"sawdust"], [J.TIDY, &"blanket"]]
## name: [the evening, where the three lie, what is said]. Each rests on something else, and each leaves nothing in the notebook.
const WAYS: Dictionary[String, Array] = {
	"hammer and rug": [[[J.NAIL, 4], [J.NAIL, 7], [J.RUG, 3], [J.BLANKET, 1]] + ALL, [2, 9, 5],
		{&"alone": &"alone", &"milk": &"one_glass", &"dresser": &"go_on", &"cups": &"joke", &"key": &"own_key", &"kettle": &"leave_it", &"floor": &"old_house"}],
	"no hammer, and nobody walks twice": [[[J.RUG, 3], [J.BLANKET, 1], [J.BLANKET, 0]] + TIDY, [2, 6, 4],
		{&"alone": &"sister", &"milk": &"sour", &"dresser": &"go_on", &"cups": &"joke", &"key": &"own_key", &"kettle": &"leave_it", &"floor": &"poke"}],
	"the child gives the key back": [[[J.NAIL, 7], [J.RUG, 3], [J.BLANKET, 1], [J.BLANKET, 0]] + TIDY, [3, 8, 10],
		{&"alone": &"alone", &"milk": &"one_glass", &"dresser": &"go_on", &"cups": &"mother", &"key": &"look_there", &"kettle": &"leave_it", &"floor": &"mice"}],
	"the key stays on the rug": [[[J.NAIL, 7], [J.NAIL, 11], [J.RUG, 10], [J.BLANKET, 1]] + ALL, [9, 5, 3],
		{&"alone": &"alone", &"milk": &"one_glass", &"dresser": &"bring", &"kettle": &"take_off", &"floor": &"old_house"}],
	"another table": [[[J.TABLE, 7], [J.NAIL, 7], [J.RUG, 10]] + ALL, [7, 10, 3],
		{&"alone": &"alone", &"milk": &"one_glass", &"dresser": &"bring", &"kettle": &"take_off", &"floor": &"scrape"}],
}


func _ways() -> void:
	for way in WAYS:
		var s := evening(WAYS[way][0])
		s.folk.assign(WAYS[way][1])
		for calm: bool in [false, true]:
			var clean := 0
			var given := 0
			for i in 20:
				var b := Bot.new()
				b.late = 0.3
				b.plan = WAYS[way][2]
				var v := b.play(s, i, calm)
				clean += int(v.over == &"clean")
				if way.begins_with("the child"):
					given += int(v.key == &"back" and v.log_.any(func(l: Array) -> bool: return l[1] == "answer" and l[2] == &"look_there"))
			ok(given >= 14 or not way.begins_with("the child"), "the child pushed the key up %d of 20 times" % given)
			ok(clean >= 14, "%s%s: clean %d of 20 times" % [way, ", calm" if calm else "", clean])


# --- What loses, and what does not -----------------------------------------------------------------------------------------

## Any evening: jobs in any order until the time is up, or only so many.
func some_evening(dice: RandomNumberGenerator, most := 99) -> FarmState:
	var s := FarmPlace.new_game()
	var pool := [[J.RUG, dice.randi_range(1, 11)], [J.TABLE, dice.randi_range(4, 8)]]
	for c in s.clues:
		pool.append([J.TIDY, c])
	for i in 3:
		pool.append_array([[J.NAIL, FarmPlace.CREAKING[i]], [J.BLANKET, i], [J.MOVE, Vector2i(i, dice.randi_range(2, 11))]])
	while not pool.is_empty() and most > 0:
		var j: Array = pool.pop_at(dice.randi_range(0, pool.size() - 1))
		if FarmPlace.check(s, j[0], j[1]).ok:
			s = FarmPlace.apply(s, j[0], j[1])
			most -= 1
	return s


func _lost() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var through := {"nothing prepared": 0, "never a held breath": 0, "always a held breath": 0, "nothing pressed": 0}
	for i in 100:
		var b := Bot.new()
		b.random = true
		var s := FarmPlace.new_game()
		if i > 0: # the free job is no work
			for who in 3:
				s = FarmPlace.apply(s, J.MOVE, Vector2i(who, dice.randi_range(2, 11)))
		through["nothing prepared"] += int(b.play(s, i).over != &"found")
		s = some_evening(dice)
		b = Bot.new()
		b.random = true
		b.never_holds = true
		through["never a held breath"] += int(b.play(s, i).over != &"found")
		b = Bot.new()
		b.random = true
		b.always_holds = true
		through["always a held breath"] += int(b.play(s, i).over != &"found")
		b = Bot.new()
		b.never_answers = true
		b.never_holds = true
		through["nothing pressed"] += int(b.play(s, i).over != &"found")
	for how: String in through:
		ok(through[how] == 0, "%s: came through %d of 100 times" % [how, through[how]])


## Little work, done without a thought, but a steady hand: one or two lines are possible, and he goes home.
func _scrapes() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var went := 0
	for i in 60:
		var s := some_evening(dice, 5)
		for seed_ in 4:
			var b := Bot.new()
			b.late = 0.2
			b.random = seed_ > 0
			if b.play(s, seed_).over == &"suspicious":
				went += 1
				break
	print("   after five jobs without a thought: %d of 60 evenings can still be saved" % went)
	ok(went >= 15, "a bad evening can be saved: %d of 60" % went)


# --- Nothing comes out of the blue --------------------------------------------------------------------------------------------

var _v: Visit
var _coming: Array[float] = [-1.0, -1.0, -1.0]
var _still := -1.0
var _low := -1.0
var _trodden: Array = []
var _lied := false
var _bad: Dictionary[String, int] = {}
var _seen: Dictionary[StringName, int] = {}


func _foretold() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var ends: Dictionary[StringName, int] = {}
	for i in 1500:
		var b := Bot.new()
		b.random = i % 3 > 0
		b.late = dice.randf_range(0.0, 0.8)
		b.blind = dice.randf_range(0.0, 0.5) if i % 2 else 0.0
		b.never_holds = i % 40 == 0
		b.always_holds = i % 40 == 1
		b.never_answers = i % 20 == 2
		b.begins = _watch
		b.each = _look
		var v := b.play(some_evening(dice), i, i % 7 == 0)
		ends[v.over] = ends.get(v.over, 0) + 1
	_v = null
	ok(not ends.has(&""), "every visit ends")
	for what in _bad:
		ok(false, "%s came out of the blue %d times" % [what, _bad[what]])
	for id: StringName in [&"sawdust", &"blanket", &"cup", &"mitten", &"nails", &"board", &"cough", &"gasp", &"breath", &"light", &"lie"]:
		ok(_seen.get(id, 0) > 0, "%s was written down and checked" % id)
	print("   1500 visits: ", ends, " notes ", _seen)


func _watch(v: Visit) -> void:
	_v = v
	_coming = [-1.0, -1.0, -1.0]
	_still = -1.0
	_low = -1.0
	_lied = false
	_trodden = []
	for l in FarmPlace.plan(v.state):
		_trodden.append_array(l.path)
	v.noted.connect(_check)


## What a player could see just before.
func _look() -> void:
	for i in 3:
		_coming[i] = -1.0 if _v.folk[i].cough < Visit.COMING else _v.t if _coming[i] < 0.0 else _coming[i]
	_still = -1.0 if _v.listening == &"" else _v.t if _still < 0.0 else _still
	_low = -1.0 if _v.hold > 0.4 else _v.t if _low < 0.0 else _low
	if not _v.answers.is_empty():
		_lied = false
		for i in _v.answers.size():
			var f := _v.foresee(i)
			_lied = _lied or f.against != &""
			_trodden.append_array(f.path + f.him)
			if _v.answers[i].id == &"alone":
				_lied = _lied or _v._against() != &""


func _check(n: Dictionary) -> void:
	var fair := false
	var s := _v.state
	match n.id:
		&"cough":
			var who := range(3).filter(func(i: int) -> bool: return _v.folk[i].id == n.cause)[0] as int
			fair = _coming[who] >= 0.0 and _v.t - _coming[who] >= 2.8
		&"breath", &"light":
			fair = _still >= 0.0 and _v.t - _still >= Visit.WARNING + Visit.OPEN - 0.2
			if n.id == &"light":
				fair = fair and s.folk.has(FarmPlace.KEY) or s.folk.has(FarmPlace.KEY - 1)
		&"gasp":
			fair = _low >= 0.0 and _v.t - _low >= 0.8
		&"nails":
			fair = s.shows_nails(n.board) and FarmPlace.plan(s).any(func(l: Dictionary) -> bool: return l.sees.has(n.board))
		&"board":
			fair = _v.creaked(n.board) == 2 and s.creaks(n.board) and _trodden.has(n.board)
		&"lie":
			fair = _lied or _seen_clue(n.cause)
		_:
			fair = _seen_clue(n.id)
	_seen[n.id] = _seen.get(n.id, 0) + 1
	if not fair:
		_bad[String(n.id)] = _bad.get(String(n.id), 0) + 1


func _seen_clue(id: StringName) -> bool:
	return _v.state.clues.has(id) and FarmPlace.plan(_v.state).any(func(l: Dictionary) -> bool: return l.clues.has(id))


## The kitchen after these jobs, each of which has to be allowed.
func evening(jobs: Array) -> FarmState:
	var s := FarmPlace.new_game()
	for j: Array in jobs:
		var c := FarmPlace.check(s, j[0], j[1])
		if not ok(c.ok, "%s at %s: %s" % [J.find_key(j[0]), j[1], c.reason]):
			return s
		s = FarmPlace.apply(s, j[0], j[1])
	return s


## The rules know only ids; for every one of them there are words.
func _words() -> void:
	for id in Visit.WAYS:
		for n in range(1, Visit.WAYS[id] + 1):
			ok(FarmTalk.line("%s_%d" % [id, n]) != "", "words for %s_%d" % [id, n])
	for b in FarmPlace.plan():
		ok(FarmTalk.of("plan", b.id) != "", "words for %s" % b.id)
	for l: Dictionary in FarmTalk.all().lines.values() + FarmTalk.all().answers.values():
		ok(l.text != "" and not l.text.contains("!"), l.text)


func _same() -> void:
	var one := Bot.new().play(FarmPlace.new_game(), 5)
	var two := Bot.new().play(FarmPlace.new_game(), 5)
	ok(one.log_ == two.log_ and one.over == two.over and one.t == two.t, "the same visit twice")
	ok(one.over == &"found", "nothing done, and he finds them")


# --- There is always a move that saves ----------------------------------------------------------------------------------------

const HEARD: Array[StringName] = [&"cough", &"gasp", &"breath", &"light"]
const AHEAD := 6.0 ## Seconds that a way out has to hold.

var _next_look := 0.0
var _tried := 0
var _traps: Array[String] = []


## Good and bad players, and everywhere on their way where it is tight: from there on, is there a way to hold and to let go so
## that nothing is heard? Not asked of those who let the breath run below the line themselves: the line is on the bar for that.
func _no_trap() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 31
	for i in 500:
		var b := Bot.new()
		b.random = true
		b.late = dice.randf_range(0.0, 1.2)
		b.blind = dice.randf_range(0.0, 0.7)
		b.always_holds = i % 10 == 0
		_next_look = 0.0
		b.begins = func(v: Visit) -> void: _v = v
		b.each = _look_for_a_trap
		b.play(some_evening(dice), i)
	_v = null
	print("   %d tight moments tried, %d without a way out" % [_tried, _traps.size()])
	for t in _traps.slice(0, 8):
		print("     ", t)
	ok(_tried > 2500, "enough tight moments: %d" % _tried)
	ok(_traps.is_empty(), "%d moments without a way out" % _traps.size())


func _look_for_a_trap() -> void:
	if _v.t < _next_look or not _v.counts() or (_v.hold < Visit.SHORT and not _v.winded()):
		return
	if _v.hold > 0.45 or not (_v.listening != &"" or _v.folk.any(func(f: Dictionary) -> bool: return f.cough > Visit.COMING)):
		return
	if _v.listening == &"now" and _v._open_for > Visit.OPEN - 0.25 and not _v._breath_told: # he went still 3.5 seconds ago, and nobody held anything
		return
	_next_look = _v.t + 0.4
	_tried += 1
	for first: float in [0.0, 0.2, 0.4, 0.7, 1.2]:
		for down: bool in [true, false]:
			for at: float in [0.97, 0.0, 0.92, 0.86]: # 0: a moment before it comes, however slowly it does
				for open: float in [0.6, 0.3]:
					for least: float in [0.14, 0.2]:
						if _saves(first, down, at, open, least):
							return
	_traps.append("t %.1f %s %s hold %.2f coughs %.2f %.2f %.2f cover %.1f listens %s %.1f" % [_v.t, _v.beat, "holding" if _v.holding else "winded" if _v.winded() else "open", _v.hold,
		_v.folk[0].cough, _v.folk[1].cough, _v.folk[2].cough, _v.cover, _v.listening, _v.listen_left])


## Holds (or not) for the first seconds, then by a rule that a hand can follow: hold when a cough is at this point or when he has
## listened for this long, let go when only so much is left.
func _saves(first: float, down: bool, at: float, open: float, least: float) -> bool:
	var v := _copy(_v)
	var had := v.notes.size()
	var hold := v.holding
	var from := v.t
	var was: Array[float] = [0.0, 0.0, 0.0]
	while v.t - from < AHEAD and not (v._act.is_empty() and v._acts.is_empty()):
		if v.t - from < first:
			hold = down
		else:
			var cough := false
			for i in 3:
				var now: float = v.folk[i].cough
				cough = cough or (v.hears(i) and (now >= at if at > 0.0 else now + maxf(0.0, now - was[i]) * 3.0 >= 1.0))
				was[i] = v.folk[i].cough
			if cough or (v.listening == &"now" and v._open_for >= open):
				hold = true
			elif hold and (v.hold <= least or v.listening != &"now"):
				hold = false
		if hold and v.hold < Visit.SHORT + 0.02 and not v.folk.any(func(f: Dictionary) -> bool: return f.cough > 0.95):
			hold = false
		v._tick(0.1, hold)
		if v.notes.slice(had).any(func(n: Dictionary) -> bool: return n.id in HEARD):
			return false
	return true


## The visit as it is, with what he does next, as far as it depends on no answer.
func _copy(from: Visit) -> Visit:
	var v := Visit.new(from.state, 0)
	for what: String in ["t", "beat", "answer_left", "hold", "noise", "cover", "holding", "listening", "listen_left", "reach", "kettle", "glass", "clock_runs", "calm", "reading",
			"question", "_act_for", "_winded", "_last_heard", "_breath_told", "_open_for", "_done", "_ring", "_hurried", "_quick", "_talks_till", "_cover_kind"]:
		v.set(what, from.get(what))
	v.officer = from.officer.duplicate()
	v.farmer = from.farmer.duplicate()
	v.folk = from.folk.duplicate(true)
	v._noises = from._noises.duplicate(true)
	v.answers = from.answers.duplicate(true)
	v._act = from._act.duplicate(true)
	v._chores = []
	v._acts = []
	for a in from._acts:
		if not a.do in [&"pose", &"walk", &"say", &"listen", &"noise", &"beat"]:
			break
		v._acts.append(a.duplicate(true))
	return v


## After the third line nothing is heard, nothing grows, and the clock stands still when he says so.
func _end_counts_nothing() -> void:
	var b := Bot.new()
	b.never_holds = true
	b.never_answers = true
	var bad := []
	b.each = func() -> void:
		var v := b.visit
		if v.caught and (v.counts() or v.holding or v.listening != &"" or v.folk.any(func(f: Dictionary) -> bool: return f.state != &"calm") and v.t > v.notes[2].t + 0.2):
			bad.append(v.t)
		if v.beat == &"table" and v.clock_runs:
			bad.append("the clock")
	var v := b.play(FarmPlace.new_game(), 3)
	ok(v.over == &"found" and v.caught, "found")
	ok(bad.is_empty(), "after the third line: %s" % [bad.slice(0, 3)])


## Whoever begins again is not kept waiting at the door.
func _again() -> void:
	var took := []
	for known: Dictionary in [{}, {&"greet_1": true, &"sits_1": true, &"ask_alone_1": true, &"greet_2": true, &"sits_2": true, &"greet_3": true, &"sits_3": true}]:
		var v := Visit.new(FarmPlace.new_game(), 1)
		v.known = known
		v.times = FarmTalk.time_of
		while v.answers.is_empty() and v.t < 90.0:
			v.step(0.1, false)
		took.append(v.t)
	print("   the first question after %.0f s, and after %.0f s in a retry" % took)
	ok(took[1] < took[0] * 0.6, "a retry begins sooner: %s" % [took])
