class_name SettingsPanel
extends Control
## Everything that can be set, written on boards. The same for the title, the pause and the duel: add it on top of whatever
## is there, call open(), and wait for closed. It hides itself. What is changed counts at once and is kept.

signal closed

const WIDE := 560.0

var done: WordButton
var licences: WordButton ## Only with touch: elsewhere they lie beside the game.
var sound: TickRow
var sliders: Dictionary[String, ChalkSlider] = {}
var ticks: Dictionary[String, TickRow] = {}
var qualities: Dictionary[String, RingChoice] = {}

var _board: PlankBoard
var _shade: ColorRect
var _box: BoxContainer
var _in := 0.0
var _rest: Timer ## Runs after a slider moved. The file is written once the hand is still.


func _init() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	_rest = Timer.new()
	_rest.one_shot = true
	_rest.wait_time = 0.6
	_rest.timeout.connect(Settings.write)
	add_child(_rest)
	tree_exiting.connect(Settings.write)
	if theme == null:
		theme = GameTheme.build()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade = ColorRect.new()
	_shade.color = Color(0.043, 0.063, 0.098, 0.45)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_board = PlankBoard.new()
	add_child(_board)
	_board.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	_board.offset_right = _wide()
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_board.add_child(_box)
	_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box.offset_left = 56 if not Touch.on else Touch.inset(30.0).x + 14
	_box.offset_right = -64
	_box.add_theme_constant_override("separation", 5)
	var title := Label.new()
	title.theme_type_variation = "Sign"
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 58)
	_box.add_child(title)
	_tick("sound", "Sound", "")
	for s: Array in [["music", "Music"], ["effects", "Effects"], ["ambience", "Night sounds"]]:
		_slider(s[0], s[1])
	_quality()
	if not Touch.on:
		_tick("fullscreen", "Fullscreen", "")
	_tick("pressure", "Pressure", "The clock also runs while you think: a minute every four seconds")
	_tick("calm", "Calm", "No shaking, no flashes, no sudden camera moves")
	_tick("hints", "Hints", "Offers help when a night keeps going wrong")
	sound = ticks.sound
	done = WordButton.new("Done", 30)
	done.tooltip_text = "Escape"
	done.pressed.connect(close)
	_box.add_child(done)
	if Touch.on:
		var sheet := LicencesSheet.new()
		add_child(sheet)
		licences = WordButton.new("Licences", 20)
		licences.pressed.connect(sheet.open)
		_box.add_child(licences)
		_box.move_child(licences, done.get_index())
	if Touch.compact:
		_two_columns(title)
	if not Touch.on:
		_chain()
	resized.connect(_fit)
	Touch.bus.changed.connect(_fit)
	_fit()
	Settings.bus.changed.connect(_on_changed)


func _wide() -> float:
	return WIDE + Touch.margins.x if not Touch.compact else size.x


## A phone is low and wide: the sound on the left, the rest on the right.
func _two_columns(title: Label) -> void:
	title.add_theme_font_size_override("font_size", 36)
	var head := HBoxContainer.new()
	_box.add_child(head)
	_box.move_child(head, 0)
	title.reparent(head, false)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	done.reparent(head, false)
	done.size_flags_vertical = SIZE_SHRINK_CENTER
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 30)
	_box.add_child(both)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for side: VBoxContainer in [left, right]:
		side.size_flags_horizontal = SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", 4)
		both.add_child(side)
	for c in _box.get_children():
		if c != head and c != both:
			c.reparent(right if c in [ticks.pressure, ticks.calm, ticks.hints, licences] else left, false)
	ticks.pressure.hint = "The clock runs while you think"
	ticks.calm.hint = "No shaking or sudden moves"
	ticks.hints.hint = "Help when a night goes wrong"
	_box.offset_right = -Touch.inset(30.0).z - 14


## Up and down go through the rows in order, whatever stands where in them.
func _chain() -> void:
	var rows: Array[Control] = [ticks.sound, sliders.music, sliders.effects, sliders.ambience, qualities.auto, ticks.fullscreen, ticks.pressure, ticks.calm, ticks.hints, done]
	for i in rows.size():
		rows[i].focus_neighbor_top = rows[i].get_path_to(rows[posmod(i - 1, rows.size())])
		rows[i].focus_neighbor_bottom = rows[i].get_path_to(rows[(i + 1) % rows.size()])
	var four: Array = qualities.values()
	for i in four.size():
		four[i].focus_neighbor_left = four[i].get_path_to(four[posmod(i - 1, four.size())])
		four[i].focus_neighbor_right = four[i].get_path_to(four[(i + 1) % four.size()])
	for b: Control in four:
		b.focus_neighbor_top = b.get_path_to(sliders.ambience)
		b.focus_neighbor_bottom = b.get_path_to(ticks.fullscreen)


## In a low window the rows move together, and the explanations stay.
func _fit() -> void:
	if Touch.on:
		_board.offset_right = _wide()
		_box.offset_left = Touch.inset(30.0).x + 14
		if Touch.compact:
			_box.offset_right = -Touch.inset(30.0).z - 14
	var low := size.y < 740.0
	_box.add_theme_constant_override("separation", 1 if low else 7)


func _row(name_: String) -> BoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	var l := Label.new()
	l.text = name_
	l.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	l.add_theme_font_size_override("font_size", 18)
	l.custom_minimum_size.x = 126 if not Touch.compact else 98
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = 2
	l.add_theme_stylebox_override("normal", inset)
	row.add_child(l)
	return row


func _tick(key: String, name_: String, hint: String) -> void:
	var t := TickRow.new(name_, hint)
	t.button_pressed = bool(Settings.get_value(key))
	t.toggled.connect(func(on: bool) -> void:
		Settings.put(key, on)
		if key == "fullscreen":
			apply_fullscreen())
	_box.add_child(t)
	ticks[key] = t


func _slider(key: String, name_: String) -> void:
	var s := ChalkSlider.new()
	s.accessibility_name = name_
	s.value = float(Settings.get_value(key))
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.value_changed.connect(func(v: float) -> void:
		Settings.put(key, v, true)
		_rest.start())
	s.drag_ended.connect(func(_changed: bool) -> void: Settings.write())
	_row(name_).add_child(s)
	sliders[key] = s


func _quality() -> void:
	var row := _row("Picture")
	var group := ButtonGroup.new()
	for q: Array in [["auto", "Auto"], ["low", "Low"], ["medium", "Medium"], ["high", "High"]]:
		var b := RingChoice.new(q[1])
		b.accessibility_name = "Picture quality: %s" % q[1]
		b.button_group = group
		b.button_pressed = Settings.get_value("quality") == q[0]
		b.pressed.connect(func() -> void: Settings.put("quality", q[0]))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)
		qualities[q[0]] = b


func _on_changed(key: String) -> void:
	if ticks.has(key):
		ticks[key].set_pressed_no_signal(bool(Settings.get_value(key)))
	elif sliders.has(key):
		sliders[key].set_value_no_signal(float(Settings.get_value(key)))
		sliders[key].queue_redraw()
	elif key == "quality":
		qualities[str(Settings.get_value(key))].set_pressed_no_signal(true)


func open() -> void:
	if not is_node_ready():
		ready.connect(open, CONNECT_ONE_SHOT)
		return
	# the window may have been changed by its own buttons
	if DisplayServer.get_name() != "headless" and not Touch.on:
		Settings.put("fullscreen", DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN)
	move_to_front()
	visible = true
	_in = 1.0 if Settings.get_value("calm") else 0.0
	_slide()
	ticks.sound.grab_focus(true)


func close() -> void:
	Settings.write()
	if visible:
		visible = false
		closed.emit()


func _slide() -> void:
	var k := 1.0 - pow(1.0 - _in, 3.0)
	_board.position.x = -(1.0 - k) * _wide()
	_shade.modulate.a = k


func _process(dt: float) -> void:
	if visible and _in < 1.0:
		_in = minf(1.0, _in + dt * 4.5)
		_slide()


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if is_visible_in_tree() and k and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


static func apply_fullscreen() -> void:
	if Touch.on: # an app there always fills it
		return
	var on := bool(Settings.get_value("fullscreen"))
	if on != (DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
