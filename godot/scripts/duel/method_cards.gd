class_name MethodCards
extends VBoxContainer
## While building: what the other one can do in this place, as pictures with a price and one line each. Pointing at one shows
## its reach on the place itself. Folded it is only a row of pictures, for whoever knows them.

signal pointed(method: String) ## "" when none is.
signal folded(on: bool)

const TALL := 46.0

var fold := false:
	set(v):
		if v != fold:
			fold = v
			_fill()
var place := ""
var _head: Button
var _rows: BoxContainer
var _foot: Label


class Row extends Control:
	var method := {}
	var small := false
	var over := false

	func _init(m: Dictionary, small_: bool) -> void:
		method = m
		small = small_
		custom_minimum_size = Vector2(44, 52) if small else Vector2(0, TALL)
		size_flags_horizontal = SIZE_EXPAND_FILL
		mouse_filter = MOUSE_FILTER_STOP
		tooltip_text = "%s, %d min. %s" % [m.name, m.price, DuelWords.SHORT[m.method]] if small else ""
		accessibility_name = "%s, %d minutes. %s" % [m.name, m.price, DuelWords.SHORT[m.method]]

	func point(on: bool) -> void:
		over = on
		queue_redraw()

	func _draw() -> void:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.MOON, 0.15 if over else 0.045)
		b.set_corner_radius_all(4)
		draw_style_box(b, Rect2(Vector2(0, 1), size - Vector2(0, 2)))
		if small:
			MethodIcon.draw(self, method.method, Vector2(size.x / 2 - 18, 2), 1.0)
			draw_string(GameTheme.SIGN, Vector2(0, 50), str(int(method.price)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, GameTheme.MOON if over else GameTheme.MOON_DIM)
			return
		MethodIcon.draw(self, method.method, Vector2(6, 5), 1.0)
		draw_string(GameTheme.SIGN, Vector2(52, 20), method.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameTheme.MOON)
		draw_string(GameTheme.TEXT, Vector2(52, 37), DuelWords.SHORT[method.method], HORIZONTAL_ALIGNMENT_LEFT, size.x - 56, 13, GameTheme.MOON if over else GameTheme.MOON_DIM)
		draw_string(GameTheme.SIGN, Vector2(size.x - 70, 20), "%d min" % method.price, HORIZONTAL_ALIGNMENT_RIGHT, 62, 15, GameTheme.MOON_DIM)


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_head = Button.new()
	_head.theme_type_variation = "KeyButton"
	_head.custom_minimum_size.y = 28
	_head.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_head.pressed.connect(func() -> void:
		fold = not fold
		folded.emit(fold))
	_head.draw.connect(_draw_head)
	add_child(_head)
	_rows = VBoxContainer.new()
	add_child(_rows)
	_foot = Label.new()
	_foot.theme_type_variation = "Quiet"
	_foot.add_theme_font_size_override("font_size", 13)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_foot)


func show_place(id: String) -> void:
	if id != place:
		place = id
		_fill()


func _fill() -> void:
	pointed.emit("")
	remove_child(_rows)
	_rows.queue_free()
	_rows = HBoxContainer.new() if fold else VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	add_child(_rows)
	move_child(_rows, 1)
	for m in Duel.methods(place):
		var r := Row.new(m, fold)
		r.mouse_entered.connect(func() -> void:
			r.point(true)
			pointed.emit(m.method))
		r.mouse_exited.connect(func() -> void:
			r.point(false)
			pointed.emit(""))
		_rows.add_child(r)
	_foot.text = "They have %d minutes for both places. Point at one to see its reach." % int(Duel.SEARCH_MINUTES)
	_foot.visible = not fold
	_head.accessibility_name = "What they bring"
	_head.queue_redraw()


func _draw_head() -> void:
	var ink := GameTheme.MOON if _head.is_hovered() else GameTheme.MOON_DIM
	_head.draw_string(GameTheme.SIGN, Vector2(2, 20), "What they bring" if fold else "What they bring to find you", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
	var c := Vector2(_head.size.x - 12, 14)
	var up := -1.0 if fold else 1.0
	_head.draw_polyline([c + Vector2(-5, 2.5 * up), c + Vector2(0, -2.5 * up), c + Vector2(5, 2.5 * up)], ink, 2.0, true)
