class_name Writing
extends Control
## A text in the hider's hand. It can write itself: set `write` to true and it takes a few seconds.

signal written

var ink := Color("2b3038")
var tall := 17.0
var thick := 1.5
var wide := 420.0
var ruled := false ## Faint lines to write on.
var text := "":
	set(v):
		text = v
		accessibility_name = v
		var page := Hand.lay(v, tall, wide)
		_strokes = page.strokes
		_total = 0
		for s in _strokes:
			_total += s.size()
		custom_minimum_size = page.size
		_done = _total
		queue_redraw()

var _strokes: Array[PackedVector2Array] = []
var _total := 0
var _done := 0.0 ## Points written so far.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func write() -> void:
	_done = 0.0
	queue_redraw()


## All of it at once.
func finish() -> void:
	if _done < _total:
		_done = _total
		queue_redraw()
		written.emit()


func writing() -> bool:
	return _done < _total


func _process(dt: float) -> void:
	if _done < _total and is_visible_in_tree():
		_done += dt * maxf(260.0, _total / 5.0)
		queue_redraw()
		if _done >= _total:
			written.emit()


func _draw() -> void:
	if ruled:
		var y := tall * 1.16
		while y < size.y + tall:
			draw_line(Vector2(-10, y), Vector2(wide + 10, y), Color(0.36, 0.48, 0.58, 0.25), 1.0)
			y += tall * 1.75
	var left := int(_done)
	for s in _strokes:
		if left <= 0:
			break
		var line := s if left >= s.size() else s.slice(0, left)
		left -= s.size()
		if line.size() > 1:
			draw_polyline(line, ink, thick, true)
