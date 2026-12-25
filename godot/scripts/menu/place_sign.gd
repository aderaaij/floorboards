class_name PlaceSign
extends Control
## A board on a post before a place: what it is, and a mark for each night.

signal picked(id: String, night: int) ## Night 0: go on where it was left.
signal pointed(id: String)

const WIDE := 264.0

var place: Dictionary
var word: WordButton
var marks: Array[NightMark] = []
var _line: Label
var _down := false


## place_: {id, title, nights, night, done, begun, here}, and for each night titles, open, kept, survived and buttons.
func _init(place_: Dictionary) -> void:
	place = place_
	size = Vector2(WIDE, 140) if not Touch.compact else Vector2(164, 58)
	mouse_filter = MOUSE_FILTER_PASS


func _ready() -> void:
	if Touch.on:
		_for_fingers()
		return
	word = WordButton.new(place.title, 31)
	add_child(word)
	word.position = Vector2(20, 2)
	word.pressed.connect(func() -> void: picked.emit(place.id, 0))
	_watch(word, words())
	for i in int(place.nights):
		var n := i + 1
		var m := NightMark.new(n, place.titles[i], place.open[i], place.survived[i], place.begun and not place.done and n == int(place.night), place.buttons[i])
		add_child(m)
		m.position = Vector2(10 + i * 45, 77)
		m.pressed.connect(func() -> void: picked.emit(place.id, n))
		_watch(m, _night_words(i) if place.open[i] else "Still to come")
		marks.append(m)
	_line = Label.new()
	_line.theme_type_variation = "Quiet"
	_line.add_theme_font_size_override("font_size", 16)
	_line.position = Vector2(21, 43)
	_line.mouse_filter = MOUSE_FILTER_IGNORE
	_line.text = words()
	add_child(_line)


## There the whole sign is one button, and the nights are on a board of their own. See NightBoard.
func _for_fingers() -> void:
	word = WordButton.new(place.title, 31 if not Touch.compact else 21)
	word.position = Vector2(20, 2) if not Touch.compact else Vector2(12, -7)
	add_child(word)
	word.mouse_filter = MOUSE_FILTER_IGNORE # a button takes the touch, and the sign the mouse made out of it: that would be twice
	mouse_filter = MOUSE_FILTER_STOP
	_line = Label.new()
	_line.theme_type_variation = "Quiet"
	_line.add_theme_font_size_override("font_size", 16 if not Touch.compact else 14)
	_line.position = Vector2(21, 43) if not Touch.compact else Vector2(13, 31)
	_line.mouse_filter = MOUSE_FILTER_IGNORE
	_line.text = words()
	add_child(_line)
	for i in int(place.nights) if not Touch.compact else 0:
		var m := NightMark.new(i + 1, place.titles[i], place.open[i], place.survived[i], place.begun and not place.done and i + 1 == int(place.night), place.buttons[i])
		m.mouse_filter = MOUSE_FILTER_IGNORE # only looked at
		m.focus_mode = FOCUS_NONE
		add_child(m)
		m.position = Vector2(10 + i * 45, 77)
		marks.append(m)
	word.focus_mode = FOCUS_NONE


func _gui_input(e: InputEvent) -> void:
	if Touch.on and e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var was := _down
		_down = e.is_pressed() # a finger that came down on what was here before is not for this sign
		if was and not _down and Rect2(Vector2.ZERO, size).grow(12.0).has_point((e as InputEventMouseButton).position):
			picked.emit(place.id, 0)


func words() -> String:
	return told(place)


static func told(place: Dictionary) -> String:
	if place.has("line"): # a place of another kind says it itself
		return place.line
	if place.done:
		return "Survived all %d nights" % place.nights
	return "Night %d of %d" % [place.night, place.nights] if place.begun else "%d nights, not begun" % place.nights


## The name of a night, and whether the hideout of then is still there. Too long for the board, the name goes.
func _night_words(i: int) -> String:
	var title: String = place.titles[i]
	if place.kept[i] or i == 0:
		return title
	var both := title + ", from scratch"
	return both if GameTheme.TEXT.get_string_size(both, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x < WIDE - 36.0 else "From scratch"


func _watch(c: Control, text: String) -> void:
	for s: Signal in [c.mouse_entered, c.focus_entered]:
		s.connect(func() -> void:
			_line.text = text
			pointed.emit(place.id))
	for s: Signal in [c.mouse_exited, c.focus_exited]:
		s.connect(func() -> void: _line.text = words())


func _draw() -> void:
	var s := absi(str(place.id).hash()) % 11
	if Touch.compact:
		PlankBoard.plank(self, Rect2(Vector2.ZERO, size), s)
		return
	for i in 2:
		PlankBoard.plank(self, Rect2(0 if i == 0 else 5, i * 69, WIDE - (0 if i == 0 else 9), 67), s + i)
