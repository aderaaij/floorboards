class_name MethodButton
extends JobButton
## One thing the searcher can do: its key, its picture, its name and its price.

var method := ""


func _init(m: Dictionary = {}) -> void:
	super()
	method = m.get("method", "")
	label = m.get("name", "")
	cost = "%d min" % m.get("price", 0)
	needs_tile = m.get("aim", "none") != "none"
	toggle_mode = needs_tile
	tooltip_text = m.get("hint", "")
	accessibility_name = label


func _draw() -> void:
	var on := button_pressed
	var lit := (on or is_hovered()) and not disabled
	if lit:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.MOON, 0.15 if on else 0.06)
		b.corner_radius_top_left = 9
		b.corner_radius_top_right = 9
		b.corner_radius_bottom_left = 3
		b.corner_radius_bottom_right = 3
		draw_style_box(b, Rect2(Vector2.ZERO, size))
	var weak := disabled or short_of_time
	var ink := GameTheme.MOON if lit else GameTheme.MOON_FAINT if disabled else GameTheme.MOON_DIM
	draw_string(GameTheme.SIGN, Vector2(9, 20), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GameTheme.MOON if on else GameTheme.MOON_FAINT)
	MethodIcon.draw(self, method, Vector2(size.x / 2 - 18, 7), 0.4 if weak else 1.0)
	draw_string(GameTheme.TEXT_STRONG, Vector2(0, 62), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, ink)
	draw_string(GameTheme.TEXT, Vector2(0, 79), cost, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, ink)
	if short_of_time:
		var w := GameTheme.TEXT.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_line(Vector2((size.x - w) / 2, 75), Vector2((size.x + w) / 2, 75), ink, 1.0)
