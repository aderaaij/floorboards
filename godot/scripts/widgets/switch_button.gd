class_name SwitchButton
extends Button
## An on and off switch with its name.

var label := ""


func _init(text_: String = "", hint: String = "") -> void:
	label = text_
	tooltip_text = hint
	toggle_mode = true
	theme_type_variation = "SwitchButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(38 + GameTheme.TEXT.get_string_size(text_, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 32)


func _draw() -> void:
	var ink := GameTheme.MOON if button_pressed or is_hovered() else GameTheme.MOON_DIM
	var edge := GameTheme.MOON if button_pressed else GameTheme.MOON_FAINT
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = edge
	b.set_border_width_all(1)
	b.border_width_top = 2
	b.border_width_bottom = 2
	b.border_width_left = 2
	b.border_width_right = 2
	b.set_corner_radius_all(8)
	draw_style_box(b, Rect2(0, size.y / 2 - 7.5, 29, 15))
	draw_circle(Vector2(20.5 if button_pressed else 8.5, size.y / 2), 4.0, edge, true, -1, true)
	draw_string(GameTheme.TEXT, Vector2(37, size.y / 2 + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
