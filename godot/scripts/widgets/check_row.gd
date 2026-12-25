class_name CheckRow
extends Button
## One line of the list: its number, what he does, and how it went.

enum { TO_COME, RUNNING, PASSED, FAILED, NEVER }

const LEFT := 34.0
const SIZE := 16
const TIME := 58.0 ## Kept free on the right for the minutes.

var number := 1
var _down := 0.0 ## With more room than the words need, they stand in the middle.
var line := ""
var paper := false ## Written in ink on an order, not in chalk on the dark.
var minutes := 0: ## How long it takes him. 0 is not shown.
	set(v):
		if v != minutes:
			minutes = v
			_fit()
			queue_redraw()
var breathless := false: ## The player's air runs out during this one.
	set(v):
		if v != breathless:
			breathless = v
			queue_redraw()
var held := false: ## Tapped, and pointed out in the picture.
	set(v):
		held = v
		queue_redraw()
var how := TO_COME:
	set(v):
		if v != how:
			how = v
			queue_redraw()


func _init(number_: int = 1, line_: String = "") -> void:
	number = number_
	line = line_
	accessibility_name = "%d. %s" % [number_, line_]
	theme_type_variation = "KeyButton"
	action_mode = ACTION_MODE_BUTTON_PRESS
	_fit()


## What is left for the words beside the minutes.
func _room() -> float:
	return CheckList.room() - LEFT - (10.0 if minutes == 0 else TIME)


func _fit() -> void:
	var tall := GameTheme.TEXT_STRONG.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, _room(), SIZE).y
	custom_minimum_size = Vector2(CheckList.room(), maxf(tall + 12, Touch.finger() if Touch.on else 0.0))
	_down = (custom_minimum_size.y - tall - 12) * 0.5


func _draw_minutes(ink: Color) -> void:
	if minutes == 0:
		return
	var words := "%d min" % minutes
	var wide := GameTheme.TEXT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var at := Vector2(size.x - 8.0 - wide, 6 + GameTheme.TEXT_STRONG.get_ascent(SIZE))
	if breathless and how != PASSED:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.LANTERN, 0.85)
		b.set_corner_radius_all(3)
		draw_style_box(b, Rect2(at + Vector2(-5, -14), Vector2(wide + 10, 19)))
	draw_string(GameTheme.TEXT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


func _draw() -> void:
	var warm := how == RUNNING or how == FAILED
	if paper:
		_draw_on_paper(warm)
		return
	var ink := GameTheme.LANTERN if warm else GameTheme.MOON_FAINT if how == NEVER else GameTheme.MOON_DIM if how == PASSED else GameTheme.MOON
	if warm or is_hovered():
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.LANTERN, 0.13) if warm else Color(GameTheme.MOON, 0.09)
		b.set_corner_radius_all(3)
		draw_style_box(b, Rect2(Vector2.ZERO, size))
	if how == PASSED:
		draw_polyline([Vector2(10, 16), Vector2(15, 21), Vector2(23, 11)], ink, 2.0, true)
	elif how == FAILED:
		draw_line(Vector2(11, 11), Vector2(21, 21), ink, 2.4, true)
		draw_line(Vector2(21, 11), Vector2(11, 21), ink, 2.4, true)
	else:
		draw_string(GameTheme.SIGN, Vector2(10, 23), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	var top := 6 + GameTheme.TEXT_STRONG.get_ascent(SIZE)
	draw_multiline_string(GameTheme.TEXT_STRONG, Vector2(LEFT, top), line, HORIZONTAL_ALIGNMENT_LEFT, _room(), SIZE, -1, ink)
	_draw_minutes(ink)


## The line he is at lies in the light of his lantern.
func _draw_on_paper(warm: bool) -> void:
	var ink := PaperSheet.INK if how != NEVER and how != PASSED else PaperSheet.FAINT
	if warm or held or (is_hovered() and not Touch.on) or has_focus(true):
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.LANTERN, 0.85) if warm else Color(1, 1, 1, 0.28)
		b.set_corner_radius_all(3)
		draw_style_box(b, Rect2(Vector2.ZERO, size))
	draw_set_transform(Vector2(0, _down))
	if how == PASSED:
		draw_polyline([Vector2(10, 16), Vector2(15, 21), Vector2(23, 11)], ink, 2.2, true)
	elif how == FAILED:
		draw_line(Vector2(11, 11), Vector2(21, 21), ink, 2.6, true)
		draw_line(Vector2(21, 11), Vector2(11, 21), ink, 2.6, true)
	else:
		draw_string(GameTheme.SIGN, Vector2(10, 23), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	var top := 6 + GameTheme.TEXT_STRONG.get_ascent(SIZE)
	draw_multiline_string(GameTheme.TEXT_STRONG, Vector2(LEFT, top), line, HORIZONTAL_ALIGNMENT_LEFT, _room(), SIZE, -1, ink)
	_draw_minutes(ink)
