class_name Morning
extends Node3D
## The morning after the last night: the light comes, whoever hid climbs out, looks round, and goes. A place has its own,
## and tells what happens in _go(). It takes about twelve seconds, and goes on quietly behind the card at the end.

var view: PlaceView
var walker: HiderOnFoot
var time := 0.0
var long := 12.0 ## Until the card is laid down.

var _way := PackedVector3Array()
var _gone := 0.0 ## How far along the way.
var _foot := 0


func begin(view_: PlaceView, size: float) -> void:
	view = view_
	walker = HiderOnFoot.new()
	add_child(walker)
	walker.grow(size)
	walker.belong(view.place.id())
	for i in 9: # they look like somebody who has worked for nights
		walker.works(walker.global_position + Vector3.RIGHT, false)
	walker._doing = ""
	walker._then.clear()
	walker.visible = false


## Goes on by dt. True when it is told.
func go(dt: float) -> bool:
	var before := time
	time += dt
	_go(dt, before)
	return time >= long


## The place as it is afterwards, for whoever skips this or opens a game that is over.
func finish() -> void:
	time = maxf(time, long)


func _go(_dt: float, _before: float) -> void:
	pass


## True in the one frame in which the clock passes this moment.
func _now(at: float, before: float) -> bool:
	return before < at and time >= at


func _take_way(points: Array[Vector3]) -> void:
	_way = PackedVector3Array(points)
	_gone = 0.0


## The point on the way after so much of it.
func _on_way(gone: float) -> Vector3:
	for i in range(1, _way.size()):
		var part := _way[i - 1].distance_to(_way[i])
		if gone <= part:
			return _way[i - 1].lerp(_way[i], gone / maxf(part, 0.0001))
		gone -= part
	return _way[-1]


func _way_long() -> float:
	var sum := 0.0
	for i in range(1, _way.size()):
		sum += _way[i - 1].distance_to(_way[i])
	return sum


## One frame further. True at the end of the way. step: the sound of a foot, twice in every cycle.
func _walk(dt: float, speed: float, step: String, towards := Vector3.ZERO, loud := -12.0) -> bool:
	_gone = minf(_gone + dt * speed, _way_long())
	walker.go(dt, _on_way(_gone), towards)
	var foot := int(walker._step * 2.0)
	if foot != _foot and walker._gait > 0.3 and step != "":
		view.audio.play(step, loud)
	_foot = foot
	return _gone >= _way_long()


func _stand(dt: float, towards := Vector3.ZERO) -> void:
	walker.go(dt, walker.position, towards)
