class_name HoldButton
extends Button
## The lit button that cannot be taken back, with a key of its own on it. The key has to be held until the button has filled
## up, so that nobody lets the soldiers in by brushing against the keyboard. A click works at once, as on any button.

signal tapped ## The key was let go too early.

const KEY := KEY_C
const HOLD := 0.7 ## Seconds.
const CAP := 23.0

var closed := Callable() ## True while something lies over the game, and the key means nothing.
var _held := -1.0 ## How long the key is down, or -1.


func _init(text_: String = "") -> void:
	text = text_
	theme_type_variation = "HoldButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = "Or hold %s" % KeyPlaces.label(KEY)
	if Touch.on:
		theme_type_variation = "MainButton" # no room for a key


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if not k.pressed or k.echo or k.meta_pressed or k.ctrl_pressed or k.alt_pressed or KeyPlaces.of(k) != KEY or not _may():
		return
	_held = 0.0
	get_viewport().set_input_as_handled()


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and not k.pressed and _held >= 0.0 and KeyPlaces.of(k) == KEY:
		_let_go()
		tapped.emit()


## A finger holds it as a key does: it is large, it lies where thumbs are, and it cannot be taken back.
func _gui_input(e: InputEvent) -> void:
	if not Touch.on:
		return
	# A button takes the touch itself, and not the mouse that is made out of it: both must end here, or a tap is enough.
	if e is InputEventScreenTouch or e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if e.is_pressed() and _held >= 0.0:
			pass
		elif e.is_pressed() and _may():
			_held = 0.0
		elif not e.is_pressed() and _held >= 0.0:
			_let_go()
			tapped.emit()
		accept_event()
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and _held >= 0.0 and not Rect2(Vector2.ZERO, size).grow(16.0).has_point(e.get("position")):
		_let_go()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: # the key comes up elsewhere
		_let_go()


func _may() -> bool:
	return is_visible_in_tree() and not disabled and not (closed.is_valid() and closed.call())


func _let_go() -> void:
	_held = -1.0
	queue_redraw()


func _process(dt: float) -> void:
	if _held < 0.0:
		return
	if not _may():
		_let_go()
		return
	_held += minf(dt, 0.1)
	queue_redraw()
	if _held >= HOLD:
		_let_go()
		pressed.emit()


func _draw() -> void:
	var ink := Color(GameTheme.INK, 0.45 if disabled else 1.0)
	if _held > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(GameTheme.INK, 0.2)
		fill.set_corner_radius_all(3)
		draw_style_box(fill, Rect2(0, 0, size.x * minf(1.0, _held / HOLD), size.y))
	if Touch.on:
		return
	var cap := StyleBoxFlat.new()
	cap.draw_center = false
	cap.border_color = ink
	cap.set_border_width_all(1)
	cap.border_width_bottom = 2
	cap.set_corner_radius_all(4)
	draw_style_box(cap, Rect2(18, size.y / 2 - 11, CAP, 22))
	draw_string(GameTheme.SIGN, Vector2(18, size.y / 2 + 5.5), KeyPlaces.label(KEY), HORIZONTAL_ALIGNMENT_CENTER, CAP, 16, ink)
