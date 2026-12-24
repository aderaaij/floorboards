class_name Pointer
extends Control
## Points at one thing: a frame of chalk that breathes round a tile or a button, a hand, and a few words on a scrap of paper.
## It never takes a click, and it leaves by itself. With "-" for words there is only the frame and the hand.

const HAND: Array[Vector2] = [Vector2(0, 0), Vector2(2.6, -0.6), Vector2(3.4, 1.0), Vector2(4.8, 8.2), Vector2(6.0, 6.8), Vector2(8.0, 7.6), Vector2(8.9, 9.2),
	Vector2(10.6, 8.6), Vector2(12.0, 10.4), Vector2(13.8, 10.2), Vector2(14.6, 12.4), Vector2(14.8, 17.0), Vector2(13.2, 21.6), Vector2(5.8, 23.0),
	Vector2(2.6, 18.6), Vector2(-1.6, 14.4), Vector2(-1.2, 12.6), Vector2(1.6, 13.0), Vector2(-0.6, 2.0)]

var rect := Rect2()
var words := ""
var frame := true ## Draw the frame and the hand. Without them it is only a note beside something.
var _show := 0.0
var _to := 0.0
var _time := 0.0
var _said := "" ## What is still drawn while it fades.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func point(at: Rect2, text: String, framed: bool = true) -> void:
	if text != _said:
		if _show > 0.02 and _said != "": # the old one leaves first
			_to = 0.0
			return
		_said = text
		_time = 0.0
	rect = at
	words = text
	frame = framed
	_to = 1.0


func leave() -> void:
	_to = 0.0


func shown() -> bool:
	return _to > 0.0


func _process(dt: float) -> void:
	_time += dt
	_show = move_toward(_show, _to, dt * (4.0 if _to > 0.0 else 6.0))
	if _show <= 0.0 and _to <= 0.0:
		_said = ""
	visible = _show > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	if _said == "":
		return
	var beat := 0.5 + 0.5 * sin(_time * 3.4) if not Settings.get_value("calm") else 0.7
	var r := rect.grow(3.0 + 3.0 * beat)
	if frame:
		var chalk := Color(GameTheme.MOON, _show * (0.55 + 0.45 * beat))
		draw_rect(rect, Color(GameTheme.MOON, _show * 0.10 * beat), true)
		for k in 4: # corners only, a little crooked, as chalk goes
			var c := r.position + r.size * Vector2(k & 1, k >> 1)
			var s := Vector2(1.0 - 2.0 * (k & 1), 1.0 - 2.0 * (k >> 1))
			var arm := minf(16.0, minf(r.size.x, r.size.y) * 0.34)
			draw_polyline([c + Vector2(arm * s.x, 1.2 * s.y), c + Vector2(1.5, 1.5) * s, c + Vector2(0.8 * s.x, arm * s.y)], chalk, 2.6, true)
		var tip := r.position + r.size * Vector2(0.72, 0.78) + Vector2(1, 1) * (5.0 * (1.0 - beat))
		var hand := PackedVector2Array()
		for p in HAND:
			hand.append(tip + p * 1.35)
		draw_colored_polygon(hand, Color(GameTheme.MOON, _show))
		hand.append(hand[0])
		draw_polyline(hand, Color(GameTheme.INK, _show), 1.6, true)
	if words == "-":
		return
	var font := GameTheme.TEXT_STRONG
	var wide := minf(270.0, font.get_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 1.0)
	var text := font.get_multiline_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, wide, 16)
	var box := Vector2(wide + 24.0, text.y + 15.0)
	var at := Vector2(r.end.x + (26.0 if frame else 8.0), r.get_center().y - box.y * 0.5)
	if at.x + box.x > size.x - 10.0:
		at.x = r.position.x - box.x - 12.0
	if at.x < 10.0 or r.position.y > size.y - Hud.DOCK - 8.0: # over a button of the dock
		at = Vector2(clampf(r.get_center().x - box.x * 0.5, 10.0, size.x - box.x - 10.0), r.position.y - box.y - 12.0)
	at.y = clampf(at.y, 74.0, size.y - box.y - 10.0)
	at = at.round()
	draw_colored_polygon([at + Vector2(3, 5), at + Vector2(box.x + 3, 4), at + box + Vector2(3, 5), at + Vector2(3, box.y + 5)], Color(0, 0, 0, 0.3 * _show))
	draw_colored_polygon([at + Vector2(0, 1.5), at + Vector2(box.x - 1, 0), at + box, at + Vector2(1.5, box.y - 1)], Color(PaperSheet.FACE, _show))
	draw_multiline_string(font, at + Vector2(12, 7 + font.get_ascent(16)), _said, HORIZONTAL_ALIGNMENT_LEFT, wide, 16, -1, Color(PaperSheet.INK, _show))
