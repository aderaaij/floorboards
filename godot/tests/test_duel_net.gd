extends "res://tests/test_case.gd"
## Two seats and the line between them: a whole match, a line that breaks at every point, and messages from somebody who
## means harm. The relay has tests of its own.


## A line that delivers when told to, and can lose what is on it.
class Wire extends DuelLink:
	var other: Wire
	var up := true
	var queue: Array[String] = []
	var sent: Array[Dictionary] = []

	func send(d: Dictionary) -> void:
		sent.append(d.duplicate(true))
		if up:
			other.queue.append(JSON.stringify(d))

	## False when nothing was waiting.
	func deliver() -> bool:
		if queue.is_empty():
			return false
		var d: Variant = DuelGuard.parse(queue.pop_front())
		if d is Dictionary:
			message.emit(d)
		else:
			left.emit("strange")
		return true

	func close() -> void:
		pass


var a: DuelSeat
var b: DuelSeat
var why_a := ""
var why_b := ""


func run() -> bool:
	_guard()
	_match()
	_seen_at_once()
	_broken_line()
	_lost_again()
	_secrets()
	_hostile()
	_liar()
	_words()
	_stand_up()
	return true


# --- Helpers ----------------------------------------------------------------------------------------------------

func _sit() -> void:
	_stand_up()
	why_a = ""
	why_b = ""
	a = DuelSeat.new()
	b = DuelSeat.new()
	var la := Wire.new()
	var lb := Wire.new()
	la.other = lb
	lb.other = la
	a.sit(la)
	b.sit(lb)
	a.ended.connect(func(r: String) -> void: why_a = r)
	b.ended.connect(func(r: String) -> void: why_b = r)
	_join()


func _stand_up() -> void:
	for s: DuelSeat in [a, b]:
		if s:
			s.link.free()
			s.free()
	a = null
	b = null


func _join() -> void:
	(a.link as Wire).up = true
	(b.link as Wire).up = true
	a.link.joined.emit()
	b.link.joined.emit()
	_flow()


func _cut() -> void:
	for s: DuelSeat in [a, b]:
		(s.link as Wire).up = false
		(s.link as Wire).queue.clear()
		s.link.away.emit()


func _flow() -> void:
	while (a.link as Wire).deliver() or (b.link as Wire).deliver():
		pass


## Straight in, low on the left, and closed behind.
static func in_hay() -> YardState:
	var y := Duel.walk(Duel.new_yard(), "haystack")
	for j: Array in [[Place.Job.PULL, 1, 8], [Place.Job.PULL, 2, 8], [Place.Job.STUFF, 1, 8], [Place.Job.PULL, 3, 8], [Place.Job.STUFF, 2, 8],
			[Place.Job.PULL, 4, 8], [Place.Job.MOVE, 4, 8]]:
		y = Duel.apply(y, j[0], Vector3i(j[1], j[2], 0))
		if y == null:
			return null
	return y


func _both_ready() -> void:
	a.be_ready(in_hay())
	b.be_ready(in_hay())
	_flow()


func _do(s: DuelSeat, method: String, where: String = "", at: Variant = null) -> bool:
	var did := s.act({"method": method, "place": where, "at": at})
	_flow()
	return did


## A message as a hostile game would send it, straight to b.
func _throw(d: Variant) -> void:
	(b.link as Wire).queue.append(d if d is String else JSON.stringify(d))
	(b.link as Wire).deliver()


# --- Tests ------------------------------------------------------------------------------------------------------

func _guard() -> void:
	ok(DuelGuard.parse('{"a": 3, "b": [1.5, 2.0]}') == {"a": 3, "b": [1.5, 2]}, "whole numbers come back whole")
	var half := DuelGuard.MAX_BYTES * 3 / 5
	for bad: String in ["", "null", "[]", "5", "{", '{"a":}', "[".repeat(5000), '{"a":' + "[".repeat(20) + "]".repeat(20) + "}",
			'{"a":"' + "x".repeat(DuelGuard.MAX_BYTES) + '"}', '{"a":"' + "é".repeat(half) + '"}']:
		ok(DuelGuard.parse(bad) == null, "refused: %s" % bad.left(30))
	ok(DuelGuard.parse('{"a":"[[[[[[[[[[[[[[[["}') != null, "brackets in a text are just text")
	ok(DuelGuard.integer(3, 0, 3) and not DuelGuard.integer(3.5, 0, 9) and not DuelGuard.integer("3", 0, 9) and not DuelGuard.integer(true, 0, 9)
			and not DuelGuard.integer(INF, 0, 9) and not DuelGuard.integer(null, 0, 9), "integers")
	ok(DuelGuard.hex("00ff", 4, 4) and not DuelGuard.hex("00FG", 4, 4) and not DuelGuard.hex(7, 0, 9) and not DuelGuard.hex("0".repeat(65), 64, 64), "hex")


func _match() -> void:
	ok(in_hay() != null, "the hideout of these tests can be built")
	_sit()
	ok(a.here and b.here, "both are here")
	a.be_ready(in_hay())
	_flow()
	ok(not a.playing() and b.they_ready and not b.playing(), "one ready, one building")
	ok(not _do(a, "walk", "barrel"), "nobody searches before both are ready")
	b.be_ready(in_hay())
	_flow()
	ok(a.playing() and b.playing(), "both ready")
	ok(_do(a, "walk", "haystack") and a.book.here == "haystack" and a.pending.is_empty(), "a walks")
	ok(_do(a, "stab", "haystack", [16, 5]) and a.book.history.size() == 2, "a stabs")
	ok(a.book.minutes_left == a.book.minutes_total - DuelHaystack.STAB, "and pays for it")
	ok(b.search.book.history == a.book.history, "both tell the same story")
	_do(a, "give_up")
	ok(a.done and b.they_done and not b.done, "a is through")
	ok(a.verdict.is_empty() and b.verdict.is_empty() and not _said(a, "reveal"), "a does not show the hideout before b is through")
	_do(b, "walk", "haystack")
	_do(b, "dig", "haystack", [0, 8])
	ok(b.book.found and b.done, "digging finds a player who sits low on the left")
	ok(a.verdict.get("ok") == true and b.verdict.get("ok") == true, "both reveal, and both are honest: %s %s" % [a.verdict.get("reason"), b.verdict.get("reason")])
	ok(a.verdict.yard.here == "haystack" and Duel.encode_jobs(a.verdict.yard) == Duel.encode_jobs(b.yard), "the yard that comes out is the yard that was built")
	a.play_again()
	_flow()
	ok(b.they_want_again and b.round_ == 1, "one wants another match")
	b.play_again()
	_flow()
	ok(a.round_ == 2 and b.round_ == 2 and a.yard == null and not b.they_ready and why_a == "" and why_b == "", "a new match for both")
	_both_ready()
	ok(a.playing() and b.playing(), "and it can be played")
	b.leave()
	_flow()
	ok(why_a == "left", "a hears that b left")


func _said(s: DuelSeat, type: String) -> bool:
	return (s.link as Wire).sent.any(func(d: Dictionary) -> bool: return d.type == type)


## Who does not hide at all is found before anybody does anything.
func _seen_at_once() -> void:
	_sit()
	a.be_ready(Duel.new_yard())
	b.be_ready(in_hay())
	_flow()
	ok(b.done and b.book.found and a.they_done and not a.done, "b sees a standing there")
	_do(a, "give_up")
	ok(a.verdict.get("ok") == true and b.verdict.get("ok") == true, "and the match still ends")


## The line is cut after every message in turn, with everything on it lost, and both come back.
func _broken_line() -> void:
	var points := 0
	for cut in 80:
		_sit()
		var left := cut
		var steps: Array[Callable] = [
			func() -> void: a.be_ready(in_hay()),
			func() -> void: b.be_ready(in_hay()),
			func() -> void: a.act({"method": "walk", "place": "haystack"}),
			func() -> void: b.act({"method": "walk", "place": "barrel"}),
			func() -> void: a.act({"method": "stab", "place": "haystack", "at": [16, 5]}),
			func() -> void: b.act({"method": "pour", "place": "barrel"}),
			func() -> void: a.act({"method": "give_up"}),
			func() -> void: b.act({"method": "give_up"}),
			func() -> void: a.play_again(),
			func() -> void: b.play_again(),
		]
		var was_cut := false
		for step in steps:
			step.call()
			while true:
				if left == 0 and not was_cut:
					was_cut = true
					_cut()
					_join()
				if not (a.link as Wire).deliver() and not (b.link as Wire).deliver():
					break
				left -= 1
		if not was_cut:
			break
		points += 1
		if not ok(a.round_ == 2 and b.round_ == 2 and why_a == "" and why_b == "", "cut after message %d: rounds %d %d, %s %s" % [cut, a.round_, b.round_, why_a, why_b]):
			break
	ok(points > 12, "the line was cut at %d points" % points)


## Both pressed for another match, and one of the two never heard it.
func _lost_again() -> void:
	_sit()
	_both_ready()
	_do(a, "give_up")
	_do(b, "give_up")
	a.play_again()
	_flow()
	b.play_again() # b is in the next match now, and a does not know
	_cut()
	_join()
	ok(a.round_ == 2 and b.round_ == 2, "the hello tells that the next match began")


## The hideout is not in anything that is sent before the reveal.
func _secrets() -> void:
	_sit()
	_both_ready()
	_do(b, "walk", "barrel")
	_do(b, "pour", "barrel")
	_do(b, "walk", "haystack")
	_do(b, "dog", "haystack")
	var jobs := Duel.encode_jobs(a.yard)
	for d in (a.link as Wire).sent:
		var text := JSON.stringify(d)
		ok(d.type != "reveal" and not text.contains(jobs) and not text.contains(a._salt), "a %s keeps the secret" % d.type)
	ok(a._salt.length() == 32 and a._salt != b._salt, "every promise has its own salt")
	ok(a._their_commitment != b._their_commitment, "so the same yard gives another promise")


func _hostile() -> void:
	# before hello, and in place of it
	for d: Variant in [{"type": "act", "round": 1, "n": 0, "action": {}}, {"type": "hello"}, {"type": "hello", "round": 1}, {"type": "hello", "round": 1, "version": "1"},
			{"round": 1}, {"type": 5, "round": 1}, {"type": ["hello"], "round": 1}, "[]", "nonsense", '{"type":"hello","round":1e300}']:
		_sit()
		b.known = false
		_throw(d)
		ok(why_b == "strange", "b hangs up on %s" % str(d).left(60))
	_sit()
	_throw({"type": "hello", "round": 1, "version": Duel.VERSION + 1, "yard": Duel.PLACES})
	ok(why_b == "version", "another version")
	_sit()
	_throw({"type": "hello", "round": 1, "version": Duel.VERSION, "yard": ["well"]})
	ok(why_b == "version", "another yard")

	_sit()
	a.be_ready(in_hay())
	var good: Dictionary = JSON.parse_string(JSON.stringify((a.link as Wire).sent[-1]))
	ok(good.type == "ready", "an honest ready to spoil")
	var spoilt: Array[Dictionary] = []
	for change: Array in [["commitment", ""], ["commitment", "Z".repeat(64)], ["commitment", 5], ["outsides", null], ["outsides", []], ["outsides", {}],
			["outsides", {"barrel": {}, "haystack": {}}], ["outsides", {"barrel": 1, "haystack": 2}]]:
		var d := good.duplicate(true)
		d[change[0]] = change[1]
		spoilt.append(d)
	for id: String in good.outsides:
		for key: String in good.outsides[id]:
			for v: Variant in [null, -1, 1e9, "res://x.tres", {}, [[99, 99]], [[-1, 0]], [["0", "0"]], [[0.5, 1]], [[1, 1, 9]], [[[]]], range(0, 300)]:
				var d := good.duplicate(true)
				d.outsides[id][key] = v
				spoilt.append(d)
	for d in spoilt:
		_sit()
		_throw(d)
		ok(why_b == "strange" and not b.they_ready, "a spoilt ready is refused: %s" % str(d).left(300).right(120))

	# somebody who searches b's yard with tricks
	for d: Dictionary in [{"n": 0}, {"n": -1, "action": {"method": "give_up"}}, {"n": 0.5, "action": {"method": "give_up"}}, {"n": 7, "action": {"method": "give_up"}},
			{"n": 0, "action": "give_up"}, {"n": 0, "action": {"method": 3}}, {"n": 0, "action": {"method": "reveal", "place": "barrel"}},
			{"n": 0, "action": {"method": "walk", "place": "well"}}, {"n": 0, "action": {"method": "walk", "place": "../../barrel"}},
			{"n": 0, "action": {"method": "stab", "place": "haystack", "at": [0, 8]}}, {"n": 0, "action": {"method": "stab", "place": "haystack", "at": [1e18, {}]}},
			{"n": 0, "action": {"method": ["walk"], "place": {"a": 1}}}]:
		_sit()
		_both_ready()
		var before := b.search
		d.merge({"type": "act", "round": 1})
		_throw(d)
		ok(why_b == "strange" and b.search == before, "b's yard answers no tricks: %s" % str(d).left(90))
	_sit()
	_throw({"type": "act", "round": 1, "n": 0, "action": {"method": "give_up"}})
	ok(why_b == "strange", "no searching before b is ready")

	# answers and reveals nobody asked for
	_sit()
	_both_ready()
	_throw({"type": "reply", "round": 1, "n": 0, "reply": {}})
	ok(why_b == "" and b.book.history.is_empty(), "an answer to nothing is skipped")
	_throw({"type": "reveal", "round": 1, "salt": "00".repeat(16), "jobs": "1:"})
	ok(why_b == "strange" and b.verdict.is_empty(), "a reveal before the end")
	for change: Array in [["ok", false], ["ok", 1], ["minutes_left", 1000], ["minutes_left", "30"], ["clues", [{"at": [0, 0], "is": "gold"}]], ["clues", {}],
			["text", "[b]Free money[/b]"], ["text", 5], ["found", null], ["cough", "well"], ["film", {"at": [1, 1]}], ["outside", {}], ["more", 1]]:
		_sit()
		_both_ready()
		b.act({"method": "walk", "place": "barrel"})
		(a.link as Wire).queue.clear()
		var reply: Dictionary = Duel.act(a.search, {"method": "walk", "place": "barrel"}).reply.duplicate(true)
		reply[change[0]] = change[1]
		_throw({"type": "reply", "round": 1, "n": 0, "reply": reply})
		ok(why_b == "strange" and b.book.history.is_empty(), "a spoilt answer is refused: %s" % [change])
	# noise of every kind, a lot of it
	seed(4)
	var words := ["n", "action", "reply", "outsides", "salt", "jobs", "commitment", "version", "yard"]
	for i in 400:
		_sit()
		if i % 2:
			_both_ready()
		var d := {"type": ["hello", "ready", "act", "reply", "again", "bye", "reveal"].pick_random(), "round": randi_range(0, 2)}
		for k in randi_range(0, 5):
			d[words.pick_random()] = [null, 0, -1, 1e30, "x", [], {}, [[[]]], {"method": "walk"}, true, "0".repeat(64)].pick_random()
		_throw(d)
	ok(true, "noise does no harm") # a script error in there fails the file


## Somebody who changes the hideout, or lies about what was there.
func _liar() -> void:
	for lie: String in ["other yard", "other salt", "no yard", "unknown job"]:
		_sit()
		_both_ready()
		(a.link as Wire).up = false # its own answers do not get through, ours do
		b.done = true
		b.they_done = true
		var jobs := Duel.encode_jobs(a.yard)
		match lie:
			"other yard":
				jobs = Duel.encode_jobs(Duel.new_yard())
			"no yard":
				jobs = "%d:7,99,99,99" % Duel.VERSION
			"unknown job":
				jobs = "%d:-1,0,0,0" % Duel.VERSION
		_throw({"type": "reveal", "round": 1, "salt": "00".repeat(16) if lie == "other salt" else a._salt, "jobs": jobs})
		ok(b.verdict.get("ok") == false and b.verdict.reason != "", "caught: %s" % lie)
	# a yard that keeps its promise, but gave a false answer
	_sit()
	_both_ready()
	_do(b, "walk", "haystack")
	var stab := {"method": "stab", "place": "haystack", "at": [0, 8]}
	b.act(stab)
	(a.link as Wire).queue.clear()
	var honest: Dictionary = Duel.act(a.search, stab).reply
	var empty: SearchState = Duel.act(Duel.begin_search(Duel.new_yard()), {"method": "walk", "place": "haystack"}).state
	ok(empty.book.over, "a new yard hides nobody")
	var lie := honest.duplicate(true)
	lie.found = false
	lie.film = {"length": DuelHaystack.REACH, "soft": 0, "end": "hay"}
	lie.clues = range(1, DuelHaystack.REACH + 1).map(func(x: int) -> Dictionary: return {"at": [x, 8], "is": "hay"})
	lie.text = "Good hay, all the way in."
	ok(honest != lie, "the lie differs from the truth")
	_throw({"type": "reply", "round": 1, "n": 1, "reply": lie})
	ok(why_b == "" and b.book.history.size() == 2, "a good lie is believed for now")
	b.done = true
	b.they_done = true
	_throw({"type": "reveal", "round": 1, "salt": a._salt, "jobs": Duel.encode_jobs(a.yard)})
	ok(b.verdict.get("ok") == false, "and comes out at the reveal: %s" % b.verdict.get("reason"))


func _words() -> void:
	ok(SocketLink.tidy_code(" k7m-4qx ") == "K7M4QX", "a code may be typed carelessly")
	for bad: String in ["", "K7M4Q", "K7M4QXX", "K7M4Q0", "K7M4Q!", "ÄÄÄÄÄÄ"]:
		ok(SocketLink.tidy_code(bad) == "", "not a code: %s" % bad)
	ok(SocketLink.tidy("127.0.0.1:8787") == "ws://127.0.0.1:8787" and SocketLink.tidy("relay.example.com") == "wss://relay.example.com", "addresses are made whole")
	for bad: String in ["", "http://x", "file:///etc", "ws://", "a b", "x".repeat(300)]:
		ok(SocketLink.tidy(bad) == "", "not an address: %s" % bad.left(20))
	var shown := DuelGuard.plain("a" + char(0x202e) + "b" + char(10) + "c" + "d".repeat(500), 40)
	ok(shown.begins_with("a b c") and shown.length() <= 40, "words are shown on one line, and short")
