class_name WordButton
extends Button
## A word to choose, with a chalk line that is drawn under it when the mouse or the keyboard comes near.

var small := "" : ## A quieter line under the word.
	set(v):
		if v != small:
			small = v
			if Touch.on: # the word makes room for it
				var room := StyleBoxEmpty.new()
				room.content_margin_bottom = 17.0 if v else 0.0
				for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
					add_theme_stylebox_override(state, room)
			update_minimum_size()
			queue_redraw()

var _seed := 0
var _lit := 0.0


func _init(text_: String = "", size_: int = 30) -> void:
	text = text_
	theme_type_variation = "WordButton"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_font_size_override("font_size", size_)
	_seed = text_.hash() % 997


func _ready() -> void:
	set_process(false)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(set_process.bind(true))


func _process(dt: float) -> void:
	var to := 1.0 if chosen() else 0.0
	_lit = move_toward(_lit, to, dt * (6.0 if to > _lit else 9.0))
	queue_redraw()
	if _lit == to:
		set_process(false)


func chosen() -> bool:
	return not disabled and (is_hovered() or has_focus(true))


func _word() -> Vector2:
	var f := get_theme_font("font")
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size"))


func _draw() -> void:
	var w := _word()
	if Touch.on and small == "": # it is higher than the word
		draw_set_transform(Vector2(0, (size.y - w.y) * 0.5))
	if _lit > 0.0:
		Chalk.line(self, Vector2(1, w.y - 1), Vector2(w.x + 6, w.y - 3), Chalk.WHITE, 3.0, _seed, _lit)
	if small:
		draw_string(GameTheme.TEXT, Vector2(1, size.y - (5 if not Touch.on else 7)), small, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GameTheme.MOON if _lit > 0.5 else GameTheme.MOON_DIM)
