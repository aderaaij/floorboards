class_name JournalScreen
extends Control
## The notebook, open on the table: two pages at a time, two nights on each, opened at the newest.

signal closed

const SHOWN := 4

var shown := SHOWN if not Touch.compact else 2 ## One night on each page there.

var _at := 0 ## The first of the nights shown.
var _table: JournalTable
var _row: HBoxContainer
var _older: Button
var _newer: Button
var _back: Button
var _where: Label


func _init() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_table = JournalTable.new()
	add_child(_table)
	_table.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22 if not Touch.compact else 4)
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 5)
	box.add_child(_row)
	_row.sort_children.connect(_lay_table)
	add_child(_table.hand)
	_table.hand.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_lay_table)
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override("separation", 34)
	box.add_child(keys)
	_older = _key(keys, "Earlier", func() -> void: turn(-shown))
	_where = Label.new()
	_where.theme_type_variation = "Quiet"
	keys.add_child(_where)
	_newer = _key(keys, "Later", func() -> void: turn(shown))
	_back = _key(keys, "Close the journal", close)


func _key(parent: Node, text: String, done: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "PlainButton"
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(done)
	parent.add_child(b)
	return b


func open() -> void:
	visible = true
	var n := Journal.entries().size()
	_table.buttons = Journal.all_buttons()
	@warning_ignore("integer_division")
	_at = maxi(0, (n - 1) / shown * shown)
	_show()
	_back.grab_focus(true)


func close() -> void:
	visible = false
	closed.emit()


func turn(by: int) -> void:
	var to := _at + by
	if to >= 0 and to < Journal.entries().size():
		_at = to
		_show()


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed():
		var k := (e as InputEventKey).keycode
		if k == KEY_LEFT or k == KEY_RIGHT:
			turn(-shown if k == KEY_LEFT else shown)
			get_viewport().set_input_as_handled()


## The table follows the pages.
func _lay_table() -> void:
	if _row.get_child_count() == 2:
		var a := _row.get_child(0) as Control
		_table.lay(get_global_transform().affine_inverse() * a.get_global_rect().merge((_row.get_child(1) as Control).get_global_rect()))


func _show() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	var pages := Journal.entries()
	var wide := clampf(size.x * 0.4, 380.0, 520.0)
	var tall := clampf(size.y * 0.68, 470.0, 620.0)
	if Touch.compact:
		wide = (size.x - Touch.inset(10.0).x - Touch.inset(10.0).z) * 0.5 - 6.0
		tall = size.y - Touch.finger() - 30.0 - Touch.margins.w
	@warning_ignore("integer_division")
	var each := shown / 2
	for k in 2:
		var sheet := PaperSheet.new(Vector4(34, 34 if not Touch.compact else 18, 30, 26 if not Touch.compact else 14), PaperSheet.PLAIN)
		sheet.custom_minimum_size = Vector2(wide, tall)
		_row.add_child(sheet)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 14)
		sheet.add_child(box)
		if pages.is_empty() and k == 0:
			_write(box, "Nothing yet. First a night has to go well.", wide)
		for n in each:
			if _at + k * each + n < pages.size():
				_night(box, pages[_at + k * each + n], wide, n > 0)
	_older.disabled = _at <= 0
	_newer.disabled = _at + shown >= pages.size()
	for c: Control in [_older, _newer, _where]:
		c.visible = pages.size() > shown
	_where.text = "%d to %d of %d" % [_at + 1, mini(_at + shown, pages.size()), pages.size()]


func _night(box: Control, p: Dictionary, wide: float, below: bool) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.custom_minimum_size.y = 26 + (34 if below else 0)
	box.add_child(head)
	var where := Label.new()
	var place := Place.by_id(p.get("place", ""))
	where.text = "%s, night %d" % [place.title() if place else FarmTalk.all().title if p.get("place") == FarmTalk.PLACE else "Somewhere else", p.get("night", 1)]
	where.add_theme_color_override("font_color", PaperSheet.FAINT)
	where.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	where.size_flags_horizontal = SIZE_EXPAND_FILL
	where.size_flags_vertical = SIZE_SHRINK_END
	head.add_child(where)
	var had: Dictionary = p.get("medals", {})
	for m: Array in [[CoatButton.MORNING, true], [CoatButton.MINUTES, had.get("quick", false)], [CoatButton.DARE, had.get("dare", false)]]:
		if m[1]:
			var b := CoatButton.new(m[0], 24.0)
			b.earned = true
			b.size_flags_vertical = SIZE_SHRINK_END
			head.add_child(b)
	_write(box, str(p.get("text", "")), wide)


func _write(box: Control, text: String, wide: float) -> void:
	var w := Writing.new()
	w.tall = 19.0 if not Touch.compact else 17.0
	w.thick = 1.6
	w.wide = wide - 70.0
	w.ruled = true
	w.text = text
	box.add_child(w)
