class_name Hud
extends Control
## All the words and controls. It holds no rules: it shows what it is told and says what was pressed.

signal job_picked(job: int)
signal job_hovered(job: int) ## A job that needs no tile, or -1.
signal check_hovered(check: Dictionary) ## Empty when none is.
signal places_wanted
signal place_picked(id: String)
signal duel_wanted ## Two players.
signal undo_pressed
signal restart_pressed
signal come_pressed
signal pressure_toggled(on: bool)
signal sound_toggled(on: bool)
signal layer_picked(layer: int)
signal layer_stepped(by: int)
signal view_reset
signal fast_toggled
signal replay_pressed
signal onward_pressed
signal card_done
signal pause_wanted
signal resumed
signal fullscreen_toggled
signal start_over
signal fresh_wanted
signal evening_wanted ## The whole night again, from the gap or after it.
signal quit_wanted
signal journal_wanted

const DOCK := 104.0

var tools: Array[JobButton] = []
var minutes: Label
var minutes_label: Label
var clock: Control
var air_info: Control
var air_number: Label
var air_text: Label
var night_title: Label
var night_brief: Label
var pressure: SwitchButton
var sound: SwitchButton
var layers: Control
var picker: LayerPicker
var go_in: Button
var go_out: Button
var layer_name: Label
var undo: Button
var restart: Button
var come: Button
var dock_build: Control
var dock_search: Control
var dock_result: Control
var caption: Label
var air_box: Control
var air_bar: Control
var fast: Button
var result_title: Label
var result_hint: Label
var replay: Button
var onward: Button
var tip: PanelContainer
var tip_text: Label
var note: PanelContainer
var note_text: Label
var card: Control
var card_title: Label
var card_text: Label
var card_go: Button
var pause: Control
var pause_full: SwitchButton
var pause_sound: SwitchButton
var pause_go: Button
var card_other: Button
var fresh: Button
var pause_fresh: Button
var evening: Button
var pause_evening: Button
var checks: CheckList
var places: Control
var help: VBoxContainer
var journal: Control ## The notebook, over everything. Made by Coach.

var _jobs_row: BoxContainer
var _places_row: BoxContainer
var _under_places: Control ## What the chooser was opened from.

var _air_left := 1.0
var _note_left := 0.0
var _tip_ok: StyleBoxFlat
var _tip_no: StyleBoxFlat


func _ready() -> void:
	theme = GameTheme.build()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_scrims()
	_top()
	_dock()
	_layer_box()
	_make_checks()
	_floating()
	_make_card()
	_make_pause()
	_make_places()


# --- Small makers ------------------------------------------------------------------------------------------------

func _label(parent: Node, text: String, kind: String = "", size_: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = MOUSE_FILTER_IGNORE
	if kind:
		l.theme_type_variation = kind
	if size_:
		l.add_theme_font_size_override("font_size", size_)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, kind: String, done: Callable, hint: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind
	b.tooltip_text = hint
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.pressed.connect(done)
	parent.add_child(b)
	return b


func _stack(parent: Node, box: BoxContainer, gap: int) -> BoxContainer:
	box.add_theme_constant_override("separation", gap)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _scrim(preset: LayoutPreset, tall: float, from: Color, to: Color, end: float = 1.0) -> void:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	g.offsets = [0.0, end]
	g.colors = [from, to]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 8
	t.height = 128
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(r)
	r.set_anchors_and_offsets_preset(preset)
	if preset == PRESET_TOP_WIDE:
		r.offset_bottom = tall
	else:
		r.offset_top = -tall


func _scrims() -> void:
	var earth := Color("14151c")
	_scrim(PRESET_TOP_WIDE, 130, Color(0.05, 0.08, 0.13, 0.72), Color(0.05, 0.08, 0.13, 0.0))
	_scrim(PRESET_BOTTOM_WIDE, DOCK + 70, Color(earth, 0.0), Color(earth, 1.0), 0.5)


# --- Top ---------------------------------------------------------------------------------------------------------

func _number_block(parent: Node, wide: float) -> Array:
	var box := _stack(parent, HBoxContainer.new(), 11)
	box.custom_minimum_size.x = wide
	var n := _label(box, "0", "Sign", 72)
	n.custom_minimum_size.y = 62
	n.add_theme_constant_override("line_spacing", 0)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.size_flags_vertical = SIZE_SHRINK_CENTER
	var l := _label(box, "", "Quiet", 15)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	return [box, n, l]


func _top() -> void:
	var margin := MarginContainer.new()
	margin.mouse_filter = MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 6)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	var row := _stack(margin, HBoxContainer.new(), 28)
	var c := _number_block(row, 172)
	clock = c[0]
	minutes = c[1]
	minutes_label = c[2]
	var a := _number_block(row, 0)
	air_info = a[0]
	air_number = a[1]
	air_text = a[2]
	air_number.add_theme_font_size_override("font_size", 40)
	air_info.mouse_filter = MOUSE_FILTER_PASS
	var night := _stack(row, VBoxContainer.new(), -2)
	night.size_flags_horizontal = SIZE_EXPAND_FILL
	night.add_child(_gap(4))
	night_title = _label(night, "", "Sign", 27)
	night_brief = _label(night, "", "Quiet", 15)
	night_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	night_brief.custom_minimum_size.x = 380
	night_brief.size_flags_horizontal = SIZE_FILL
	var switches := _stack(row, HBoxContainer.new(), 20)
	switches.size_flags_vertical = SIZE_SHRINK_BEGIN
	pressure = SwitchButton.new("Pressure", "The clock also runs while you think")
	pressure.toggled.connect(func(on: bool) -> void: pressure_toggled.emit(on))
	switches.add_child(pressure)
	sound = SwitchButton.new("Sound")
	sound.toggled.connect(func(on: bool) -> void: sound_toggled.emit(on))
	switches.add_child(sound)
	var reset := _key_button(switches, "V", "Reset view", func() -> void: view_reset.emit())
	reset.tooltip_text = "Back to the standard view"
	reset.size_flags_vertical = SIZE_SHRINK_CENTER
	var menu := _button(switches, "Menu", "PlainButton", func() -> void: pause_wanted.emit(), "Escape")
	menu.size_flags_vertical = SIZE_SHRINK_CENTER


func _gap(tall: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = tall
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


# --- The place ---------------------------------------------------------------------------------------------------

## Lays out the jobs and the help for a place.
func set_place(jobs: Array[Dictionary], depth: int, view: PlaceView) -> void:
	for b in tools:
		_jobs_row.remove_child(b)
		b.queue_free()
	tools.clear()
	for i in jobs.size():
		var b := JobButton.new()
		b.job = jobs[i].job
		b.label = jobs[i].name
		b.cost = view.price_words(jobs[i].price)
		b.needs_tile = jobs[i].needs_tile
		b.key = i + 1
		b.accessibility_name = b.label
		b.toggle_mode = b.needs_tile
		b.pressed.connect(func() -> void: job_picked.emit(b.job))
		if not b.needs_tile:
			b.mouse_entered.connect(func() -> void: job_hovered.emit(b.job))
			b.mouse_exited.connect(func() -> void: job_hovered.emit(-1))
		_jobs_row.add_child(b)
		tools.append(b)
	air_info.tooltip_text = view.air_hint
	come.text = view.come_words
	for c in help.get_children():
		help.remove_child(c)
		c.queue_free()
	var lines: Array[Array] = [["1 to %d" % jobs.size(), "choose a job"]]
	if depth > 1:
		lines.append(["Q  E", "one layer nearer, one further in"])
	lines.append_array([["Right-drag", "turn the view, or swipe with two fingers"] if depth == 1 else ["Right-drag", "turn the block, or swipe with two fingers"], ["Scroll, pinch", "zoom"]])
	if depth > 1:
		lines.append(["Alt + scroll", "change layer"])
	lines.append_array([["Middle-drag", "slide the view"], ["V", "standard view"], ["Arrows, Enter", "work without a mouse"], ["Cmd or Ctrl + Z", "undo"]])
	for line in lines:
		var r := _stack(help, HBoxContainer.new(), 14)
		var k := _label(r, line[0], "Sign", 19)
		k.custom_minimum_size.x = 118
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_label(r, line[1], "Quiet", 16)


func job_name(job: int) -> String:
	for b in tools:
		if b.job == job:
			return b.label
	return ""


func _make_checks() -> void:
	checks = CheckList.new()
	checks.pointed.connect(func(c: Dictionary) -> void: check_hovered.emit(c))
	add_child(checks)
	checks.position = Vector2(14, 98)


# --- Layers ------------------------------------------------------------------------------------------------------

func _layer_box() -> void:
	var row := _stack(self, HBoxContainer.new(), 16)
	layers = row
	row.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = GROW_DIRECTION_BEGIN
	row.offset_right = -412
	row.offset_left = -412
	row.offset_top = -DOCK + 2
	row.offset_bottom = -6
	picker = LayerPicker.new()
	picker.size_flags_vertical = SIZE_SHRINK_CENTER
	picker.picked.connect(func(z: int) -> void: layer_picked.emit(z))
	row.add_child(picker)
	var box := _stack(row, VBoxContainer.new(), 1)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size.x = 122
	layer_name = _label(box, "", "Sign", 20)
	go_in = _key_button(box, "E", "Further in", func() -> void: layer_stepped.emit(1))
	go_in.tooltip_text = "Work one layer further from you"
	go_out = _key_button(box, "Q", "Nearer", func() -> void: layer_stepped.emit(-1))
	go_out.tooltip_text = "Work one layer closer to you"


func _key_button(parent: Node, key: String, text: String, done: Callable) -> Button:
	var b := KeyButton.new(key, text)
	b.pressed.connect(done)
	parent.add_child(b)
	return b


# --- The dock ----------------------------------------------------------------------------------------------------

func _section(gap: int) -> BoxContainer:
	var m := MarginContainer.new()
	m.mouse_filter = MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_bottom", 8)
	add_child(m)
	m.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	m.offset_top = -DOCK
	return _stack(m, HBoxContainer.new(), gap)


func _dock() -> void:
	dock_build = _section(18)
	_jobs_row = _stack(dock_build, HBoxContainer.new(), 2)
	_jobs_row.size_flags_horizontal = SIZE_EXPAND_FILL
	_jobs_row.size_flags_vertical = SIZE_SHRINK_CENTER
	var side := _stack(dock_build, VBoxContainer.new(), 2)
	side.size_flags_vertical = SIZE_SHRINK_CENTER
	undo = _button(side, "Undo", "PlainButton", func() -> void: undo_pressed.emit(), "Cmd or Ctrl + Z")
	undo.size_flags_horizontal = SIZE_SHRINK_BEGIN
	restart = _button(side, "Restart night", "PlainButton", func() -> void: restart_pressed.emit())
	restart.size_flags_horizontal = SIZE_SHRINK_BEGIN
	come = _button(dock_build, "Let the patrol come", "MainButton", func() -> void: come_pressed.emit())

	dock_search = _section(26)
	caption = _label(dock_search, "", "Sign", 33)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	air_box = _stack(dock_search, VBoxContainer.new(), 6)
	air_box.size_flags_vertical = SIZE_SHRINK_CENTER
	air_box.custom_minimum_size.x = 220
	_label(air_box, "Air left", "Quiet", 15)
	air_bar = Control.new()
	air_bar.custom_minimum_size.y = 11
	air_bar.mouse_filter = MOUSE_FILTER_IGNORE
	air_bar.draw.connect(_draw_air)
	air_box.add_child(air_bar)
	fast = _button(dock_search, "Fast-forward", "PlainButton", func() -> void: fast_toggled.emit())

	dock_result = _section(26)
	var words := _stack(dock_result, VBoxContainer.new(), 0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	result_title = _label(words, "", "Sign", 35)
	result_hint = _label(words, "", "Quiet", 16)
	var other := _stack(dock_result, VBoxContainer.new(), 2)
	other.size_flags_vertical = SIZE_SHRINK_CENTER
	fresh = _button(other, "", "PlainButton", func() -> void: fresh_wanted.emit())
	evening = _button(other, "The whole night again", "PlainButton", func() -> void: evening_wanted.emit())
	replay = _button(other, "Replay the search", "PlainButton", func() -> void: replay_pressed.emit())
	for b: Button in [fresh, evening, replay]:
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	onward = _button(dock_result, "", "MainButton", func() -> void: onward_pressed.emit())


func _draw_air() -> void:
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = GameTheme.MOON_DIM
	b.set_border_width_all(2)
	b.set_corner_radius_all(6)
	air_bar.draw_style_box(b, Rect2(Vector2.ZERO, air_bar.size))
	var w := (air_bar.size.x - 7) * _air_left
	if w > 1.0:
		var f := StyleBoxFlat.new()
		f.bg_color = GameTheme.MOON
		f.set_corner_radius_all(2)
		air_bar.draw_style_box(f, Rect2(3.5, 3.5, w, air_bar.size.y - 7))


# --- Tip, note, card, pause --------------------------------------------------------------------------------------

func _floating() -> void:
	_tip_ok = GameTheme._box(GameTheme.MOON, 3, Vector4(10, 4, 10, 6))
	_tip_no = GameTheme._box(GameTheme.RAISED, 3, Vector4(10, 4, 10, 6))
	tip = PanelContainer.new()
	tip.mouse_filter = MOUSE_FILTER_IGNORE
	tip.visible = false
	add_child(tip)
	tip_text = _label(tip, "", "", 15)
	tip_text.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	note = PanelContainer.new()
	note.mouse_filter = MOUSE_FILTER_IGNORE
	note.add_theme_stylebox_override("panel", GameTheme._box(GameTheme.RAISED, 3, Vector4(14, 6, 14, 8)))
	note.modulate.a = 0.0
	add_child(note)
	note.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	note.grow_horizontal = GROW_DIRECTION_BOTH
	note.grow_vertical = GROW_DIRECTION_BEGIN
	note.offset_bottom = -DOCK - 14
	note.offset_top = note.offset_bottom
	note_text = _label(note, "", "", 16)
	note_text.add_theme_font_override("font", GameTheme.TEXT_STRONG)


func _sheet(dark: float) -> Control:
	var back := ColorRect.new()
	back.color = Color(0.043, 0.063, 0.098, dark)
	back.visible = false
	add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return back


func _make_card() -> void:
	card = _sheet(0.8)
	var box := _stack(card, VBoxContainer.new(), 18)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.anchor_left = 0.21
	box.offset_right = -24
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_title = _label(box, "", "Sign", 132)
	card_title.add_theme_constant_override("line_spacing", -44)
	card_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	card_title.custom_minimum_size.x = 620
	card_title.size_flags_horizontal = SIZE_SHRINK_BEGIN
	card_text = _label(box, "", "", 20)
	card_text.add_theme_constant_override("line_spacing", 6)
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	card_text.custom_minimum_size.x = 470
	card_text.size_flags_horizontal = SIZE_SHRINK_BEGIN
	box.add_child(_gap(2))
	card_go = _button(box, "", "MainButton", func() -> void: card_done.emit())
	card_go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	card_other = _button(box, "", "PlainButton", func() -> void: pass)
	card_other.size_flags_horizontal = SIZE_SHRINK_BEGIN


func _make_pause() -> void:
	pause = _sheet(0.88)
	var row := _stack(pause, HBoxContainer.new(), 110)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.anchor_left = 0.21
	var box := _stack(row, VBoxContainer.new(), 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := _label(box, "Paused", "Sign", 104)
	title.add_theme_constant_override("line_spacing", -20)
	pause_go = _button(box, "Go on", "MainButton", func() -> void: resumed.emit(), "Escape")
	pause_go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	box.add_child(_gap(4))
	pause_full = SwitchButton.new("Fullscreen", "F11, or Cmd + Ctrl + F")
	pause_full.pressed.connect(func() -> void: fullscreen_toggled.emit())
	pause_sound = SwitchButton.new("Sound")
	pause_sound.toggled.connect(func(on: bool) -> void: sound_toggled.emit(on))
	for s: Control in [pause_full, pause_sound]:
		s.size_flags_horizontal = SIZE_SHRINK_BEGIN
		box.add_child(s)
	box.add_child(_gap(4))
	pause_evening = _button(box, "Start this night from the evening", "PlainButton", func() -> void: evening_wanted.emit())
	pause_evening.size_flags_horizontal = SIZE_SHRINK_BEGIN
	pause_fresh = _button(box, "", "PlainButton", func() -> void: fresh_wanted.emit())
	pause_fresh.size_flags_horizontal = SIZE_SHRINK_BEGIN
	for b: Array in [["Read the journal", journal_wanted], ["Hide somewhere else", places_wanted], ["Start over from the first night", start_over], ["Quit", quit_wanted]]:
		var sig: Signal = b[1]
		_button(box, b[0], "PlainButton", func() -> void: sig.emit()).size_flags_horizontal = SIZE_SHRINK_BEGIN
	help = _stack(row, VBoxContainer.new(), 9)
	help.alignment = BoxContainer.ALIGNMENT_CENTER


## Where to hide: one picture for each place, and the night it is at.
func _make_places() -> void:
	places = _sheet(0.95)
	var box := _stack(places, VBoxContainer.new(), 26)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := _label(box, "Where to hide?", "Sign", 104)
	title.add_theme_constant_override("line_spacing", -20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_places_row = _stack(box, HBoxContainer.new(), 34)
	_places_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var two := _button(box, "Two players", "MainButton", func() -> void: duel_wanted.emit(), "One hides, the other searches")
	two.size_flags_horizontal = SIZE_SHRINK_CENTER
	var back := _button(box, "Back", "PlainButton", func() -> void: close_places(true), "Escape")
	back.size_flags_horizontal = SIZE_SHRINK_CENTER


## list: for each place {id, title, nights, night, done, begun, here}.
func open_places(list: Array[Dictionary]) -> void:
	_under_places = pause if pause.visible else card if card.visible else null
	if _under_places:
		_under_places.visible = false
	for c in _places_row.get_children():
		_places_row.remove_child(c)
		c.queue_free()
	for p in list:
		var b := PlaceButton.new(p)
		b.pressed.connect(func() -> void: place_picked.emit(p.id))
		_places_row.add_child(b)
		if p.here:
			b.grab_focus.call_deferred(true)
	places.visible = true


## back: to the screen it was opened from. Otherwise a place was chosen, and only a card may still be waiting.
func close_places(back: bool) -> void:
	places.visible = false
	if _under_places and (back or _under_places == card):
		_under_places.visible = true
		(pause_go if _under_places == pause else card_go).grab_focus(true)
	_under_places = null


## True while a sheet lies over the game.
func covered() -> bool:
	return pause.visible or card.visible or places.visible or (journal and journal.visible)


# --- Showing things ----------------------------------------------------------------------------------------------

func say(text: String) -> void:
	note_text.text = text
	note.reset_size()
	_note_left = 3.8 + text.length() * 0.02


func hush() -> void:
	_note_left = 0.0


func show_tip(text: String, ok: bool, at: Rect2) -> void:
	tip.visible = text != ""
	if text == "":
		return
	tip_text.text = text
	tip_text.add_theme_color_override("font_color", GameTheme.INK if ok else GameTheme.MOON)
	tip.add_theme_stylebox_override("panel", _tip_ok if ok else _tip_no)
	tip.reset_size()
	var w := tip.size.x
	var x := at.end.x + 9
	if x + w > size.x - 8:
		x = at.position.x - w - 9
	x = clampf(x, 8.0, maxf(8.0, size.x - w - 8))
	tip.position = Vector2(x, at.get_center().y - tip.size.y / 2).round()


func set_air_left(part: float) -> void:
	air_box.visible = part >= 0.0
	_air_left = clampf(part, 0.0, 1.0)
	air_bar.queue_redraw()


func open_card(title: String, text: String, go: String, other: String = "") -> void:
	card_title.text = title
	card_text.text = text
	card_go.text = go
	card_other.text = other
	card_other.visible = other != ""
	card.visible = true
	card_go.grab_focus(true)


## Hands the keyboard back to the block of earth.
func release_focus_now() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f:
		f.release_focus()


func open_pause(on: bool) -> void:
	pause.visible = on
	if on:
		pause_go.grab_focus()


func _process(dt: float) -> void:
	_note_left = maxf(0.0, _note_left - dt)
	note.modulate.a = move_toward(note.modulate.a, 1.0 if _note_left > 0.0 else 0.0, dt * 6.0)
