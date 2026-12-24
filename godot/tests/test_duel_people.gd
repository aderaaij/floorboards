extends "res://tests/test_duel_net.gd"
## What came to the duel after its first version: names, small noises, the story told at the reveal, and the awards. And that a
## copy of the first version can still join.

const Old := preload("res://tests/duel_seat_v1.gd")


func run() -> bool:
	_names()
	_who_is_who()
	_codes()
	_hello_extras()
	_signs()
	_with_old_copies()
	_line_cut_anywhere()
	_too_early()
	_wrong_types()
	_stories()
	_awards()
	_weak()
	_combing()
	_stand_up()
	return true


func _names() -> void:
	for pair: Array in [["Anna", "Anna"], ["  Anna   Maria ", "Anna Maria"], ["José", "José"], ["O'Neil-B.", "O'Neil-B."], ["Аня", ""], ["花子", ""], ["Дмитрий", ""], ["Ελένη", ""], ["שרה", ""], ["Аnna", ""],
			["Zoë", "Zoë"], ["Åse", "Åse"], ["Søren", "Søren"], ["João", "João"], ["Łukasz", "Łukasz"], ["Çağrı", "Çağrı"], ["Nguyễn", "Nguyễn"], ["Zoe" + char(0x308), "Zoë"],
			[char(0x17b4) + char(0x17b5), ""], [char(0x3164), ""], [char(0x115f), ""], ["Yоu", ""], ["Y" + char(0x3bf) + "u", ""], ["Y0u", ""], ["Yóu", ""], ["Y-o u.", ""], ["𝐘𝐨𝐮", ""],
			["Player 1", ""], ["PIayer l", ""], ["player2", ""], ["P1ayer 2.", ""], ["Player One", ""], ["Player 3", "Player 3"], ["N0body", ""], ["-.'", ""], ["Yousef", "Yousef"],
			["", ""], ["   ", ""], [5, ""], [null, ""], [["Anna"], ""], ["[b]Anna[/b]", "bAnnab"], ["a" + char(0x202e) + "b", "ab"], ["a" + char(0x200b) + "b", "ab"],
			["a" + char(0x301).repeat(30), "á"], ["x" + char(0x334).repeat(30) + "y", "xy"], ["Ann\na", "Ann a"], [char(0x1f600) + "Bo", "Bo"], ["%s%d", "sd"], ["<a href=x>", "a hrefx"]]:
		ok(DuelGuard.name_of(pair[0]) == pair[1], "the name %s becomes '%s', not '%s'" % [str(pair[0]).left(20), pair[1], DuelGuard.name_of(pair[0])])
	ok(DuelGuard.name_of("W".repeat(5000)).length() == DuelGuard.MAX_NAME, "a long name is cut")
	for font: Font in [GameTheme.TEXT, GameTheme.TEXT_STRONG, GameTheme.SIGN]:
		var has := font.get_supported_chars()
		var lacks := ""
		for c in DuelGuard.LETTERS + "0123456789 '-.ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz":
			lacks += "" if has.contains(c) else c
		ok(lacks == "", "every letter that a name may have is in our own font: %s" % lacks)
	seed(9)
	var some := DuelGuard.LETTERS + "abcdefghijklmnopqrstuvwxyz '-.0123" + char(0x301) + char(0x308) + char(0x323)
	for i in 300:
		var t := ""
		for k in 20:
			t += some[randi() % some.length()]
		var n := DuelGuard.name_of(t)
		if not ok(n.length() <= DuelGuard.MAX_NAME and DuelGuard.name_of(n) == n, "cleaning letters twice changes nothing: %s" % n):
			break
	for i in 300:
		var t := ""
		for k in 20:
			t += char(randi_range(1, 0xd7ff))
		var n := DuelGuard.name_of(t)
		if not ok(n.length() <= DuelGuard.MAX_NAME and DuelGuard.name_of(n) == n, "cleaning twice changes nothing: %s" % n):
			break


func _who_is_who() -> void:
	var p := DuelWho.pair("", "")
	ok(p[0].title == "Player 1" and p[1].title == "Player 2", "no names")
	p = DuelWho.pair("anna", "Anna")
	ok(p[0].title.to_lower() != p[1].title.to_lower(), "two of the same are told apart")
	p = DuelWho.pair("Zoë", "Zoe")
	ok(p[1].title == "Zoe 2", "also when they only look the same")
	p = DuelWho.pair("W".repeat(40), "w".repeat(40))
	ok(p[0].title.to_lower() != p[1].title.to_lower() and p[1].title.length() <= DuelGuard.MAX_NAME, "also when they are long")
	for sly: String in ["You", "you", " YOU ", "Nobody", "", "the other"]:
		p = DuelWho.across(sly)
		ok(p[0].me and p[0].title == "You" and not p[1].me and not p[1].known and p[1].title == "The other player", "nobody is called '%s'" % sly)
	p = DuelWho.across("Ben")
	ok(p[1].say("hides", "hide") == "Ben hides" and p[0].say("hides", "hide") == "You hide" and p[1].whose() == "Ben's" and p[0].s_whose() == "Your", "sentences")


func _codes() -> void:
	for pair: Array in [["K7M4QX", "K7M4QX"], ["k7m 4qx", "K7M4QX"], ["Come and play: K7M 4QX", "K7M4QX"], ["Code K7M-4QX, hurry", "K7M4QX"], ["", ""],
			["no code in this message", ""], ["https://example.com/ABCDEFGHJKMNPQ", ""], ["x".repeat(9000), ""]]:
		ok(DuelHud.find_code(pair[0]) == pair[1], "in '%s' is '%s'" % [pair[0].left(30), pair[1]])


func _hello(more: Dictionary) -> Dictionary:
	var d := {"type": "hello", "round": 1, "version": Duel.VERSION, "yard": Duel.PLACES}
	d.merge(more)
	return d


func _hello_extras() -> void:
	for bad: Dictionary in [{"name": 5}, {"name": null}, {"name": ["Anna"]}, {"name": {}}, {"name": "x".repeat(81)}, {"signs": "knock"}, {"signs": 1}, {"signs": [1]},
			{"signs": {}}, {"signs": ["x".repeat(17)]}, {"signs": range(0, 17).map(func(_i: int) -> String: return "knock")}]:
		_sit()
		b.known = false
		_throw(_hello(bad))
		ok(why_b == "strange", "b hangs up on a hello with %s" % str(bad).left(60))
	_sit()
	b.known = false
	b.their_name = ""
	_throw(_hello({"name": "[url=x]Eve[/url]" + char(0x202e), "signs": ["knock", "explode"], "later": 1}))
	ok(why_b == "" and b.their_name == DuelGuard.name_of(b.their_name) and not b.their_name.contains("["), "a name is cleaned on arrival: %s" % b.their_name)
	ok(b.their_signs == ["knock"], "only noises that we know")
	_throw(_hello({"name": "Somebody else", "signs": []}))
	ok(why_b == "" and b.their_name.contains("Eve") and b.their_signs == ["knock"], "nobody becomes somebody else halfway")
	_sit()
	b.known = false
	b.their_signs = []
	_throw(_hello({}))
	ok(why_b == "" and b.known and b.their_name == "" and b.their_signs.is_empty(), "a hello without them is fine")


func _signs() -> void:
	_sit()
	var heard: Array[String] = []
	b.signed.connect(func(w: String) -> void: heard.append(w))
	var sent := 0
	for i in 20:
		sent += int(a.send_sign(DuelSeat.SIGNS[i % 3]))
	_flow()
	ok(sent == int(DuelSeat.SIGNS_AT_ONCE) and heard == ["knock", "whistle", "laugh"], "three at once, and no more: %s" % [heard])
	ok(not a.can_sign("explode") and not a.send_sign(""), "no other noises")
	a._process(DuelSeat.SIGN_EVERY)
	ok(a.send_sign("knock") and not a.send_sign("knock"), "after a while one more")
	for d in (a.link as Wire).sent:
		if d.type == "sign":
			ok(d.size() == 3 and d.keys().all(func(k: String) -> bool: return k in ["type", "round", "what"]), "a noise carries nothing else")
	_flow()

	# somebody who does not keep to it
	_sit()
	heard.clear()
	b.signed.connect(func(w: String) -> void: heard.append(w))
	for i in 200:
		_throw({"type": "sign", "round": 1, "what": "laugh"})
	ok(why_b == "" and heard.size() <= int(DuelSeat.SIGNS_AT_ONCE) + 1, "a flood is not heard: %d" % heard.size())
	for i in 400:
		b._process(DuelSeat.SIGN_EVERY)
		_throw({"type": "sign", "round": 1, "what": "laugh"})
	ok(why_b == "" and heard.size() == DuelSeat.SIGNS_A_MATCH, "nor is a slow one without end: %d" % heard.size())
	for bad: Dictionary in [{}, {"what": "explode"}, {"what": 3}, {"what": null}, {"what": ["knock"]}, {"what": "knock", "text": "hello"}]:
		_sit()
		var d := {"type": "sign", "round": 1}
		d.merge(bad)
		_throw(d)
		ok(why_b == "strange", "b hangs up on the noise %s" % bad)
	_sit()
	b.known = false
	_throw({"type": "sign", "round": 1, "what": "knock"})
	ok(why_b == "strange", "no noise before a hello")

	# noises change nothing in the match, at any moment
	_sit()
	a.send_sign("knock")
	_both_ready()
	b.send_sign("laugh")
	_do(a, "walk", "haystack")
	a.send_sign("whistle")
	_do(a, "stab", "haystack", [16, 5])
	_do(a, "give_up")
	b.send_sign("laugh")
	_do(b, "give_up")
	ok(a.verdict.get("ok") == true and b.verdict.get("ok") == true, "a noisy match is still an honest one")
	_cut()
	ok(not a.can_sign("knock"), "no noise without a line")


## The same match between a new copy and one of the first version, both ways round.
func _with_old_copies() -> void:
	for turned in 2:
		var fresh := DuelSeat.new()
		var old: Node = Old.new()
		fresh.my_name = "Anna"
		var lf := Wire.new()
		var lo := Wire.new()
		lf.other = lo
		lo.other = lf
		var why: Array[String] = []
		fresh.sit(lf)
		old.sit(lo)
		fresh.ended.connect(func(r: String) -> void: why.append("new " + r))
		old.ended.connect(func(r: String) -> void: why.append("old " + r))
		var flow := func() -> void:
			while lf.deliver() or lo.deliver():
				pass
		var join := func() -> void:
			for l: Wire in ([lf, lo] if turned == 0 else [lo, lf]):
				l.joined.emit()
			flow.call()
		join.call()
		ok(fresh.known and fresh.their_name == "" and fresh.their_signs.is_empty() and not fresh.can_sign("knock"), "an old copy has no name, and is sent no noises")
		for s: Node in [fresh, old]:
			s.be_ready(in_hay())
		flow.call()
		for s: Node in [fresh, old]:
			s.act({"method": "walk", "place": "haystack"})
			flow.call()
			fresh.send_sign("knock")
			s.act({"method": "stab", "place": "haystack", "at": [16, 5]})
			flow.call()
		join.call() # and the line breaks once
		for s: Node in [fresh, old]:
			s.act({"method": "give_up"})
			flow.call()
		ok(fresh.verdict.get("ok") == true and old.verdict.get("ok") == true, "a whole match with an old copy")
		fresh.play_again()
		old.play_again()
		flow.call()
		ok(why.is_empty() and fresh.round_ == 2 and old.round_ == 2, "and another one: %s" % [why])
		for n: Node in [lf, lo, fresh, old]:
			n.free()


## A new and an old copy, with the line cut after every single message once. Honest ones never search before both are ready.
func _line_cut_anywhere() -> void:
	for turned in 2:
		for at in 40:
			var pair: Array[Node] = [DuelSeat.new() if turned == 0 else Old.new(), Old.new() if turned == 0 else DuelSeat.new()]
			var wires: Array[Wire] = [Wire.new(), Wire.new()]
			var why: Array[String] = []
			var count := [0]
			for i in 2:
				wires[i].other = wires[1 - i]
				pair[i].sit(wires[i])
				pair[i].ended.connect(func(r: String) -> void: why.append(r))
			var flow := func() -> void:
				while wires[0].deliver() or wires[1].deliver():
					count[0] += 1
					if count[0] == at:
						for w in wires:
							w.queue.clear()
							w.away.emit()
						for w in wires:
							w.joined.emit()
			for w in wires:
				w.joined.emit()
			flow.call()
			for s in pair:
				s.be_ready(in_hay())
				flow.call()
			for action: Dictionary in [{"method": "walk", "place": "haystack"}, {"method": "stab", "place": "haystack", "at": [16, 5]}, {"method": "give_up"}]:
				for s in pair:
					s.act(action)
				flow.call()
			ok(why.is_empty() and pair[0].verdict.get("ok") == true and pair[1].verdict.get("ok") == true, "cut after message %d of %d: %s" % [at, count[0], why])
			for i in 2:
				wires[i].free()
				pair[i].free()


func _too_early() -> void:
	_sit()
	b.be_ready(in_hay())
	var before := b.search
	_throw({"type": "act", "round": 1, "n": 0, "action": {"method": "walk", "place": "haystack", "at": null}})
	ok(why_b == "strange" and b.search == before, "nobody searches b's yard before their own is promised")


const WRONG: Array = [null, true, false, 0, -1, 3, 1.5, 1e18, "", "x", "0", [], [1], [null], ["x"], [[]], {}, {"a": 1}]


## Every place in a message where a value stands.
static func _paths(v: Variant, at: Array = []) -> Array:
	var out := [at] if not at.is_empty() else []
	for k: Variant in (v.keys() if v is Dictionary else range(v.size()) if v is Array else []):
		out.append_array(_paths(v[k], at + [k]))
	return out


## Every field of every message, with every type that it should not have. A script error fails this whole file, and whatever is
## not refused has to be harmless: the honest message after it still works.
func _wrong_types() -> void:
	var tried := 0
	var refused := 0
	for kind: String in ["hello", "hello before", "ready", "ready again", "act", "act again", "reply", "reveal", "again", "sign", "bye"]:
		var at := 0
		for path: Array in _paths(_good(kind)):
			at += 1
			if path.size() > 3 and at % 6: # the long lists of tiles: some of each
				continue
			for wrong: Variant in WRONG + ["(gone)"]:
				var good := _good(kind) # the same moment again
				var d: Dictionary = good.duplicate(true)
				var into: Variant = d
				for k: Variant in path.slice(0, -1):
					into = into[k]
				if wrong is String and wrong == "(gone)":
					if not into is Dictionary:
						continue
					into.erase(path[-1])
				else:
					if typeof(into[path[-1]]) == typeof(wrong) and into[path[-1]] == wrong:
						continue
					into[path[-1]] = wrong
				_throw(d)
				tried += 1
				if why_b != "":
					refused += 1
					ok(why_b in (["left", "strange"] if kind == "bye" else ["strange", "version"]), "%s with %s at %s ends in a clear way: %s" % [kind, wrong, path, why_b])
				elif kind == "ready" and b.they_ready:
					pass # it could be true: Duel.verify sees the lie at the end
				else:
					_throw(good)
					ok(why_b == ("left" if kind == "bye" else ""), "%s with %s at %s is harmless: %s" % [kind, wrong, path, why_b])
					if kind == "ready":
						ok(b.they_ready, "ready after a wrong one: %s at %s" % [wrong, path])
	notes.append("%d messages with a wrong value, %d ended the match, the others were skipped" % [tried, refused])


## Brings b to the moment where this message is due, and gives it as an honest copy would send it.
func _good(kind: String) -> Dictionary:
	_sit()
	b.my_name = "Ben"
	var type := kind.get_slice(" ", 0)
	if kind == "hello before":
		b.known = false
	if type in ["ready", "act", "reply", "reveal", "again"]:
		a.be_ready(in_hay())
		b.be_ready(in_hay())
	if type in ["act", "reply", "reveal", "again"] or kind == "ready again":
		_flow()
	match type:
		"act":
			a.act({"method": "walk", "place": "haystack"})
			if kind == "act again":
				_flow()
		"reply":
			_do(b, "walk", "haystack")
			b.act({"method": "stab", "place": "haystack", "at": [16, 5]})
			(a.link as Wire).deliver()
		"reveal", "again":
			_do(a, "give_up")
			b.act({"method": "give_up"})
			(a.link as Wire).deliver()
			(b.link as Wire).deliver() # the reply
			if type == "again":
				_flow()
				a.play_again()
	var out := {}
	if type == "sign":
		out = {"type": "sign", "round": 1, "what": "knock"}
	elif type == "bye":
		out = {"type": "bye", "round": 1}
	else:
		for d in (a.link as Wire).sent:
			if d.type == type:
				out = d
	(b.link as Wire).queue.clear()
	ok(out.get("type") == type, "an honest %s to spoil" % kind)
	return JSON.parse_string(JSON.stringify(out))


## A search of a yard, done step by step.
static func _story(yard: YardState, actions: Array, from: DuelWho, whom: DuelWho) -> DuelStory:
	var s := Duel.begin_search(yard)
	for a: Array in actions:
		var action := {"method": a[0], "place": a[1] if a.size() > 1 else "", "at": a[2] if a.size() > 2 else null}
		s = Duel.act(s, Duel.read_action(action)).state
	return DuelStory.new(from, whom, yard, s.book.history)


## The same hay, with work in the barrel first.
static func _with_bait() -> YardState:
	var y := Duel.apply(Duel.new_yard(), Place.Job.WALL, Vector3i(2, 9, 0))
	y = Duel.walk(y, "haystack")
	for j: Array in [[Place.Job.PULL, 1, 8], [Place.Job.PULL, 2, 8], [Place.Job.STUFF, 1, 8], [Place.Job.PULL, 3, 8], [Place.Job.STUFF, 2, 8],
			[Place.Job.PULL, 4, 8], [Place.Job.MOVE, 4, 8]]:
		y = Duel.apply(y, j[0], Vector3i(j[1], j[2], 0))
	return y


func _stories() -> void:
	var p := DuelWho.pair("Anna", "Ben")
	var s := _story(in_hay(), [["walk", "haystack"], ["stab", "haystack", [0, 7]], ["dog", "haystack"], ["stab", "haystack", [0, 8]]], p[1], p[0])
	ok(s.found and s.nearest == 1 and s.near[1] == 1 and s.near[2] == -1, "the stab above came nearest, and a dog touches nothing: %s" % [s.near])
	ok(s.title() == "Ben searched Anna's yard" and s.hideout() == "haystack" and s.other == "barrel", "who and where")
	var sum := 0.0
	for m in s.price:
		sum += m
	ok(is_equal_approx(sum, s.spent) and s.minutes_at.haystack + s.minutes_at.barrel == roundi(s.spent), "the minutes add up")
	ok(s.work_at.barrel == 0 and not s.bait_worked() and s.yards.size() == s.history.size() + 1, "no bait without work")
	var way := s.path(1)
	ok(not way.is_empty() and way.went.size() == DuelHaystack.REACH and way.from.x < way.to.x, "the way of a stab from the left")
	ok(s.path(0).is_empty() and s.path(2).is_empty(), "a walk and the dog go nowhere in the grid")
	s = _story(_with_bait(), [["walk", "barrel"], ["pour", "barrel"], ["give_up"]], p[1], p[0])
	ok(not s.found and s.work_at.barrel > 0 and s.minutes_at.barrel > 0 and s.bait_worked(), "bait that worked")
	ok(s.closest() == "Never went to the haystack.", "and the wrong address: %s" % s.closest())


func _awards() -> void:
	var p := DuelWho.pair("Anna", "Ben")
	var ids := func(l: Array[Dictionary]) -> Array: return l.map(func(a: Dictionary) -> String: return a.id)
	var near := _story(in_hay(), [["walk", "haystack"], ["stab", "haystack", [0, 7]], ["give_up"]], p[1], p[0])
	var lost := _story(_with_bait(), [["walk", "barrel"], ["pour", "barrel"], ["give_up"]], p[0], p[1])
	var got := DuelAwards.give([near, lost] as Array[DuelStory])
	ok(got.size() <= DuelAwards.MOST and "miss" in ids.call(got), "the miss is worth something: %s" % [ids.call(got)])
	for i in 2:
		ok(got.filter(func(a: Dictionary) -> bool: return a.who == p[i]).size() <= DuelAwards.EACH, "not everything for one")
	for i in range(1, got.size()):
		ok(got[i].weight >= got[i - 1].weight, "the best comes last")
	var turned := DuelAwards.give([lost, near] as Array[DuelStory])
	ok(got.map(func(a: Dictionary) -> String: return a.id + a.proof) == turned.map(func(a: Dictionary) -> String: return a.id + a.proof), "both computers give the same")
	# as the two computers see it: the same prizes for the same seats, whatever the order
	var yards := [in_hay(), _with_bait(), Duel.new_yard()]
	var plans := [[["walk", "haystack"], ["stab", "haystack", [0, 7]], ["give_up"]], [["walk", "barrel"], ["pour", "barrel"], ["pour", "barrel"], ["give_up"]],
		[["walk", "haystack"], ["dog", "haystack"], ["dig", "haystack", [0, 8]]], [["give_up"]]]
	for ya: YardState in yards:
		for yb: YardState in yards:
			for pa: Array in plans:
				for pb: Array in plans:
					var here := DuelWho.across("Ben")
					var there := DuelWho.across("Anna")
					var plan_a := pa if ya.here == "haystack" else []
					var plan_b := pb if yb.here == "haystack" else []
					var on_a := DuelAwards.give([_story(yb, plan_b, here[0], here[1]), _story(ya, plan_a, here[1], here[0])] as Array[DuelStory])
					var on_b := DuelAwards.give([_story(ya, plan_a, there[0], there[1]), _story(yb, plan_b, there[1], there[0])] as Array[DuelStory])
					var seat_a := on_a.map(func(a: Dictionary) -> String: return "%s %s" % [a.id, a.who.me])
					var seat_b := on_b.map(func(a: Dictionary) -> String: return "%s %s" % [a.id, not a.who.me])
					ok(seat_a == seat_b, "both computers agree: %s and %s" % [seat_a, seat_b])
					for a in on_a:
						ok(not a.proof.contains("%") and not a.proof.contains("  ") and a.proof.ends_with("."), "a whole sentence: %s" % a.proof)
						if a.id == "bait":
							ok((ya if a.who.me else yb).jobs.size() > 0, "bait needs work")
	ok(DuelAwards.give([] as Array[DuelStory]).is_empty(), "nothing for nothing")


## The hider hears about every single check that would do, and about no other.
func _weak() -> void:
	var y := Duel.walk(Duel.new_yard(), "haystack")
	for j: Array in [[Place.Job.PULL, 1, 8], [Place.Job.PULL, 2, 8], [Place.Job.STUFF, 1, 8], [Place.Job.PULL, 3, 8], [Place.Job.STUFF, 2, 8], [Place.Job.PULL, 4, 8],
			[Place.Job.STUFF, 3, 8], [Place.Job.PULL, 5, 8], [Place.Job.STUFF, 4, 8], [Place.Job.PULL, 6, 8], [Place.Job.MOVE, 6, 8]]:
		y = Duel.apply(y, j[0], Vector3i(j[1], j[2], 0))
	var w := DuelWeak.new(y)
	w.step(1 << 40)
	ok(w.found.has("stab") and w.found.stab.has([0, 8]) and w.warning().contains("Loose hay"), "a fork runs through the hider's own loose trail: %s" % w.found)
	ok(w.summary("haystack").contains("Stab from the left, row 8, 2 min"), "and it is said: %s" % w.summary("haystack"))
	var some := preload("res://tests/duel_yards.gd").new()
	some.rng.seed = 3
	var holes := {}
	for i in 60:
		var yard: YardState = some.any_hideout()
		w = DuelWeak.new(yard)
		while not w.step(300):
			pass
		for m in w.found:
			holes[m] = holes.get(m, 0) + 1
		var s := Duel.act(Duel.begin_search(yard), {"method": "walk", "place": yard.here, "at": null}).state as SearchState
		for m in Duel.methods(yard.here):
			for at: Variant in Duel.aims(s.book, yard.here, m.method):
				if Duel.act(s, {"method": m.method, "place": yard.here, "at": at}).reply.found != w.found.get(m.method, []).has(at):
					ok(false, "the hider is told about %s at %s" % [m.method, at])
		ok(true, "")
		w = DuelWeak.new(some.any_yard(4))
	notes.append("60 hideouts, found in one go by: %s" % holes)
	w = DuelWeak.new(Duel.new_yard())
	ok(w.ready and w.found.is_empty() and w.warning() == "", "nothing to add when anybody can see you")


## What the label says about combing is what the searcher will see.
func _combing() -> void:
	var some := preload("res://tests/duel_yards.gd").new()
	some.rng.seed = 8
	var says := {}
	for i in 150:
		var y: YardState = some.any_hideout()
		if y.here != "haystack" or y.minutes_left < 4.0:
			continue
		for t: Array in Duel.outside(Duel.begin_search(y), "haystack").hay:
			var at := Vector3i(t[0], t[1], 0)
			if not Duel.check(y, Place.Job.COMB, at).ok:
				continue
			var word := DuelWeak.combing(y, at)
			says[word] = says.get(word, 0) + 1
			var left := DuelWeak.shows(Duel.apply(y, Place.Job.COMB, at), at)
			ok((word == "It will look untouched") == (left == 0), "%s, and then it shows %d" % [word, left])
			ok(word.begins_with("It will not help") == (left > 0 and left >= t[2]), "%s: from %d to %d" % [word, t[2], left])
			if word.contains("spare hay"):
				ok((y.place() as HaystackState).carried > 0 and at.y == HaystackPlace.H - 2, "there is spare hay at the foot: %s" % at)
	ok(says.has("It will look untouched") and says.size() >= 3, "all of it came up")
	notes.append("combing: %s" % says)
