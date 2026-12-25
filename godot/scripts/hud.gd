class_name Hud
extends Control
## All the words and controls. It holds no rules: it shows what it is told and says what was pressed.

signal job_picked(job: int)
signal job_hovered(job: int) ## A job that needs no tile, or -1.
signal check_hovered(check: Dictionary) ## Empty when none is.
signal places_wanted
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
signal other_wanted ## The other hideout somebody has for this night.
signal evening_wanted ## The whole night again, from the gap or after it.
signal quit_wanted
signal title_wanted
signal journal_wanted

const DOCK := 104.0
const OVER := "You go back to the first night. The nights you reached can still be opened under Hide somewhere else, and the journal and the buttons stay."
const LAYERS_RIGHT := -364.0 ## Where the layers end, from the right edge, unless the buttons need more.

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
var come: HoldButton
var dock_build: Control
var dock_search: Control
var dock_result: Control
var caption: Label
var air_box: Control
var air_bar: Control
var fast: KeyButton
var result_title: Label
var result_hint: Label
var replay: Button
var _room_search: Control
var _room_result: Control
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
var pause_other: Button
var _menu: Control
var _sure: Control ## Asks before everything starts over.
var _sure_no: Button
var checks: CheckList
var places: Control ## The choice of a place, on the front screen.
var help: VBoxContainer
var settings: SettingsPanel ## Made when it is first asked for.
var front: FrontScreen ## The title and the choice of a place, when this game has them.
var card_paper: PaperSheet
var card_who: WhoComes
var card_night: Label
var card_list: VBoxContainer
var journal: Control: ## The notebook, over everything. Made by Coach.
	set(v):
		journal = v
		top.add(v)
var top: TopLayer
var touch: TouchHud ## Only for fingers.

var _jobs_row: BoxContainer

var _air_left := 1.0
var _card_column: Control
var _card_box: Control
var _card_in := 1.0
var _chrome: Array[Control] = [] ## What belongs to playing, and steps back for a card.
var _chrome_in := 1.0
var alone := false ## A picture that needs no words: only the way on is left.
var _minutes_shown := -1.0
var _minutes_to := 0.0
var _note_left := 0.0
var _tip_ok: StyleBoxFlat
var _tip_no: StyleBoxFlat


func _ready() -> void:
	theme = GameTheme.build()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	top = TopLayer.new(self)
	add_child(top)
	_scrims()
	_top()
	_dock()
	_layer_box()
	_make_checks()
	_floating()
	_make_card()
	_make_pause()
	if Touch.on:
		touch = TouchHud.new(self)
		add_child(touch)
		move_child(touch, card.get_index())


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
	_chrome.append(r)
	r.set_anchors_and_offsets_preset(preset)
	if preset == PRESET_TOP_WIDE:
		r.offset_bottom = tall
	else:
		r.offset_top = -tall


func _scrims() -> void:
	var earth := Color("14151c")
	_scrim(PRESET_TOP_WIDE, 150, Color(0.05, 0.08, 0.13, 0.86), Color(0.05, 0.08, 0.13, 0.0))
	_scrim(PRESET_BOTTOM_WIDE, DOCK + 56, Color(earth, 0.0), Color(earth, 0.97), 0.42)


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
	_chrome.append(margin)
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
	var menu := _key_button(switches, "Esc", "Menu", func() -> void: pause_wanted.emit())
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
	air_info.tooltip_text = view.air_hint if not Touch.on else ""
	air_info.set_meta("hint", view.air_hint)
	come.text = view.come_words
	for c in help.get_children():
		help.remove_child(c)
		c.queue_free()
	var lines: Array[Array] = [["1 to %d" % jobs.size(), "choose a job"]]
	if depth > 1:
		lines.append(["%s  %s" % [KeyPlaces.label(KEY_Q), KeyPlaces.label(KEY_E)], "one layer nearer, one further in"])
	lines.append_array([["Right-drag", "turn the view, or with two fingers"] if depth == 1 else ["Right-drag", "turn the block, or with two fingers"], ["Scroll, pinch", "zoom"]])
	if depth > 1:
		lines.append(["Alt + scroll", "change layer"])
	if HayCrawl.can(view.place, Place.Job.PULL):
		lines.append(["Shift + pull", "crawl on, and stuff it shut behind you"])
	lines.append_array([["Middle-drag", "slide the view"], ["V", "standard view"], ["Arrows, Enter", "work without a mouse"], ["Tab", "to the buttons, and arrows back"],
		["Hold %s" % KeyPlaces.label(HoldButton.KEY), view.come_words.left(1).to_lower() + view.come_words.substr(1)], [Keys.undo(), "undo"], ["Escape", "menu"]])
	if Touch.on:
		lines = [["Hold and slide", "choose a tile"], ["Lift", "do the job there"], ["Second finger", "changed your mind"], ["Two fingers", "slide, zoom and turn the view"],
			["Tap a line", "see what he would find"], ["Tap a job twice", "what it is good for"]]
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
	checks.position = Vector2(20, 106)
	_chrome.append(checks)


# --- Layers ------------------------------------------------------------------------------------------------------

func _layer_box() -> void:
	var row := _stack(self, HBoxContainer.new(), 16)
	layers = row
	_chrome.append(row)
	row.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = GROW_DIRECTION_BEGIN
	row.offset_right = LAYERS_RIGHT
	row.offset_left = LAYERS_RIGHT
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
	go_in = _key_button(box, KeyPlaces.label(KEY_E), "Further in", func() -> void: layer_stepped.emit(1))
	go_in.tooltip_text = "Work one layer further from you"
	go_out = _key_button(box, KeyPlaces.label(KEY_Q), "Nearer", func() -> void: layer_stepped.emit(-1))
	go_out.tooltip_text = "Work one layer closer to you"
	row.resized.connect(_seat_layers)
	row.visibility_changed.connect(_seat_layers)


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
	_chrome.append(m)
	m.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	m.offset_top = -DOCK
	return _stack(m, HBoxContainer.new(), gap)


func _dock() -> void:
	dock_build = _section(18)
	_jobs_row = _stack(dock_build, VBoxContainer.new() if Touch.compact else HBoxContainer.new(), 2)
	_jobs_row.size_flags_horizontal = SIZE_EXPAND_FILL
	_jobs_row.size_flags_vertical = SIZE_SHRINK_CENTER
	var side := _stack(dock_build, VBoxContainer.new(), 2)
	side.size_flags_vertical = SIZE_SHRINK_CENTER
	undo = _button(side, "Undo", "PlainButton", func() -> void: undo_pressed.emit(), Keys.undo())
	undo.size_flags_horizontal = SIZE_SHRINK_BEGIN
	restart = _button(side, "Restart night", "PlainButton", func() -> void: restart_pressed.emit())
	restart.size_flags_horizontal = SIZE_SHRINK_BEGIN
	come = _hold_button(dock_build, "Let the patrol come", func() -> void: come_pressed.emit())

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
	fast = _key_button(dock_search, "F", "Fast-forward", func() -> void: fast_toggled.emit())
	fast.size_flags_vertical = SIZE_SHRINK_CENTER
	fast.tooltip_text = "Runs the search four times as fast. Press again for normal speed"

	_room_search = _room(dock_search, 1)

	dock_result = _section(26)
	var words := _stack(dock_result, VBoxContainer.new(), 0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	result_title = _label(words, "", "Sign", 35)
	result_hint = _label(words, "", "Quiet", 16)
	result_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_room_result = _room(dock_result, 1)
	var other := _stack(dock_result, VBoxContainer.new(), 2)
	other.size_flags_vertical = SIZE_SHRINK_CENTER
	fresh = _button(other, "", "PlainButton", func() -> void: fresh_wanted.emit())
	evening = _button(other, "The whole night again", "PlainButton", func() -> void: evening_wanted.emit())
	replay = _button(other, "Replay the search", "PlainButton", func() -> void: replay_pressed.emit())
	for b: Button in [fresh, evening, replay]:
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	onward = _button(dock_result, "", "MainButton", func() -> void: onward_pressed.emit())
	for dock: Container in [dock_search, dock_result]:
		dock.sort_children.connect(_seat_layers)
		dock.visibility_changed.connect(_seat_layers)


func _hold_button(parent: Node, text: String, done: Callable) -> HoldButton:
	var b := HoldButton.new(text)
	b.closed = covered
	b.pressed.connect(done)
	b.tapped.connect(func() -> void: say("Hold %s for that, until the button is full." % KeyPlaces.label(HoldButton.KEY) if not Touch.on else "Keep your finger on it until the button is full."))
	parent.add_child(b)
	return b


## Keeps the place of the layers free between the words on the left and the buttons on the right.
func _room(dock: Container, at: int) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	dock.add_child(c)
	dock.move_child(c, at)
	return c


## The layers stand left of the buttons of this moment, which are wider after a search than before it.
func _seat_layers() -> void:
	if Touch.on: # see TouchHud
		return
	var right := LAYERS_RIGHT
	for room: Control in [_room_search, _room_result]:
		room.custom_minimum_size.x = layers.size.x if layers.visible else 0.0
		if room.is_visible_in_tree():
			var next: Control = room.get_parent().get_child(room.get_index() + 1)
			right = minf(right, next.global_position.x - size.x - 26.0)
	layers.offset_right = right
	layers.offset_left = right - layers.get_combined_minimum_size().x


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
	top.add(back)
	return back


## An order on a sheet of paper, with the place it is about in view beside it.
func _make_card() -> void:
	card = _sheet(0.16)
	_card_column = Control.new()
	_card_column.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_card_column)
	_card_column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	_card_box = column
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_column.add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	column.anchor_left = 0.055
	column.anchor_right = 0.055
	card_paper = PaperSheet.new()
	column.add_child(card_paper)
	var box := _stack(card_paper, VBoxContainer.new(), 10)
	var top := _stack(box, HBoxContainer.new(), 10)
	card_who = WhoComes.new()
	card_who.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(card_who)
	card_night = _ink(top, "", "Sign", 19, PaperSheet.FAINT)
	card_title = _ink(box, "", "Sign", 72)
	card_title.add_theme_constant_override("line_spacing", -22)
	card_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	card_title.custom_minimum_size.x = 430
	card_text = _ink(box, "", "", 18)
	card_text.add_theme_constant_override("line_spacing", 4)
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	card_text.custom_minimum_size.x = 430
	card_list = _stack(box, VBoxContainer.new(), 3) as VBoxContainer
	box.add_child(_gap(4))
	card_go = _button(box, "", "InkButton", func() -> void: card_done.emit())
	card_go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	card_other = _button(box, "", "PlainButton", func() -> void: pass)
	card_other.size_flags_horizontal = SIZE_SHRINK_BEGIN
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		card_other.add_theme_color_override(c, PaperSheet.INK)


## On the left, or on the right.
func lay_card(right: bool) -> void:
	_card_box.anchor_left = 0.945 if right else 0.055
	_card_box.anchor_right = _card_box.anchor_left
	_card_box.grow_horizontal = GROW_DIRECTION_BEGIN if right else GROW_DIRECTION_END
	_card_box.offset_left = 0.0
	_card_box.offset_right = 0.0


func _ink(parent: Node, text: String, kind: String, size_: int, colour: Color = PaperSheet.INK) -> Label:
	var l := _label(parent, text, kind, size_)
	l.add_theme_color_override("font_color", colour)
	return l


func _write_order(order: Dictionary) -> void:
	for c in card_list.get_children():
		card_list.remove_child(c)
		c.queue_free()
	var list: Array = order.get("checks", [])
	card_who.get_parent().visible = not order.is_empty()
	card_list.visible = not list.is_empty()
	if order.is_empty():
		return
	card_who.show_checks(list, order.men)
	card_night.text = "Night %d of %d" % [order.night, order.nights]
	for i in list.size():
		var row := _stack(card_list, HBoxContainer.new(), 12)
		var n := _ink(row, str(i + 1), "Sign", 19)
		n.custom_minimum_size.x = 14
		n.size_flags_vertical = SIZE_SHRINK_BEGIN
		var l := _ink(row, list[i].text, "", 16)
		l.add_theme_font_override("font", GameTheme.TEXT_STRONG)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		if order.has("takes") and order.takes[i] > 0:
			_ink(row, "%d min" % order.takes[i], "", 14).size_flags_vertical = SIZE_SHRINK_BEGIN


## Boards on the left, with the game still in view beside them.
func _make_pause() -> void:
	pause = _sheet(0.5)
	var board := PlankBoard.new()
	pause.add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	board.offset_right = 850
	var row := _stack(board, HBoxContainer.new(), 34)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 60
	row.offset_right = -56
	var box := _stack(row, VBoxContainer.new(), 5)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size.x = 290
	_label(box, "Paused", "Sign", 76)
	pause_go = _word(box, "Go on", 38, func() -> void: resumed.emit())
	pause_go.tooltip_text = "Escape"
	pause_evening = _word(box, "The whole night again", 25, func() -> void: evening_wanted.emit())
	pause_other = _word(box, "The other hideout for this night", 25, func() -> void: other_wanted.emit())
	pause_fresh = _word(box, "", 25, func() -> void: fresh_wanted.emit())
	_word(box, "Settings", 27, open_settings)
	_word(box, "Read the journal", 27, func() -> void: journal_wanted.emit())
	_word(box, "Hide somewhere else", 27, func() -> void: places_wanted.emit())
	_word(box, "Start over from the first night", 25, _ask_over)
	_word(box, "To the title", 27, func() -> void: title_wanted.emit())
	if not Touch.on: # an app there is left, not closed
		_word(box, "Quit", 27, func() -> void: quit_wanted.emit())
	_menu = box
	_sure = _stack(row, VBoxContainer.new(), 12)
	(_sure as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_sure.custom_minimum_size.x = 290
	_sure.visible = false
	_label(_sure, "Start over?", "Sign", 58)
	var words := _label(_sure, OVER, "", 18)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 290
	_word(_sure, "Start over", 27, func() -> void: start_over.emit())
	_sure_no = _word(_sure, "No, go on with this night", 27, func() -> void: resumed.emit())
	help = _stack(row, VBoxContainer.new(), 7) as VBoxContainer
	help.alignment = BoxContainer.ALIGNMENT_CENTER
	help.visible = not Touch.compact


func _ask_over() -> void:
	_menu.visible = false
	_sure.visible = true
	_sure_no.grab_focus()


func _word(parent: Node, text: String, size_: int, done: Callable) -> WordButton:
	var b := WordButton.new(text, size_)
	b.pressed.connect(done)
	parent.add_child(b)
	return b


## True while a sheet lies over the game.
func covered() -> bool:
	return pause.visible or card.visible or (front != null and front.visible) or (journal != null and journal.visible)


# --- Showing things ----------------------------------------------------------------------------------------------

func say(text: String) -> void:
	note_text.text = Touch.words(text)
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


## order: what a patrol was told to do, for the card of a night: {night, nights, men, checks}. Empty for any other card.
func open_card(title: String, text: String, go: String, other: String = "", order: Dictionary = {}) -> void:
	_write_order(order)
	card_title.text = title
	card_text.text = text
	card_go.text = go
	card_other.text = other
	card_other.visible = other != ""
	card.visible = true
	card_go.grab_focus(true)
	card_paper.queue_redraw()
	_card_in = 1.0 if Settings.get_value("calm") else 0.0


## True while something is open that stops the time. The card of a night does not: nothing runs then.
func halted() -> bool:
	var t := top.now()
	return t != null and t != card


## Hands the keyboard back to the block of earth, unless something lies over it.
func release_focus_now() -> void:
	if top.now():
		return
	var f := get_viewport().gui_get_focus_owner()
	if f:
		f.release_focus()


## Tab, while nothing has the focus: the keyboard goes to the lit button of the moment, or to the first there is.
func tab_in() -> bool:
	if top.now() or get_viewport().gui_get_focus_owner():
		return false
	var to: Button = null
	for b: BaseButton in find_children("*", "BaseButton", true, false):
		if not b is Button or not TopLayer._can(b):
			continue
		if b.theme_type_variation in ["MainButton", "HoldButton"]:
			to = b
			break
		if to == null:
			to = b
	if to:
		to.grab_focus()
	return to != null


## The arrows belong to the ground. A button that has the focus gives it back.
func arrows_back(k: InputEventKey) -> void:
	if k.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] and not covered():
		release_focus_now()


func open_pause(on: bool) -> void:
	pause.visible = on
	if _menu: # the duel has a menu of its own
		_menu.visible = true
		_sure.visible = false
	if on:
		pause_go.grab_focus()


func _process(dt: float) -> void:
	_note_left = maxf(0.0, _note_left - dt)
	note.modulate.a = move_toward(note.modulate.a, 1.0 if _note_left > 0.0 else 0.0, dt * 6.0)
	_step_back(dt)
	_count(dt)
	if card.visible and _card_in < 1.0: # the sheet is laid down
		_card_in = minf(1.0, _card_in + dt * 4.0)
		var k := pow(1.0 - _card_in, 3.0)
		_card_column.position.y = 46.0 * k
		_card_column.modulate.a = 1.0 - k


## The controls make room while a card or a menu is open.
func _step_back(dt: float) -> void:
	var to := 0.0 if card.visible or pause.visible else 1.0
	note.visible = to > 0.0
	_chrome_in = to if to == 0.0 else move_toward(_chrome_in, to, dt * 5.0)
	for c in _chrome:
		c.modulate.a = _chrome_in if not alone or c.is_ancestor_of(fast) else 0.0


## The number counts down to where it is, so that a price is seen being paid.
func show_minutes(n: int) -> void:
	_minutes_to = n
	if _minutes_shown < 0.0 or card.visible or not clock.is_visible_in_tree():
		_minutes_shown = n
		minutes.text = str(n)


func _count(dt: float) -> void:
	if _minutes_shown == _minutes_to or _minutes_shown < 0.0:
		return
	_minutes_shown = move_toward(_minutes_shown, _minutes_to, dt * maxf(9.0, absf(_minutes_to - _minutes_shown) * 4.0))
	minutes.text = str(roundi(_minutes_shown))


## The settings, over whatever is there.
func open_settings() -> void:
	if settings == null:
		settings = SettingsPanel.new()
		add_child(settings)
		top.add(settings)
		settings.closed.connect(func() -> void: pause.modulate.a = 1.0)
	pause.modulate.a = 0.0 # one set of boards at a time
	settings.open()
