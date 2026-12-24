class_name DuelHud
extends Hud
## All the words and controls of the duel, made of the same parts as those of the single player. It holds no rules, and it
## shows only what it is told: see DuelGame for who may see what.

signal place_wanted(id: String) ## A place in the panel was clicked.
signal method_picked(method: String)
signal method_hovered(method: String) ## One that needs no aim, or "".
signal walk_wanted
signal give_up_pressed
signal tile_pointed(tile: Variant)
signal local_wanted
signal online_wanted
signal back_wanted
signal room_wanted(url: String)
signal join_wanted(url: String, code: String)
signal leave_wanted
signal step_picked(index: int)
signal hold_toggled
signal result_wanted
signal story_picked(index: int)

const EDGE := 14.0
const PANEL_TOP := 98.0

var panel: PanelContainer
var tabs_row: BoxContainer
var tabs: Array[PlaceTab] = []
var methods_text: VBoxContainer ## While building: what the other one can do.
var notes: VBoxContainer ## While searching.
var notebook: Notebook
var tile_words: Label
var log_scroll: ScrollContainer
var log_list: VBoxContainer
var story: VBoxContainer ## At the reveal.
var story_title: Label
var story_scroll: ScrollContainer
var story_list: VBoxContainer
var story_rows: Array[CheckRow] = []

var dock_hunt: Control
var method_row: BoxContainer
var method_buttons: Array[MethodButton] = []
var walk: Button
var give_up: Button
var clue_box: PanelContainer
var clue: Label

var dock_story: Control
var step_title: Label
var step_text: Label
var hold: Button
var to_result: Button

var banner: PanelContainer
var banner_text: Label
var banner_leave: Button
var start_sheet: Control
var start_go: Button
var online: Control
var address: LineEdit
var address_row: Control
var address_hint: Label
var code_in: LineEdit
var online_ask: Control ## Start or join.
var online_wait: Control ## The code, while waiting.
var code_out: Label
var online_says: Label
var question: Control
var question_title: Label
var question_text: Label
var question_yes: Button
var question_no: Button

var _answer: Callable


func _ready() -> void:
	super()
	pressure.visible = false
	layers.visible = false
	fresh.visible = false
	evening.visible = false
	checks.visible = false
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()


func _dock() -> void:
	super()
	dock_hunt = _section(16)
	method_row = _stack(dock_hunt, HBoxContainer.new(), 2)
	method_row.size_flags_horizontal = SIZE_EXPAND_FILL
	method_row.size_flags_vertical = SIZE_SHRINK_CENTER
	give_up = _button(dock_hunt, "Give up", "PlainButton", func() -> void: give_up_pressed.emit())
	walk = _button(dock_hunt, "", "MainButton", func() -> void: walk_wanted.emit())
	dock_story = _section(24)
	var words := _stack(dock_story, VBoxContainer.new(), 0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	step_title = _label(words, "", "Sign", 30)
	step_title.clip_text = true
	step_text = _label(words, "", "Quiet", 17)
	step_text.clip_text = true
	hold = _button(dock_story, "Hold", "PlainButton", func() -> void: hold_toggled.emit(), "Space")
	to_result = _button(dock_story, "To the result", "MainButton", func() -> void: result_wanted.emit())
	come.text = "I am hidden"


# --- The panel on the left ---------------------------------------------------------------------------------------

func _make_checks() -> void:
	super() # stays hidden; Hud counts on it
	panel = PanelContainer.new()
	var shade := GameTheme._box(Color(GameTheme.NIGHT, 0.82), 6, Vector4(12, 10, 12, 10))
	panel.add_theme_stylebox_override("panel", shade)
	add_child(panel)
	panel.position = Vector2(EDGE, PANEL_TOP)
	var all := _stack(panel, VBoxContainer.new(), 8)
	tabs_row = _stack(all, HBoxContainer.new(), 6)
	for id in Duel.PLACES:
		var t := PlaceTab.new(DuelWords.PLACE[id])
		t.pressed.connect(func() -> void: place_wanted.emit(id))
		tabs_row.add_child(t)
		tabs.append(t)

	methods_text = _stack(all, VBoxContainer.new(), 5) as VBoxContainer

	notes = _stack(all, VBoxContainer.new(), 6) as VBoxContainer
	notes.size_flags_vertical = SIZE_EXPAND_FILL
	notebook = Notebook.new()
	notebook.pointed.connect(func(t: Variant) -> void: tile_pointed.emit(t))
	notebook.marked.connect(func() -> void: tile_pointed.emit(notebook.under))
	notes.add_child(notebook)
	tile_words = _label(notes, "", "Quiet", 14)
	tile_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile_words.custom_minimum_size.y = 36
	log_scroll = ScrollContainer.new()
	log_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	notes.add_child(log_scroll)
	log_list = _stack(log_scroll, VBoxContainer.new(), 5) as VBoxContainer
	log_list.size_flags_horizontal = SIZE_EXPAND_FILL

	story = _stack(all, VBoxContainer.new(), 6) as VBoxContainer
	story.size_flags_vertical = SIZE_EXPAND_FILL
	story_title = _label(story, "", "Sign", 21)
	story_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_scroll = ScrollContainer.new()
	story_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	story.add_child(story_scroll)
	story_list = _stack(story_scroll, VBoxContainer.new(), 1) as VBoxContainer

	clue_box = PanelContainer.new()
	clue_box.mouse_filter = MOUSE_FILTER_IGNORE
	clue_box.add_theme_stylebox_override("panel", GameTheme._box(Color(GameTheme.NIGHT, 0.82), 4, Vector4(16, 6, 16, 8)))
	add_child(clue_box)
	clue_box.visible = false
	clue = _label(clue_box, "", "Sign", 25)


func _window() -> Vector2:
	return get_viewport().get_visible_rect().size


## How wide the panel is in this window.
func panel_width() -> float:
	return clampf(_window().x * 0.31, 324.0, 460.0) if notes.visible else 368.0 if story.visible else 330.0


## The part of the window that the outside view may use: left, top, right, bottom.
func free_room() -> Vector4:
	return Vector4(EDGE + clampf(_window().x * 0.31, 324.0, 460.0) + 10, 92, 20, DOCK + 54)


func _lay_out() -> void:
	var wide := panel_width()
	var tall := _window().y - PANEL_TOP - DOCK - 12
	panel.custom_minimum_size.x = wide
	notebook.room = Vector2(wide - 24, clampf(tall * 0.56, 200.0, 380.0))
	if notebook.book:
		notebook.fit()
	panel.custom_minimum_size.y = tall if notes.visible or story.visible else 0.0
	panel.reset_size()
	panel.reset_size.call_deferred() # once the lines inside have found their height
	_place_clue()


func _place_clue() -> void:
	clue_box.reset_size()
	var left := EDGE + panel_width() + 10
	var win := _window()
	clue_box.position = Vector2(left + maxf(0.0, (win.x - left - clue_box.size.x) / 2), win.y - DOCK - clue_box.size.y - 6).round()


## Which of the three the panel holds: "methods", "notes", "story", or "" for no panel at all.
func show_panel(what: String) -> void:
	panel.visible = what != ""
	methods_text.visible = what == "methods"
	notes.visible = what == "notes"
	story.visible = what == "story"
	tabs_row.visible = what != "story"
	_lay_out()


## What the other one can do, for every place, with the prices. Not where: that is theirs to decide.
func list_methods(minutes_: float) -> void:
	_empty(methods_text)
	_label(methods_text, "They have %s for the whole yard, and see it only from outside. This is what they have:" % DuelWords.minutes(minutes_), "Quiet", 14).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for id in Duel.PLACES:
		_label(methods_text, "In " + DuelWords.THE[id], "Sign", 19)
		for m in Duel.methods(id):
			var row := _stack(methods_text, HBoxContainer.new(), 8)
			var price := _label(row, str(int(m.price)), "Sign", 17)
			price.custom_minimum_size.x = 14
			price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			price.size_flags_vertical = SIZE_SHRINK_BEGIN
			var l := _label(row, "%s. %s" % [m.name, m.hint], "", 14)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = SIZE_EXPAND_FILL
	_label(methods_text, "Walking takes them %s." % DuelWords.minutes(Duel.WALK), "Quiet", 14)


static func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func show_log(history: Array[Dictionary]) -> void:
	_empty(log_list)
	for k in range(history.size() - 1, -1, -1): # the last one on top
		var h := history[k]
		var row := _stack(log_list, HBoxContainer.new(), 8)
		var left := _label(row, str(int(h.reply.minutes_left)), "Sign", 16)
		left.custom_minimum_size.x = 18
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		left.size_flags_vertical = SIZE_SHRINK_BEGIN
		var l := _label(row, "%s. %s" % [DuelWords.action(h.action), h.reply.text] if h.action.method != "walk" else "%s." % DuelWords.action(h.action), "" if k == history.size() - 1 else "Quiet", 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = SIZE_EXPAND_FILL
	log_scroll.scroll_vertical = 0


func say_clue(text: String) -> void:
	clue.text = text
	clue_box.visible = text != ""
	_place_clue()


func set_methods(list: Array[Dictionary]) -> void:
	for b in method_buttons:
		method_row.remove_child(b)
		b.queue_free()
	method_buttons.clear()
	for i in list.size():
		var b := MethodButton.new(list[i])
		b.key = i + 1
		b.pressed.connect(func() -> void: method_picked.emit(b.method))
		if not b.needs_tile:
			b.mouse_entered.connect(func() -> void: method_hovered.emit(b.method))
			b.mouse_exited.connect(func() -> void: method_hovered.emit(""))
		method_row.add_child(b)
		method_buttons.append(b)


## The steps of one search, to be played back.
func set_story(title: String, lines: Array[String]) -> void:
	story_title.text = title
	_empty(story_list)
	story_rows.clear()
	for i in lines.size():
		var r := CheckRow.new(i, lines[i])
		r.tooltip_text = ""
		r.pressed.connect(func() -> void: step_picked.emit(i))
		story_list.add_child(r)
		story_rows.append(r)


func follow_story(at: int, found: bool) -> void:
	for i in story_rows.size():
		story_rows[i].how = CheckRow.FAILED if found and i == story_rows.size() - 1 and i <= at else CheckRow.RUNNING if i == at else CheckRow.TO_COME
	if at >= 0 and at < story_rows.size():
		story_scroll.ensure_control_visible.call_deferred(story_rows[at])


# --- Sheets ------------------------------------------------------------------------------------------------------

func _make_card() -> void:
	banner = PanelContainer.new()
	banner.add_theme_stylebox_override("panel", GameTheme._box(GameTheme.RAISED, 3, Vector4(16, 5, 16, 7)))
	add_child(banner)
	banner.visible = false
	var row := _stack(banner, HBoxContainer.new(), 18)
	banner_text = _label(row, "", "", 16)
	banner_text.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	banner_leave = _button(row, "Leave the match", "PlainButton", func() -> void: leave_wanted.emit())
	super()


## A line across the top about the other player, or none for "".
func say_banner(text: String, leave: bool = true) -> void:
	banner.visible = text != ""
	banner_text.text = text
	banner_leave.visible = leave
	banner.reset_size()
	banner.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	banner.grow_horizontal = GROW_DIRECTION_BOTH
	banner.offset_top = 88
	banner.offset_left = 0
	banner.offset_right = 0


## A card that hides everything behind it, for when the computer changes hands.
func open_guard(title: String, text: String, go: String) -> void:
	(card as ColorRect).color = Color(0.043, 0.063, 0.098, 1.0)
	hush()
	note.modulate.a = 0.0
	show_tip("", true, Rect2())
	say_clue("")
	say_banner("")
	question.visible = false
	open_card(title, text, go)


func open_news(title: String, text: String, go: String) -> void:
	(card as ColorRect).color = Color(0.043, 0.063, 0.098, 0.88)
	open_card(title, text, go)


func _make_pause() -> void:
	question = _sheet(0.86)
	var box := _column(question)
	question_title = _label(box, "", "Sign", 84)
	question_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_title.custom_minimum_size.x = 640
	question_title.add_theme_constant_override("line_spacing", -26)
	question_text = _label(box, "", "", 19)
	question_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_text.custom_minimum_size.x = 470
	question_text.size_flags_horizontal = SIZE_SHRINK_BEGIN
	question_yes = _button(box, "", "MainButton", func() -> void: _answered(true))
	question_yes.size_flags_horizontal = SIZE_SHRINK_BEGIN
	question_no = _button(box, "", "PlainButton", func() -> void: _answered(false), "Escape")
	question_no.size_flags_horizontal = SIZE_SHRINK_BEGIN

	pause = _sheet(0.96)
	var row := _stack(pause, HBoxContainer.new(), 90)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.anchor_left = 0.18
	var left := _stack(row, VBoxContainer.new(), 14)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	_label(left, "Paused", "Sign", 104).add_theme_constant_override("line_spacing", -20)
	pause_go = _button(left, "Go on", "MainButton", func() -> void: resumed.emit(), "Escape")
	pause_go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	pause_full = SwitchButton.new("Fullscreen", "F11, or Cmd + Ctrl + F")
	pause_full.pressed.connect(func() -> void: fullscreen_toggled.emit())
	pause_sound = SwitchButton.new("Sound")
	pause_sound.toggled.connect(func(on: bool) -> void: sound_toggled.emit(on))
	for s: Control in [pause_full, pause_sound]:
		s.size_flags_horizontal = SIZE_SHRINK_BEGIN
		left.add_child(s)
	for b: Array in [["Leave the match", leave_wanted], ["Quit", quit_wanted]]:
		var sig: Signal = b[1]
		_button(left, b[0], "PlainButton", func() -> void: sig.emit()).size_flags_horizontal = SIZE_SHRINK_BEGIN
	pause_evening = _button(left, "", "PlainButton", func() -> void: pass) # Hud knows these two; the duel has no use for them
	pause_fresh = _button(left, "", "PlainButton", func() -> void: pass)
	pause_evening.visible = false
	pause_fresh.visible = false
	help = _stack(row, VBoxContainer.new(), 9) as VBoxContainer
	help.alignment = BoxContainer.ALIGNMENT_CENTER
	_list_keys()


func _list_keys() -> void:
	_empty(help)
	for line: Array in [["1 to 9", "choose a job, or what to search with"], ["Right-drag", "turn the view, or swipe with two fingers"], ["Scroll, pinch", "zoom"],
			["Middle-drag", "slide the view"], ["V", "standard view"], ["Arrows, Enter", "work without a mouse"], ["Cmd or Ctrl + Z", "undo, while building"],
			["Click a note", "your own marks: hider, wood, nothing"], ["Space", "hold the replay"]]:
		var r := _stack(help, HBoxContainer.new(), 14)
		var k := _label(r, line[0], "Sign", 19)
		k.custom_minimum_size.x = 118
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_label(r, line[1], "Quiet", 16)


## The jobs of a place. The help stays that of the duel.
func set_place(jobs: Array[Dictionary], depth: int, view: PlaceView) -> void:
	super(jobs, depth, view)
	come.text = "I am hidden"
	_list_keys()


func _column(sheet: Control) -> BoxContainer:
	var box := _stack(sheet, VBoxContainer.new(), 18)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.anchor_left = 0.21
	box.offset_right = -24
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	return box


## Asks before something that cannot be taken back. Done is called with true or false.
func ask(title: String, text: String, yes: String, no: String, done: Callable) -> void:
	question_title.text = title
	question_text.text = text
	question_yes.text = yes
	question_no.text = no
	_answer = done
	question.visible = true
	question_no.grab_focus(true)


func _answered(yes: bool) -> void:
	question.visible = false
	var done := _answer
	_answer = Callable()
	if done.is_valid():
		done.call(yes)


func _make_places() -> void:
	super() # stays hidden
	start_sheet = _sheet(0.86)
	var box := _column(start_sheet)
	_label(box, "Two players", "Sign", 116).add_theme_constant_override("line_spacing", -34)
	var text := _label(box, "One yard with a barrel and a haystack. Each of you hides in it, and each searches the other's yard. Work in a place where nobody hides is bait.", "", 19)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 500
	text.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var row := _stack(box, HBoxContainer.new(), 34)
	for b: Array in [["On this computer", "You take turns. The screen is covered\nwhen it changes hands.", local_wanted],
			["On two computers", "You hide at the same time, and\nsearch at the same time.", online_wanted]]:
		var c := _stack(row, VBoxContainer.new(), 8)
		var sig: Signal = b[2]
		var go := _button(c, b[0], "MainButton", func() -> void: sig.emit())
		go.size_flags_horizontal = SIZE_SHRINK_BEGIN
		if start_go == null:
			start_go = go
		_label(c, b[1], "Quiet", 16)
	_button(box, "Back", "PlainButton", func() -> void: back_wanted.emit(), "Escape").size_flags_horizontal = SIZE_SHRINK_BEGIN
	_make_online()


func _field(parent: Node, hint: String, wide: float, longest: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = longest
	e.custom_minimum_size = Vector2(wide, 44)
	e.add_theme_font_size_override("font_size", 19)
	for state: String in ["normal", "focus", "read_only"]:
		var s := GameTheme._box(GameTheme.RAISED, 3, Vector4(12, 6, 12, 7))
		s.border_width_bottom = 2
		s.border_color = GameTheme.MOON if state == "focus" else GameTheme.MOON_FAINT
		e.add_theme_stylebox_override(state, s)
	e.add_theme_color_override("font_color", GameTheme.MOON)
	e.add_theme_color_override("font_placeholder_color", GameTheme.MOON_FAINT)
	parent.add_child(e)
	return e


func _make_online() -> void:
	online = _sheet(0.9)
	var box := _column(online)
	_label(box, "Two computers", "Sign", 104).add_theme_constant_override("line_spacing", -30)
	online_ask = _stack(box, VBoxContainer.new(), 14)
	address_row = _stack(online_ask, VBoxContainer.new(), 8)
	address_hint = _label(address_row, "This needs a relay: a small program on the internet that passes messages between you two. There is no public one yet. If somebody runs one for you, type its address here. Both of you need the same.", "", 17)
	address_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	address_hint.custom_minimum_size.x = 540
	address_hint.size_flags_horizontal = SIZE_SHRINK_BEGIN
	address = _field(address_row, "wss://", 420, 200)
	address.size_flags_horizontal = SIZE_SHRINK_BEGIN
	online_ask.add_child(_gap(4))
	var row := _stack(online_ask, HBoxContainer.new(), 40)
	var a := _stack(row, VBoxContainer.new(), 8)
	_button(a, "Start a game", "MainButton", func() -> void: room_wanted.emit(address.text)).size_flags_horizontal = SIZE_SHRINK_BEGIN
	_label(a, "You get a code to read\nto the other player.", "Quiet", 16)
	var b := _stack(row, VBoxContainer.new(), 8)
	var with_code := _stack(b, HBoxContainer.new(), 8)
	code_in = _field(with_code, "Code", 130, 12)
	var join := func() -> void: join_wanted.emit(address.text, code_in.text)
	_button(with_code, "Join", "MainButton", join)
	code_in.text_submitted.connect(func(_t: String) -> void: join.call())
	_label(b, "The other player started,\nand read you the code.", "Quiet", 16)
	online_wait = _stack(box, VBoxContainer.new(), 6)
	_label(online_wait, "Read this to the other player:", "", 19)
	code_out = _label(online_wait, "", "Sign", 120)
	code_out.add_theme_constant_override("line_spacing", -30)
	online_says = _label(box, "", "", 18)
	online_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	online_says.custom_minimum_size.x = 540
	online_says.add_theme_color_override("font_color", GameTheme.LANTERN)
	_button(box, "Back", "PlainButton", func() -> void: back_wanted.emit(), "Escape").size_flags_horizontal = SIZE_SHRINK_BEGIN


func open_start() -> void:
	online.visible = false
	start_sheet.visible = true
	start_go.grab_focus(true)


## waiting: the code of the room, "" while there is none. says: what went wrong, or is going on.
func open_online(known_address: bool, waiting: String, says: String) -> void:
	start_sheet.visible = false
	online.visible = true
	online_ask.visible = waiting == ""
	address_row.visible = not known_address
	online_wait.visible = waiting != ""
	code_out.text = "%s %s" % [waiting.left(3), waiting.right(3)]
	online_says.text = says


func covered() -> bool:
	return super() or start_sheet.visible or online.visible or question.visible
