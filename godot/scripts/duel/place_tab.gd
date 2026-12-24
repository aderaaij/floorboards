class_name PlaceTab
extends Button
## One place of the yard: its name, and what it takes to get there.

var title := ""
var note := "":
	set(v):
		if v != note:
			note = v
			queue_redraw()
var here := false: ## The player is there.
	set(v):
		if v != here:
			here = v
			queue_redraw()
var shown := false: ## It is what is on the screen.
	set(v):
		if v != shown:
			shown = v
			queue_redraw()


func _init(title_: String = "") -> void:
	title = title_
	accessibility_name = title_
	theme_type_variation = "KeyButton"
	custom_minimum_size = Vector2(100, 46)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _draw() -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(GameTheme.MOON, 0.16 if shown else 0.08 if is_hovered() and not disabled else 0.03)
	b.set_corner_radius_all(4)
	draw_style_box(b, Rect2(Vector2.ZERO, size))
	var ink := GameTheme.MOON if shown or (is_hovered() and not disabled) else GameTheme.MOON_DIM
	var x := 10.0
	if here:
		draw_circle(Vector2(14, 16), 4.5, GameTheme.LANTERN, true, -1, true)
		x = 25.0
	draw_string(GameTheme.SIGN, Vector2(x, 22), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 6, 19, ink)
	draw_string(GameTheme.TEXT, Vector2(10, 39), note, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 13, GameTheme.LANTERN if here else GameTheme.MOON_DIM)
