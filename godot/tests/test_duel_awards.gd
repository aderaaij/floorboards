extends "res://tests/duel_yards.gd"
## Whether what an award says is true. Whole searches played at random, and every award that could be given is worked out once
## more from the yard and the answers alone. More of them: run.gd -- --searches=6000

var seen := {}


func run() -> bool:
	rng.seed = 5
	var many := 260
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--searches="):
			many = int(a.get_slice("=", 1))
	var people := DuelWho.pair("Anna", "Ben")
	var you := DuelWho.across("Ben")
	for i in many:
		var yard := any_hideout() if rng.randf() < 0.85 else any_yard(rng.randi_range(0, 60))
		if rng.randf() < 0.15: # work until nothing is left
			for k in 300:
				var jobs := Duel.place(yard.here).rules().jobs()
				var next := Duel.apply(yard, jobs[rng.randi_range(0, jobs.size() - 1)].job, Vector3i(rng.randi_range(0, yard.place().width - 1), rng.randi_range(0, yard.place().height - 1), 0))
				yard = next if next else yard
		var history := _search(yard)
		var who := people if i % 3 else you
		var turn := i % 2
		for a in DuelAwards._of(DuelStory.new(who[turn], who[1 - turn], yard, history)):
			_true(a, yard, history, who[turn], who[1 - turn])
	for id: String in ["miss", "bait", "empty", "address", "cold", "dog", "yawn", "cough", "wine", "quick", "late", "home", "light", "mole", "sight"]:
		ok(seen.has(id) or many < 2000, "the award %s came up" % id)
	notes.append("%d searches, awards checked: %s" % [many, seen])
	return true


## Sometimes a clever one, sometimes one who gives up.
func _search(yard: YardState) -> Array[Dictionary]:
	var s := Duel.begin_search(yard)
	var clever := rng.randf() * rng.randf() * 0.7
	var tired := rng.randf() * 0.12
	var loyal := rng.randf() < 0.5
	while not s.over:
		var action := any_action(s.book)
		if rng.randf() < tired:
			action = {"method": "give_up", "place": "", "at": null}
		elif rng.randf() < clever:
			if s.book.here != yard.here:
				action = {"method": "walk", "place": yard.here, "at": null}
			else: # the aim that goes nearest
				var best := 99
				for k in 12:
					var b := any_action(s.book)
					if b.method == "walk" or not Duel.search_check(s.book, b).ok:
						continue
					var d := _far(yard, Duel.act(s, b).reply)
					if d < best:
						best = d
						action = b
		if loyal and action.method == "walk" and s.book.here != "":
			continue
		action = Duel.read_action(action)
		if Duel.search_check(s.book, action).ok:
			s = Duel.act(s, action).state
		elif s.minutes_left < 4.0:
			s = Duel.act(s, Duel.read_action({"method": "give_up", "place": "", "at": null})).state
	return s.book.history


static func _far(yard: YardState, reply: Dictionary) -> int:
	var d := 99
	for c: Dictionary in reply.clues:
		for p: Vector3i in yard.place().get("seat"):
			d = mini(d, absi(int(c.at[0]) - p.x) + absi(int(c.at[1]) - p.y))
	return d


func _true(a: Dictionary, yard: YardState, history: Array[Dictionary], seeker: DuelWho, hider: DuelWho) -> void:
	seen[a.id] = seen.get(a.id, 0) + 1
	var there: String = "barrel" if yard.here == "haystack" else "haystack"
	var number := -1
	var digits := RegEx.create_from_string("[0-9]+").search(a.proof)
	if digits:
		number = int(digits.get_string())
	elif a.proof.contains("no time"):
		number = 0
	elif a.proof.contains("one tile"):
		number = 1
	var before: float = Duel.begin_search(yard).minutes_left
	var found: bool = Duel.begin_search(yard).found
	var lost := 0
	var tries := 0
	var wine := 0
	var home_visits := 0
	var other_visits := 0
	var near: Array[int] = []
	var with := {} ## Distance to the methods that came so near.
	var left := before
	for h in history:
		var m: String = h.action.method
		left = h.reply.minutes_left
		if m != "walk" and m != "give_up":
			tries += 1
			if h.action.place == there:
				lost += roundi(before - left)
			elif m != "dog" and _far(yard, h.reply) < 99:
				near.append(_far(yard, h.reply))
				if not h.reply.found:
					with[near[-1]] = with.get(near[-1], []) + [m]
		if m == "pour":
			wine += int(h.reply.film.got)
		home_visits += int(h.action.place == yard.here)
		other_visits += int(h.action.place == there)
		before = left
		found = h.reply.found
	var worked := false ## Minutes spent at the empty place.
	var y := fresh
	for j in yard.jobs:
		if j[0] == WALK:
			y = Duel.walk(y, Duel.PLACES[j[1]])
		else:
			var next := Duel.apply(y, j[0], Vector3i(j[1], j[2], j[3]))
			worked = worked or (y.here == there and next.minutes_left < y.minutes_left)
			y = next
	var built := roundi(yard.minutes_total - yard.minutes_left)
	var good := false
	var for_whom := hider
	var dogs := history.filter(func(h: Dictionary) -> bool: return h.action.method == "dog")
	match a.id:
		"sight":
			good = history.is_empty() and found
		"miss":
			var d := maxi(0, number)
			good = d <= 2 and with.has(d) and with.keys().min() == d and with[d].any(func(m: String) -> bool: return a.proof.contains(DuelWords.TOOL[m]))
		"bait":
			good = worked and lost == number and lost > 0
		"empty":
			good = not worked and lost == number and lost > 0
			for_whom = seeker
		"address":
			good = home_visits == 0 and not found and tries > 0
			for_whom = seeker
		"cold":
			good = near.has(number)
			for_whom = seeker
		"dog":
			good = yard.here == "barrel" and dogs[0].reply.film.level > 0 and a.proof.contains("to the %s." % dogs[0].reply.film.side)
		"yawn":
			good = yard.here == "haystack" and dogs[0].reply.film.level == 0
		"cough":
			good = history.any(func(h: Dictionary) -> bool: return h.reply.cough != "" and roundi(h.reply.minutes_left) == number)
		"wine":
			good = wine == number
			for_whom = seeker
		"quick":
			good = found and other_visits == 0 and tries == (1 if a.proof.contains("first") else 2)
			for_whom = seeker
		"late":
			good = found and roundi(left) == number and left <= 1.0
			for_whom = seeker
		"home":
			good = not found and history[-1].action.method == "give_up" and roundi(left) == number
			for_whom = seeker
		"light":
			good = not found and built == number
		"mole":
			good = yard.minutes_left <= 0.0 and built == number
	ok(good and a.who == for_whom, "%s: %s (%s)" % [a.id, a.proof, JSON.stringify(history.map(func(h: Dictionary) -> Dictionary: return h.action)).left(300)])
	if seen[a.id] in [1, 9, 30] and OS.get_cmdline_user_args().has("--say"):
		notes.append("%s: %s" % [a.title, a.proof])
