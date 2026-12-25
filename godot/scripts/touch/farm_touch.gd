class_name FarmTouch
extends Control
## The farmhouse for fingers, as TouchHud is for the places to hide: room for a finger everywhere, and on a phone the jobs on the
## right and his long list folded up. Only for FarmHud.

const RAIL := 104.0

var hud: FarmHud
var open := true
var held := -1 ## The line of his list that was tapped.
var tab: Button
var _scroll: ScrollContainer
var _dock: Control


func _init(hud_: FarmHud) -> void:
	hud = hud_
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_priority = 1
	_dock = hud.jobs[0].get_parent()
	for b in hud.jobs: # which one is in hand, on ground on which it can be read
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var on := state.contains("pressed")
			b.add_theme_stylebox_override(state, GameTheme._box(Color("4a5563") if on else Color(GameTheme.EARTH, 0.82), 5, Vector4(8, 3, 8, 4)))
	for i in hud.lines.size():
		hud.lines[i].pressed.connect(func() -> void: hold(-1 if held == i else i))
		hud.lines[i].mouse_filter = MOUSE_FILTER_PASS
	hud.hold.button_down.connect(func() -> void: _breath(true))
	hud.hold.button_up.connect(func() -> void: _breath(false))
	if Touch.compact:
		_phone()
	Touch.bus.changed.connect(_fit)
	resized.connect(_fit)
	_fit()


signal breath(on: bool)


func _breath(on: bool) -> void:
	breath.emit(on)


## Holds one line up against the kitchen, or lets go of it.
func hold(line: int) -> void:
	if line != held:
		held = line
		hud.line_pointed.emit(line)


func unpin() -> void:
	hold(-1)
	open = open and not Touch.compact


func _phone() -> void:
	hud._minutes.add_theme_font_size_override("font_size", 44)
	hud._left.add_theme_font_size_override("font_size", 14)
	hud._said.add_theme_font_size_override("font_size", 23)
	hud._who.add_theme_font_size_override("font_size", 14)
	hud._count.add_theme_font_size_override("font_size", 15)
	hud.come.add_theme_font_size_override("font_size", 20)
	hud._title.add_theme_font_size_override("font_size", 36)
	hud._words.add_theme_font_size_override("font_size", 16)
	for l: Label in [hud._title, hud._words]:
		l.custom_minimum_size.x = 600
	hud._teach.add_theme_font_size_override("font_size", 16)
	hud._teach.add_theme_stylebox_override("normal", GameTheme._box(Color(GameTheme.NIGHT, 0.82), 6, Vector4(12, 5, 12, 6)))
	for b: Button in [hud.undo, hud.restart]: # they stand before the cellar
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, GameTheme._box(Color(GameTheme.EARTH, 0.82), 5, Vector4(10, 3, 10, 4)))
	_dock.add_theme_constant_override("separation", 2)
	for b in hud.jobs:
		b.custom_minimum_size = Vector2(RAIL, Touch.finger())
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_constant_override("line_spacing", -3)
	hud._tells.add_theme_font_size_override("font_size", 15)
	hud._tells.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud._tells.grow_vertical = GROW_DIRECTION_BEGIN
	hud._tells.add_theme_stylebox_override("normal", GameTheme._box(Color(GameTheme.NIGHT, 0.82), 6, Vector4(12, 5, 12, 6)))
	tab = Button.new()
	tab.theme_type_variation = "InkButton"
	for state: String in ["normal", "hover", "pressed"]:
		tab.add_theme_stylebox_override(state, GameTheme._box(PaperSheet.DIM, 3, Vector4(12, 6, 14, 8)))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		tab.add_theme_color_override(c, PaperSheet.INK)
	tab.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	tab.add_theme_font_size_override("font_size", 15)
	tab.pressed.connect(func() -> void: open = not open)
	hud.build.add_child(tab)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hud.build.add_child(_scroll)
	hud._list.reparent(_scroll, false)
	hud._list.mouse_filter = MOUSE_FILTER_PASS
	hud.lines[0].get_parent().mouse_filter = MOUSE_FILTER_PASS
	(hud.lines[0].get_parent().get_child(0) as Control).visible = false # the fold says it


func _fit() -> void:
	var low := Touch.compact
	var m := Touch.inset(10.0 if low else 20.0)
	hud._minutes.position = Vector2(m.x + 4, -4.0 if low else 6.0 + m.y - 20.0)
	hud._left.position = hud._minutes.position + (Vector2(58, 11) if low else Vector2(84, 22))
	var right := hud.come.get_parent() as Control
	right.offset_right = -m.z - (RAIL + 12.0 if low else 0.0)
	right.offset_left = right.offset_right
	right.offset_top = -Touch.finger() - m.w - (4.0 if low else 14.0)
	right.offset_bottom = -m.w - (0.0 if low else 10.0)
	if low:
		_dock.set_anchors_preset(PRESET_TOP_RIGHT)
		_dock.offset_right = -m.z
		_dock.offset_left = -m.z - RAIL
		_dock.offset_top = Touch.finger() + 6.0
		hud._tells.offset_left = m.x
		hud._tells.offset_right = m.x + minf(640.0, hud.size.x - m.x - m.z - RAIL - 16.0)
		hud._tells.offset_bottom = -Touch.dock() - 4.0
		hud._tells.offset_top = hud._tells.offset_bottom
	else:
		_dock.offset_left = m.x
		_dock.offset_top = -72.0 - m.w
		_dock.offset_bottom = -m.w
		hud._list.position = Vector2(m.x, 100.0 + Touch.margins.y)
		hud._tells.offset_left = m.x + 4
		hud._tells.offset_top = -104.0 - m.w
	hud._count.position = Vector2(m.x, (4.0 if low else 18.0) + Touch.margins.y)
	hud._hush.offset_bottom = -(22.0 if low else 50.0) - Touch.margins.w
	hud._hush.offset_top = hud._hush.offset_bottom - 34.0
	hud.hold.offset_left = m.x
	hud.hold.offset_bottom = -m.w
	hud.hold.offset_top = hud.hold.offset_bottom - Touch.finger()
	hud.card.offset_left = maxf(80.0, m.x + 10.0) if not low else m.x + 24.0


func _process(_dt: float) -> void:
	if not hud.build.visible:
		held = -1
		open = true
		return
	for i in hud.lines.size():
		hud.lines[i].modulate = Color(1, 1, 1, 1.0 if held < 0 or i == held else 0.5)
	if not Touch.compact:
		return
	hud._tells.visible = hud._tells.text != "" and not (open and held < 0) # one or the other, there is no room for both
	for i in hud.lines.size():
		hud.lines[i].visible = held < 0 or i == held
	tab.visible = held < 0
	tab.text = "What he will do  –" if open else "What he will do  (%d)" % hud.lines.size()
	tab.reset_size()
	tab.position = Vector2(Touch.inset(10.0).x, Touch.finger() + 4.0)
	_scroll.visible = open or held >= 0
	var top := tab.position.y + (tab.size.y - 4.0 if held < 0 else 0.0)
	var tall: float = hud._list.get_combined_minimum_size().y
	_scroll.position = Vector2(tab.position.x, top)
	_scroll.size = Vector2(hud._list.get_combined_minimum_size().x + 12.0, minf(tall, hud.size.y - top - Touch.dock() - 4.0 - (56.0 if held >= 0 else 0.0)))
	hud._teach.text = Touch.words(hud._teach.text)
	hud._teach.position = Vector2(tab.position.x + (tab.size.x + 14.0), tab.position.y + 6.0)


## Does something lie here that can be pressed?
func over(at: Vector2) -> bool:
	for c: Control in hud.find_children("*", "Control", true, false):
		if (c.mouse_filter == MOUSE_FILTER_STOP or c.mouse_filter == MOUSE_FILTER_PASS and (c is BaseButton or c is ScrollContainer)) and c.is_visible_in_tree() and c.get_global_rect().has_point(at):
			return true
	return false
