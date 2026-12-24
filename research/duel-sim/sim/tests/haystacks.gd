extends "res://tests/test_case.gd"
## The hideouts in the haystack that the other tests are about, each built through apply.

const PULL := Place.Job.PULL
const STUFF := Place.Job.STUFF
const BOARD := Place.Job.BOARD
const COMB := Place.Job.COMB

var hay: HaystackPlace = HaystackPlace.new()
var whole: HaystackState = hay.new_game()

# Night 1
var straight_down: HaystackState = fit(whole, tunnel(line(8, 1, 8, 4)))
var foot_bend: HaystackState = fit(whole, tunnel(line(1, 9, 5, 9) + line(5, 8, 5, 7)))
var combed_side: HaystackState = fit(whole, tunnel(line(3, 4, 8, 4)) + [[COMB, 3, 4]])
# Night 2
var further_down: HaystackState = fit(outlive(straight_down), onward([8, 3], [8, 4], line(9, 4, 9, 7)))
var beside_foot: HaystackState = fit(outlive(foot_bend), onward([5, 7], [5, 8], [[6, 8]]))
var low: HaystackState = fit(hay.fresh_night(2), tunnel(line(1, 8, 6, 8)) + [[COMB, 1, 8]])
var deep_bend: HaystackState = fit(hay.fresh_night(2), tunnel(line(5, 2, 7, 2) + line(7, 3, 7, 7)))
var decoys: HaystackState = fit(hay.fresh_night(2), [[PULL, 1, 9], [STUFF, 2, 4]] + tunnel(line(10, 1, 10, 5) + [[9, 5]])
	+ [[STUFF, 3, 3], [STUFF, 4, 2]])
# Night 3
var boarded: HaystackState = fit(outlive(low), onward([5, 8], [6, 8], [[7, 8], [8, 8]], 1))
var middle: HaystackState = fit(outlive(deep_bend), onward([7, 6], [7, 7], line(7, 8, 9, 8)))
var more_decoys: HaystackState = fit(hay.fresh_night(3), [[PULL, 6, 1], [STUFF, 2, 4], [PULL, 7, 1], [STUFF, 3, 3]]
	+ tunnel(line(8, 1, 8, 6)) + [[STUFF, 4, 2]])
var low_right: HaystackState = fit(hay.fresh_night(3), tunnel(line(15, 8, 10, 8)) + [[COMB, 15, 8]]
	+ onward([11, 8], [10, 8], [[9, 8], [8, 8]], 1))
# Night 4, before the cart and after it
var bend_right: HaystackState = fit(hay.fresh_night(4), tunnel(line(13, 4, 10, 4) + line(10, 5, 10, 8)))
var stay_put: HaystackState = fit(gap(bend_right), [[STUFF, 5, 9], [STUFF, 11, 1], [PULL, 14, 5]])
var move_on: HaystackState = fit(gap(bend_right), onward([10, 8], [10, 7], [[11, 7], [12, 7]]) + [[STUFF, 5, 9]])
var from_low_right: HaystackState = fit(gap(hay.next_night(low_right)), onward([9, 8], [8, 8], line(8, 7, 10, 7), 1)
	+ [[STUFF, 5, 9], [STUFF, 11, 1], [STUFF, 12, 2]])
var no_change: HaystackState = fit(hay.fresh_night(4), [[PULL, 15, 9], [STUFF, 15, 5]] + tunnel(line(12, 3, 12, 7) + [[11, 7], [10, 7]])
	+ [[STUFF, 14, 4]])


## Jobs as [job, x, y]. Null, and a failed test, as soon as one is refused.
func fit(s: HaystackState, jobs: Array) -> HaystackState:
	for j: Array in jobs:
		if s == null:
			return null
		var at := Vector3i(j[1], j[2], 0)
		var c := hay.check(s, j[0], at)
		if not ok(c.ok, "%s at %s on night %d: %s" % [Place.Job.find_key(j[0]), at, s.night, c.reason]):
			return null
		s = hay.apply(s, j[0], at)
	return s


## Tiles in a straight line, both ends included, as [x, y].
func line(x: int, y: int, to_x: int, to_y: int) -> Array:
	var out := [[x, y]]
	while x != to_x or y != to_y:
		x += signi(to_x - x)
		y += signi(to_y - y)
		out.append([x, y])
	return out


## A way in along these tiles, closed again behind the player, who ends in the last two.
func tunnel(tiles: Array) -> Array:
	var out := []
	for k in tiles.size():
		if k >= 2:
			out.append([STUFF, tiles[k - 2][0], tiles[k - 2][1]])
		out.append([PULL, tiles[k][0], tiles[k][1]])
	out.append([MOVE, tiles[-1][0], tiles[-1][1]])
	return out


## Further on from where the player is, whose far tile comes first, closed behind them. With this many boards at the end.
func onward(far: Array, near: Array, tiles: Array, boards: int = 0) -> Array:
	var chain := [far, near] + tiles
	var out := []
	for k in tiles.size():
		out.append([PULL, tiles[k][0], tiles[k][1]])
		if not (chain[k][1] < chain[k + 1][1] and chain[k + 1][1] < tiles[k][1]): # Digging down while sitting, they sink along.
			out.append([MOVE, tiles[k][0], tiles[k][1]])
		out.append([BOARD if k >= tiles.size() - boards else STUFF, chain[k][0], chain[k][1]])
	return out


## The next night, but only if tonight was survived.
func outlive(s: HaystackState) -> HaystackState:
	var r := hay.run_search(s)
	if not ok(not r.found, "haystack night %d should be survived: %s" % [s.night, r.title]):
		return null
	return hay.next_night(s)


## The gap, but only if the first patrol was survived.
func gap(s: HaystackState) -> HaystackState:
	var r := hay.run_search(s)
	if not ok(not r.found, "the first patrol should be survived: %s" % r.title):
		return null
	return hay.next_visit(s)


## With all the time in the world.
func rich(s: HaystackState) -> HaystackState:
	var t: HaystackState = s.copy()
	t.minutes_left = 9999.0
	t.minutes_total = 9999.0
	return t
