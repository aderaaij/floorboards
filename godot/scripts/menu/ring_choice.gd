class_name RingChoice
extends Button
## One of a few words side by side. The chosen one has a ring around it.


func _init(text_: String = "") -> void:
	text = text_
	toggle_mode = true
	theme_type_variation = "WordButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", 20)
	custom_minimum_size = Vector2(56, 36)
	alignment = HORIZONTAL_ALIGNMENT_CENTER


func _draw() -> void:
	var w := get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var lit := is_hovered() or has_focus(true)
	if button_pressed:
		Chalk.ring(self, size / 2, Vector2(w / 2 + 12, 16), Chalk.WHITE, 2.6, text.length())
	if lit:
		Chalk.line(self, Vector2(size.x / 2 - w / 2, size.y - 5), Vector2(size.x / 2 + w / 2, size.y - 6), Chalk.WHITE, 2.2, text.length() + 5)
