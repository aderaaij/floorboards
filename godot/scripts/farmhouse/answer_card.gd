class_name AnswerCard
extends Button
## One answer: its key, what is said, and what the farmer does for it. The price is in the deed, never in a number.

const WIDE := 270.0
const QUIET := 190.0 ## The one for saying nothing.

var key := 1
var says := ""
var does := ""
var against := "" ## What lies about and says otherwise.
var chosen := false:
	set(v):
		if v != chosen:
			chosen = v
			queue_redraw()


func _init() -> void:
	theme_type_variation = "JobButton"
	focus_mode = FOCUS_NONE # the keys go to the breath; numbers, and arrows with Enter, choose
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	size = Vector2(WIDE, 128)


func fill(key_: int, says_: String, does_: String, against_: String) -> void:
	key = key_
	says = says_
	does = does_
	against = against_
	accessibility_name = "%s %s. %s" % [says, does, against]
	queue_redraw()


func _draw() -> void:
	var lit := chosen
	PaperSheet.paint(self, Rect2(Vector2(0, 0 if lit else 4), size - Vector2(4, 8)), PaperSheet.FACE if lit else PaperSheet.DIM, key, PaperSheet.PLAIN)
	var y := 0.0 if lit else 4.0
	if Touch.on: # no number, nobody can press one
		draw_set_transform(Vector2(-26, 0))
	else:
		draw_string(GameTheme.SIGN, Vector2(14, y + 32), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, PaperSheet.INK)
	var tall := 23
	while tall > (16 if not Touch.compact else 11) and GameTheme.SIGN.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x > size.x - (50 if not Touch.on else 26):
		tall -= 1
	draw_string(GameTheme.SIGN, Vector2(40, y + 31), says, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, PaperSheet.INK)
	draw_multiline_string(GameTheme.TEXT, Vector2(40, y + 54), does, HORIZONTAL_ALIGNMENT_LEFT, size.x - (52 if not Touch.on else 26), 15 if not Touch.compact else 14, 3 if against or not Touch.compact else 4, PaperSheet.FAINT)
	if against and Touch.compact:
		draw_multiline_string(GameTheme.TEXT_STRONG, Vector2(40, y + 100), against, HORIZONTAL_ALIGNMENT_LEFT, size.x - 26, 13, 2, PaperSheet.RED)
	elif against:
		draw_string(GameTheme.TEXT_STRONG, Vector2(40, y + 110), against, HORIZONTAL_ALIGNMENT_LEFT, size.x - (56 if not Touch.on else 26), 15 if not Touch.compact else 14, PaperSheet.RED)
	draw_set_transform(Vector2.ZERO)
	if lit:
		draw_rect(Rect2(1, 1, size.x - 6, size.y - 10), PaperSheet.INK, false, 2.0)
