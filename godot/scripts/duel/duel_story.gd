class_name DuelStory
extends RefCounted
## One search as it is told at the reveal: what was done, what the yard was like at every step, how near it came, and what the
## bait was worth. Everything in here is worked out from the yard that was built and the record of the search.

const CLOSE := 3 ## Tiles. Up to here a miss is worth slowing down for.

var searcher: DuelWho
var owner: DuelWho
var yards: Array[YardState] = [] ## As built, and after every action.
var outsides: Array[Dictionary] = [] ## Place to what could be seen, at the same moments.
var history: Array[Dictionary] = []
var found := false
var left := 0.0 ## Minutes left when the hider was found.
var spent := 0.0
var near: Array[int] = [] ## For every action: tiles between the hider and the nearest tile it went through. -1 when it touched none, or not there.
var links: Array[Array] = [] ## The two tiles that near was measured between: [his, the hider's].
var price: Array[int] = [] ## Of every action, in minutes.
var nearest := -1 ## The action that came nearest without finding anybody.
var minutes_at := {} ## Place to the minutes the searcher spent there, the walk to it included.
var work_at := {} ## Place to the minutes the hider worked there.
var other := "" ## The place where nobody hid.


func _init(searcher_: DuelWho, owner_: DuelWho, yard: YardState, history_: Array[Dictionary]) -> void:
	searcher = searcher_
	owner = owner_
	history = history_
	var s := Duel.begin_search(yard)
	yards.append(s.yard)
	outsides.append(s.book.outsides)
	for id in Duel.PLACES:
		minutes_at[id] = 0
		if id != yard.here:
			other = id
	var before := s.minutes_left
	for h in history:
		s = Duel.act(s, h.action).state
		yards.append(s.yard)
		outsides.append(s.book.outsides)
		price.append(roundi(before - s.minutes_left))
		before = s.minutes_left
		if h.action.place != "":
			minutes_at[h.action.place] += price[-1]
	found = s.found
	left = s.minutes_left if found else 0.0
	spent = s.book.minutes_total - s.minutes_left
	_measure()
	work_at = _work(yard)


## Where the hider is.
func hideout() -> String:
	return yards[0].here


func title() -> String:
	return "%s searched %s yard" % [searcher.subject(), owner.whose()]


func built_in() -> float:
	return yards[0].minutes_total - yards[0].minutes_left


## The place where step k happened; step 0 is the yard as it was built.
func place(k: int) -> String:
	for i in range(k, 0, -1):
		if history[i - 1].action.place != "":
			return history[i - 1].action.place
	return yards[0].here


## The hider's tiles.
static func seats(y: YardState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Vector3i in y.place().get("seat"):
		out.append(Vector2i(p.x, p.y))
	return out


## Every action against where the hider really was. Only tiles that were touched count: they are in the answer.
func _measure() -> void:
	var best := 99
	for k in history.size():
		var h := history[k]
		var d := 99
		var link := []
		if h.action.place == yards[k].here and h.action.method != "dog": # what it smells is not where it was
			for c: Dictionary in h.reply.clues:
				for s in seats(yards[k]):
					var t := Vector2i(c.at[0], c.at[1])
					var far := absi(t.x - s.x) + absi(t.y - s.y)
					if far < d:
						d = far
						link = [t, s]
		near.append(d if d < 99 else -1)
		links.append(link)
		if d < best and not h.reply.found:
			best = d
			nearest = k


## What the hider's minutes went to, by doing the jobs again.
static func _work(yard: YardState) -> Dictionary:
	var out := {}
	for id in Duel.PLACES:
		out[id] = 0
	var y := Duel.new_yard()
	for j in yard.jobs:
		if j[0] == Duel.WALK_JOB:
			y = Duel.walk(y, Duel.PLACES[j[1]])
			continue
		var next := Duel.apply(y, j[0], Vector3i(j[1], j[2], j[3]))
		if next == null:
			break
		out[y.here] += roundi(y.minutes_left - next.minutes_left)
		y = next
	return out


## Where action k went, in the grid of its place, to be drawn: {from, to, along, went: tiles, all: tiles, hit, line}. line is false
## for the cart. Empty for what goes nowhere: a walk, the tap, the dog.
func path(k: int) -> Dictionary:
	var h := history[k]
	var method: String = h.action.method
	if method in ["walk", "give_up", "pour", "dog"]:
		return {}
	var all := DuelWords.reach(outsides[k].get(h.action.place, {}), method, h.action.at)
	if all.is_empty():
		return {}
	var went: Array[Vector2i] = []
	for c: Dictionary in h.reply.clues:
		went.append(Vector2i(c.at[0], c.at[1]))
	var hit: Variant = Vector2i(h.reply.film.at[0], h.reply.film.at[1]) if h.reply.film.has("at") else null
	if hit != null and not went.has(hit) and (all.has(hit) or method == "cart"):
		went.append(hit)
	var out := {"went": went, "all": all, "hit": hit, "line": method != "cart"}
	if method == "cart":
		return out
	var along := Vector2.DOWN
	if all.size() > 1:
		along = Vector2(all[1] - all[0])
	else:
		along = Vector2.RIGHT if h.action.at[0] == 0 else Vector2.LEFT
	var half := Vector2(0.5, 0.5)
	out["along"] = along
	out["from"] = Vector2(all[0]) + half - along * (2.2 if method != "knock" else 1.6)
	out["to"] = Vector2(went[-1] if not went.is_empty() else all[0]) + half + along * (0.3 if method != "knock" else -0.6)
	return out


## Work in the empty place, and minutes the searcher lost there.
func bait_worked() -> bool:
	return work_at[other] > 0 and minutes_at[other] > 0


## How far away that was, in words.
static func distance(tiles: int) -> String:
	return "nothing but a stave between" if tiles == 0 else "one tile away" if tiles == 1 else "%d tiles away" % tiles


## In one line, for under the result.
func closest() -> String:
	if found:
		return "Found by: %s." % lower(DuelWords.action(history[-1].action)) if not history.is_empty() else "In plain sight from the start."
	if minutes_at[hideout()] == 0 and not history.any(func(h: Dictionary) -> bool: return h.action.place == hideout()):
		return "Never went to %s." % DuelWords.THE[hideout()]
	if nearest < 0:
		return "Never came near."
	return "Closest: %s, %s." % [lower(DuelWords.action(history[nearest].action)), distance(near[nearest])]


static func lower(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## 1 when the first wins, -1 when the second does, 0 for a draw.
static func compare(a: DuelStory, b: DuelStory) -> int:
	if a.found != b.found:
		return 1 if a.found else -1
	return signi(roundi(a.left - b.left)) if a.found else 0
