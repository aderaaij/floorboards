class_name DuelCover
extends Control
## The card between two turns. On one computer it covers everything when the screen changes hands: whose turn it is stands large
## on that player's own side with the lantern, and the other one sits far away with both hands before the eyes. After the button
## it counts to three, for whoever is still looking. It knows only names, never anything of the match.

signal opening ## The button was pressed. What is behind the card may start to be made only at done.
signal done

const COUNT := 3
const COUNT_SIZE := 256
const BEAT := 0.62 ## Seconds for each number.
const DARK := Color("0b1019")
const GROUND := 0.72
const FRAME := 1.0 / 24.0 ## The two of them only breathe and blink.


## One thing in the picture, drawn again only when it moves by itself.
class Layer extends Control:
	var paint: Callable

	func _init(paint_: Callable) -> void:
		paint = paint_
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		paint.call(self)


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
var _drawn := 0.0 ## Since the figures were drawn.
var _light: Layer ## The lantern on the ground.
var _glow: Layer ## And in the air.
var _figures: Layer
var _near: Layer ## Whose turn it is.
var _count: Layer


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_light = _layer(_draw_light)
	_glow = _layer(_draw_glow)
	_figures = _layer(_draw_figures)
	_near = _layer(_draw_near)
	_count = _layer(_draw_count)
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


func _layer(paint: Callable) -> Layer:
	var l := Layer.new(paint)
	add_child(l)
	return l


func _label(kind: String, size_: int) -> Label:
	var l := Label.new()
	l.theme_type_variation = kind
	l.add_theme_font_size_override("font_size", size_)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(l)
	return l


## Hides everything. who is 0 or 1, or -1 when both may look.
## holds: this player has the computer already.
func open_guard(people: Array[DuelWho], who: int, first: bool, deed_: String, text_: String, holds := false) -> void:
	_people = people
	_who = who
	_guard = true
	if who >= 0:
		kicker.text = "The first turn is for" if first else "Keep the computer," if holds else "Now give the computer to"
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
	if not held: # else when the boards go
		go.grab_focus(true)
	queue_redraw()


func close() -> void:
	visible = false
	_left = -1.0


func counting() -> bool:
	return visible and _left >= 0.0


func _press() -> void:
	if _left >= 0.0 or not visible or held:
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
	for l: Layer in [_light, _glow, _figures, _near, _count]:
		l.queue_redraw()
	queue_redraw()
	_place()
	aside.reset_size()
	aside.position = Vector2(_far_x() - aside.size.x / 2, h * 0.76)


func _near_x() -> float:
	return size.x * (0.65 if _who != 1 else 0.35)


func _far_x() -> float:
	return size.x * (0.9 if _who != 1 else 0.1)


func _process(dt: float) -> void:
	if not visible or held:
		return
	_time += dt
	_drawn += dt
	var arriving := _in < 1.0
	_in = minf(1.0, _in + dt * 2.6)
	if _left >= 0.0:
		_left -= dt
		if _left <= 0.0:
			close()
			done.emit()
			return
		_count.queue_redraw()
	if arriving or _left >= 0.0:
		_place()
	if _drawn >= FRAME or arriving:
		_drawn = 0.0
		_figures.queue_redraw()
		_near.queue_redraw()


## Moves what only changes its place: nothing is drawn for it.
func _place() -> void:
	var ground := size.y * GROUND
	var alone := _guard and _who >= 0
	_near.visible = alone
	_count.visible = alone and _left >= 0.0
	_light.visible = _guard
	_glow.visible = _guard or _pose == "lantern"
	if not alone:
		_glow.position = Vector2(size.x * 0.735, ground - size.y * 0.128 * 0.38) if _guard else Vector2(size.x * 0.78, ground) + DuelFaces.FLAME * size.y * 0.085
		_glow.modulate.a = 1.0
		_glow.scale = Vector2.ONE * (1.0 if _guard else 0.6)
		_light.position = Vector2(size.x * 0.72, ground)
		_light.scale = Vector2.ONE * 0.62
		_light.modulate.a = 1.0
		return
	var count := 1.0 - _left / (COUNT * BEAT) if _left >= 0.0 else 0.0
	var come := smoothstep(0.0, 1.0, _in)
	var x := lerpf(_near_x(), size.x * 0.5, smoothstep(0.0, 0.4, count))
	_near.position = Vector2(x, ground + (1.0 - come) * 30.0)
	_light.position = Vector2(x, ground)
	_light.scale = Vector2.ONE * (0.5 + 0.55 * count)
	_light.modulate.a = come
	_glow.position = _near.position + DuelFaces.FLAME * size.y * 0.128
	_glow.scale = Vector2.ONE
	_glow.modulate.a = come


## The number that stands there now: 3, 2, 1, or 0 when it does not count.
func number() -> int:
	return clampi(ceili(_left / BEAT), 1, COUNT) if _left >= 0.0 else 0


## What stands still, drawn once.
func _draw() -> void:
	if _guard:
		DuelNight.draw(self, size, size.y * GROUND, _who == 1)
	else:
		_draw_veil(0.95)


func _draw_figures(on: Layer) -> void:
	var w := size.x
	var h := size.y
	var ground := h * GROUND
	if not _guard:
		for i in _faces.size():
			var s := h * 0.085
			DuelFaces.draw(on, Vector2(w * 0.78 + (i - (_faces.size() - 1) * 0.5) * s * 3.1, ground), s, _faces[i], _pose, _time + i, 0.95, 0.0, 0.6 - i * 1.2 if _faces.size() > 1 else -0.5)
	elif _who < 0:
		var s := h * 0.128
		DuelFaces.draw(on, Vector2(w * 0.63, ground), s * 0.86, 0, "hide", _time, 1.0, 0.0, 0.8)
		DuelFaces.draw(on, Vector2(w * 0.84, ground), s * 0.86, 1, "hide", _time, 1.0, 0.0, -0.8)
		DuelFaces.lamp(on, Vector2(w * 0.735, ground - s * 1.0), s, _time)
	else: # somewhere in the dark, the other one. The finger moves now and then: nobody can be trusted
		var peek := smoothstep(0.0, 0.35, sin(_time * 0.9 - 1.2) - 0.72) if _left < 0.0 else 0.0
		DuelFaces.draw(on, Vector2(_far_x(), ground), h * 0.066, 1 - _who, "blind", _time, 0.4, peek * 1.3, (-1.0 if _far_x() > _near_x() else 1.0) * peek)


func _draw_near(on: Layer) -> void:
	if _guard and _who >= 0:
		DuelFaces.draw(on, Vector2.ZERO, size.y * 0.128, _who, "lantern", _time, 0.35 + 0.65 * smoothstep(0.0, 1.0, _in))


func _draw_count(on: Layer) -> void:
	if _left < 0.0 or _people.size() < 2 or _who < 0:
		return
	var part := fmod(_left / BEAT, 1.0)
	# Every size of letters is kept for good, and large ones take megabytes. So they are made once, and the paper shrinks.
	var by := size.y * 0.3 * (0.86 + 0.14 * part) / COUNT_SIZE
	on.draw_set_transform(Vector2(0, size.y * 0.27), 0.0, Vector2.ONE * by)
	on.draw_string(GameTheme.SIGN, Vector2.ZERO, str(number()), HORIZONTAL_ALIGNMENT_CENTER, size.x / by, COUNT_SIZE, Color(GameTheme.MOON, clampf(0.25 + part * 1.4, 0.0, 1.0)))
	on.draw_set_transform(Vector2.ZERO)
	on.draw_string(GameTheme.SIGN, Vector2(0, size.y * 0.88), "%s, eyes shut" % _people[1 - _who].title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, GameTheme.MOON)


## The light of the lantern on the ground, and in the air behind both of them.
func _draw_light(on: Layer) -> void:
	var r := size.y
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.24))
	DuelFaces.glow(on, Vector2.ZERO, r, 0.5)
	on.draw_set_transform(Vector2.ZERO)


func _draw_glow(on: Layer) -> void:
	DuelFaces.glow(on, Vector2.ZERO, size.y * 0.62, 0.85)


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
