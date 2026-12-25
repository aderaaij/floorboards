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
var avoid: Array[Rect2] = [] ## What the words must not cover, if it can be helped.
var room: Array[Rect2] = [] ## A room that is still to be built: what stays open inside it.
var walls: Array[Rect2] = [] ## And where its walls go.
var _side := 0 ## Where the words were last, so that they do not jump about.
var _show := 0.0
var _to := 0.0
var _time := 0.0
var _said := "" ## What is still drawn while it fades.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func point(at: Rect2, text: String, framed: bool = true) -> void:
	text = Touch.words(text)
	if text != _said:
		if _show > 0.02 and _said != "": # the old one leaves first
			_to = 0.0
			return
		_said = text
		_time = 0.0
		_side = -1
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
	for w in walls:
		_dashes(w.grow(-3.0), Color(GameTheme.MOON, 0.8 * _show))
	if not room.is_empty():
		var all := room[0]
		for q in room:
			all = all.merge(q)
		draw_rect(all.grow(-3.0), Color(GameTheme.MOON, 0.13 * _show), true)
	if frame:
		var chalk := Color(GameTheme.MOON, _show * (0.55 + 0.45 * beat))
		draw_rect(rect, Color(GameTheme.MOON, _show * 0.10 * beat), true)
		for k in 4: # corners only, a little crooked, as chalk goes
			var c := r.position + r.size * Vector2(k & 1, k >> 1)
			var s := Vector2(1.0 - 2.0 * (k & 1), 1.0 - 2.0 * (k >> 1))
			var arm := minf(16.0, minf(r.size.x, r.size.y) * 0.34)
			draw_polyline([c + Vector2(arm * s.x, 1.2 * s.y), c + Vector2(1.5, 1.5) * s, c + Vector2(0.8 * s.x, arm * s.y)], chalk, 2.6, true)
		# At a button or a line of the list it points from the corner, or it would cover what it says.
		var tip := (r.end - Vector2(4, 8) if r.size.x > 80.0 and r.end.y < size.y - 40.0 else r.position + r.size * Vector2(0.72, 0.78)) + Vector2(1, 1) * (5.0 * (1.0 - beat))
		if r.size.y > 40.0 or r.size.x > 80.0: # beside a small button there is another one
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
	var at := _place(r, box).round()
	draw_colored_polygon([at + Vector2(3, 5), at + Vector2(box.x + 3, 4), at + box + Vector2(3, 5), at + Vector2(3, box.y + 5)], Color(0, 0, 0, 0.3 * _show))
	draw_colored_polygon([at + Vector2(0, 1.5), at + Vector2(box.x - 1, 0), at + box, at + Vector2(1.5, box.y - 1)], Color(PaperSheet.FACE, _show))
	draw_multiline_string(font, at + Vector2(12, 7 + font.get_ascent(16)), _said, HORIZONTAL_ALIGNMENT_LEFT, wide, 16, -1, Color(PaperSheet.INK, _show))


## Beside what it is about, on the side where it covers the least. It stays there as long as nothing gets in under it.
func _place(r: Rect2, box: Vector2) -> Vector2:
	var top := 74.0 if not Touch.compact else 10.0
	var left := maxf(10.0, Touch.margins.x)
	var right := maxf(10.0, Touch.margins.z)
	var dock := size.y - Touch.dock() - 8.0
	var in_dock := r.position.y > dock
	var low := size.y - box.y - 10.0 if in_dock else dock - box.y - 4.0
	var middle := r.get_center() - box * 0.5
	var spots: Array[Vector2] = [Vector2(middle.x, r.position.y - box.y - 12.0)]
	if not in_dock:
		spots.append_array([Vector2(r.position.x - box.x - 14.0, middle.y), Vector2(middle.x, r.end.y + (34.0 if frame else 12.0)),
			Vector2(r.end.x + (30.0 if frame else 12.0), middle.y)])
		for a in avoid: # clear of the thing that is in the way
			spots.append(Vector2(middle.x, a.position.y - box.y - 12.0))
			spots.append(Vector2(middle.x, a.end.y + 12.0))
			spots.append(Vector2(a.position.x - box.x - 12.0, middle.y))
			spots.append(Vector2(a.end.x + 12.0, middle.y))
	var best := 0
	var least := INF
	for i in spots.size():
		spots[i] = Vector2(clampf(spots[i].x, left, maxf(left, size.x - box.x - right)), clampf(spots[i].y, top, maxf(top, low)))
		var here := Rect2(spots[i], box)
		var cost := here.get_center().distance_to(r.get_center()) * 0.5 + here.intersection(r).get_area() * 4.0 - (30.0 if i == _side else 0.0)
		for a in avoid:
			cost += here.intersection(a).get_area() * 4.0
		if cost < least:
			least = cost
			best = i
	_side = best
	return spots[best]


func _dashes(r: Rect2, colour: Color) -> void:
	var c: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		draw_dashed_line(c[k], c[(k + 1) % 4], colour, 1.8, 6.0)
