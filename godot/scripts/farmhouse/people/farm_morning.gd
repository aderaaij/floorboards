class_name FarmMorning
extends RefCounted
## The morning after. The board is up, and they come out: the first one with a hand from the farmer, the old one with a hand from the
## first, and the child is lifted. Then through the door and away. Where everybody is depends on the time alone, so that it is always
## the same, however fast the computer is.

const OPEN := 4.6 ## The board is out of the way.
const OUT := 14.4 ## All three stand in the kitchen, and nobody says anything.
const GONE := 19.4 ## The last one is through the door.
const LOW := -1.18
const LANE := -1.15
const EXIT := -0.95 ## Along the hole, where they climb.
const LAST: Array[float] = [4.7, 7.8, 11.0] ## Under the hole.
const CLIMB: Array[Vector2] = [Vector2(5.4, 7.2), Vector2(8.6, 11.0), Vector2(11.6, 13.2)]

var hole := 6 ## The left edge of the board.
var _ways: Array[Array] = [] ## For each: [time, where], one after the other.


func begin(places: Array, board: int) -> void:
	hole = board
	_ways.clear()
	var x := hole + 0.5
	var out := Vector3(maxf(hole - 0.6, 1.2), 0, EXIT)
	var hers := Vector3(maxf(out.x - 0.95, 1.3), 0, EXIT) # beside each other, so that nobody stands before the child
	var room_for := Vector3(maxf(out.x - 1.9, 0.6), 0, EXIT - 0.1)
	for i in 3:
		var from := Vector3(places[i] + 1.0, LOW, -1.2)
		var under := Vector3(x, LOW, EXIT)
		var long := clampf(from.distance_to(under) / 1.3, 0.8, LAST[i] - 3.3)
		var way: Array = [[LAST[i] - long, from], [LAST[i], under], [CLIMB[i].x, under], [CLIMB[i].y, out]]
		match i:
			0: # back a little, and then further, with her hand in his
				way.append_array([[7.9, out + Vector3(-0.55, 0, 0.1)], [CLIMB[1].x + 0.5, out + Vector3(-0.55, 0, 0.1)], [CLIMB[1].y, out + Vector3(-1.15, 0, 0.1)], [CLIMB[2].x, room_for], [OUT, room_for]])
			1:
				way.append_array([[12.0, hers], [OUT + 0.3, hers]])
			2:
				way.append_array([[OUT + 0.4, out]])
		var gone := GONE - 0.7 * (2 - i) if i != 1 else GONE - 0.35
		var last: Vector3 = way[-1][1]
		var points: Array[Vector3] = [last, Vector3(minf(last.x - 0.2, 2.3), 0, LANE - 0.15), Vector3(1.05 if i != 2 else 1.2, 0, -3.3), Vector3(1.05 if i != 2 else 1.2, 0, -6.2)]
		var whole := 0.0
		for n in 3:
			whole += points[n].distance_to(points[n + 1])
		var t: float = way[-1][0]
		var each := (gone - t) / whole
		for n in 3:
			t += points[n].distance_to(points[n + 1]) * each
			way.append([t, points[n + 1]])
		_ways.append(way)


func at(i: int, t: float) -> Vector3:
	var way := _ways[i]
	if t <= way[0][0]:
		return way[0][1]
	for n in way.size() - 1:
		if t < way[n + 1][0]:
			var k := inverse_lerp(way[n][0], way[n + 1][0], t)
			var from: Vector3 = way[n][1]
			var to: Vector3 = way[n + 1][1]
			if t >= CLIMB[i].x and t < CLIMB[i].y: # up first, and then over the edge
				return Vector3(lerpf(from.x, to.x, smoothstep(0.3, 1.0, k)), lerpf(from.y, to.y, smoothstep(0.12, 0.78, k)), to.z)
			return from.lerp(to, k)
	return way[-1][1]


func how(i: int, t: float) -> StringName:
	if t < _ways[i][0][0]:
		return &"lies"
	if t < LAST[i]:
		return &"crawls"
	return &"climbs" if t >= CLIMB[i].x and t < CLIMB[i].y else &"stands"


## How far the climb is.
func up(i: int, t: float) -> float:
	return clampf(inverse_lerp(CLIMB[i].x, CLIMB[i].y, t), 0.0, 1.0)


## Which way they face: where they go, or whom they wait for.
func yaw(i: int, t: float) -> float:
	var way := at(i, t + 0.12) - at(i, t - 0.02)
	way.y = 0.0
	if t >= CLIMB[i].x - 0.5 and t < CLIMB[i].y:
		return -1.25
	if t > CLIMB[i].y and t < OUT + 0.3:
		return 1.2 if i == 0 else [0.0, 1.0, -0.6][i]
	return atan2(way.x, way.z) if way.length() > 0.02 else -1.0


func gone(i: int, t: float) -> bool:
	return at(i, t).z < -5.75
