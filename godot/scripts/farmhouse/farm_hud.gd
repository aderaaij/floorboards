class_name FarmHud
extends Control
## Every word on the screen of the farmhouse, and what can be pressed. What it means is decided in FarmHouse.

signal job_picked(index: int)
signal undo_pressed
signal restart_pressed
signal come_pressed
signal line_pointed(index: int) ## A line of the list, or -1.
signal answer_picked(index: int)
signal answer_pointed(index: int) ## The mouse has moved over it.
signal go_pressed
signal other_pressed
signal menu_pressed
signal pause_closed
signal places_pressed
signal again_pressed

const EARTH := 220.0 ## This much at the bottom is the earth under the hollow: here are the answers, and nobody lies here.

var touch: FarmTouch ## Only for fingers.
var card: PaperSheet
var card_go: Button
var card_other: Button
var pause: PlankBoard
var settings: SettingsPanel
var build: Control
var talk: Control
var jobs: Array[Button] = []
var lines: Array[Button] = []
var come: HoldButton
var undo: Button
var restart: Button
var cards: Array[AnswerCard] = []
var marks: BreathMarks
var notebook: PaperSheet
var hold: KeyButton

var _title: Label
var _words: Label
var _minutes: Label
var _left: Label
var _tells: Label
var _teach: Label
var _teach_talk: Label
var _said: Label
var _speech: PanelContainer
var _count: Label ## How much he has written, while the notebook itself is put away.
var _writes := 0.0 ## Seconds that the notebook stays open.
var _who: Label
var _notes: BoxContainer
var _hush: Label
var _top: TopLayer
var _list: PaperSheet
var _shade: ColorRect


func _ready() -> void:
	theme = GameTheme.build()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_make_build()
	_make_talk()
	_make_card()
	_make_pause()
	settings = SettingsPanel.new()
	add_child(settings)
	_top = TopLayer.new(self)
	add_child(_top)
	for l: Control in [card, pause, settings]:
		_top.add(l)
	if Touch.on:
		touch = FarmTouch.new(self)
		add_child(touch)
		move_child(touch, card.get_index())


## See EARTH. A phone is not that high.
static func earth() -> float:
	return EARTH if not Touch.on else (148.0 if Touch.compact else EARTH) + Touch.margins.w


func covered() -> bool:
	return card.visible or pause.visible or settings.visible


func _label(type: String, size_: int, parent: Node, text := "") -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.text = text
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_)
	parent.add_child(l)
	return l


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return c


# --- The evening ---------------------------------------------------------------------------------------------------------

func _make_build() -> void:
	build = _layer()
	_minutes = _label("Sign", 64, build)
	_minutes.position = Vector2(26, 6)
	_left = _label("Quiet", 16, build)
	_left.position = Vector2(108, 28)
	_list = PaperSheet.new(Vector4(20, 14, 18, 16), PaperSheet.PLAIN)
	build.add_child(_list)
	_list.position = Vector2(20, 100)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	_list.add_child(rows)
	var head := _label("Label", 14, rows, "What he will do")
	head.add_theme_color_override("font_color", PaperSheet.FAINT)
	for i in FarmPlace.plan().size():
		var b := Button.new()
		b.theme_type_variation = "PlainButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, PaperSheet.INK)
		b.text = "%d  %s" % [i + 1, FarmTalk.of("plan", FarmPlace.plan()[i].id)]
		if not Touch.on: # there a tap holds it, see FarmTouch
			b.mouse_entered.connect(func() -> void: line_pointed.emit(i))
			b.mouse_exited.connect(func() -> void: line_pointed.emit(-1))
			b.focus_entered.connect(func() -> void: line_pointed.emit(i))
			b.focus_exited.connect(func() -> void: line_pointed.emit(-1))
		rows.add_child(b)
		lines.append(b)
	var dock: BoxContainer = HBoxContainer.new() if not Touch.compact else VBoxContainer.new()
	build.add_child(dock)
	dock.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	dock.offset_left = 20
	dock.offset_top = -92
	dock.add_theme_constant_override("separation", 6)
	for i in FarmPlace.jobs().size():
		var j := FarmPlace.jobs()[i]
		var b := Button.new()
		b.toggle_mode = true
		b.theme_type_variation = "PlainButton"
		b.custom_minimum_size = Vector2(96, 60)
		b.text = ("%d  " % (i + 1) if not Touch.on else "") + "%s\n%s" % [FarmTalk.all().jobs[String(j.id)][0], "free" if j.cost == 0.0 else "%d min" % int(j.cost)]
		b.pressed.connect(func() -> void: job_picked.emit(i))
		dock.add_child(b)
		jobs.append(b)
	var right := HBoxContainer.new()
	build.add_child(right)
	right.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	right.grow_horizontal = GROW_DIRECTION_BEGIN
	right.offset_right = -24
	right.offset_top = -78
	right.add_theme_constant_override("separation", 22)
	undo = _plain("Undo", right, func() -> void: undo_pressed.emit())
	undo.tooltip_text = Keys.undo()
	restart = _plain("Undo everything", right, func() -> void: restart_pressed.emit())
	come = HoldButton.new("Hold to open the door")
	come.closed = covered
	come.pressed.connect(func() -> void: come_pressed.emit())
	right.add_child(come)
	_teach = _label("Label", 18, build)
	_tells = _label("Label", 18, build)
	_tells.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_tells.offset_left = 24
	_tells.offset_top = -124
	_menu_button(build)


func _plain(text: String, parent: Node, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "PlainButton"
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(does)
	parent.add_child(b)
	return b


func _menu_button(on: Control) -> void:
	var k := KeyButton.new("Esc", "Menu")
	k.focus_mode = FOCUS_NONE
	k.pressed.connect(func() -> void: menu_pressed.emit())
	on.add_child(k)
	k.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	k.offset_left = -104
	k.offset_top = 14
	if Touch.on:
		k.offset_right = -Touch.inset(20.0 if not Touch.compact else 10.0).z
		k.offset_left = k.offset_right - k.custom_minimum_size.x
		k.offset_top = (14.0 if not Touch.compact else 2.0) + Touch.margins.y


func tell(text: String) -> void:
	_tells.text = text


## lesson: what is to be learned now, or "".
func show_build(s: FarmState, job: int, tells: String, can_undo: bool, lesson := "") -> void:
	_teach.text = Touch.words(lesson)
	_teach.position = _list.position + Vector2(8, _list.size.y + 10)
	build.visible = true
	talk.visible = false
	_minutes.text = str(int(s.minutes_left))
	_left.text = "%s left\nthis evening" % ("minute" if int(s.minutes_left) == 1 else "minutes")
	_tells.text = tells
	for i in jobs.size():
		jobs[i].set_pressed_no_signal(i == job)
	undo.disabled = not can_undo
	restart.disabled = not can_undo


# --- The visit ------------------------------------------------------------------------------------------------------------

func _make_talk() -> void:
	talk = _layer()
	marks = BreathMarks.new()
	talk.add_child(marks)
	marks.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var ground := StyleBoxFlat.new() # a quiet ground: behind the words there may be a clock, or a lamp
	ground.bg_color = Color(GameTheme.NIGHT, 0.82)
	ground.set_corner_radius_all(6)
	ground.content_margin_left = 22
	ground.content_margin_right = 22
	ground.content_margin_top = 6
	ground.content_margin_bottom = 9
	_speech = PanelContainer.new()
	_speech.add_theme_stylebox_override("panel", ground)
	_speech.mouse_filter = MOUSE_FILTER_IGNORE
	talk.add_child(_speech)
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", -2)
	both.mouse_filter = MOUSE_FILTER_IGNORE
	_speech.add_child(both)
	_who = _label("Label", 16, both)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said = _label("Sign", 30, both)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hush = _label("Sign", 24, talk)
	_hush.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hush.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_hush.offset_top = -84
	_hush.offset_bottom = -50
	_teach_talk = _label("Label", 20, talk)
	_teach_talk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_teach_talk.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_teach_talk.offset_top = -earth() - 40
	_teach_talk.offset_bottom = -earth() - 12
	_teach_talk.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.12, 0.8))
	_teach_talk.add_theme_constant_override("outline_size", 7)
	notebook = PaperSheet.new(Vector4(22, 16, 18, 18), PaperSheet.TORN)
	talk.add_child(notebook)
	notebook.custom_minimum_size = Vector2(300, 0)
	_notes = VBoxContainer.new()
	notebook.add_child(_notes)
	notebook.visible = false
	_count = _label("Label", 18, talk)
	_count.position = Vector2(26, 18)
	_count.add_theme_stylebox_override("normal", ground)
	for i in 5: # the last one that is shown is to say nothing
		var c := AnswerCard.new()
		c.pressed.connect(func() -> void: answer_picked.emit(i))
		c.gui_input.connect(func(e: InputEvent) -> void: # a mouse that only rests there has no say
			if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative != Vector2.ZERO:
				answer_pointed.emit(i))
		talk.add_child(c)
		cards.append(c)
	hold = KeyButton.new("Space", "Hold your breath, all of you")
	hold.focus_mode = FOCUS_NONE
	talk.add_child(hold)
	hold.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	hold.offset_left = 24
	hold.offset_top = -50
	_menu_button(talk)
	talk.visible = false


func begin_talk(v: Visit) -> void:
	build.visible = false
	talk.visible = true
	marks.visit = v
	_writes = 0.0
	show_notes(v)
	_writes = 0.0
	refresh_talk(v, 0, 0.0)


## Every frame of a visit. at: the answer that the keyboard points at.
func refresh_talk(v: Visit, at: int, dt: float) -> void:
	_writes = maxf(0.0, _writes - dt)
	notebook.visible = _writes > 0.0
	if notebook.visible: # never over him
		var him: float = marks.him.call().x if marks.him.is_valid() else 0.0
		if absf(him - (notebook.position.x + 150.0)) < 260.0 or notebook.position.y < 50.0:
			notebook.position = Vector2(Touch.inset(24.0).x if him > size.x / 2 else size.x - 306.0 - Touch.inset(24.0).z, 64.0)
	_said.text = FarmTalk.line(v.said.id)
	_speech.visible = v.said.id != &"" and v.speaks()
	_speech.reset_size()
	_speech.position = Vector2(roundf((size.x - _speech.size.x) / 2.0), (14.0 if not Touch.compact else 4.0) + Touch.margins.y)
	_who.text = "" if v.said.id == &"" else "He says" if v.said.who == &"officer" else "You say"
	var counts := v.counts()
	marks.visible = counts
	hold.visible = counts and not (Touch.compact and not v.answers.is_empty()) # the picture itself does it too
	var noisy := FarmTalk.of("covers", v.covered_by()) if v.covered_by() != &"" else ""
	_hush.text = "" if not counts else noisy if noisy else "He goes still" if v.listening == &"soon" else "He listens" if v.listening == &"now" else ""
	var n := v.answers.size()
	var wide := AnswerCard.WIDE + 12.0
	var quiet := AnswerCard.QUIET
	var middle := size.x / 2
	if Touch.on and n > 0: # as wide as there is room for, with the ring beside them
		var room := size.x - Touch.inset(10.0).x - Touch.inset(10.0).z - 56.0
		quiet = AnswerCard.QUIET if not Touch.compact else clampf(size.x * 0.15, 118.0, 142.0)
		wide = minf(wide, (room - quiet) / n)
		middle += 28.0
	var all := wide * n + quiet
	for i in cards.size():
		cards[i].visible = n > 0 and i <= n
		if not cards[i].visible:
			continue
		cards[i].position = Vector2(middle - all / 2.0 + wide * i, size.y - earth() + 4)
		cards[i].size.x = quiet if i == n else wide - 12.0
		cards[i].chosen = i == at and not Touch.on
		if i == n:
			if cards[i].says != FarmTalk.all().quiet[0] or cards[i].key != i + 1:
				cards[i].fill(i + 1, FarmTalk.all().quiet[0], FarmTalk.all().quiet[1], "")
		else:
			var id: StringName = v.answers[i].id
			if cards[i].says != FarmTalk.line(id) or cards[i].key != i + 1:
				var lie: StringName = v.foresee(i).against
				var word := FarmTalk.of("clues", lie)
				var again: Array = v.foresee(i).creaks.filter(func(b: int) -> bool: return v.creaked(b) > 0)
				cards[i].fill(i + 1, FarmTalk.line(id), FarmTalk.does(id), ("" if again.is_empty() else "Board %d creaks a second time" % (again[0] + 1)) if lie == &"" else "Not now. She has to cough" if id == &"look_there" else "He has heard something" if word == "" else word + " says otherwise")
	marks.ring = v.answer_left if n > 0 else 0.0
	marks.ring_at = Vector2(middle - all / 2.0 - 34.0, size.y - earth() + 58)
	var up := earth() if n > 0 else 100.0 + (Touch.margins.w if not Touch.compact else 0.0) # over the answers, or over the word that he listens
	_teach_talk.offset_top = -up - 40
	_teach_talk.offset_bottom = -up - 12
	marks.low = size.y - earth() - 16.0 if n > 0 else INF


func teach(words: String) -> void:
	_teach_talk.text = Touch.words(words)


func show_notes(v: Visit) -> void:
	for c in _notes.get_children():
		c.queue_free()
	var head := _label("Label", 14, _notes, "His notebook")
	head.add_theme_color_override("font_color", PaperSheet.FAINT)
	_writes = 6.0
	_count.visible = not v.notes.is_empty()
	_count.text = "He has written %d of %d" % [v.notes.size(), Visit.LINES]
	for i in v.notes.size():
		var l := _label("Label", 18, _notes, FarmTalk.note(v.notes[i], i))
		l.add_theme_color_override("font_color", PaperSheet.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 254
	notebook.reset_size()


# --- Cards and menu ----------------------------------------------------------------------------------------------------------

func _make_card() -> void:
	card = PaperSheet.new()
	add_child(card)
	card.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	card.offset_left = 80
	card.grow_vertical = GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	_title = _label("Sign", 52, box)
	_title.add_theme_color_override("font_color", PaperSheet.INK)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = 430
	_words = _label("Label", 18, box)
	_words.add_theme_color_override("font_color", PaperSheet.INK)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = 430
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	card_go = Button.new()
	card_go.theme_type_variation = "InkButton"
	card_go.pressed.connect(func() -> void: go_pressed.emit())
	row.add_child(card_go)
	card_other = _plain("", row, func() -> void: other_pressed.emit())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		card_other.add_theme_color_override(c, PaperSheet.INK)
	card.visible = false


## high: at the top of the window, where it covers nobody under the floor.
func open_card(title: String, words: String, go: String, other := "", high := false) -> void:
	_title.text = title
	_words.text = words
	card_go.text = go
	card_other.text = other
	card_other.visible = other != ""
	card.visible = true
	card_go.grab_focus(true)
	for i in 2: # the words only know how high they are once they know how wide
		card.reset_size()
		card.position.y = _card_top(high)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	card.reset_size()
	card.position.y = _card_top(high)


func _card_top(high: bool) -> float:
	return 40.0 if high and not Touch.compact else roundf((size.y - card.size.y) / 2.0)


func dim(much: float) -> void:
	_shade.color.a = much


func _make_pause() -> void:
	pause = PlankBoard.new()
	add_child(pause)
	pause.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	pause.offset_right = 520 + Touch.margins.x
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	pause.add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.offset_left = 56 + Touch.margins.x
	for m: Array in [["Go on", func() -> void: pause_closed.emit()], ["Begin the visit again", func() -> void: again_pressed.emit()],
			["Settings", func() -> void: settings.open()], ["Where to hide", func() -> void: places_pressed.emit()]]:
		var b := WordButton.new(m[0], 36)
		b.pressed.connect(m[1])
		box.add_child(b)
	pause.visible = false
