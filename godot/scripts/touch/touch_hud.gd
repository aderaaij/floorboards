class_name TouchHud
extends Control
## The interface of Hud, laid out for fingers. On a tablet it stays where it was, with room for a finger everywhere. On a phone
## the jobs stand on the right, under the thumb, and his list folds up. It only moves what Hud made; what things say and do is
## decided where it always was.

const RAIL := 128.0 ## How wide the jobs are on a phone.

var hud: Hud
var open := true ## His list on a phone, while building.
var tab: Button ## What is left of it when it is folded.
var _rail: Control
var _top: Control
var _scroll: ScrollContainer ## Two patrols can have more lines than a phone is high.
var _sheet: MarginContainer
var _was := "" ## Which part of the game the list was laid out for.


func _init(hud_: Hud) -> void:
	hud = hud_
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_priority = 1
	_top = hud.clock.get_parent().get_parent()
	tab = Button.new()
	tab.theme_type_variation = "InkButton"
	for state: String in ["normal", "hover", "pressed"]:
		var b := GameTheme._box(PaperSheet.DIM, 3, Vector4(12, 6, 14, 8))
		tab.add_theme_stylebox_override(state, b)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tab.add_theme_color_override(c, PaperSheet.INK)
	tab.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	tab.add_theme_font_size_override("font_size", 15)
	tab.pressed.connect(func() -> void:
		open = not open
		_list())
	tab.visible = false
	add_child(tab)
	hud.pressure.visible = not Touch.compact
	hud.air_info.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.is_pressed() and hud.air_info.get_meta("hint", "") != "":
			hud.say(hud.air_info.get_meta("hint")))
	_layers()
	if Touch.compact:
		_phone()
	_menu()
	Touch.bus.changed.connect(_fit)
	resized.connect(_fit) # which comes after the other one
	_fit()


## What stays where it is for as long as the scene lasts.
func _phone() -> void:
	hud.minutes.add_theme_font_size_override("font_size", 44)
	hud.minutes.custom_minimum_size.y = 40
	hud.clock.custom_minimum_size.x = 0
	hud.minutes_label.add_theme_font_size_override("font_size", 14)
	hud.air_number.add_theme_font_size_override("font_size", 30)
	hud.air_number.custom_minimum_size.y = 40
	hud.air_text.add_theme_font_size_override("font_size", 14)
	hud.night_title.add_theme_font_size_override("font_size", 19)
	hud.night_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	(hud.clock.get_parent() as BoxContainer).add_theme_constant_override("separation", 18)
	(hud.pressure.get_parent() as BoxContainer).add_theme_constant_override("separation", 6)
	# The jobs, from the dock to the side.
	_rail = Control.new()
	_rail.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_rail)
	hud._chrome.append(_rail)
	var back := Panel.new() # quiet ground, so that the words can be read before a wall as before the sky
	back.mouse_filter = MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", GameTheme._box(Color(GameTheme.EARTH, 0.78), 8, Vector4.ZERO))
	_rail.add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hud._jobs_row.reparent(_rail, false)
	hud._jobs_row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hud._jobs_row.add_theme_constant_override("separation", 0)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	hud.dock_build.add_child(gap)
	hud.dock_build.move_child(gap, 1)
	hud.restart.visible = false # in the menu
	hud.come.add_theme_font_size_override("font_size", 20)
	hud.result_title.add_theme_font_size_override("font_size", 26)
	hud.result_hint.add_theme_font_size_override("font_size", 15)
	hud.onward.add_theme_font_size_override("font_size", 20)
	hud.air_box.custom_minimum_size.x = 140
	(hud.dock_result as BoxContainer).add_theme_constant_override("separation", 14)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 8
	hud.add_child(_scroll)
	hud.move_child(_scroll, hud.checks.get_index())
	_sheet = MarginContainer.new() # the paper is a little larger than what is written on it
	_sheet.mouse_filter = MOUSE_FILTER_PASS
	for side: Array in [["left", 6], ["top", 10], ["right", 14], ["bottom", 18]]:
		_sheet.add_theme_constant_override("margin_" + side[0], side[1])
	_scroll.add_child(_sheet)
	hud.checks.reparent(_sheet, false)
	hud.checks.mouse_filter = MOUSE_FILTER_PASS
	_card()


## Nearer, which layer it is, further in: side by side, each for a finger. The small drawing is only looked at.
func _layers() -> void:
	var row := hud.layers as BoxContainer
	var box := hud.layer_name.get_parent()
	for c: Control in [hud.go_out, hud.layer_name, hud.go_in]:
		c.reparent(row, false)
		c.size_flags_vertical = SIZE_SHRINK_CENTER
	box.queue_free()
	row.add_theme_constant_override("separation", 8)
	hud.layer_name.add_theme_font_size_override("font_size", 18)
	hud.layer_name.custom_minimum_size.x = 84
	hud.layer_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.picker.mouse_filter = MOUSE_FILTER_IGNORE
	hud.picker.visible = not Touch.compact
	row.set_anchors_preset(PRESET_TOP_LEFT)


## The order for the night in two columns: who comes and what to press on the left, what he will do on the right.
func _card() -> void:
	var box := hud.card_text.get_parent()
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	hud.card_paper.add_child(row)
	box.reparent(row, false)
	(box as BoxContainer).add_theme_constant_override("separation", 7)
	(box as Control).size_flags_vertical = SIZE_SHRINK_CENTER
	var side := VBoxContainer.new()
	side.mouse_filter = MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 9)
	side.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(side)
	hud.card_list.reparent(side, false)
	hud.card_list.custom_minimum_size.x = 300
	hud.card_title.add_theme_font_size_override("font_size", 38)
	hud.card_title.add_theme_constant_override("line_spacing", -8)
	hud.card_title.custom_minimum_size.x = 330
	hud.card_text.add_theme_font_size_override("font_size", 16)
	hud.card_text.add_theme_constant_override("line_spacing", 1)
	hud.card_text.custom_minimum_size.x = 330
	hud.card_go.add_theme_font_size_override("font_size", 21)


func _menu() -> void:
	var words: Array[Node] = hud._menu.get_children()
	if not Touch.compact:
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 0)
	hud._menu.add_child(grid)
	for w in words:
		if w is WordButton:
			(w as WordButton).add_theme_font_size_override("font_size", 23)
			w.reparent(grid, false)
		else:
			(w as Label).add_theme_font_size_override("font_size", 40)
	var again := WordButton.new("Restart night", 23)
	again.pressed.connect(func() -> void:
		hud.resumed.emit()
		hud.restart_pressed.emit())
	grid.add_child(again)
	grid.move_child(again, 1)
	hud.pause.visibility_changed.connect(func() -> void:
		again.text = hud.restart.text
		again.visible = hud.dock_build.visible and not hud.restart.disabled)
	for l in hud._sure.get_children():
		if l is Label:
			(l as Label).add_theme_font_size_override("font_size", 40 if l.get_index() == 0 else 16)
			(l as Control).custom_minimum_size.x = 420 if l.get_index() > 0 else 0


## The safe area, and everything that hangs on it.
func _fit() -> void:
	var m := Touch.inset(10.0 if Touch.compact else 24.0)
	for side: Array in [["left", m.x], ["right", m.z], ["top", (2.0 if Touch.compact else 6.0) + Touch.margins.y]]:
		_top.add_theme_constant_override("margin_" + side[0], roundi(side[1]))
	for dock: Control in [hud.dock_build, hud.dock_search, hud.dock_result]:
		var box := dock.get_parent() as MarginContainer
		box.add_theme_constant_override("margin_left", roundi(m.x))
		box.add_theme_constant_override("margin_right", roundi(m.z + (RAIL + 12.0 if Touch.compact and dock == hud.dock_build else 0.0)))
		box.add_theme_constant_override("margin_bottom", roundi(m.w if Touch.compact else 8.0 + Touch.margins.w))
		box.offset_top = -Touch.dock()
		box.grow_vertical = GROW_DIRECTION_BEGIN
	if not Touch.compact:
		hud.checks.position = Vector2(m.x - 4.0, 106.0 + Touch.margins.y)
	tab.position = Vector2(m.x, 54)
	hud.note.offset_bottom = -Touch.dock() - 10
	hud.note.offset_top = hud.note.offset_bottom
	if _rail:
		var top := Touch.finger() + 4.0
		_rail.position = Vector2(hud.size.x - m.z - RAIL, top)
		_rail.size = Vector2(RAIL, hud.size.y - m.w - top)
	var board: Control = hud._menu.get_parent().get_parent()
	if Touch.compact:
		board.offset_right = minf(hud.size.x, 640.0 + Touch.margins.x)
		(hud._menu.get_parent() as Control).offset_left = 34.0 + Touch.margins.x
	(hud._chrome[0] as Control).offset_bottom = 150.0 if not Touch.compact else 84.0 # the dark behind the words
	(hud._chrome[1] as Control).offset_top = -Touch.dock() - (56.0 if not Touch.compact else 26.0)
	if Touch.compact:
		hud._card_box.anchor_left = 0.5
		hud._card_box.anchor_right = 0.5
		hud._card_box.offset_left = 0.0
		hud._card_box.offset_right = 0.0
		hud._card_box.grow_horizontal = GROW_DIRECTION_BOTH


## The part of the picture with nothing on it.
func clear_part() -> Rect2:
	var m := Touch.inset(10.0)
	var side := RAIL + 8.0 if Touch.compact and hud.dock_build.visible else 0.0
	var top := Touch.finger() + 6.0 if Touch.compact else 92.0 + Touch.margins.y
	return Rect2(m.x, top, hud.size.x - m.x - m.z - side, hud.size.y - top - Touch.dock() - 6.0)


## How far the middle of the free part lies beside that of the window. The camera goes along.
func off_centre() -> float:
	return -(RAIL + 8.0 + Touch.inset(10.0).z - Touch.inset(10.0).x) * 0.5 if Touch.compact else 0.0


## Does something lie here that can be pressed? Then the finger is not for the picture.
func over(at: Vector2) -> bool:
	for c: Control in hud.find_children("*", "Control", true, false):
		if (c.mouse_filter == MOUSE_FILTER_STOP or c.mouse_filter == MOUSE_FILTER_PASS and (c is BaseButton or c is ScrollContainer)) and c.is_visible_in_tree() and c.get_global_rect().has_point(at):
			return true
	return false


## The finger goes to the picture: what was pointed out of his list goes, and the list makes room.
func unpin() -> void:
	hud.checks.pin(null)
	if Touch.compact and open:
		open = false
		_list()


func _process(_dt: float) -> void:
	var now := "build" if hud.dock_build.visible else "search" if hud.dock_search.visible else "result"
	if _rail:
		_rail.visible = now == "build"
		_seat_jobs()
		if now != "build":
			hud.layers.visible = false
	if Touch.compact: # among the settings, and on the card
		hud.pressure.visible = false
		hud.night_brief.visible = false
	if now != _was:
		if now == "build":
			open = true
		elif now == "result":
			open = false
		_was = now
	_list()
	_seat_layers()


## On a phone: all of his list, the one line that is held up against the hideout, or only its name.
func _list() -> void:
	var list := hud.checks
	if not Touch.compact:
		return
	var part: Variant = list.pinned if list.pinned else null
	if _was == "search":
		part = list.running()
		list.show_only(part)
		tab.visible = false
		_seat_list(34.0)
		return
	var wrong := list.failed() if _was == "result" and part == null and not open else null # what went wrong is always there to read
	list.show_only(wrong if wrong else part if part or not open else list)
	tab.visible = list.visible and part == null and not list.is_blank()
	tab.text = "%s  (%d)" % [list.heading(), list.count()] if not open else list.heading() + "  –"
	tab.reset_size()
	tab.modulate.a = hud._chrome_in
	_seat_list(Touch.finger() + 4.0 + (tab.size.y - 6.0 if tab.visible and (open or wrong) else 0.0))


func _seat_list(top: float) -> void:
	_scroll.visible = hud.checks.visible and not hud.checks.is_empty_now()
	if not _scroll.visible:
		return
	var tall := _sheet.get_combined_minimum_size().y
	_scroll.position = Vector2(Touch.inset(10.0).x, top)
	_scroll.size = Vector2(CheckList.room() + 20.0, minf(tall, hud.size.y - top - (Touch.dock() + 4.0 if _was == "build" else Touch.dock() + 40.0)))


## Every job is as high as a finger. On the lowest phones seven of them are a little less, rather than the last one hanging out.
func _seat_jobs() -> void:
	var tall := job_height(_rail.size.y, hud.tools.size())
	for b in hud.tools:
		if b.custom_minimum_size.y != tall:
			b.custom_minimum_size.y = tall


static func job_height(room: float, jobs: int) -> float:
	return minf(Touch.finger(), floorf(room / maxi(jobs, 1))) # a box rounds up, and that seven times


func _seat_layers() -> void:
	var row := hud.layers as Control
	if not row.visible:
		return
	row.reset_size()
	if Touch.compact:
		row.position = Vector2(hud.undo.global_position.x + hud.undo.size.x + 16.0, hud.size.y - Touch.inset(10.0).w - row.size.y)
	else:
		row.position = Vector2(hud.size.x - Touch.inset(24.0).z - row.size.x, hud.size.y - Touch.dock() - row.size.y - 6.0)
