class_name DuelCover
extends Control
## The card between two turns. On one computer it covers everything when the screen changes hands: whose turn it is stands large
## on that player's own side with the lantern, and the other one sits far away with both hands before the eyes. After the button
## it counts to three, for whoever is still looking. It knows only names, never anything of the match.

signal opening ## The button was pressed. What is behind the card may start to be made only at done.
signal done

const COUNT := 3
const BEAT := 0.62 ## Seconds for each number.
const DARK := Color("0b1019")

var held := false ## The menu lies over it: the counting waits.
var kicker: Label
var title: Label
var deed: Label
var text: Label
var go: Button
var aside: Label ## Under the one who must not look.

var _box: VBoxContainer
var _people: Array[DuelWho] = []
var _who := 0 ## Whose turn, or -1 for both.
var _guard := true
var _faces: Array[int] = []
var _pose := "hide"
var _time := 0.0
var _left := -1.0 ## Seconds of counting still to come.
var _said := 0
var _in := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 8)
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_box)
	kicker = _label("", 20)
	title = _label("Sign", 140)
	title.add_theme_constant_override("line_spacing", -30)
	deed = _label("Sign", 40)
	text = _label("", 19)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing", 5)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(gap)
	go = Button.new()
	go.theme_type_variation = "MainButton"
	go.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	go.pressed.connect(_press)
	_box.add_child(go)
	aside = Label.new()
	aside.theme_type_variation = "Sign"
	aside.add_theme_font_size_override("font_size", 24)
	aside.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aside.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(aside)
	resized.connect(_lay_out)


func _label(kind: String, size_: int) -> Label:
	var l := Label.new()
	l.theme_type_variation = kind
	l.add_theme_font_size_override("font_size", size_)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(l)
	return l


## Hides everything. who is 0 or 1, or -1 when both may look.
func open_guard(people: Array[DuelWho], who: int, first: bool, deed_: String, text_: String) -> void:
	_people = people
	_who = who
	_guard = true
	if who >= 0:
		kicker.text = "The first turn is for" if first else "Now give the computer to"
		title.text = people[who].title
		go.text = "I am %s" % people[who].title
		aside.text = "%s,\nno peeking" % people[1 - who].title
	else:
		kicker.text = "%s and %s," % [people[0].title, people[1].title]
		title.text = "Both look"
		go.text = "Open the yards"
		aside.text = ""
	_open(deed_, text_)


## Says what comes now, with the yard still behind it. faces: who is shown, and pose how they sit.
func open_news(people: Array[DuelWho], kicker_: String, title_: String, text_: String, go_: String, faces: Array[int], pose := "hide") -> void:
	_people = people
	_guard = false
	_who = 0
	_faces = faces
	_pose = pose
	kicker.text = kicker_
	title.text = title_
	go.text = go_
	aside.text = ""
	_open("", text_)


func _open(deed_: String, text_: String) -> void:
	deed.text = deed_
	deed.visible = deed_ != ""
	kicker.visible = kicker.text != ""
	text.text = text_
	_left = -1.0
	_said = 0
	_in = 0.0
	_box.visible = true
	aside.visible = aside.text != ""
	go.disabled = false
	visible = true
	_lay_out()
	go.grab_focus(true)
	queue_redraw()


func close() -> void:
	visible = false
	_left = -1.0


func counting() -> bool:
	return visible and _left >= 0.0


func _press() -> void:
	if _left >= 0.0 or not visible:
		return
	opening.emit()
	if _guard and _who >= 0:
		_left = COUNT * BEAT
		_box.visible = false
		aside.visible = false
		go.release_focus()
	else:
		close()
		done.emit()


func _lay_out() -> void:
	if not is_inside_tree():
		return
	var w := size.x
	var h := size.y
	var wide := minf(w * 0.44, 640.0)
	var left := w * 0.09
	if _guard and _who == 1:
		left = w * 0.91 - wide
	var side := HORIZONTAL_ALIGNMENT_RIGHT if _guard and _who == 1 else HORIZONTAL_ALIGNMENT_LEFT
	var big := 170 if h > 760 else 124
	while big > 48 and GameTheme.SIGN.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > wide:
		big -= 4
	title.add_theme_font_size_override("font_size", big)
	title.add_theme_constant_override("line_spacing", 0)
	for l: Label in [kicker, title, deed, text]:
		l.horizontal_alignment = side
	text.custom_minimum_size.x = minf(wide, 470.0)
	text.size_flags_horizontal = SIZE_SHRINK_END if side == HORIZONTAL_ALIGNMENT_RIGHT else SIZE_SHRINK_BEGIN
	go.size_flags_horizontal = text.size_flags_horizontal
	_box.anchor_bottom = 1.0 # with anchors it shrinks again once the text has found its lines
	_box.offset_left = left
	_box.offset_right = left + wide
	_box.offset_top = 0.0
	_box.offset_bottom = 0.0
	aside.reset_size()
	aside.position = Vector2(_far_x() - aside.size.x / 2, h * 0.76)


func _near_x() -> float:
	return size.x * (0.65 if _who != 1 else 0.35)


func _far_x() -> float:
	return size.x * (0.9 if _who != 1 else 0.1)


func _process(dt: float) -> void:
	if not visible:
		return
	if held:
		return
	_time += dt
	_in = minf(1.0, _in + dt * 2.6)
	if _left >= 0.0:
		_left -= dt
		if _left <= 0.0:
			close()
			done.emit()
			return
	queue_redraw()


## The number that stands there now: 3, 2, 1, or 0 when it does not count.
func number() -> int:
	return clampi(ceili(_left / BEAT), 1, COUNT) if _left >= 0.0 else 0


func _draw() -> void:
	var w := size.x
	var h := size.y
	if not _guard:
		_draw_veil(0.95)
		for i in _faces.size():
			var s := h * 0.085
			DuelFaces.draw(self, Vector2(w * 0.78 + (i - (_faces.size() - 1) * 0.5) * s * 3.1, h * 0.72), s, _faces[i], _pose, _time + i, 0.95, 0.0, 0.6 - i * 1.2 if _faces.size() > 1 else -0.5)
		return
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	var ground := h * 0.72
	draw_rect(Rect2(0, ground, w, h - ground), Color("0f1520"))
	var s := h * 0.128
	if _who < 0:
		_pool(Vector2(w * 0.72, ground), h * 0.62, 1.0)
		DuelFaces.draw(self, Vector2(w * 0.63, ground), s * 0.86, 0, "hide", _time, 1.0, 0.0, 0.8)
		DuelFaces.draw(self, Vector2(w * 0.84, ground), s * 0.86, 1, "hide", _time, 1.0, 0.0, -0.8)
		DuelFaces.lamp(self, Vector2(w * 0.735, ground - s * 1.0), s, _time)
		return
	var near := _near_x()
	var far := _far_x()
	var come := smoothstep(0.0, 1.0, _in)
	var count := 1.0 - _left / (COUNT * BEAT) if _left >= 0.0 else 0.0
	if _left >= 0.0:
		near = lerpf(near, w * 0.5, smoothstep(0.0, 0.4, count))
	_pool(Vector2(near, ground), h * (0.5 + 0.55 * count), come)
	# somewhere in the dark, the other one. The finger moves now and then: nobody can be trusted
	var peek := smoothstep(0.0, 0.35, sin(_time * 0.9 - 1.2) - 0.72) if _left < 0.0 else 0.0
	DuelFaces.draw(self, Vector2(far, ground), h * 0.066, 1 - _who, "blind", _time, 0.4, peek * 1.3, (-1.0 if far > near else 1.0) * peek)
	DuelFaces.draw(self, Vector2(near, ground + (1.0 - come) * 30.0), s, _who, "lantern", _time, 0.35 + 0.65 * come)
	if _left >= 0.0:
		var part := fmod(_left / BEAT, 1.0)
		var big := int(h * 0.3 * (0.86 + 0.14 * part))
		draw_string(GameTheme.SIGN, Vector2(0, h * 0.27), str(number()), HORIZONTAL_ALIGNMENT_CENTER, w, big, Color(GameTheme.MOON, clampf(0.25 + part * 1.4, 0.0, 1.0)))
		draw_string(GameTheme.SIGN, Vector2(0, h * 0.88), "%s, eyes shut" % _people[1 - _who].title, HORIZONTAL_ALIGNMENT_CENTER, w, 38, GameTheme.MOON)


## The light of the lantern on the ground.
func _pool(at: Vector2, r: float, strong: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
	for i in 12:
		draw_circle(Vector2.ZERO, r * (1.0 - i * 0.075), Color(GameTheme.LANTERN, 0.017 * strong))
	draw_set_transform(Vector2(at.x, at.y - r * 0.35), 0.0, Vector2.ONE)
	for i in 14:
		draw_circle(Vector2.ZERO, r * (1.0 - i * 0.068), Color(GameTheme.LANTERN, 0.0085 * strong))
	draw_set_transform(Vector2.ZERO)


## Dark where the words stand, and the yard shows on the other side.
func _draw_veil(dark: float) -> void:
	veil(self, size, dark)


static func veil(on: CanvasItem, room: Vector2, dark: float) -> void:
	const PARTS := 24
	for i in PARTS:
		var a := float(i) / PARTS
		var b := float(i + 1) / PARTS
		var f := func(x: float) -> Color: return Color(DARK, lerpf(dark, 0.42, smoothstep(0.34, 0.95, x)))
		draw_part(on, Rect2(a * room.x, 0, (b - a) * room.x, room.y), f.call(a), f.call(b))


static func draw_part(on: CanvasItem, r: Rect2, a: Color, b: Color) -> void:
	on.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [a, b, b, a])
