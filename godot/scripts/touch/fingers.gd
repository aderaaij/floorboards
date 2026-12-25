class_name Fingers
extends RefCounted
## What the fingers on the picture mean. One finger chooses a tile and does the job when it is lifted. Two move the picture:
## together they slide it, apart they bring it closer, round each other they turn it. It knows no nodes, so tests can play it.
##
## A second finger takes back what the first was about to do. After two fingers nothing happens until all are gone: the
## last one to leave never does a job.

enum { NOTHING, AIM, DO, LET_GO, VIEW }

const QUICK := 0.22 ## Seconds. A shorter touch is a tap, for which nothing needs to be shown first.
const ROLLS := 0.09 ## While a finger is lifted its tip rolls: what it did in these last seconds does not count,
const ROLL := 11.0 ## unless it went further than this many points.
const TURNS := 0.12 ## Radians that two fingers go round each other before it is meant.

var at := Vector2.ZERO ## Where the first finger points, or pointed.
var slide := Vector2.ZERO ## What two fingers did since the last time, in units.
var pinch := 1.0 ## Above 1: apart.
var twist := 0.0 ## Radians.
var middle := Vector2.ZERO ## Between the two.

var _down: Dictionary[int, Vector2] = {}
var _since := 0.0
var _trail: Array[Array] = [] ## [time, place] of the first finger, the newest last.
var _state := NOTHING ## AIM, VIEW, or LET_GO while the rest of the fingers leave.
var _turned := 0.0


func press(finger: int, where: Vector2, now: float) -> int:
	_down[finger] = where
	if _down.size() == 1:
		_state = AIM
		_since = now
		at = where
		_trail = [[now, where]]
		return AIM
	if _down.size() == 2:
		var was := _state
		_state = VIEW
		_turned = 0.0
		return LET_GO if was == AIM else NOTHING
	return NOTHING


func move(finger: int, where: Vector2, now: float) -> int:
	if not _down.has(finger):
		return NOTHING
	if _state == VIEW:
		return _view(finger, where)
	_down[finger] = where
	if _state != AIM:
		return NOTHING
	at = where
	_trail.append([now, where])
	while _trail.size() > 2 and now - float(_trail[1][0]) > ROLLS:
		_trail.pop_front()
	return AIM


func lift(finger: int, where: Vector2, now: float) -> int:
	if not _down.has(finger):
		return NOTHING
	_down.erase(finger)
	var was := _state
	_state = NOTHING if _down.is_empty() else LET_GO
	if was != AIM:
		return NOTHING
	at = _steady(where, now)
	return DO


## The system took the fingers away, or something was laid over the picture.
func cancel() -> int:
	var was := _state
	_down.clear()
	_state = NOTHING
	return LET_GO if was == AIM else NOTHING


func aiming() -> bool:
	return _state == AIM


func count() -> int:
	return _down.size()


## How long the first finger has been there.
func held(now: float) -> float:
	return now - _since if _state == AIM else 0.0


func _steady(where: Vector2, now: float) -> Vector2:
	var before := where
	for t in _trail:
		if now - float(t[0]) >= ROLLS:
			before = t[1]
	return before if before.distance_to(where) * Touch.point <= ROLL else where


## The first two fingers count, whichever of them moves.
func _view(finger: int, where: Vector2) -> int:
	var two := _down.keys().slice(0, 2)
	var a := _down[two[0]]
	var b := _down[two[1]]
	_down[finger] = where
	if not finger in two:
		return NOTHING
	var c := _down[two[0]]
	var d := _down[two[1]]
	middle = (c + d) * 0.5
	slide = middle - (a + b) * 0.5
	pinch = clampf(c.distance_to(d) / maxf(1.0, a.distance_to(b)), 0.5, 2.0)
	var by := (b - a).angle_to(d - c)
	_turned += by
	twist = by if absf(_turned) > TURNS else 0.0
	return VIEW
