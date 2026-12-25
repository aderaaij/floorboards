class_name NightBoard
extends Control
## The nights of one place, each on a line with its name, for fingers: a sign in the village is too small for five marks, and
## nothing hovers there to say what they are called.

signal picked(id: String, night: int) ## Night 0: go on where it was left.
signal closed

var place: Dictionary
var rows: Array[WordButton] = []
var _board: PlankBoard
var _box: VBoxContainer


func _init() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.043, 0.063, 0.098, 0.5)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_board = PlankBoard.new()
	add_child(_board)
	_board.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 2)
	_board.add_child(_box)


## place_: as PlaceSign has it.
func open(place_: Dictionary) -> void:
	place = place_
	var low := Touch.compact
	_board.offset_right = minf(size.x, (660.0 if low else 560.0) + Touch.margins.x)
	_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box.offset_left = Touch.inset(24.0).x + 14.0
	_box.offset_right = -48.0
	rows.clear()
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	_box.add_child(head)
	var title := Label.new()
	title.theme_type_variation = "Sign"
	title.text = place.title
	title.add_theme_font_size_override("font_size", 36 if low else 50)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	var back := WordButton.new("Back", 24)
	back.size_flags_vertical = SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	head.add_child(back)
	var grid := GridContainer.new()
	grid.columns = 2 if low else 1
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 4)
	_box.add_child(grid)
	var last: bool = place.done or not place.begun
	_row(grid, "Begin" if not place.begun and not place.done else "Go on" if not last else "See how it ended", PlaceSign.told(place), 0, true, [])
	for i in int(place.nights):
		var state := "Still to come"
		if place.open[i]:
			state = "Here you are" if place.begun and not place.done and i + 1 == int(place.night) else "" if place.kept[i] or i == 0 else "From scratch"
			if place.survived[i]:
				state = "Survived" + (", from scratch" if state == "From scratch" else "")
		_row(grid, "%d  %s" % [i + 1, place.titles[i]] if place.open[i] else "%d" % (i + 1), state, i + 1, place.open[i], place.buttons[i])
	visible = true


func _row(grid: Control, text: String, state: String, night: int, may: bool, buttons: Array) -> void:
	var b := WordButton.new(text, 23)
	b.small = state
	b.disabled = not may
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(270 if Touch.compact else 420, maxf(58.0, Touch.finger()))
	b.pressed.connect(func() -> void:
		visible = false
		picked.emit(place.id, night))
	b.draw.connect(func() -> void:
		for i in buttons.size():
			CoatButton.draw_on(b, Vector2(b.size.x - 12.0 - i * 17.0, 20), 7.5, buttons[i], true))
	grid.add_child(b)
	rows.append(b)


func close() -> void:
	visible = false
	closed.emit()
