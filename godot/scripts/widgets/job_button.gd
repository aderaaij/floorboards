class_name JobButton
extends Button
## One job in the dock: its key, its picture, its name and what it costs.

var job: int
var needs_tile := true
var label := ""
var key := 1
var cost := "":
	set(v):
		if v != cost:
			cost = v
			queue_redraw()
var short_of_time := false:
	set(v):
		if v != short_of_time:
			short_of_time = v
			queue_redraw()
var spoil := 0:
	set(v):
		if v != spoil:
			spoil = v
			queue_redraw()


var quiet := false ## Not needed yet: it is there, and it works, but it does not ask for anything.
var _lift := 0.0 ## The picture rises a little under the mouse, and sinks when it is pressed.


func _process(dt: float) -> void:
	var to := -1.0 if is_pressed() and is_hovered() and not toggle_mode else 1.0 if is_hovered() or button_pressed else 0.0
	if _lift != to:
		_lift = move_toward(_lift, to, dt * 11.0)
		queue_redraw()
	var strong := 0.4 if quiet and to <= 0.0 and not has_focus() else 1.0
	if self_modulate.a != strong:
		self_modulate.a = move_toward(self_modulate.a, strong, dt * 5.0)


func _init() -> void:
	theme_type_variation = "JobButton"
	custom_minimum_size = Vector2(93, 90) if not Touch.compact else Vector2(TouchHud.RAIL, 0) # as high as TouchHud makes it
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _draw() -> void:
	var on := button_pressed
	var lit := on or is_hovered()
	if lit:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.MOON, 0.15 if on else 0.06)
		b.corner_radius_top_left = 9
		b.corner_radius_top_right = 9
		b.corner_radius_bottom_left = 3
		b.corner_radius_bottom_right = 3
		draw_style_box(b, Rect2(Vector2.ZERO, size))
	var ink := GameTheme.MOON if lit else GameTheme.MOON_DIM
	if Touch.compact:
		_draw_low(on, ink)
		return
	if not Touch.on:
		draw_string(GameTheme.SIGN, Vector2(9, 20), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GameTheme.MOON if on else GameTheme.MOON_FAINT)
	JobIcon.draw(self, job, Vector2(size.x / 2 - 18, 8 - 3.0 * _lift), 0.45 if short_of_time else 1.0, spoil)
	draw_string(GameTheme.TEXT_STRONG, Vector2(0, 62), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, ink)
	var dim := GameTheme.MOON if on else GameTheme.MOON_DIM
	draw_string(GameTheme.TEXT, Vector2(0, 79), cost, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, dim)
	if short_of_time:
		var w := GameTheme.TEXT.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_line(Vector2((size.x - w) / 2, 75), Vector2((size.x + w) / 2, 75), dim, 1.0)


## On a phone: the picture beside the words, as low as a finger is high.
func _draw_low(on: bool, ink: Color) -> void:
	var mid := size.y / 2
	JobIcon.draw(self, job, Vector2(5, mid - 18), 0.45 if short_of_time else 1.0, spoil)
	draw_string(GameTheme.TEXT_STRONG, Vector2(46, mid - 2), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 15, ink)
	var dim := GameTheme.MOON if on else GameTheme.MOON_DIM
	draw_string(GameTheme.TEXT, Vector2(46, mid + 14), cost, HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 13, dim)
	if short_of_time:
		draw_line(Vector2(46, mid + 10), Vector2(46 + GameTheme.TEXT.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, mid + 10), dim, 1.0)
