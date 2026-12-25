class_name FarmBot
extends RefCounted
## Somebody who plays the visit, well or badly.

var visit: Visit
var plan: Dictionary = {} ## question -> answer id. Without one it takes what looks best.
var never_holds := false
var always_holds := false
var never_answers := false
var late := 0.0 ## Seconds that it is slow.
var blind := 0.0 ## This part of the coughs it does not see coming.
var random := false ## Answers at random.
var begins := Callable() ## Gets the visit before the first step.
var each := Callable() ## Before every step.
var _rng := RandomNumberGenerator.new()
var _hold := false
var _want_since := -1.0
var _miss: Dictionary = {}


func play(s: FarmState, seed_: int, calm := false) -> Visit:
	visit = Visit.new(s, seed_)
	visit.calm = calm
	visit.times = FarmTalk.time_of
	visit.reads = FarmTalk.reading
	_rng.seed = seed_ * 7919 + 13
	if begins.is_valid():
		begins.call(visit)
	var guard := 0
	while visit.over == &"" and guard < 9000:
		guard += 1
		if not visit.answers.is_empty() and not never_answers and visit.answer_left < 0.86:
			visit.answer(_choose())
		if each.is_valid():
			each.call()
		visit.step(0.1, _holds())
	return visit


func _choose() -> int:
	var want: StringName = plan.get(visit.question, &"")
	for i in visit.answers.size():
		if visit.answers[i].id == want:
			return i
	if random:
		return _rng.randi_range(-1, visit.answers.size() - 1)
	var best := 0
	var least := INF
	for i in visit.answers.size():
		var f := visit.foresee(i)
		var price: float = 0.0 if f.against == &"" else 10.0
		for b: int in f.creaks:
			price += 2.0 + 3.0 * visit.creaked(b)
		price -= f.cover * (1.0 + visit.folk.reduce(func(sum: float, x: Dictionary) -> float: return sum + x.cough, 0.0))
		if price < least:
			least = price
			best = i
	return best


func _holds() -> bool:
	if never_holds:
		return false
	if always_holds:
		return true
	var v := visit
	var want := false
	if v.cover < Visit.COVERS:
		if v.listening == &"now" or (v.listening == &"soon" and v.listen_left < 0.8):
			want = range(3).any(func(i: int) -> bool: return v.state.far(i, v.officer.board) <= v.reach)
		for i in 3:
			if v.folk[i].cough < 0.6:
				_miss[i] = _rng.randf() < blind
			elif v.folk[i].cough > 0.9 and not _miss.get(i, false):
				want = true
	if want and v.hold < 0.16 and _hold: # better a breath now than a gasp
		want = false
	if want and not _hold:
		if _want_since < 0.0:
			_want_since = v.t
		_hold = v.t - _want_since >= late
	elif not want:
		_want_since = -1.0
		_hold = false
	return _hold
