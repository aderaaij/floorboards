extends "test_case.gd"
## Every id in the farmhouse has words, every cause a line, and nothing is too long to be read while looking at something else.

const BEATS: Array[String] = ["arrive", "sit", "milk", "dresser", "window", "stove", "again", "turn", "leave", "table"]
const SEEN: Array[String] = ["cup", "mitten", "sawdust", "blanket", "nails", "board", "light", "cough", "breath", "gasp"]
const LIES: Array[String] = ["cup", "mitten", "blanket", "mice", "gone"]
const KEYS: Array[String] = ["wire", "gone", "own_key", "look_there"] ## What can be said when his key has fallen through the floor.
const FOLK: Array[String] = ["hider", "old", "small"]
const SAYS: Array[String] = ["greet", "sits", "ask_alone", "ask_milk", "thanks_milk", "no_milk", "ask_dresser", "at_dresser", "ask_cups", "brought", "clock",
	"key", "ask_key", "key_rug", "key_back", "ask_kettle", "at_stove", "back", "ask_floor", "turn", "laughs", "not_funny", "silence", "clean", "suspicious", "found", "creak", "cough",
	"breath", "gasp", "covered", "aside", "praise"]
const WHERE: Array[String] = ["by the door", "by the stove", "in the middle", "by the dresser", "by the window"]
## What nobody says here: whose war it is, who they are, what would happen to them.
const NEVER: Array[String] = ["shoot", "gun", "rifle", "kill", "war", "enemy", "soldier", "hiding", "arrest", "search", "police", "prison",
	"pipe", "match", "matches", "tobacco", "neighbours", "rats", "mice"] ## And what belongs to somebody else's story.

var _d: Dictionary


func run() -> bool:
	_d = FarmTalk.all()
	_ids()
	_lengths()
	_tone()
	_again()
	_notebook()
	_lessons()
	return true


func _ids() -> void:
	for b in BEATS:
		ok(FarmTalk.of("plan", b) != "" and FarmTalk.of("shows", b) != "", "the list knows %s" % b)
	for id in SAYS:
		ok(FarmTalk.ways(id) >= 2, "%s: more than one wording" % id)
		for n in FarmTalk.ways(id):
			ok(_d.lines["%s_%d" % [id, n + 1]].who == "officer", "%s is his" % id)
	for a: String in _d.answers:
		ok(FarmTalk.line(a) != "" and FarmTalk.does(a) != "", "%s: it can be seen what it costs" % a)
	for id: String in _d.lines:
		var what := id.rstrip("0123456789").trim_suffix("_")
		if what.begins_with("to_"):
			ok(_d.answers.has(what.trim_prefix("to_")), "%s follows an answer" % id)
		else:
			ok(SAYS.has(what), "%s is said somewhere" % id)
	ok(_d.quiet[0] != "" and _d.quiet[1] != "", "saying nothing is a choice")
	for who in FOLK:
		ok(_d.folk.has(who), "%s has a name" % who)
	for how: String in ["clean", "suspicious", "found"]:
		for glass: bool in [true, false]:
			var e := FarmTalk.ending(how, glass)
			ok(e.size() == 2 and e[0] != "" and e[1] != "", "the end: %s" % how)
			ok(glass or not str(e).contains("glass"), "%s: no glass where there was no milk" % how)
	for how: String in ["clean", "suspicious"]:
		ok(FarmTalk.morning(how).size() == 2, "%s: a morning after" % how)
		ok(FarmTalk.page(how, true, 0) != FarmTalk.page(how, true, 1), "%s: another page another time" % how)
		for n in 4:
			ok(not FarmTalk.page(how, false, n).contains("milk"), "%s: no milk that was never fetched" % how)
	for id in KEYS:
		ok(FarmTalk.ways("to_" + id) >= 2 and _d.answers.has(id), "%s: he has something to say to it" % id)
	for key: String in KEYS + (["rug"] as Array[String]):
		ok(FarmTalk.page("clean", true, 0, key).ends_with(_d.page_key[key]), "%s: the key is in the journal" % key)
	ok(not FarmTalk.page("clean", true).contains("key"), "no key that never fell")
	ok(FarmTalk.key_of([], &"his") == "" and FarmTalk.key_of([], &"back") == "rug" and FarmTalk.key_of([], &"below") == "gone", "on the rug, or left behind")
	ok(FarmTalk.key_of([[1.0, "answer", &"look_there"]], &"back") == "look_there", "the small one gave it back")
	ok(FarmTalk.key_of([[1.0, "answer", &"look_there"]], &"below") == "gone", "or she could not")
	ok(FarmTalk.line("nobody_said_this") == "" and FarmTalk.does("nor_this") == "", "an unknown id is empty")
	_rules()


## Every id that the rules can come up with. They are asked, so that a new one is missed at once.
func _rules() -> void:
	const RULES := "res://rules/farmhouse/visit.gd"
	if not ResourceLoader.exists(RULES):
		note("the rules of the visit are not here yet")
		return
	var visit: GDScript = load(RULES)
	var place: GDScript = load("res://rules/farmhouse/farm_place.gd")
	for id: String in visit.WAYS:
		ok(FarmTalk.ways(id) >= visit.WAYS[id], "%s: %d wordings, and there are %d" % [id, visit.WAYS[id], FarmTalk.ways(id)])
	var live: RefCounted = visit.new(place.new_game(), 1)
	for ask: StringName in [&"alone", &"milk", &"dresser", &"cups", &"key", &"kettle", &"floor"]:
		ok(FarmTalk.ways("ask_" + ask) > 0, "%s is asked" % ask)
		for pose: StringName in [&"sit", &"stand"]:
			live.farmer.pose = pose
			for c: Dictionary in live._choices(ask):
				ok(FarmTalk.does(c.id) != "", "%s: %s" % [ask, c.id])
	for b: Dictionary in place.plan():
		ok(_d.plan.has(b.id), "%s is on the list" % b.id)
	for j: Dictionary in place.jobs():
		ok(_d.jobs.has(j.id), "%s has a name" % j.id)
	for c: StringName in place.new_game().clues:
		ok(_d.clues.has(c), "%s has a name" % c)
	# And whole evenings, played badly: whatever is said or written down has words.
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var kinds: Dictionary[String, bool] = {}
	for n in 60:
		live = visit.new(place.new_game(), n)
		live.spoke.connect(func(id: StringName) -> void: ok(FarmTalk.line(id) != "", "%s was said" % id))
		live.heard.connect(func(_kind: StringName, _board: int, _loud: float) -> void:
			if live.has_method("covered_by") and live.covered_by() != &"":
				ok(FarmTalk.of("covers", live.covered_by()) != "", "%s covers a cough, and says so" % live.covered_by()))
		live.noted.connect(func(what: Dictionary) -> void:
			kinds[str(what.id)] = true
			ok(FarmTalk.note(what) != "" and FarmTalk.why(what) != "", "%s was written down" % what))
		for k in 4000:
			if live.over != &"":
				break
			if not live.answers.is_empty() and dice.randf() < 0.05:
				live.answer(dice.randi() % live.answers.size())
			live.step(0.1, live.listening != &"" and n % 3 > 0)
		ok(live.over != &"" and _d.ends.has(str(live.over)), "it ends")
	for kind: String in ["knock", "chair", "pump", "rain", "kettle", "laugh", "poke", "scrape", "wire", "glass", "watch"]:
		ok(_d.covers.has(kind), "%s covers something, and says so" % kind)
	note("he wrote down: %s" % ", ".join(kinds.keys()))


func _lengths() -> void:
	var most := 0
	for id: String in _d.lines:
		var text := str(_d.lines[id].text)
		most = maxi(most, text.length())
		ok(text.length() <= 66, "%s: %d letters: %s" % [id, text.length(), text])
		ok(FarmTalk.seconds(text) < 6.3, "%s is read in time: %s" % [id, text])
	for id: String in _d.answers:
		ok(FarmTalk.line(id).length() <= 34, "%s fits on its card: %s" % [id, FarmTalk.line(id)])
		ok(FarmTalk.does(id).length() <= 72, "%s: %s" % [id, FarmTalk.does(id)])
	for b: String in _d.plan:
		ok((_d.plan[b] as String).length() <= 60 and (_d.shows[b] as String).length() <= 64, "%s: %s" % [b, _d.plan[b]])
	for how: String in _d.page:
		for text: String in _d.page[how]:
			ok(text.length() <= 330, "a page of %d letters" % text.length())
	for how: String in ["clean", "suspicious"]:
		for key: String in _d.page_key:
			for n in 4:
				ok(FarmTalk.page(how, true, n, key).length() <= 330, "a page of %d letters" % FarmTalk.page(how, true, n, key).length())
	for k: String in _d.teach:
		ok((_d.teach[k] as String).split(" ").size() <= 9, "%s: few words" % k)
	note("the longest thing he says has %d letters" % most)


func _tone() -> void:
	for text in _all(_d):
		ok(not text.contains("!") and not text.contains("  ") and text.strip_edges() == text, "no shouting: %s" % text)
		for w in text.to_lower().replace(".", " ").replace(",", " ").replace("?", " ").split(" "):
			ok(not NEVER.has(w), "%s: %s" % [w, text])


func _all(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is String:
		out.append(v)
	elif v is Array:
		for x: Variant in v:
			out.append_array(_all(x))
	elif v is Dictionary:
		for k: Variant in v:
			out.append_array(_all(v[k]))
	return out


## No two lines are the same, so that a second try sounds different.
func _again() -> void:
	var had: Dictionary[String, bool] = {}
	for id: String in _d.lines:
		ok(not had.has(_d.lines[id].text), "%s: said before" % id)
		had[_d.lines[id].text] = true


func _notebook() -> void:
	var all: Array[Dictionary] = []
	for what in SEEN:
		ok(_d.notes[what].size() >= 2, "%s: he has two ways to write it" % what)
		for board in 14:
			all.append({"id": what, "cause": what, "board": board})
			for who in FOLK:
				all.append({"id": what, "cause": who, "board": board})
	for what in LIES:
		all.append({"id": "lie", "cause": what, "board": 3})
	for what in all:
		for n in 2:
			var text := FarmTalk.note(what, n)
			ok(text != "" and text.length() <= 46 and not text.contains("{"), "%s: %s" % [what, text])
		var why := FarmTalk.why(what)
		ok(why != "" and why.length() <= 110 and not why.contains("{"), "%s: %s" % [what, why])
	for board in 14:
		ok(WHERE.has(FarmTalk.where(board)), "board %d is somewhere" % board)


func _lessons() -> void:
	var off := Progress.off
	Progress.off = true
	var had := Journal.part("taught").duplicate()
	Journal.part("taught").clear()
	ok(FarmLessons.preparing().get("at") == "list", "first the list")
	FarmLessons.pointed()
	ok(FarmLessons.preparing().is_empty(), "once")
	var l := FarmLessons.new()
	ok(l.visiting(0.1, false, 0.1, false, 1.0, "Space").is_empty(), "nothing to say while they are calm")
	var t := l.visiting(0.1, false, 0.7, false, 1.0, "Space")
	ok(l.visiting(0.1, true, 0.0, false, 1.0, "Space").get("key") == FarmLessons.HOLD, "he goes still to listen")
	ok(t.get("key") == FarmLessons.HOLD and (t.words as String).contains("Space"), "a cough is coming")
	for i in 5:
		l.visiting(0.1, false, 0.3, true, 0.9, "Space")
	ok(l.visiting(0.1, false, 0.7, false, 0.9, "Space").get("key") == FarmLessons.HOLD, "too short to have understood")
	for i in 12:
		l.visiting(0.1, false, 0.3, true, 0.8, "Space")
	ok(l.visiting(0.1, false, 0.7, false, 0.8, "Space").is_empty(), "understood")
	ok(l.visiting(0.1, false, 0.5, true, 0.4, "Space").get("key") == FarmLessons.LET_GO, "it runs out")
	l.visiting(0.1, false, 0.5, true, 0.0, "Space")
	l.visiting(0.1, false, 0.5, false, 0.0, "Space")
	ok(l.visiting(0.1, false, 0.5, true, 0.4, "Space").get("key") == FarmLessons.LET_GO, "too late, so it is said again")
	l.visiting(0.1, false, 0.5, false, 0.3, "Space")
	ok(l.visiting(0.1, false, 0.5, true, 0.2, "Space").is_empty(), "and then no more")
	l.happened(&"cough", false)
	ok(l.visiting(0.1, false, 0.0, false, 1.0, "Space").is_empty(), "a cough that is heard is no lesson in noises")
	l.happened(&"cough", true)
	ok(l.visiting(0.1, false, 0.0, false, 1.0, "Space").get("key") == FarmLessons.COVERS, "nobody heard it, and why")
	for i in 80:
		l.visiting(0.1, false, 0.0, false, 1.0, "Space")
	l.happened(&"cough", true)
	ok(l.visiting(0.1, false, 0.0, false, 1.0, "Space").is_empty(), "said once")
	l.happened(&"gasp", true)
	ok(l.visiting(0.1, false, 0.0, false, 1.0, "Space").is_empty(), "nobody heard that one")
	l.happened(&"gasp", false)
	ok(l.visiting(0.1, false, 0.0, false, 1.0, "Space").get("key") == FarmLessons.TOO_LATE, "too late is heard")
	Journal.part("taught").clear()
	Journal.part("taught").merge(had)
	Progress.off = off
