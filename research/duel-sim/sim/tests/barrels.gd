extends "res://tests/test_case.gd"
## The barrel hideouts the other tests are about, each built through apply and carried over from the night before.

const WALL := Place.Job.WALL
const BAIL := Place.Job.BAIL
const HOSE := Place.Job.HOSE

var barrel: BarrelPlace = BarrelPlace.new()
var full: BarrelState = barrel.new_game()

# Night 1
var corner: BarrelState = fit(full, [[WALL, 0, 8], [WALL, 1, 8], [WALL, 2, 9], [WALL, 2, 10], [WALL, 1, 11], [BAIL, 0, 10], [MOVE, 0, 10]])
var tap_corner: BarrelState = fit(full, [[WALL, 7, 8], [WALL, 8, 8], [WALL, 6, 9], [WALL, 6, 10], [WALL, 7, 11], [BAIL, 7, 10], [MOVE, 7, 10]])
var false_floor: BarrelState = fit(full, [[WALL, 3, 9], [WALL, 4, 9], [WALL, 2, 10], [WALL, 5, 10], [WALL, 2, 11], [WALL, 5, 11],
	[BAIL, 3, 10], [MOVE, 3, 11]])
var under_lid: BarrelState = fit(full, [[WALL, 1, 0], [WALL, 2, 1], [WALL, 2, 2], [WALL, 0, 3], [WALL, 1, 3], [BAIL, 0, 2], [MOVE, 0, 2],
	[WALL, 8, 9]])
# Night 2
var air_hose: BarrelState = fit(outlive(corner), hose_down(1, 0, 9))
var wider: BarrelState = fit(outlive(corner), [[WALL, 3, 10], [WALL, 3, 11], [BAIL, 2, 11], [REMOVE, 1, 11], [REMOVE, 2, 10]])
var tap_hose: BarrelState = fit(outlive(tap_corner), [[HOSE, 8, 10], [HOSE, 7, 10], [HOSE, 6, 10], [HOSE, 5, 10],
	[WALL, 8, 7], [WALL, 7, 7], [WALL, 6, 8], [REMOVE, 7, 8], [REMOVE, 8, 8], [WALL, 6, 11], [REMOVE, 7, 11]])
# Night 3
var tall: BarrelState = fit(outlive(air_hose), [[REMOVE, 1, 5], [WALL, 0, 6], [WALL, 1, 7], [WALL, 2, 8], [WALL, 3, 11],
	[BAIL, 0, 7], [REMOVE, 0, 8], [REMOVE, 1, 8], [REMOVE, 1, 11], [BAIL, 1, 11]])
var two_rooms: BarrelState = fit(outlive(air_hose), [[REMOVE, 1, 5], [WALL, 0, 7], [REMOVE, 0, 8], [WALL, 2, 11], [REMOVE, 1, 11],
	[WALL, 8, 8], [WALL, 7, 9], [WALL, 6, 10], [WALL, 6, 11], [BAIL, 7, 11],
	[HOSE, 1, 11], [HOSE, 2, 11], [HOSE, 3, 11], [HOSE, 4, 11], [HOSE, 5, 11], [HOSE, 6, 11], [HOSE, 7, 11],
	[HOSE, 8, 10], [HOSE, 8, 9], [HOSE, 8, 8], [HOSE, 8, 7]])
var tall_at_tap: BarrelState = fit(outlive(tap_hose), [[WALL, 8, 6], [REMOVE, 8, 7], [WALL, 5, 11], [REMOVE, 6, 11]])


## Jobs as [job, x, y]. Null, and a failed test, as soon as one is refused.
func fit(s: BarrelState, jobs: Array) -> BarrelState:
	for j: Array in jobs:
		if s == null:
			return null
		var at := Vector3i(j[1], j[2], 0)
		var c := barrel.check(s, j[0], at)
		if not ok(c.ok, "%s at %s on night %d: %s" % [Place.Job.find_key(j[0]), at, s.night, c.reason]):
			return null
		s = barrel.apply(s, j[0], at)
	return s


## A hose from under the lid down one column.
func hose_down(x: int, from: int, to: int) -> Array:
	var out := []
	for y in range(from, to + 1):
		out.append([HOSE, x, y])
	return out


## The next night, but only if tonight was survived.
func outlive(s: BarrelState) -> BarrelState:
	var r := barrel.run_search(s)
	if not ok(not r.found, "barrel night %d should be survived: %s" % [s.night, r.title]):
		return null
	return barrel.next_night(s)


func on_barrel_night(s: BarrelState, night: int) -> BarrelState:
	return on_night(s, night) as BarrelState


## With all the time in the world.
func rich(s: BarrelState) -> BarrelState:
	var t: BarrelState = s.copy()
	t.minutes_left = 9999.0
	t.minutes_total = 9999.0
	return t
