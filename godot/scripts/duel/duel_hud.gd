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
signal view_folded ## The notebook went away or came back.
signal reach_wanted(method: String) ## While building: a method of the other one is pointed at, or "".
signal methods_folded(on: bool)
signal sign_wanted(what: String)
signal home_wanted ## Back to one's own hideout, to wait there.
signal cover_opening
signal copied

const EDGE := 14.0
const PANEL_TOP := 98.0

var panel: PanelContainer
var tabs_row: BoxContainer
var tabs: Array[PlaceTab] = []
var cards: MethodCards ## While building: what the other one can do.
var notes: PanelContainer ## While searching: a page of paper.
var notes_folded := false
var note_tab: Button
var notebook: Notebook
var tile_words: Label
var log_scroll: ScrollContainer
var log_list: VBoxContainer
var story: VBoxContainer ## At the reveal.
var story_title: Label
var story_scroll: ScrollContainer
var story_list: VBoxContainer
var story_rows: Array[StoryRow] = []

var dock_hunt: Control
var method_row: BoxContainer
var method_buttons: Array[MethodButton] = []
var walk: Button
var give_up: Button
var clue_box: PanelContainer
var clue: Label
var clue_sign: Control
var home: Button ## To the own hideout, while the other one still searches.
var signs: SignBar
var stage: DuelStage
var result: DuelResult
var cover: DuelCover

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
var name_a: LineEdit
var name_b: LineEdit
var name_me: LineEdit
var lobby: DuelLobby
var copy: Button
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
var _clue_what := ""
var _clue_move: Tween

## The clipboard of the computer. The tests put something else here.
static var clip_put := func(text: String) -> void: DisplayServer.clipboard_set(text)
static var clip_take := func() -> String: return DisplayServer.clipboard_get()


func _ready() -> void:
	super()
	_make_start()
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
	home = _button(dock_hunt, "Back to your hideout", "PlainButton", func() -> void: home_wanted.emit())
	home.visible = false
	walk = _hold_button(dock_hunt, "", func() -> void: walk_wanted.emit())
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
	result = DuelResult.new()
	add_child(result)
	move_child(result, 2) # over the shade, under the controls
	result.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	result.offset_bottom = -DOCK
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

	cards = MethodCards.new()
	cards.pointed.connect(func(m: String) -> void: reach_wanted.emit(m))
	cards.folded.connect(func(on: bool) -> void:
		_lay_out()
		methods_folded.emit(on))
	all.add_child(cards)

	notes = PanelContainer.new()
	notes.size_flags_vertical = SIZE_EXPAND_FILL
	var pad := StyleBoxEmpty.new()
	for side: String in ["left", "right"]:
		pad.set("content_margin_" + side, 12.0)
	pad.content_margin_top = 11.0
	pad.content_margin_bottom = 10.0
	notes.add_theme_stylebox_override("panel", pad)
	notes.draw.connect(func() -> void: DuelPaper.sheet(notes, Rect2(Vector2.ZERO, notes.size), 11))
	all.add_child(notes)
	var page := _stack(notes, VBoxContainer.new(), 4)
	notebook = Notebook.new()
	notebook.pointed.connect(func(t: Variant) -> void: tile_pointed.emit(t))
	notebook.marked.connect(func() -> void: tile_pointed.emit(notebook.under))
	page.add_child(notebook)
	tile_words = _label(page, "", "Quiet", 13)
	tile_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile_words.custom_minimum_size.y = 34
	tile_words.add_theme_color_override("font_color", DuelPaper.FAINT)
	log_scroll = ScrollContainer.new()
	log_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(log_scroll)
	log_list = _stack(log_scroll, VBoxContainer.new(), 0) as VBoxContainer
	log_list.size_flags_horizontal = SIZE_EXPAND_FILL
	note_tab = _key_button(all, "N", "Put the notebook away", func() -> void: fold_notes(not notes_folded))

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
	var strip := StyleBoxEmpty.new()
	strip.content_margin_left = 16.0
	strip.content_margin_right = 20.0
	strip.content_margin_top = 7.0
	strip.content_margin_bottom = 10.0
	clue_box.add_theme_stylebox_override("panel", strip)
	clue_box.draw.connect(func() -> void: DuelPaper.sheet(clue_box, Rect2(Vector2.ZERO, clue_box.size), 23))
	add_child(clue_box)
	clue_box.visible = false
	var said := _stack(clue_box, HBoxContainer.new(), 10)
	clue_sign = Control.new()
	clue_sign.custom_minimum_size = Vector2(44, 44)
	clue_sign.mouse_filter = MOUSE_FILTER_IGNORE
	clue_sign.draw.connect(_draw_clue_sign)
	said.add_child(clue_sign)
	clue = _label(said, "", "Sign", 30)
	clue.add_theme_color_override("font_color", DuelPaper.INK)
	clue.size_flags_vertical = SIZE_SHRINK_CENTER
	signs = SignBar.new()
	signs.picked.connect(func(what: String) -> void: sign_wanted.emit(what))
	add_child(signs)
	signs.visible = false


func _window() -> Vector2:
	return get_viewport().get_visible_rect().size


static func _page(window: float) -> float:
	return clampf(window * 0.235, 272.0, 380.0)


## How wide the panel is in this window.
func panel_width() -> float:
	if story.visible:
		return 330.0
	if tabs_row.visible and (cards.visible or notes_folded):
		return 312.0
	return _page(_window().x)


## The part of the window that the outside view may use: left, top, right, bottom.
func free_room() -> Vector4:
	return Vector4(EDGE + (_page(_window().x) if not notes_folded else 60.0) + 10, 92, 20, DOCK + 66)


## The notebook goes in the pocket, and the place gets the whole window.
func fold_notes(on: bool) -> void:
	notes_folded = on
	(note_tab as KeyButton).label = "Take out the notebook" if on else "Put the notebook away"
	note_tab.queue_redraw()
	if note_tab.visible:
		notes.visible = not on
	_lay_out()
	view_folded.emit()


func _lay_out() -> void:
	if not is_inside_tree(): # the window may still change after we were taken away
		return
	var wide := panel_width()
	var tall := _window().y - PANEL_TOP - DOCK - 12
	var full := notes.visible or story.visible
	panel.custom_minimum_size.x = wide
	notebook.room = Vector2(wide - 50, clampf(tall * 0.47, 170.0, 340.0))
	if notebook.book:
		notebook.fit()
	panel.custom_minimum_size.y = tall if full else 0.0
	panel.reset_size()
	panel.reset_size.call_deferred() # once the lines inside have found their height
	stage.middle = (EDGE + wide + _window().x) / 2 / _window().x if panel.visible else 0.5
	signs.reset_size()
	signs.position = Vector2(_window().x - signs.size.x - 20, 96) if not result.visible \
		else Vector2((_window().x - signs.size.x) / 2, _window().y - signs.size.y - 14).round()
	_place_clue()


func _place_clue() -> void:
	clue_box.reset_size()
	var left := (EDGE + panel_width() + 10) if panel.visible else 0.0
	var win := _window()
	clue_box.position = Vector2(left + maxf(0.0, (win.x - left - clue_box.size.x) / 2), win.y - DOCK - clue_box.size.y - 8).round()
	clue_box.pivot_offset = clue_box.size / 2


## Which of the three the panel holds: "methods", "notes", "story", or "" for no panel at all.
func show_panel(what: String) -> void:
	panel.visible = what != ""
	cards.visible = what == "methods"
	notes.visible = what == "notes" and not notes_folded
	note_tab.visible = what == "notes"
	story.visible = what == "story"
	tabs_row.visible = what != "story"
	_lay_out()


static func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## Everything that is in the notebook. fresh: the last line is written while you look.
func show_log(history: Array[Dictionary], fresh: bool = false) -> void:
	_empty(log_list)
	for k in history.size():
		var h := history[k]
		var words: String = DuelWords.action(h.action) + "." if h.action.method in ["walk", "give_up"] else "%s. %s" % [DuelWords.action(h.action), h.reply.text]
		if h.reply.cough != "" and h.action.method in ["walk", "give_up"]:
			words += " Somebody coughs, in %s." % DuelWords.THE[h.reply.cough]
		var l := NoteLine.new(str(int(h.reply.minutes_left)), words, k * 7)
		log_list.add_child(l)
		if fresh and k == history.size() - 1:
			l.write()
	_scroll_down.call_deferred()


func _scroll_down() -> void:
	for i in 2:
		if not is_inside_tree(): # somebody left while it was written
			return
		await get_tree().process_frame
	log_scroll.scroll_vertical = 100000


## The answer, on a strip of paper under the picture. what: the sign that goes with it, or "". An answer that is new lands
## with a small bounce.
func say_clue(text: String, what: String = "", lands: bool = false) -> void:
	clue.text = text
	clue.add_theme_font_size_override("font_size", 30 if text.length() < 52 else 23)
	_clue_what = what
	clue_sign.visible = what != ""
	clue_sign.queue_redraw()
	clue_box.visible = text != ""
	_place_clue()
	if _clue_move:
		_clue_move.kill()
	clue_box.scale = Vector2.ONE
	if lands and text != "" and not stage.calm:
		clue_box.scale = Vector2.ONE * 0.6
		_clue_move = create_tween()
		_clue_move.tween_property(clue_box, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_clue_sign() -> void:
	if _clue_what in ["dog", "pour"]:
		MethodIcon.draw(clue_sign, _clue_what, Vector2(4, 4), 1.0)
	elif _clue_what != "":
		Notebook.draw_sign(clue_sign, clue_sign.size / 2, _clue_what, 46.0)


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


## The steps of one search, to be played back: {number, line, note, hot}.
func set_story(title: String, lines: Array[Dictionary]) -> void:
	story_title.text = title
	_empty(story_list)
	story_rows.clear()
	for i in lines.size():
		var r := StoryRow.new(lines[i].number, lines[i].line, lines[i].note, lines[i].hot)
		r.pressed.connect(func() -> void: step_picked.emit(i))
		story_list.add_child(r)
		story_rows.append(r)


func follow_story(at: int) -> void:
	for i in story_rows.size():
		story_rows[i].now = i == at
		story_rows[i].told = i < at
	if at >= 0 and at < story_rows.size():
		_follow.call_deferred(at)


func _follow(at: int) -> void:
	if at < story_rows.size() and story_scroll.is_ancestor_of(story_rows[at]): # another story may have come meanwhile
		story_scroll.ensure_control_visible(story_rows[at])


# --- Sheets ------------------------------------------------------------------------------------------------------

func _make_card() -> void:
	stage = DuelStage.new()
	add_child(stage)
	banner = PanelContainer.new()
	banner.add_theme_stylebox_override("panel", GameTheme._box(GameTheme.RAISED, 3, Vector4(16, 5, 16, 7)))
	add_child(banner)
	banner.visible = false
	var row := _stack(banner, HBoxContainer.new(), 18)
	banner_text = _label(row, "", "", 16)
	banner_text.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	banner_leave = _button(row, "Leave the match", "PlainButton", func() -> void: leave_wanted.emit())
	super() # stays hidden: the duel has a card of its own
	cover = DuelCover.new()
	add_child(cover)
	top.add(cover)
	cover.opening.connect(func() -> void: cover_opening.emit())
	cover.done.connect(func() -> void: card_done.emit())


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


## A card that hides everything behind it, for when the computer changes hands. who is -1 when both may look.
func open_guard(people: Array[DuelWho], who: int, first: bool, deed: String, text: String, holds := false) -> void:
	hush()
	note.modulate.a = 0.0
	show_tip("", true, Rect2())
	say_clue("")
	say_banner("")
	stage.clear()
	question.visible = false
	cover.open_guard(people, who, first, deed, text, holds)


func open_news(people: Array[DuelWho], kicker: String, title: String, text: String, go: String, faces: Array[int], pose: String = "hide") -> void:
	stage.clear()
	cover.open_news(people, kicker, title, text, go, faces, pose)


## The same boards as in the single player, with less on them.
func _make_pause() -> void:
	question = _sheet(0.5)
	var box := _boards(question, VBoxContainer.new(), 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	question_title = _label(box, "", "Sign", 76)
	question_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_title.custom_minimum_size.x = 640
	question_title.add_theme_constant_override("line_spacing", -22)
	question_text = _label(box, "", "", 19)
	question_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_text.custom_minimum_size.x = 470
	question_text.size_flags_horizontal = SIZE_SHRINK_BEGIN
	question_yes = _word(box, "", 38, func() -> void: _answered(true))
	question_no = _word(box, "", 27, func() -> void: _answered(false))
	question_no.tooltip_text = "Escape"

	pause = _sheet(0.5)
	var row := _boards(pause, HBoxContainer.new(), 34)
	var left := _stack(row, VBoxContainer.new(), 5)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size.x = 290
	_label(left, "Paused", "Sign", 76)
	pause_go = _word(left, "Go on", 38, func() -> void: resumed.emit())
	pause_go.tooltip_text = "Escape"
	_word(left, "Settings", 27, open_settings)
	_word(left, "Leave the match", 27, func() -> void: leave_wanted.emit())
	_word(left, "Quit", 27, func() -> void: quit_wanted.emit())
	help = _stack(row, VBoxContainer.new(), 7) as VBoxContainer
	help.alignment = BoxContainer.ALIGNMENT_CENTER
	_list_keys()
	for sheet: Control in [pause, question]:
		sheet.visibility_changed.connect(_fence)


## While boards are up nobody counts down behind them. TopLayer keeps Tab on them.
func _fence() -> void:
	var up := pause.visible or question.visible or (settings != null and settings.visible)
	if cover:
		cover.held = up
		if not up and cover.is_visible_in_tree():
			cover.go.grab_focus(true)


## This menu has nothing to be sure about, so there is only the one sheet.
func open_pause(on: bool) -> void:
	pause.visible = on
	if on:
		pause_go.grab_focus(true)


func open_settings() -> void:
	var first := settings == null
	super()
	if first:
		for key: String in ["pressure", "hints"]: # they are about the nights of the single player
			settings.ticks[key].visible = false
		settings.visibility_changed.connect(_fence)
		_fence()


func _boards(sheet: Control, box: BoxContainer, gap: int) -> BoxContainer:
	var board := PlankBoard.new()
	sheet.add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	board.offset_right = 850
	_stack(board, box, gap)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.offset_left = 60
	box.offset_right = -56
	return box


func _list_keys() -> void:
	_empty(help)
	for line: Array in [["1 to 9", "choose a job, or what to search with"], ["Right-drag", "turn the view, or swipe with two fingers"], ["Scroll, pinch", "zoom"],
			["Middle-drag", "slide the view"], ["V", "standard view"], ["Arrows, Enter", "work without a mouse"], ["Tab", "to the buttons, and arrows back"],
			["Hold %s" % KeyPlaces.label(HoldButton.KEY), "the lit button"], [Keys.undo(), "undo, while building"],
			["Click a note", "your own marks: hider, wood, nothing"], ["N", "the notebook away, and back"], ["Space", "hold the replay"]]:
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


## A sheet that lets the yard show on the right.
func _veil() -> Control:
	var back := _sheet(0.0)
	(back as ColorRect).color = Color.TRANSPARENT
	back.draw.connect(func() -> void: DuelCover.veil(back, back.size, 0.94))
	return back


func _name_field(parent: Node, hint: String, key: String) -> LineEdit:
	var e := _field(parent, hint, 208, DuelGuard.MAX_NAME)
	e.accessibility_name = "Name"
	e.text = DuelGuard.name_of(Settings.get_value(key))
	e.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var keep := func() -> void:
		var tidy := DuelGuard.name_of(e.text)
		var lost := tidy == "" and e.text.strip_edges() != ""
		e.placeholder_text = "Another name" if lost else hint
		e.tooltip_text = "The letters of this game are Latin ones, and Player 1, Player 2 and You are taken." if lost else ""
		if tidy != e.text:
			e.text = tidy
		Settings.put(key, tidy)
	e.focus_exited.connect(keep)
	e.text_submitted.connect(func(_t: String) -> void: keep.call())
	return e


func _make_start() -> void:
	start_sheet = _veil()
	var box := _column(start_sheet)
	box.anchor_left = 0.09
	_label(box, "Two players", "Sign", 116).add_theme_constant_override("line_spacing", -34)
	var text := _label(box, "The same yard for each of you. Hide in it, and then search the other's. A place with nobody in it makes good bait.", "", 19)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 520
	text.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var row := _stack(box, HBoxContainer.new(), 56)
	var here := _stack(row, VBoxContainer.new(), 8)
	_face_row(here, [0, 1])
	name_a = _name_field(here, DuelWho.PLAYER[0], "name_1")
	name_b = _name_field(here, DuelWho.PLAYER[1], "name_2")
	name_a.text_submitted.connect(func(_t: String) -> void: name_b.grab_focus())
	start_go = _button(here, "On this computer", "MainButton", func() -> void: local_wanted.emit())
	name_b.text_submitted.connect(func(_t: String) -> void: start_go.grab_focus())
	_label(here, "You take turns, and the screen\nis covered in between.", "Quiet", 15)
	var apart := _stack(row, VBoxContainer.new(), 8)
	_face_row(apart, [0])
	name_me = _name_field(apart, "Your name", "name")
	apart.add_child(_gap(44))
	var far := _button(apart, "On two computers", "MainButton", func() -> void: online_wanted.emit())
	name_me.text_submitted.connect(func(_t: String) -> void: far.grab_focus())
	_label(apart, "You hide at the same time, and\nsearch at the same time.", "Quiet", 15)
	for b: Button in [start_go, far]:
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_button(box, "Back", "PlainButton", func() -> void: back_wanted.emit(), "Escape").size_flags_horizontal = SIZE_SHRINK_BEGIN
	_make_online()


func _face_row(parent: Node, who: Array[int]) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(208, 88)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i in who.size():
			DuelFaces.draw(c, Vector2(36 + i * 76, 86), 24.0, who[i], "blind" if who.size() > 1 and i == 1 else "hide", 1.0, 1.0, 0.9, 0.7))
	parent.add_child(c)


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
	online = _veil()
	lobby = DuelLobby.new()
	online.add_child(lobby)
	var box := _column(online)
	box.anchor_left = 0.09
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
	var row := _stack(online_ask, HBoxContainer.new(), 48)
	var a := _stack(row, VBoxContainer.new(), 8)
	_button(a, "Start a game", "MainButton", func() -> void: room_wanted.emit(address.text)).size_flags_horizontal = SIZE_SHRINK_BEGIN
	_label(a, "You get a code for\nthe other player.", "Quiet", 16)
	var b := _stack(row, VBoxContainer.new(), 8)
	var with_code := _stack(b, HBoxContainer.new(), 8)
	code_in = _field(with_code, "Code", 130, 12)
	var join := func() -> void: join_wanted.emit(address.text, code_in.text)
	_button(with_code, "Join", "MainButton", join)
	_button(with_code, "Paste and join", "PlainButton", _paste, "Takes the code that you copied from a message")
	code_in.text_submitted.connect(func(_t: String) -> void: join.call())
	_label(b, "The other player started,\nand gave you the code.", "Quiet", 16)
	online_wait = _stack(box, VBoxContainer.new(), 10)
	_label(online_wait, "The other player needs this code:", "", 19)
	var strip := PanelContainer.new()
	strip.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var pad := StyleBoxEmpty.new()
	for side: String in ["left", "right"]:
		pad.set("content_margin_" + side, 30.0)
	strip.add_theme_stylebox_override("panel", pad)
	strip.draw.connect(func() -> void: DuelPaper.sheet(strip, Rect2(Vector2.ZERO, strip.size), 5))
	online_wait.add_child(strip)
	code_out = _label(strip, "", "Sign", 124)
	code_out.add_theme_color_override("font_color", DuelPaper.INK)
	online_wait.add_child(_gap(2))
	copy = _button(online_wait, "Copy the code", "MainButton", func() -> void:
		clip_put.call(code_out.text)
		copy.text = "Copied"
		copied.emit())
	copy.size_flags_horizontal = SIZE_SHRINK_BEGIN
	online_says = _label(box, "", "", 18)
	online_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	online_says.custom_minimum_size = Vector2(540, 26)
	online_says.size_flags_horizontal = SIZE_SHRINK_BEGIN
	online_says.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	_button(box, "Back", "PlainButton", func() -> void: back_wanted.emit(), "Escape").size_flags_horizontal = SIZE_SHRINK_BEGIN


## Whatever is on the clipboard is only looked through for a code. It is not shown and not kept.
func _paste() -> void:
	var code := find_code(str(clip_take.call()))
	if code == "":
		online_says.text = "There is no code on the clipboard. It has six letters or digits."
		return
	code_in.text = "%s %s" % [code.left(3), code.right(3)]
	join_wanted.emit(address.text, code_in.text)


## A code alone, or somewhere in a message in capitals.
static func find_code(text: String) -> String:
	text = text.left(400)
	var whole := SocketLink.tidy_code(text)
	if whole != "":
		return whole
	var find := RegEx.create_from_string("(?<![A-Za-z0-9])[2-9A-HJKMNP-Z]{3}[ -]?[2-9A-HJKMNP-Z]{3}(?![A-Za-z0-9])")
	var hit := find.search(text)
	return SocketLink.tidy_code(hit.get_string()) if hit else ""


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
	copy.text = "Copy the code"
	online_says.text = says
	if waiting != "":
		copy.grab_focus(true)


func covered() -> bool:
	return super() or cover.visible or start_sheet.visible or online.visible or question.visible
