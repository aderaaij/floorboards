class_name YardState
extends RefCounted
## The hider's yard while building: every place, and where the player is. Immutable like GameState: Duel.apply and
## Duel.walk return a new one, so undo is a stack of these. SECRET until the reveal.

var places: Dictionary[String, GameState] = {}
var here: String = "" ## The place the player is in, or beside.
var minutes_left: float = 0.0
var minutes_total: float = 0.0
## Everything done, in order: [job, x, y, z], or [Duel.WALK_JOB, index in Duel.PLACES, 0, 0].
var jobs: Array[PackedInt32Array] = []

## The place here before the last run of free moves, and after each of them. Moves that lead nowhere new are struck from jobs.
var trail: Array[GameState] = []


## The place the player is in.
func place() -> GameState:
	return places[here]


func copy() -> YardState:
	var y := YardState.new()
	y.places = places.duplicate()
	y.here = here
	y.minutes_left = minutes_left
	y.minutes_total = minutes_total
	y.jobs = jobs.duplicate()
	y.trail = trail.duplicate()
	return y
