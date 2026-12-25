class_name TickRow
extends Button
## Something that is on or off: its name, what it does, and a box to tick.

const BOX := 22.0

var label := ""
var hint := ""
var _on := 0.0


func _init(label_: String = "", hint_: String = "") -> void:
	label = label_
	hint = hint_
	accessibility_name = label_
	toggle_mode = true
	theme_type_variation = "KeyButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(300, 50 if hint_ else 34)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(queue_redraw)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _ready() -> void:
	_on = 1.0 if button_pressed else 0.0


func _process(dt: float) -> void:
	var to := 1.0 if button_pressed else 0.0
	if _on != to:
		_on = move_toward(_on, to, dt * 6.0)
		queue_redraw()


func _draw() -> void:
	if Touch.on:
		draw_set_transform(Vector2(0, (size.y - (50.0 if hint else 34.0)) * 0.5))
	var lit := is_hovered() or has_focus(true)
	var ink := Chalk.WHITE if lit else GameTheme.MOON
	var box := Rect2(2, 6, BOX, BOX)
	var edge := Chalk.WHITE if lit else GameTheme.MOON_DIM
	var c: Array[Vector2] = [box.position, box.position + Vector2(BOX, 0), box.end, box.position + Vector2(0, BOX)]
	for i in 4:
		Chalk.line(self, c[i], c[(i + 1) % 4], edge, 2.6 if lit else 1.8, i + 3)
	if _on > 0.0:
		Chalk.tick(self, box.get_center() + Vector2(1, -2), 24.0, Chalk.WHITE, 3.6, 11, _on)
	draw_string(GameTheme.TEXT_STRONG, Vector2(38, 23), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	if hint:
		draw_string(GameTheme.TEXT, Vector2(38, 43), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GameTheme.MOON_DIM)
