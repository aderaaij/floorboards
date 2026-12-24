class_name DuelAwards
extends RefCounted
## A few awards at the end of a match, for things that really happened. Every one is worked out from the two yards and the two
## records, and says its proof. Nothing is drawn by lot: the same match gives the same awards, on both computers.

const MOST := 3
const EACH := 2 ## So many at most for one player.


## {id, title, who: a DuelWho, proof, weight}, the best one last.
static func give(stories: Array[DuelStory]) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for s in stories:
		all.append_array(_of(s))
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.weight > b.weight if a.weight != b.weight else a.id + a.key < b.id + b.key)
	var out: Array[Dictionary] = []
	var had := {}
	for a in all:
		if all.any(func(b: Dictionary) -> bool: return b.id == a.id and b.key == a.key and b.who != a.who):
			continue # both did exactly the same, so it is nobody's
		if out.size() < MOST and not had.has(a.id) and int(had.get(a.who.index, 0)) < EACH:
			had[a.id] = 1
			had[a.who.index] = int(had.get(a.who.index, 0)) + 1
			out.append(a)
	out.reverse()
	return out


static func _of(s: DuelStory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hider := s.owner
	var seeker := s.searcher
	# The two computers have the stories in another order, so what decides between equals comes from the match itself.
	var key := Duel.encode_jobs(s.yards[0]) + JSON.stringify(s.history.map(func(h: Dictionary) -> Dictionary: return h.action))
	var add := func(id: String, title: String, who: DuelWho, weight: float, proof: String) -> void:
		out.append({"id": id, "title": title, "who": who, "weight": weight, "proof": proof, "key": key})
	var tries := s.history.filter(func(h: Dictionary) -> bool: return not h.action.method in ["walk", "give_up"])
	var at: String = DuelWords.THE[s.hideout()]
	var empty: String = DuelWords.THE[s.other]
	var gave_up: bool = not s.history.is_empty() and s.history[-1].action.method == "give_up"

	if s.history.is_empty() and s.found:
		add.call("sight", "Hello there", hider, 11.0, "%s in plain sight. Nobody had to search." % hider.say("sat", "sat"))
		return out

	if s.nearest >= 0 and s.near[s.nearest] <= 2:
		var d := s.near[s.nearest]
		var how: String = DuelWords.TOOL[s.history[s.nearest].action.method]
		add.call("miss", "Nerves of steel", hider, 11.0 - d * 2.0 + (1.0 if not s.found else -3.0),
			("%s %s landed right beside %s." % [seeker.s_whose(), how, hider.object()]) if d == 0
			else "%s %s came within %s of %s." % [seeker.s_whose(), how, "one tile" if d == 1 else "%d tiles" % d, hider.object()])

	var lost := 0 # without the walk to it
	for k in s.history.size():
		if s.history[k].action.place == s.other and s.history[k].action.method != "walk":
			lost += s.price[k]
	if s.work_at[s.other] > 0 and lost >= 3:
		add.call("bait", "Good bait", hider, 4.0 + lost * 0.5, "%s lost %s at %s, where nobody was." % [seeker.subject(), DuelWords.minutes(lost), empty])
	elif lost >= 3:
		add.call("empty", "Nobody home", seeker, 3.5 + lost * 0.45, "%s searching %s. Nobody had worked on it." % [seeker.say("spent %s", "spent %s") % DuelWords.minutes(lost), empty])

	if not s.found and not tries.is_empty() and not s.history.any(func(h: Dictionary) -> bool: return h.action.place == s.hideout()):
		add.call("address", "Wrong address", seeker, 10.0, "%s never went to %s. That is where %s." % [seeker.subject(), at, "you were" if hider.me else hider.title + " was" if hider.known else "they were"])
	else:
		var far := -1
		for k in s.near.size():
			if s.near[k] > far:
				far = s.near[k]
		if far >= 6:
			add.call("cold", "Cold trail", seeker, far * 0.7, "%s looked %d tiles away from %s." % [seeker.subject(), far, hider.object()])

	for k in s.history.size():
		var h := s.history[k]
		if h.action.method == "dog":
			var level: int = h.reply.film.level
			if level > 0 and s.hideout() != "haystack":
				add.call("dog", "So sure of itself", hider, 8.5, "The dog pulled to the %s. %s in the barrel." % [h.reply.film.side, hider.say("was", "were")])
			elif level == 0 and s.hideout() == "haystack":
				add.call("yawn", "The dog has the night off", hider, 8.0, "It yawned at the haystack. %s in it." % hider.say("was", "were"))
			break

	for k in s.history.size():
		if s.history[k].reply.cough != "":
			add.call("cough", "Bless you", hider, 7.5, "%s out of air and coughed, with %s left to search." % [hider.say("ran", "ran"), "no time" if s.history[k].reply.minutes_left <= 0 else DuelWords.minutes(s.history[k].reply.minutes_left)])
			break

	var wine := 0
	for h in s.history:
		if h.action.method == "pour":
			wine += int(h.reply.film.got)
	if wine >= 10:
		add.call("wine", "Thirsty work", seeker, 3.0 + wine * 0.12, "%s %d tiles of good wine run out." % [seeker.say("let", "let"), wine])

	if s.found:
		if tries.size() in [1, 2] and not s.history.any(func(h: Dictionary) -> bool: return h.action.place == s.other):
			add.call("quick", "Straight to it", seeker, 9.0, "%s found %s on the %s try." % [seeker.subject(), hider.object(), "first" if tries.size() == 1 else "second"])
		elif s.left <= 1.0: # nothing left, or the last one just begun
			add.call("late", "In the last minute", seeker, 9.0, "%s found %s with %s left." % [seeker.subject(), hider.object(), "no time" if s.left <= 0.0 else DuelWords.minutes(s.left)])
	else:
		if gave_up and s.history[-1].reply.minutes_left >= 6:
			add.call("home", "Home early", seeker, 5.0, "%s up with %s left." % [seeker.say("gave", "gave"), DuelWords.minutes(s.history[-1].reply.minutes_left)])
		if s.built_in() <= 12.0:
			add.call("light", "Light work", hider, 8.0, "%s in %s, and was never found." % [hider.say("hid", "hid"), DuelWords.minutes(s.built_in())] if not hider.me
				else "You hid in %s, and were never found." % DuelWords.minutes(s.built_in()))
	if s.yards[0].minutes_left <= 0.0:
		add.call("mole", "To the last minute", hider, 3.0, "%s all %s of the evening." % [hider.say("used", "used"), DuelWords.minutes(s.yards[0].minutes_total)])
	return out
