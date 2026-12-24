class_name SignBar
extends HBoxContainer
## On two computers: three small noises to make at the other player. Three at once, and then one every few seconds.

signal picked(what: String)

const NAME: Dictionary[String, String] = {"knock": "Knock", "whistle": "Whistle", "laugh": "Laugh"}
const DOES: Dictionary[String, String] = {"knock": "knocks", "whistle": "whistles", "laugh": "laughs"}

var _buttons: Dictionary[String, Button] = {}
var _left := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 2)
	mouse_filter = MOUSE_FILTER_IGNORE
	for what in DuelSeat.SIGNS:
		var b := Button.new()
		b.theme_type_variation = "JobButton"
		b.custom_minimum_size = Vector2(58, 62)
		b.focus_mode = FOCUS_CLICK
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.accessibility_name = NAME[what]
		b.tooltip_text = "They hear it at once. It says nothing about where you are"
		b.pressed.connect(func() -> void: picked.emit(what))
		b.draw.connect(func() -> void: _face(b, what))
		add_child(b)
		_buttons[what] = b


## left: how many may still be made now.
func refresh(can: bool, left: float) -> void:
	for what in _buttons:
		var b := _buttons[what]
		var off := not can or left < 1.0
		if b.disabled != off or absf(left - _left) > 0.04:
			b.disabled = off
			b.queue_redraw()
	if absf(left - _left) > 0.04:
		_left = left


func _face(b: Button, what: String) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(GameTheme.NIGHT.lerp(GameTheme.MOON, 0.16 if b.is_hovered() and not b.disabled else 0.05), 0.86)
	s.set_corner_radius_all(6)
	b.draw_style_box(s, Rect2(Vector2.ZERO, b.size))
	icon(b, what, Vector2(b.size.x / 2, 21), 0.4 if b.disabled else 1.0)
	b.draw_string(GameTheme.TEXT_STRONG, Vector2(0, 50), NAME[what], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 13, GameTheme.MOON_FAINT if b.disabled else GameTheme.MOON)
	if b.disabled and _left < 1.0: # it comes back
		b.draw_rect(Rect2(8, 56, (b.size.x - 16) * _left, 2), GameTheme.MOON_DIM)


static func icon(on: CanvasItem, what: String, mid: Vector2, faded := 1.0, ink := GameTheme.MOON) -> void:
	match what:
		"knock":
			MethodIcon.draw(on, "knock", mid - Vector2(18, 18), faded)
		"whistle":
			var c := Color(ink, faded)
			for n: Array in [[Vector2(-9, 9), Vector2(-9, -9)], [Vector2(6, 6), Vector2(6, -12)]]:
				on.draw_circle(mid + n[0] - Vector2(3, 0), 4.0, c, true, -1, true)
				on.draw_line(mid + n[0], mid + n[1], c, 2.2, true)
			on.draw_line(mid + Vector2(-9.6, -9), mid + Vector2(7, -12), c, 4.0, true)
		"laugh":
			on.draw_circle(mid, 14.0, Color(HiderFigure.FACE, faded), true, -1, true)
			for x: float in [-5.5, 5.5]:
				on.draw_arc(mid + Vector2(x, -2), 3.2, PI, TAU, 8, Color(GameTheme.INK, faded), 2.0, true)
			on.draw_colored_polygon([mid + Vector2(-7, 3), mid + Vector2(7, 3), mid + Vector2(4, 9.5), mid + Vector2(-4, 9.5)], Color(Color("6b2f3c"), faded))
