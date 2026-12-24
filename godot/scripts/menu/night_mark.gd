class_name NightMark
extends Button
## One night on the sign of a place, in chalk: ticked when it was survived, ringed when it is the one to go on with. The
## buttons under it are the ones that were earned there.

var night := 1
var survived := false
var current := false
var buttons: Array[int] = [] ## Kinds of CoatButton.


func _init(night_: int, title: String, open_: bool, survived_: bool, current_: bool, buttons_: Array[int]) -> void:
	night = night_
	survived = survived_
	current = current_
	buttons = buttons_
	disabled = not open_
	focus_mode = FOCUS_ALL if open_ else FOCUS_NONE
	accessibility_name = "Night %d%s" % [night, ": " + title if open_ else ", not reached"]
	theme_type_variation = "KeyButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open_ else Control.CURSOR_ARROW
	size = Vector2(42, 50)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(queue_redraw)


func _draw() -> void:
	var mid := Vector2(size.x / 2, 19)
	var lit := not disabled and (is_hovered() or has_focus(true))
	var ink := Chalk.WHITE if lit or current else GameTheme.MOON if not disabled else Color(GameTheme.MOON_FAINT, 0.75)
	var word := str(night)
	var w := GameTheme.SIGN.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(GameTheme.SIGN, mid + Vector2(-w / 2, 9), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	if current or lit:
		Chalk.ring(self, mid, Vector2(17, 17), Chalk.WHITE, 2.8 if lit else 2.0, night)
	if not buttons.is_empty():
		for i in buttons.size():
			CoatButton.draw_on(self, Vector2(mid.x + (i - (buttons.size() - 1) / 2.0) * 13.0, 45), 6.0, buttons[i], true)
	elif survived:
		Chalk.tick(self, Vector2(mid.x - 1, 43), 11.0, ink, 2.2, night)
