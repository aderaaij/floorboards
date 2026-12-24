class_name StoryRow
extends Button
## One step of a search in the list at the reveal: its number, what was done, and at the end what it came to.

const TALL := 31.0

var number := ""
var line := ""
var note := ""
var hot := false ## Found somebody, or came very near.
var now := false:
	set(v):
		if v != now:
			now = v
			queue_redraw()
var told := false:
	set(v):
		if v != told:
			told = v
			queue_redraw()


func _init(number_ := "", line_ := "", note_ := "", hot_ := false) -> void:
	number = number_
	line = line_
	note = note_
	hot = hot_
	accessibility_name = "%s. %s" % [number_, line_]
	theme_type_variation = "KeyButton"
	action_mode = ACTION_MODE_BUTTON_PRESS
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(300, TALL)
	size_flags_horizontal = SIZE_EXPAND_FILL


func _draw() -> void:
	var warm := hot and (now or told) # what it came to is not given away before its turn
	var ink := GameTheme.LANTERN if warm else GameTheme.MOON if now else GameTheme.MOON_DIM if told else GameTheme.MOON_FAINT
	if now or is_hovered():
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.LANTERN if warm else GameTheme.MOON, 0.14 if now else 0.06)
		b.set_corner_radius_all(3)
		draw_style_box(b, Rect2(Vector2.ZERO, size))
	draw_string(GameTheme.SIGN, Vector2(4, 22), number, HORIZONTAL_ALIGNMENT_CENTER, 24, 18, ink)
	var tail := note if now or told else ""
	var wide := GameTheme.TEXT.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(GameTheme.TEXT_STRONG, Vector2(34, 21), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 46 - wide, 15, ink)
	draw_string(GameTheme.TEXT, Vector2(size.x - wide - 6, 21), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
