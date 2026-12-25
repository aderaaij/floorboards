class_name Pace
extends RefCounted
## Judges whether the picture is too much for this computer, or could be more. It is told of every frame how long it really took
## and what the graphics card spent on it, and knows nothing of windows and settings, so tests can feed it any evening.
##
## Only a slow stretch counts, never single frames, and only when the card is what is slow: with a busy processor a coarser
## picture helps nobody. Where the driver does not tell what the card needs, it takes longer to decide, and when the step down
## did not help it was not the card, and the step is taken back.

enum {STAY, DOWN}

const LOOK := 1.5 ## Seconds judged together, by the frame in the middle of them.
const FEW := 12 ## And at least so many frames.
const SLOW := 1.35 ## This many times longer than a frame should take is slow.
const HEAVY := 0.85 ## The part of a frame's time the card may need.
const ROOM := 0.75 ## And the part it may need after a step up.
const RISES: Array[float] = [2.4, 2.0] ## What a step up costs the card: low to medium, medium to high.
const START := 8 ## Looks in the beginning, when things are decided sooner.
const LONG := 60.0 ## A step up that does not hold for so many seconds makes the next one wait twice as long.
const STEADY := 300.0 ## Seconds without a change after which a level is worth remembering.

var level := 2
var squeeze := 1.0
var may_rise := false ## There has been room for a while. Whoever sees the picture covered calls rise().

var _times: PackedFloat32Array = []
var _cards: PackedFloat32Array = []
var _sum := 0.0
var _looks := 0
var _slow := 0
var _room := 0
var _back := 1 ## How many times longer than usual to wait before going up.
var _fell := false
var _since := 0.0 ## Seconds since the last change.
var _rose := false ## The last change was up.
var _asked := false
var _to := 0 ## Where a step up leads.
var _before := 0.0 ## How long frames took before a step down that was taken without knowing the card.
var _deaf := 0.0 ## Seconds in which slowness is not held against the card.
var _costs: Dictionary[int, float] = {} ## Level to what the card needed there when all was well, at full lines.


## fell: this is less than the first guess, from another evening, so it may be tried again.
func _init(level_: int, fell := false) -> void:
	level = level_
	_fell = fell


## Whatever was being judged is broken off: another window, another scene, a change.
func pause() -> void:
	_times.clear()
	_cards.clear()
	_sum = 0.0
	_slow = 0


## A frame of so many real seconds, with so many milliseconds of the graphics card, 0 when unknown. due: how long it should
## take. DOWN: draw less, level and squeeze say how much.
func frame(seconds: float, card: float, due: float) -> int:
	_times.append(seconds)
	_cards.append(card)
	_sum += seconds
	if _sum < LOOK or _times.size() < FEW:
		return STAY
	_times.sort()
	_cards.sort()
	var half := _times.size() >> 1
	var took := _times[half]
	var needed := _cards[half]
	_looks += 1
	_since += _sum
	_deaf = maxf(0.0, _deaf - _sum)
	_times.clear()
	_cards.clear()
	_sum = 0.0
	return _judge(took, needed, due)


func _judge(took: float, needed: float, due: float) -> int:
	var known := needed > 0.0
	var slow := took > SLOW * due
	if _before > 0.0:
		if slow and took > 0.9 * _before: # it did not help, so it was something else
			_deaf = STEADY
			_room = 1 << 20
		_before = 0.0
	if slow and _deaf <= 0.0 and (not known or needed > HEAVY * due * 1000.0):
		_room = 0
		may_rise = false
		_slow += 1
		if _slow >= _patience(known):
			return _down(took, known)
		return STAY
	_slow = maxi(0, _slow - 2)
	if known and squeeze >= 1.0 and not slow:
		_costs[level] = minf(needed, _costs.get(level, INF))
	if not slow: # a slow processor says nothing about the room there is
		_room = _room + 1 if (_fits(needed, due) if known else _fell) else 0
	if not known or _deaf > 0.0:
		_to = mini(level + 1, RISES.size()) if squeeze >= 1.0 else 0
	may_rise = (squeeze < 1.0 or level < RISES.size()) and _room >= _wait(known)
	return STAY


## Looks in a row, more or less, before something is done. Fewer lines are the last resort.
func _patience(known: bool) -> int:
	var n := 4 if _looks <= START else 8
	if level == 0:
		n = 12
	return n if known else n * 3


func _wait(known: bool) -> int:
	if not _fell:
		return 3 if _looks <= START * 2 else 20
	return (20 if known else 80) * _back


func _down(took: float, known: bool) -> int:
	if level == 0 and squeeze <= 0.55:
		_slow = 0
		return STAY
	if _rose and _since < LONG:
		_back = mini(_back * 2, 16)
		_costs.erase(level)
	_before = 0.0 if known else took
	if level > 0:
		level -= 1
	else:
		squeeze *= 0.8
	_fell = true
	_changed(false)
	return DOWN


## Is there room above? Back to what was fine before in one step, for the picture is seldom covered.
func _fits(needed: float, due: float) -> bool:
	_to = _proven(needed, due)
	if _to >= 0:
		return true
	if squeeze >= 1.0 and level >= RISES.size():
		return false
	_to = 0 if squeeze < 1.0 else level + 1
	# Part of the work is the same for any number of lines.
	return (needed / pow(squeeze, 1.5) if squeeze < 1.0 else needed * RISES[level]) < ROOM * due * 1000.0


## The finest level above this one that was seen to fit earlier this evening, or -1.
func _proven(needed: float, due: float) -> int:
	for l in range(RISES.size(), level - 1 if squeeze < 1.0 else level, -1):
		if _costs.get(l, INF) < ROOM * due * 1000.0 and needed <= _costs[l]:
			return l
	return -1


## The step up. Only while nobody sees the picture.
func rise() -> void:
	if not may_rise:
		return
	level = maxi(_to, level)
	squeeze = 1.0
	_changed(true)


func _changed(up: bool) -> void:
	pause()
	_room = 0
	may_rise = false
	_since = 0.0
	_rose = up
	_asked = false


## True once for a level that has held for long. A bad minute is not worth remembering, and neither are fewer lines.
func worth_keeping() -> bool:
	if _asked or _since < STEADY or squeeze < 1.0 or may_rise:
		return false
	_asked = true
	return true
