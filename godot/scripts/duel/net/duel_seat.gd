class_name DuelSeat
extends Node
## One player's side of a match: their own yard, which stays here until the reveal, and what they learned about the other's.
## It answers the other player's actions and sends its own. On one computer there are two of these, joined by LocalLink.
##
## Nothing is lost when the connection breaks: after coming back both say again what the other may have missed, and what
## was already heard is answered the same way or skipped.

signal changed ## Something about either player moved on: see the variables.
signal answered(action: Dictionary, reply: Dictionary) ## To our own action.
signal revealed ## The other's yard is known and checked: see verdict.
signal again ## A new match begins.
signal signed(what: String) ## The other one knocked, whistled or laughed.
signal ended(reason: String) ## The other player is gone, or their game cannot be trusted. See DuelLink.left, and "version".

const RESEND := 6.0 ## An answer that takes this long is asked for again.

## Small noises the players can make at each other. They say nothing about the match, and the game never makes one by itself.
## A copy that does not name them in its hello never gets one: the first version hangs up on messages it does not know.
const SIGNS: Array[String] = ["knock", "whistle", "laugh"]
const SIGNS_AT_ONCE := 3.0
const SIGN_EVERY := 4.0 ## Seconds until there is one more.
const SIGNS_A_MATCH := 40

var link: DuelLink
var round_ := 1
var here := false ## The connection stands, both ways.

var yard: YardState ## Ours, as built. Null until ready.
var search: SearchState ## Ours, being searched by the other.

var they_ready := false
var book: SearchBook ## What we know of theirs. Null until they are ready.
var pending := {} ## Our action that is not answered yet: {n, action}.
var waiting := 0.0 ## For how long.
var done := false ## We are through searching.
var they_done := false
var verdict := {} ## {ok, reason, yard} once it is revealed.
var want_again := false
var they_want_again := false

var my_name := "" ## Goes out with the hello. Set it before sit().
var their_name := "" ## Cleaned by DuelGuard. "" when they gave none, or have a copy that knows no names.
var their_signs: Array[String] = [] ## What their copy understands.
var signs_left := SIGNS_AT_ONCE ## Ours, for now.
var _signs_sent := 0
var _signs_heard := 0
var _may_hear := SIGNS_AT_ONCE + 1.0 ## The same limit on what comes in, with a little room for a slow line.

var _salt := ""
var _their_commitment := ""
var _their_outsides := {}
var known := false ## They said hello, with our version.
var _sent_reveal := false
var _early := {} ## A reveal that came before the answer to our last action.
var _over := false
var _resend_in := 0.0


func sit(link_: DuelLink) -> void:
	link = link_
	link.message.connect(_take)
	link.joined.connect(_say_all)
	link.away.connect(_gone_for_now)
	link.lost.connect(_gone_for_now)
	link.left.connect(_end)


func playing() -> bool:
	return yard != null and they_ready


# --- What our player does ----------------------------------------------------------------------------------------

func be_ready(y: YardState) -> void:
	if yard or _over:
		return
	yard = y
	_salt = Crypto.new().generate_random_bytes(16).hex_encode()
	search = Duel.begin_search(yard)
	they_done = search.over # they can see us without doing anything
	_say_ready()
	changed.emit()
	_maybe_reveal()


func can_act(action: Dictionary) -> Dictionary:
	if not playing() or done or not pending.is_empty():
		return {"ok": false, "cost": 0, "reason": ""}
	return Duel.search_check(book, action)


func act(action: Dictionary) -> bool:
	if not can_act(action).ok:
		return false
	pending = {"n": book.history.size(), "action": Duel.read_action(action)}
	waiting = 0.0
	_resend_in = RESEND
	_say_act()
	changed.emit()
	return true


func play_again() -> void:
	if verdict.is_empty() or want_again or _over:
		return
	want_again = true
	_say("again", {})
	changed.emit()
	_maybe_again()


func can_sign(what: String) -> bool:
	return here and known and not _over and their_signs.has(what) and signs_left >= 1.0 and _signs_sent < SIGNS_A_MATCH


## Not said again when it gets lost: a late laugh is no laugh.
func send_sign(what: String) -> bool:
	if not can_sign(what):
		return false
	signs_left -= 1.0
	_signs_sent += 1
	_say("sign", {"what": what})
	return true


func leave() -> void:
	if not _over:
		_over = true
		_say("bye", {})
	if is_instance_valid(link):
		link.close()


# --- Talking -----------------------------------------------------------------------------------------------------

func _say(type: String, d: Dictionary) -> void:
	d["type"] = type
	d["round"] = round_
	link.send(d)


func _say_ready() -> void:
	var outsides := {}
	var fresh := Duel.begin_search(yard)
	for id in Duel.PLACES:
		outsides[id] = Duel.outside(fresh, id)
	_say("ready", {"commitment": Duel.commitment(yard, _salt), "outsides": outsides})


func _say_act() -> void:
	_say("act", {"n": pending.n, "action": pending.action})


func _say_reveal() -> void:
	_sent_reveal = true
	_say("reveal", {"salt": _salt, "jobs": Duel.encode_jobs(yard)})


## Everything the other may have missed.
func _say_all() -> void:
	here = true
	_say("hello", {"version": Duel.VERSION, "yard": Duel.PLACES, "name": my_name, "signs": SIGNS})
	if yard:
		_say_ready()
	if not pending.is_empty():
		_say_act()
	if _sent_reveal:
		_say_reveal()
	if want_again:
		_say("again", {})
	changed.emit()


func _gone_for_now() -> void:
	here = false
	changed.emit()


func _end(reason: String) -> void:
	here = false
	if _over:
		return
	_over = true
	ended.emit(reason)


func _strange() -> void:
	_end("strange")
	if is_instance_valid(link):
		link.close()


func _process(dt: float) -> void:
	signs_left = minf(SIGNS_AT_ONCE, signs_left + dt / SIGN_EVERY)
	_may_hear = minf(SIGNS_AT_ONCE + 1.0, _may_hear + dt / SIGN_EVERY)
	if pending.is_empty() or _over:
		return
	waiting += dt
	if here:
		_resend_in -= dt
		if _resend_in <= 0.0:
			_resend_in = RESEND
			_say_act()


# --- Listening ---------------------------------------------------------------------------------------------------

func _take(d: Dictionary) -> void:
	if _over:
		return
	var type: Variant = d.get("type")
	if not type is String or not DuelGuard.integer(d.get("round"), 1, 100000):
		_strange()
		return
	if type == "bye":
		_end("left")
		return
	if type == "hello":
		_hello(d)
		return
	if not known:
		_strange()
		return
	if d.round == round_ + 1 and want_again: # their "again" was lost with the connection
		_next_round()
	if d.round != round_:
		return # left over from the match before
	match type:
		"ready":
			_ready_(d)
		"act":
			_act(d)
		"reply":
			_reply(d)
		"reveal":
			_reveal(d)
		"again":
			they_want_again = true
			changed.emit()
			_maybe_again()
		"sign":
			_sign(d)
		_:
			_strange()


## Too many are not worth a quarrel: they are not heard.
func _sign(d: Dictionary) -> void:
	if d.size() != 3 or not d.get("what") is String or not SIGNS.has(d.what):
		_strange()
	elif _may_hear >= 1.0 and _signs_heard < SIGNS_A_MATCH:
		_may_hear -= 1.0
		_signs_heard += 1
		signed.emit(d.what)


## Name and signs came later than the rest, so they may be missing, but not be something else.
func _extras_fit(d: Dictionary) -> bool:
	if d.has("name") and (not d.name is String or d.name.length() > 80):
		return false
	return not d.has("signs") or (d.signs is Array and d.signs.size() <= 16 and d.signs.all(func(s: Variant) -> bool: return s is String and s.length() <= 16))


static func _same_yard(list: Array) -> bool:
	return list.size() == Duel.PLACES.size() and range(list.size()).all(func(i: int) -> bool: return list[i] is String and list[i] == Duel.PLACES[i])


func _hello(d: Dictionary) -> void:
	if not DuelGuard.integer(d.get("version"), 0, 1000000) or (d.version == Duel.VERSION and not d.get("yard") is Array):
		_strange()
	elif d.version != Duel.VERSION or not _same_yard(d.yard):
		_end("version")
		link.close()
	elif not _extras_fit(d):
		_strange()
	else:
		if not known: # nobody becomes somebody else halfway
			their_name = DuelGuard.name_of(d.get("name", ""))
			their_signs = SIGNS.filter(func(s: String) -> bool: return d.get("signs", []).has(s))
		known = true
		if d.round == round_ + 1 and want_again:
			_next_round()
		changed.emit()


func _ready_(d: Dictionary) -> void:
	if not DuelGuard.hex(d.get("commitment"), 64, 64):
		_strange()
		return
	if they_ready: # said again; it has to be the same
		if d.commitment != _their_commitment or not d.get("outsides") is Dictionary or d.outsides != _their_outsides:
			_strange()
		return
	if not d.get("outsides") is Dictionary:
		_strange()
		return
	book = SearchBook.begin(d.outsides) # it reads strictly
	if book == null:
		_strange()
		return
	_their_commitment = d.commitment
	_their_outsides = d.outsides
	they_ready = true
	done = book.over
	changed.emit()
	_maybe_reveal()


## The other one does something in our yard. Not before their own hideout is promised: whoever searched first could still learn
## from it where to hide. Every version says ready before its first act, also after a broken line.
func _act(d: Dictionary) -> void:
	if search == null or not they_ready or not DuelGuard.integer(d.get("n"), 0, DuelGuard.MAX_ACTIONS):
		_strange()
		return
	var action := Duel.read_action(d.action) if d.get("action") is Dictionary else {}
	var past := search.book.history
	if action.is_empty() or d.n > past.size():
		_strange()
		return
	if d.n < past.size(): # the answer got lost
		if past[d.n].action == action:
			_say("reply", {"n": d.n, "reply": past[d.n].reply})
		else:
			_strange()
		return
	if not Duel.search_check(search.book, action).ok: # an honest game asks this itself
		_strange()
		return
	var r := Duel.act(search, action)
	search = r.state
	they_done = search.over
	_say("reply", {"n": d.n, "reply": r.reply})
	changed.emit()
	_maybe_reveal()


func _reply(d: Dictionary) -> void:
	if not DuelGuard.integer(d.get("n"), 0, DuelGuard.MAX_ACTIONS):
		_strange()
		return
	if pending.is_empty() or d.n != pending.n:
		return # heard before
	var action: Dictionary = pending.action
	var next := book.add(action, d.reply) if d.get("reply") is Dictionary and d.reply.get("ok") is bool and d.reply.ok else null
	if next == null:
		_strange()
		return
	pending = {}
	book = next
	done = book.over
	answered.emit(action, book.history[-1].reply)
	changed.emit()
	_maybe_reveal()
	if not _early.is_empty():
		var early := _early
		_early = {}
		_reveal(early)


## Our hideout goes out only when both searches are over.
func _maybe_reveal() -> void:
	if playing() and done and they_done and not _sent_reveal:
		_say_reveal()


func _reveal(d: Dictionary) -> void:
	if not pending.is_empty(): # our last answer was lost, and is on its way again
		_early = d
		return
	if not playing() or not done or not they_done or not DuelGuard.hex(d.get("salt"), 16, 128) or not d.get("jobs") is String or d.jobs.length() > Duel.MAX_TEXT:
		_strange()
		return
	if not verdict.is_empty():
		return
	verdict = Duel.verify(d.jobs, d.salt, _their_commitment, book.history, _their_outsides)
	revealed.emit()
	changed.emit()


func _maybe_again() -> void:
	if want_again and they_want_again:
		_next_round()


func _next_round() -> void:
	round_ += 1
	yard = null
	search = null
	they_ready = false
	book = null
	pending = {}
	done = false
	they_done = false
	verdict = {}
	want_again = false
	they_want_again = false
	_signs_sent = 0
	_signs_heard = 0
	_salt = ""
	_their_commitment = ""
	_their_outsides = {}
	_sent_reveal = false
	_early = {}
	again.emit()
	changed.emit()
