class_name NoteLine
extends Control
## One entry in the searcher's notebook, written by hand: the minutes left in the margin, what was done, and what came of it.

const SIZE := 15
const MARGIN := 34.0
const PACE := 46.0 ## Letters in a second.

var number := ""
var line := ""
var seed_ := 0
var shown := 9999.0
var _rows: PackedStringArray = []


func _init(number_ := "", line_ := "", seed_from := 0) -> void:
	number = number_
	line = line_
	seed_ = seed_from
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_EXPAND_FILL
	accessibility_name = "%s. %s" % [number_, line_]
	resized.connect(_fit)


func _fit() -> void:
	_rows = DuelPaper.lines(line, size.x - MARGIN - 8, SIZE)
	var tall := _rows.size() * (SIZE + 5.0) + 5.0
	if custom_minimum_size.y != tall:
		custom_minimum_size.y = tall
	queue_redraw()


## Starts with an empty line, and writes.
func write() -> void:
	shown = 0.0
	set_process(true)


func _process(dt: float) -> void:
	if shown >= line.length() + number.length():
		set_process(false)
		if shown < 9000.0:
			shown = 9999.0
			queue_redraw() # the pencil is laid down
		return
	shown += dt * PACE
	queue_redraw()


func _draw() -> void:
	var left := int(shown)
	DuelPaper.hand(self, number, Vector2(MARGIN - 9 - DuelPaper.hand_width(number, SIZE), SIZE + 1), SIZE, DuelPaper.RED, left, seed_)
	left -= number.length()
	var pen := Vector2(MARGIN, SIZE + 1)
	for i in _rows.size():
		var y := i * (SIZE + 5.0) + SIZE + 1
		draw_line(Vector2(0, y + 4.5), Vector2(size.x, y + 4.5), Color(DuelPaper.LINE, 0.55), 1.0)
		if left > 0:
			pen = DuelPaper.hand(self, _rows[i], Vector2(MARGIN, y), SIZE, DuelPaper.INK, left, seed_ + i)
		left -= _rows[i].length() + 1
	if shown < 9000.0: # the pencil
		draw_line(pen + Vector2(1, 1), pen + Vector2(9, -13), Color("b08d57"), 3.4, true)
		draw_line(pen, pen + Vector2(2, -3), DuelPaper.INK, 2.0, true)
