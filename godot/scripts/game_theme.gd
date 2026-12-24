class_name GameTheme
extends RefCounted
## Moonlight and earth. Amber belongs to the lantern and only reaches the controls when the lantern does.

const NIGHT := Color("131c29")
const EARTH := Color("1d1e26")
const RAISED := Color("37414e")
const MOON := Color("d5e1e6")
const MOON_DIM := Color("9db0bb")
const MOON_FAINT := Color("6d808d")
const LANTERN := Color("ffb858")
const INK := Color("17212d")

const SIGN: Font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const TEXT: Font = preload("res://assets/fonts/Barlow-Medium.ttf")
const TEXT_STRONG: Font = preload("res://assets/fonts/Barlow-SemiBold.ttf")


static func _box(colour: Color, radius: int, pad: Vector4) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colour
	b.set_corner_radius_all(radius)
	b.content_margin_left = pad.x
	b.content_margin_top = pad.y
	b.content_margin_right = pad.z
	b.content_margin_bottom = pad.w
	return b


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = TEXT
	t.default_font_size = 15
	t.set_color("font_color", "Label", MOON)

	var focus := _box(Color.TRANSPARENT, 5, Vector4.ZERO)
	focus.draw_center = false
	focus.border_color = MOON
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(4)

	# plain: an underlined word
	t.set_type_variation("PlainButton", "Button")
	t.set_font("font", "PlainButton", TEXT_STRONG)
	t.set_font_size("font_size", "PlainButton", 15)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var b := _box(Color(MOON, 0.0), 0, Vector4(2, 7, 2, 5))
		b.border_width_bottom = 0 if state == "disabled" else 1
		b.border_color = MOON if state in ["hover", "pressed"] else MOON_FAINT
		b.expand_margin_bottom = -5
		b.draw_center = false
		t.set_stylebox(state, "PlainButton", b)
	t.set_stylebox("focus", "PlainButton", focus)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "PlainButton", MOON)
	t.set_color("font_disabled_color", "PlainButton", MOON_FAINT)

	# main: the one lit panel
	t.set_type_variation("MainButton", "Button")
	t.set_font("font", "MainButton", SIGN)
	t.set_font_size("font_size", "MainButton", 23)
	t.set_stylebox("normal", "MainButton", _box(MOON, 3, Vector4(24, 11, 24, 12)))
	t.set_stylebox("hover", "MainButton", _box(Color("f0f6f8"), 3, Vector4(24, 10, 24, 13)))
	t.set_stylebox("pressed", "MainButton", _box(Color("b9c8cf"), 3, Vector4(24, 13, 24, 10)))
	t.set_stylebox("disabled", "MainButton", _box(MOON_FAINT, 3, Vector4(24, 11, 24, 12)))
	t.set_stylebox("focus", "MainButton", focus)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		t.set_color(c, "MainButton", INK)

	# the same, with room for a key on the left
	t.set_type_variation("HoldButton", "MainButton")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var b := t.get_stylebox(state, "MainButton").duplicate() as StyleBoxFlat
		b.content_margin_left = 51
		t.set_stylebox(state, "HoldButton", b)

	# drawn by themselves; the theme only gives them their focus ring
	for type: String in ["JobButton", "SwitchButton", "KeyButton"]:
		t.set_type_variation(type, "Button")
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			t.set_stylebox(state, type, StyleBoxEmpty.new())
		t.set_stylebox("focus", type, focus)

	# the same on paper: printed in ink
	t.set_type_variation("InkButton", "Button")
	t.set_font("font", "InkButton", SIGN)
	t.set_font_size("font_size", "InkButton", 24)
	t.set_stylebox("normal", "InkButton", _box(Color("1b2430"), 2, Vector4(24, 10, 24, 12)))
	t.set_stylebox("hover", "InkButton", _box(Color("2c3d50"), 2, Vector4(24, 9, 24, 13)))
	t.set_stylebox("pressed", "InkButton", _box(Color("0f151d"), 2, Vector4(24, 12, 24, 10)))
	var ring := focus.duplicate() as StyleBoxFlat
	ring.border_color = Color("1b2430")
	t.set_stylebox("focus", "InkButton", ring)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "InkButton", Color("e6eef0"))

	# a word on wood or over the picture; WordButton draws the chalk under it
	t.set_type_variation("WordButton", "Button")
	t.set_font("font", "WordButton", SIGN)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "WordButton", StyleBoxEmpty.new())
	for c: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]:
		t.set_color(c, "WordButton", Color("f4f8f9"))
	t.set_color("font_color", "WordButton", MOON)
	t.set_color("font_disabled_color", "WordButton", MOON_FAINT)

	t.set_type_variation("Sign", "Label")
	t.set_font("font", "Sign", SIGN)
	t.set_font_size("font_size", "Sign", 26)
	t.set_type_variation("Quiet", "Label")
	t.set_color("font_color", "Quiet", MOON_DIM)
	t.set_constant("line_spacing", "Quiet", 0)

	t.set_stylebox("panel", "TooltipPanel", _box(RAISED, 3, Vector4(10, 5, 10, 6)))
	t.set_color("font_color", "TooltipLabel", MOON)
	t.set_font_size("font_size", "TooltipLabel", 14)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	return t
