class_name NightMark
extends Button
## One night on the sign of a place, in chalk: ticked when it was survived, ringed when it is the one to go on with. The
## strokes under it are its medal.

var night := 1
var survived := false
var current := false
var medal := 0


func _init(night_: int, title: String, open_: bool, survived_: bool, current_: bool, medal_: int) -> void:
	night = night_
	survived = survived_
	current = current_
	medal = medal_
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
	if medal > 0:
		for i in medal:
			var x := mid.x + (i - (medal - 1) / 2.0) * 8.0
			Chalk.line(self, Vector2(x + 1, 39), Vector2(x - 1, 48), Chalk.WHITE, 2.6, night * 3 + i)
	elif survived:
		Chalk.tick(self, Vector2(mid.x - 1, 43), 11.0, ink, 2.2, night)
