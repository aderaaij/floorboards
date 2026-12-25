class_name KeyButton
extends Button
## A key cap and what it does. Works as a button too.

var key := ""
var label := ""
var _cap := 23.0 ## How wide the key is.


func _init(key_: String = "", label_: String = "") -> void:
	key = key_
	label = label_
	accessibility_name = label_
	theme_type_variation = "KeyButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_cap = maxf(23.0, GameTheme.SIGN.get_string_size(key_, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12)
	custom_minimum_size = Vector2(11 + _cap + GameTheme.TEXT.get_string_size(label_, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 30)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if Touch.on:
		custom_minimum_size = _for_finger()


## Says something else from now on, in the same place.
func rename(label_: String) -> void:
	label = label_
	accessibility_name = label_
	if Touch.on:
		custom_minimum_size = _for_finger()
	queue_redraw()


## Without the key, which nobody has there.
func _for_finger() -> Vector2:
	return Vector2(maxf(Touch.finger(), GameTheme.TEXT_STRONG.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 26.0), Touch.finger())


func _draw() -> void:
	var ink := GameTheme.MOON if is_hovered() and not disabled else GameTheme.MOON_DIM
	if disabled:
		ink = Color(GameTheme.MOON_FAINT, 0.6)
	if Touch.on:
		var face := StyleBoxFlat.new()
		face.bg_color = Color(GameTheme.NIGHT, 0.6 if not is_pressed() else 0.95)
		face.border_color = Color(ink, 0.55)
		face.set_border_width_all(1)
		face.set_corner_radius_all(6)
		draw_style_box(face, Rect2(Vector2(0, 4), size - Vector2(0, 8)))
		draw_string(GameTheme.TEXT_STRONG, Vector2(0, size.y / 2 + 5), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, ink if disabled else GameTheme.MOON)
		return
	var b := StyleBoxFlat.new()
	b.bg_color = Color(GameTheme.NIGHT, 0.6)
	b.border_color = ink
	b.set_border_width_all(1)
	b.border_width_bottom = 2
	b.set_corner_radius_all(4)
	draw_style_box(b, Rect2(0, size.y / 2 - 11 + (1.0 if button_pressed and not disabled else 0.0), _cap, 22))
	draw_string(GameTheme.SIGN, Vector2(0, size.y / 2 + 5.5), key, HORIZONTAL_ALIGNMENT_CENTER, _cap, 16, ink)
	draw_string(GameTheme.TEXT, Vector2(_cap + 9, size.y / 2 + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
