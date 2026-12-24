extends "res://tests/duel_yards.gd"
## Searching in the duel: every method, and above all that nothing leaks.


func run() -> bool:
	rng.seed = 12
	_answers()
	_decoys()
	_refusals()
	_who_is_where()
	_what_is_inside()
	_over_the_wire()
	_false_messages()
	_reveal()
	_speed()
	return true


## The actions one after another, as [method, at]. Walks where it must.
func ask(s: SearchState, place: String, list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if s.here != place:
		s = Duel.act(s, {"method": "walk", "place": place}).state
	for a: Array in list:
		var r := Duel.act(s, {"method": a[0], "place": place, "at": a[1]})
		ok(r.reply.ok, "%s at %s: %s" % [a[0], a[1], r.reply.text])
		s = r.state
		out.append(r.reply)
	return out


func start(y: YardState) -> SearchState:
	return Duel.begin_search(y)


func _answers() -> void:
	var s := start(in_corner)
	ok(not s.over and s.here == "" and s.minutes_left == Duel.SEARCH_MINUTES and s.actions == 0, "a search begins")
	var r := ask(s, "barrel", [["knock", [0, 10]], ["knock", [0, 8]], ["knock", [8, 5]], ["rod", [4, 0]], ["prise", [8, 5]], ["pour", null]])
	ok(r[0].film.is == "dry" and r[0].clues == [{"at": [0, 10], "is": "dry"}], "a room rings hollow")
	ok(r[1].film.is == "wood" and r[2].film.is == "wine", "wood, and wine")
	ok(r[3].film == {"depth": 12, "end": "floor"} and r[4].film.wood == 0 and r[5].film.got == 10, "nothing in the way")
	ok(r[5].outside.surface != Duel.outside(s, "barrel").surface, "the surface falls")
	ok(ask(s, "barrel", [["prise", [0, 9]]])[0].found, "an arm behind the stave finds them")
	var r2: Dictionary = ask(s, "barrel", [["prise", [0, 10]]])[0]
	ok(r2.found and r2.film.at == [0, 10] and r2.minutes_left == Duel.SEARCH_MINUTES - DuelBarrel.PRISE, "found, and it says where")
	s = start(in_stack)
	r = ask(s, "haystack", [["dog", null], ["stab", [0, 9]], ["dig", [0, 8]]])
	ok(r[1].film == {"length": DuelHaystack.REACH, "soft": 0, "end": "hay"}, "the fork stops in good hay")
	ok(r[2].film == {"length": 8, "soft": 0, "wood": 0} and r[2].outside.hay != Duel.outside(s, "haystack").hay, "digging leaves a mark")
	ok(ask(s, "haystack", [["stab", [7, 0]]])[0].found and ask(s, "haystack", [["dig", [0, 5]]])[0].found, "touched")
	ok(ask(s, "haystack", [["cart", "left"], ["cart", "left"]])[1].found, "carted away")
	ok(ask(s, "haystack", [["cart", "right"]])[0].outside.carts == [0, 1], "the wrong side")
	var gone: SearchState = Duel.act(s, {"method": "give_up"}).state
	ok(gone.over and not gone.found and gone.minutes_left == Duel.SEARCH_MINUTES, "giving up ends it")
	# Four tiles of air are sixteen minutes.
	s = start(in_corner)
	s = Duel.act(s, {"method": "walk", "place": "haystack"}).state
	var coughs := []
	for x in range(4, 14):
		var a := Duel.act(s, {"method": "stab", "place": "haystack", "at": [x, 0]})
		s = a.state
		if a.reply.cough:
			coughs.append([a.reply.cough, Duel.SEARCH_MINUTES - a.reply.minutes_left])
	ok(coughs == [["barrel", 16.0]] and not s.found and s.book.cough == "barrel", "out of air they cough once: %s" % [coughs])


## Work in the place where nobody is counts, costs and answers like any other.
func _decoys() -> void:
	ok(both_corner.minutes_left == both_stack.minutes_left, "bait costs what work costs")
	var alone := start(in_corner)
	var empty := start(both_stack)
	for a: Array in [["knock", [0, 10]], ["knock", [0, 8]], ["knock", [8, 3]], ["rod", [4, 0]], ["pour", null]]:
		var one: Dictionary = ask(alone, "barrel", [a])[0]
		ok(JSON.stringify(one) == JSON.stringify(ask(empty, "barrel", [a])[0]), "%s sounds the same with nobody inside" % a[0])
	ok(not ask(empty, "barrel", [["prise", [0, 10]]])[0].found and ask(alone, "barrel", [["prise", [0, 10]]])[0].found, "until they are touched")
	var hay := start(both_corner)
	ok(Duel.outside(hay, "haystack") == Duel.outside(start(both_stack), "haystack"), "the stack looks the same")
	ok(ask(hay, "haystack", [["dog", null]]) == ask(start(both_stack), "haystack", [["dog", null]]), "and smells the same")
	var stab: Dictionary = ask(hay, "haystack", [["stab", [7, 0]]])[0]
	ok(not stab.found and stab.film.soft > 0, "a hollow with nobody in it")
	var bait := lay(fresh, [[HOSE, 7, 4], [HOSE, 7, 5], [WALL, 4, 6], [WALK, 1], [PULL, 15, 9], [STUFF, 14, 4], [PULL, 15, 8], [PULL, 14, 8], [BOARD, 14, 8], [STUFF, 15, 8]])
	ok(bait.minutes_left == Duel.BUILD_MINUTES - 5 - 2 - 6 - 3 - 2, "walls, hoses, boards and disturbed hay at the usual price")
	ok(ask(start(both_corner), "haystack", [["stab", [16, 8]]])[0].film.soft == 0, "clean hay is clean")


func _refusals() -> void:
	var s := start(in_corner)
	var b := s.book
	for c: Array in [[{"method": "knock", "place": "barrel", "at": [0, 5]}, "Walk there first"], [{"method": "rod", "place": "haystack", "at": [4, 0]}, ""],
			[{"method": "walk", "place": "moon"}, ""], [{}, ""], [{"method": 3}, ""], [{"method": "stab", "place": "haystack", "at": "above"}, ""]]:
		var r := Duel.search_check(b, c[0])
		ok(not r.ok and r.reason != "" and (c[1] == "" or r.reason == c[1]), "%s: %s" % [c[0], r.reason])
		var a := Duel.act(s, c[0])
		ok(a.state == s and not a.reply.ok and a.reply.text == r.reason, "and act says the same")
	s = Duel.act(s, {"method": "walk", "place": "barrel"}).state
	ok(s.minutes_left == Duel.SEARCH_MINUTES, "the first walk is free")
	s = Duel.act(s, {"method": "knock", "place": "barrel", "at": [0.0, 5.0]}).state
	for c: Array in [["knock", [0, 5], "You did that already"], ["knock", [0, 0], "Pick a stave"], ["knock", null, "Pick a stave"], ["rod", [2, 0], "Only under the hatch"]]:
		ok(Duel.search_check(s.book, {"method": c[0], "place": "barrel", "at": c[1]}).reason == c[2], "%s" % [c])
	s = Duel.act(s, {"method": "pour", "place": "barrel"}).state
	ok(Duel.search_check(s.book, {"method": "knock", "place": "barrel", "at": [0, 5]}).ok, "after a pour it is worth asking again")
	ok(Duel.search_check(s.book, {"method": "walk", "place": "haystack"}).cost == Duel.WALK, "the second walk costs")
	while Duel.search_check(s.book, {"method": "pour", "place": "barrel"}).ok:
		s = Duel.act(s, {"method": "pour", "place": "barrel"}).state
	ok(s.over or Duel.search_check(s.book, {"method": "pour", "place": "barrel"}).reason == "Not enough time left", "until the time is up")


## The same yard with the hider in every seat there is, in both places. All get the same questions, and all have to give
## the same answers, byte for byte, until somebody is touched, seen or out of air.
func _who_is_where() -> void:
	var asked := 0
	var every := 0
	var pairs := 0
	var leaks := {}
	for game in 500:
		var y := any_hideout(90.0)
		var yards: Array[YardState] = [y]
		var seats := {[y.here, y.place().get("seat")]: true}
		for id in Duel.PLACES:
			var t := y if id == y.here else Duel.walk(y, id)
			if t == null:
				continue
			var p := t.place()
			for i in p.grid.size():
				var m := Duel.place(id).rules().apply(p, MOVE, Vector3i(i % p.width, i / p.width, 0))
				if m == null or seats.has([id, m.get("seat")]):
					continue
				seats[[id, m.get("seat")]] = true
				var w := t.copy()
				w.places[id] = m
				if Duel.hidden(w).ok:
					yards.append(w)
		# Hay in the arms lies on the side where the hider is, and may show that. Only yards that look the same are compared.
		var groups := {}
		for w in yards:
			var s := start(w)
			var key := JSON.stringify(s.book.first)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(s)
		for key: String in groups:
			var all: Array = groups[key]
			pairs += all.size() - 1
			# Every question there is, right at the start.
			if all.size() > 1 and every < 120:
				every += 1
				for id in Duel.PLACES:
					var there := all.map(func(s: SearchState) -> SearchState: return Duel.act(s, {"method": "walk", "place": id}).state)
					for m in Duel.methods(id):
						for at: Variant in Duel.aims(there[0].book, id, m.method):
							var heard := {}
							for s: SearchState in there:
								var r: Dictionary = Duel.act(s, {"method": m.method, "place": id, "at": at}).reply
								if not r.found and not r.cough:
									heard[JSON.stringify(r)] = true
									asked += 1
							if heard.size() > 1:
								leaks[m.method] = heard.keys()
			var guard := 0
			while all.size() > 1 and not all[0].over and guard < 60:
				guard += 1
				var a := any_action(all[0].book)
				var said := {}
				var next := []
				for s: SearchState in all:
					var r := Duel.act(s, a)
					if r.reply.found or r.reply.cough:
						continue
					said[JSON.stringify(r.reply)] = true
					next.append(r.state)
				asked += next.size()
				if said.size() > 1:
					leaks[a.method] = said.keys()
				all = next
	ok(pairs > 200 and asked > 3000 and leaks.is_empty(), "%d hiders moved, %d answers compared: %s" % [pairs, asked, str(leaks).left(600)])
	note("%d other seats for the same yard, %d answers compared: all the same until touched" % [pairs, asked])


## Changes something that is out of sight. Whoever does not touch that tile hears, reads and pays exactly the same.
func _what_is_inside() -> void:
	var pairs := 0
	var compared := 0
	var leaks := {}
	for game in 1200:
		var y := any_hideout(90.0)
		var id := Duel.PLACES[game % 2]
		var w := y.copy()
		var p := y.places[id].copy()
		var i := rng.randi_range(0, p.grid.size() - 1)
		if p is BarrelState:
			if p.grid[i] != BarrelState.Tile.WALL or i + p.width >= p.grid.size() or i < p.width:
				if p.grid[i] != BarrelState.Tile.OPEN or p.units(i) == 0:
					continue
				p.hoses[i] = 1 - p.hoses[i]
				# A hose may join two bodies of wine, or reach the tap. That is for the pour to tell.
			else:
				p.grid[i] = BarrelState.Tile.OPEN
				p.wine[i] = 1.0
		else:
			if p.grid[i] != HaystackState.Tile.HAY:
				continue
			if game % 4 == 1:
				p.loose[i] = 1 - p.loose[i]
			else:
				p.grid[i] = HaystackState.Tile.BOARD
				p.loose[i] = 0
		w.places[id] = p
		var a := start(y)
		var b := start(w)
		if a.over or JSON.stringify(a.book.first) != JSON.stringify(b.book.first):
			continue
		pairs += 1
		var there := Vector2i(i % p.width, i / p.width)
		for k in 25:
			var act := any_action(a.book)
			if act.method in ["pour", "dog", "cart"] and act.place == id:
				continue # These depend on the whole place, and are meant to.
			var ra := Duel.act(a, act)
			var rb := Duel.act(b, act)
			if act.place == id and _on_line(act, there):
				if JSON.stringify(ra.reply) != JSON.stringify(rb.reply):
					break # Now they may differ, and so may all that follows.
				a = ra.state
				b = rb.state
				continue
			if ra.reply.cough != rb.reply.cough:
				break
			compared += 1
			if JSON.stringify(ra.reply) != JSON.stringify(rb.reply):
				leaks[act.method] = [act, there, ra.reply, rb.reply]
				break
			a = ra.state
			b = rb.state
			if a.over:
				break
	ok(pairs > 300 and compared > 3000 and leaks.is_empty(), "%d pairs of yards, %d answers: %s" % [pairs, compared, str(leaks).left(900)])
	note("%d pairs of yards that differ in one hidden tile, %d answers compared" % [pairs, compared])


## Could this action come near that tile at all?
func _on_line(a: Dictionary, p: Vector2i) -> bool:
	match a.method:
		"knock":
			return p == Vector2i(a.at[0], a.at[1])
		"prise":
			return p.y == a.at[1] and absi(p.x - a.at[0]) < DuelBarrel.PRISE_DEPTH
		"rod", "chop":
			return p.x == a.at[0]
		"stab", "dig":
			return p.x == a.at[0] if a.at[1] == 0 else p.y == a.at[1]
	return false


## The searcher's computer, which only gets JSON, ends up with the same book.
func _over_the_wire() -> void:
	var bad := {}
	var actions := 0
	for game in 200:
		var y := any_hideout()
		var s := start(y)
		var book := SearchBook.begin(over_the_wire(s.book.first))
		if book == null:
			bad["no beginning"] = s.book.first
			continue
		for k in 40:
			if s.over:
				break
			var a := any_action(book)
			var c := Duel.search_check(book, a)
			var r := Duel.act(s, over_the_wire(a))
			var next := book.add(a, over_the_wire(r.reply))
			if next == null or c.ok != r.reply.ok:
				bad["a true answer refused"] = [a, r.reply]
				break
			if c.ok and book.minutes_left - next.minutes_left != c.cost:
				bad["the price"] = a
			actions += int(c.ok)
			s = r.state
			book = next
		if not _same(book, s.book):
			bad["another book"] = Duel.encode_jobs(y)
	ok(actions > 1000 and bad.is_empty(), "%d answers through JSON: %s" % [actions, str(bad).left(600)])


func _same(a: SearchBook, b: SearchBook) -> bool:
	return a.first == b.first and a.outsides == b.outsides and a.known == b.known and a.history == b.history and a.here == b.here \
		and a.minutes_left == b.minutes_left and a.found == b.found and a.over == b.over and a.cough == b.cough \
		and JSON.stringify(a.history) == JSON.stringify(b.history) and JSON.stringify(a.first) == JSON.stringify(b.first)


## Damaged messages are refused, or were harmless; never a script error, and never a book that differs in form.
func _false_messages() -> void:
	var junk := [null, true, -1, 0, 1, 2, 3.5, 1e30, NAN, INF, "", "x", "dry", "left", [], {}, [0, 0], [[0, 0]], [1, 2, 3], "x".repeat(5000), {"a": 1}, [null]]
	var bad := {}
	var refused := 0
	var kept := 0
	for game in 3000:
		var s := start([both_corner, both_stack, in_corner, in_stack][game % 4])
		for k in rng.randi_range(0, 4):
			s = Duel.act(s, any_action(s.book)).state
		if s.over:
			continue
		var a := any_action(s.book)
		if not Duel.search_check(s.book, a).ok:
			continue
		var reply: Dictionary = over_the_wire(Duel.act(s, a).reply)
		var damaged: Dictionary = _damage(reply, junk)
		var book := s.book.add(a, damaged)
		if book == null:
			refused += 1
		else:
			kept += 1
			var r: Dictionary = book.history[-1].reply
			if Duel.read_reply(s.book, a, over_the_wire(r)) != r or r.text.length() > 200:
				bad["odd"] = damaged
		SearchBook.begin(_damage(over_the_wire(s.book.first), junk))
		s.book.add(_damage(over_the_wire(a), junk), reply)
		Duel.act(s, _damage(over_the_wire(a), junk))
	ok(refused > 1000 and bad.is_empty(), "%d false answers refused, %d could have been true: %s" % [refused, kept, str(bad).left(400)])
	note("%d damaged answers refused, %d could have been true and are for verify to catch" % [refused, kept])
	ok(SearchBook.begin({}) == null and SearchBook.begin({"barrel": {}, "haystack": {}}) == null, "no beginning without the yard")


## One value somewhere in it replaced.
func _damage(v: Variant, junk: Array) -> Variant:
	if v is Dictionary and not v.is_empty() and rng.randf() < 0.95:
		var d: Dictionary = v.duplicate()
		var key: Variant = d.keys()[rng.randi_range(0, d.size() - 1)]
		if rng.randf() < 0.1:
			d.erase(key)
		elif rng.randf() < 0.1:
			d["extra"] = 1
		else:
			d[key] = _damage(d[key], junk)
		return d
	if v is Array and not v.is_empty() and rng.randf() < 0.8:
		var list: Array = v.duplicate()
		var i := rng.randi_range(0, list.size() - 1)
		list[i] = _damage(list[i], junk)
		return list
	if v is Dictionary:
		return {}
	return junk[rng.randi_range(0, junk.size() - 1)]


func _reveal() -> void:
	var jobs := Duel.encode_jobs(both_corner)
	var promise := Duel.commitment(both_corner, "pepper")
	ok(promise.length() == 64 and promise != Duel.commitment(both_corner, "salt") and promise != Duel.commitment(both_stack, "pepper"), "a promise")
	var s := start(both_corner)
	var book := SearchBook.begin(over_the_wire(s.book.first))
	for a: Array in [["walk", "haystack", null], ["dog", "haystack", null], ["stab", "haystack", [7, 0]], ["dig", "haystack", [0, 5]], ["walk", "barrel", null],
			["knock", "barrel", [0, 10]], ["pour", "barrel", null]]:
		var r := Duel.act(s, {"method": a[0], "place": a[1], "at": a[2]})
		s = r.state
		book = book.add({"method": a[0], "place": a[1], "at": a[2]}, over_the_wire(r.reply))
	var history := book.history
	var v := Duel.verify(jobs, "pepper", promise, history, book.first)
	ok(v.ok and v.reason == "" and Duel.encode_jobs(v.yard) == jobs, "an honest game: %s" % v.reason)
	ok(Duel.verify(jobs, "pepper", promise, over_the_wire(history), over_the_wire(book.first)).ok, "also when it comes out of JSON")
	ok(not Duel.verify(jobs, "salt", promise, history).ok, "another salt")
	ok(not Duel.verify(Duel.encode_jobs(both_stack), "pepper", promise, history).ok, "another hideout")
	ok(not Duel.verify("1:-1,0,0,0", "pepper", ("pepper\n1:-1,0,0,0").sha256_text(), []).ok, "a promise of nonsense")
	var missed := 0
	var lies := 0
	for k in history.size():
		for other: Dictionary in [{"found": true}, {"minutes_left": 29}, {"text": "It rings hollow."}, {"cough": "barrel"}, {"clues": []}, {"film": {}}, {"outside": {}}]:
			var h: Array = history.duplicate(true)
			if other.values()[0] == h[k].reply[other.keys()[0]]:
				continue
			h[k].reply.merge(other, true)
			lies += 1
			missed += int(Duel.verify(jobs, "pepper", promise, h).ok)
	var one := history.duplicate(true)
	one[5].reply = Duel.act(Duel.act(start(in_stack), {"method": "walk", "place": "barrel"}).state, {"method": "knock", "place": "barrel", "at": [0, 10]}).reply
	ok(missed == 0 and lies > 30 and not Duel.verify(jobs, "pepper", promise, one).ok, "%d false answers, %d missed" % [lies, missed])
	var short := history.duplicate()
	short.remove_at(1)
	ok(not Duel.verify(jobs, "pepper", promise, short).ok, "an answer left out")
	ok(not Duel.verify(jobs, "pepper", promise, history, start(in_corner).book.first).ok, "a false first picture")
	for h: Array in [[null], [{}], [{"action": 1, "reply": {}}], [{"action": {}, "reply": {}}]]:
		ok(not Duel.verify(jobs, "pepper", promise, h).ok, "a damaged record")
	# The same for whole random games.
	var wrong := 0
	for game in 60:
		var y := any_hideout()
		var t := start(y)
		for k in 30:
			if not t.over:
				t = Duel.act(t, any_action(t.book)).state
		var text := Duel.encode_jobs(y)
		wrong += int(not Duel.verify(text, "s", Duel.commitment(y, "s"), over_the_wire(t.book.history), over_the_wire(t.book.first)).ok)
	ok(wrong == 0, "60 honest random games, %d called false" % wrong)


func _speed() -> void:
	var worst := {}
	var slow_check := 0.0
	for y: YardState in [in_corner, in_stack, both_corner, both_stack]:
		for id in Duel.PLACES:
			var s: SearchState = Duel.act(start(y), {"method": "walk", "place": id}).state
			for m in Duel.methods(id):
				for at: Variant in Duel.aims(s.book, id, m.method):
					var a := {"method": m.method, "place": id, "at": at}
					worst[m.method] = maxf(worst.get(m.method, 0.0), best_of(Duel.act.bind(s, a)))
					slow_check = maxf(slow_check, best_of(Duel.search_check.bind(s.book, a)))
	ok(worst.values().max() < 50.0 and slow_check < 1.0, "fast enough: %s, search_check %.3f ms" % [worst, slow_check])
	note("slowest: act %.2f ms, search_check %.3f ms" % [worst.values().max(), slow_check])
