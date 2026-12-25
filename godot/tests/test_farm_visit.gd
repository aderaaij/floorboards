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
