class_name PriceTags
extends Control
## Minutes as they leave the clock, or come back with undo. One stroke is one number that grows.

class Tag:
	var amount := 0
	var since := 0.0
	var back := false
	var at := Vector2.ZERO


const LONG := 1.15
const TOGETHER := 0.4 ## Seconds in which the next tile still joins the number before it.

var _tags: Array[Tag] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## minutes: below 0 when they are gone, above when they come back. at: the clock's number.
func add(minutes: float, at: Rect2) -> void:
	var n := roundi(minutes)
	if n == 0:
		return
	if not _tags.is_empty():
		var last := _tags[-1]
		if last.since < TOGETHER and last.back == (n > 0):
			last.amount += n
			last.since = minf(last.since, 0.12)
			return
	var t := Tag.new()
	t.amount = n
	t.back = n > 0
	t.at = Vector2(at.end.x + 4.0, at.get_center().y + 28.0)
	_tags.append(t)


func _process(dt: float) -> void:
	if _tags.is_empty():
		return
	for t in _tags:
		t.since += dt
	_tags = _tags.filter(func(t: Tag) -> bool: return t.since < LONG)
	queue_redraw()


func _draw() -> void:
	for t in _tags:
		var k := t.since / LONG
		var pop := 1.0 + 0.45 * pow(maxf(0.0, 1.0 - t.since / 0.16), 2.0)
		var way := (1.0 - k) * (1.0 - k) if t.back else 1.0 - (1.0 - k) * (1.0 - k)
		var fade := minf(1.0, k * 8.0) * (1.0 - smoothstep(0.55, 1.0, k))
		draw_set_transform(t.at + Vector2(-2.0, 16.0 * way), 0.0, Vector2.ONE * pop)
		var text := ("+%d" if t.amount > 0 else "−%d") % absi(t.amount)
		draw_string_outline(GameTheme.SIGN, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 7, Color(0.03, 0.05, 0.08, 0.6 * fade))
		draw_string(GameTheme.SIGN, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(GameTheme.MOON, fade))
	draw_set_transform(Vector2.ZERO)
