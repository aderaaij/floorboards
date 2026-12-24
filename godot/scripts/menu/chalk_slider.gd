class_name ChalkSlider
extends HSlider
## From nothing to all: a chalk line, thick as far as it goes.


func _init() -> void:
	min_value = 0.0
	max_value = 1.0
	step = 0.05
	custom_minimum_size = Vector2(230, 34)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var nothing := StyleBoxEmpty.new()
	for part: String in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
		add_theme_stylebox_override(part, nothing)
	var hidden := GradientTexture2D.new() # room for the knob, which draws itself
	hidden.width = 18
	hidden.height = 18
	hidden.gradient = Gradient.new()
	hidden.gradient.colors = [Color.TRANSPARENT, Color.TRANSPARENT]
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(part, hidden)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(queue_redraw)


func _draw() -> void:
	var y := size.y / 2
	var lit := has_focus(true) or get_global_rect().has_point(get_global_mouse_position())
	var x := 9.0 + (size.x - 18.0) * value
	Chalk.line(self, Vector2(4, y), Vector2(size.x - 4, y), Color(GameTheme.MOON_FAINT, 0.75), 1.5, 5)
	Chalk.line(self, Vector2(4, y), Vector2(x, y), Chalk.WHITE, 5.0, 7)
	draw_circle(Vector2(x, y), 8.0 if lit else 6.5, Chalk.WHITE, true, -1, true)
	if lit:
		Chalk.ring(self, Vector2(x, y), Vector2(13, 13), Chalk.WHITE, 2.0, 3)
