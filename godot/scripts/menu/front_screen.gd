class_name FrontScreen
extends Control
## The title, and the choice of a place: one picture, looked at from two sides. See Village for what is in it.

signal continue_wanted
signal places_wanted
signal night_wanted(id: String, night: int) ## Night 0: where it was left.
signal duel_wanted
signal quit_wanted
signal back_wanted ## From the choice of a place to whatever it was opened from.

const SAID: Array[String] = ["Shh.", "Not so loud.", "Somewhere else, then.", "Please look at the stars."]

var village: Village
var title: BoxContainer
var places: Control
var go: WordButton
var menu: Array[WordButton] = []
var signs: Array[PlaceSign] = []
var settings: SettingsPanel
var nights: NightBoard ## Only for fingers.
var audio: GameAudio

var _port: SubViewport
var _picture: TextureRect
var _whisper: Label
var _whisper_for := 0.0
var _said := 0
var _from_title := false
var _top: TopLayer
var _ask: Label
var _back: WordButton


func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP
	theme = GameTheme.build()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_make_title()
	places = Control.new()
	places.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(places)
	places.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	places.visible = false
	_ask = _words("Where to hide?", 54, places)
	_ask.position = Vector2(34, 10)
	if Touch.on:
		_ask.add_theme_font_size_override("font_size", 54 if not Touch.compact else 34)
	_back = WordButton.new("Back", 30)
	_back.tooltip_text = "Escape"
	_outline(_back)
	_back.pressed.connect(leave_places)
	places.add_child(_back)
	_back.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_back.offset_left = 34
	_back.offset_top = -62
	if Touch.on:
		Touch.bus.changed.connect(_seat)
		_seat()
	_whisper = _words("", 26, self)
	_whisper.modulate.a = 0.0
	settings = SettingsPanel.new()
	add_child(settings)
	_top = TopLayer.new(self)
	add_child(_top)
	for layer: Control in [title, places, settings]:
		_top.add(layer)
	if Touch.on:
		nights = NightBoard.new()
		add_child(nights)
		_top.add(nights)
		nights.picked.connect(func(id: String, night: int) -> void: night_wanted.emit(id, night))
	Graphics.bus.changed.connect(_fit)
	get_window().size_changed.connect(_fit)


func _words(text: String, size_: int, parent: Node) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Sign"
	l.text = text
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_)
	_outline(l)
	parent.add_child(l)
	return l


## With touch the safe area may come later, and it changes when the phone is turned round.
func _seat() -> void:
	title.offset_left = Touch.margins.x
	title.offset_bottom = -(36.0 if not Touch.compact else 8.0) - Touch.margins.w
	_ask.position = Vector2(Touch.inset(34.0).x, 2.0 + Touch.margins.y)
	_back.offset_left = Touch.inset(34.0).x
	_back.offset_bottom = -Touch.inset(10.0).w
	_back.offset_top = _back.offset_bottom - Touch.finger()


## Keeps the words apart from the grass behind them.
static func _outline(c: Control) -> void:
	c.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.12, 0.7))
	c.add_theme_constant_override("outline_size", 8)


func _make_title() -> void:
	title = VBoxContainer.new()
	title.mouse_filter = MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", 2)
	title.alignment = BoxContainer.ALIGNMENT_END
	add_child(title)
	title.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	title.anchor_left = 0.058
	title.offset_bottom = -36
	for m: Array in [["Continue", func() -> void: continue_wanted.emit()], ["Where to hide", _to_places],
			["Two players", func() -> void: duel_wanted.emit()], ["Settings", func() -> void: settings.open()], ["Quit", func() -> void: quit_wanted.emit()]]:
		if Touch.on and m[0] in ["Two players", "Quit"]: # one player there, and an app is left, not closed
			continue
		var b := WordButton.new(m[0], (48 if menu.is_empty() else 32) - (12 if Touch.compact else 0))
		b.pressed.connect(func() -> void: _sound("menu_open"))
		b.pressed.connect(m[1])
		b.mouse_entered.connect(_sound.bind("menu_move"))
		b.focus_entered.connect(_sound.bind("menu_move"))
		_outline(b)
		title.add_child(b)
		menu.append(b)
	go = menu[0]


func _to_places() -> void:
	_from_title = true
	places_wanted.emit()


func _sound(key: String) -> void:
	if audio and visible:
		audio.cue(key)


## Builds the picture. It has a world of its own, so the place behind it is not disturbed.
func _wake() -> void:
	if village:
		return
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.msaa_3d = Viewport.MSAA_4X if Graphics.level > Graphics.LOW else Viewport.MSAA_DISABLED
	add_child(_port)
	Graphics.watch(_port)
	village = Village.new()
	_port.add_child(village)
	village.ducked.connect(_whispered)
	_picture.texture = _port.get_texture()
	_fit()


## It is there only while it is looked at: a night has no use for it.
func _sleep() -> void:
	if village:
		_picture.texture = null
		remove_child(_port)
		_port.queue_free()
		village = null
		_port = null


func _fit() -> void:
	if _port:
		_port.size = get_window().size
		_port.scaling_3d_scale = Graphics.part(get_window().size.y)


## From the pixels of the picture to those of the interface.
func _ratio() -> float:
	return size.x / maxf(1.0, _port.size.x)


## words: under the first line. first: nothing was ever played.
func open_title(words: String, first: bool) -> void:
	_wake()
	go.text = "The first night" if first else "Continue"
	go.small = words
	go.custom_minimum_size.y = 84 if not Touch.compact else 66
	visible = true
	settings.visible = false
	places.visible = false
	title.visible = true
	_from_title = false
	village.go(false, true)
	village.point_at("")
	go.grab_focus(true)
	_sound("title_open")


func open_places(list: Array[Dictionary]) -> void:
	var was_open := visible
	_wake()
	visible = true
	title.visible = false
	settings.visible = false
	for s in signs:
		places.remove_child(s)
		s.queue_free()
	signs.clear()
	var here: PlaceSign = null
	for p in list:
		if not village.spots.has(p.id):
			continue
		var s := PlaceSign.new(p)
		s.picked.connect(func(id: String, night: int) -> void: _picked(id, night))
		s.pointed.connect(_point)
		places.add_child(s)
		signs.append(s)
		if p.here:
			village.point_at(p.id)
			here = s
	places.visible = true
	places.modulate.a = 0.0
	_from_title = _from_title and was_open
	village.go(true, not was_open or bool(Settings.get_value("calm")))
	_place_signs()
	if here:
		if here.word.focus_mode != Control.FOCUS_NONE: # with fingers the whole sign is one button
			here.word.grab_focus(true)


## A finger first gets the names of the nights to choose from, where there is a choice.
func _picked(id: String, night: int) -> void:
	if Touch.on:
		for s in signs:
			if s.place.id == id and int(s.place.nights) > 1:
				_point(id)
				nights.open(s.place)
				return
	night_wanted.emit(id, night)


func _point(id: String) -> void:
	_sound("menu_move")
	village.point_at(id)


func leave_places() -> void:
	_sound("menu_close")
	if _from_title:
		_from_title = false
		places.visible = false
		title.visible = true
		village.go(false)
		village.point_at("")
		menu[1].grab_focus(true)
	else:
		back_wanted.emit()


func close() -> void:
	visible = false
	title.visible = false
	places.visible = false
	settings.visible = false
	if nights:
		nights.visible = false
	_from_title = false
	_sleep()


func _whispered() -> void:
	_whisper.text = SAID[_said % SAID.size()]
	_said += 1
	_whisper_for = 1.9
	_whisper.position = village.hider_on_screen() * _ratio() + Vector2(22, -30)
	_sound("hider_gasp")


## Every sign under its place, and none over another.
func _place_signs() -> void:
	if Touch.compact:
		_place_low_signs()
		return
	var put: Array[Rect2] = []
	var order := signs.duplicate()
	order.sort_custom(func(a: PlaceSign, b: PlaceSign) -> bool: return village.where(a.place.id)[0].y < village.where(b.place.id)[0].y)
	for s: PlaceSign in order:
		var at := village.where(s.place.id)[0] * _ratio()
		var r := Rect2(clampf(at.x - PlaceSign.WIDE / 2, 10.0, size.x - PlaceSign.WIDE - 10.0), clampf(at.y + 6.0, 90.0, size.y - 210.0), PlaceSign.WIDE, 140)
		for other in put:
			var both := r.intersection(other)
			if both.size.x > 0.0 and both.size.x < 60.0: # a small step aside is enough
				r.position.x = clampf(r.position.x + (both.size.x + 6.0) * signf(r.position.x - other.position.x), 10.0, size.x - PlaceSign.WIDE - 10.0)
			if r.intersects(other):
				r.position.y = other.end.y + 8.0
		put.append(r)
		s.position = r.position.round()


## On a phone they are smaller, and there is less room to step aside: up or down, whichever is nearer.
func _place_low_signs() -> void:
	var m := Touch.inset(8.0)
	var room := Rect2(m.x, 48.0, size.x - m.x - m.z, size.y - 48.0 - m.w)
	var put: Array[Rect2] = [Rect2(m.x, size.y - m.w - Touch.finger(), 120, Touch.finger())] # Back
	for s in signs:
		var at := village.where(s.place.id)[0] * _ratio() + Vector2(-s.size.x * 0.5, 4.0)
		var best := at
		var least := INF
		for dy in range(-6, 7):
			for dx in range(-3, 4):
				var r := Rect2((at + Vector2(dx * 40.0, dy * 22.0)).clamp(room.position, room.end - s.size), s.size)
				var far := r.position.distance_to(at)
				if far < least and not put.any(func(p: Rect2) -> bool: return p.grow(4.0).intersects(r)):
					least = far
					best = r.position
		put.append(Rect2(best, s.size))
		s.position = best.round()


func _process(dt: float) -> void:
	if not visible:
		return
	_whisper_for -= dt
	_whisper.modulate.a = move_toward(_whisper.modulate.a, 1.0 if _whisper_for > 0.0 and title.visible else 0.0, dt * 5.0)
	if places.visible:
		_place_signs()
		places.modulate.a = move_toward(places.modulate.a, 1.0 if village.settled() else 0.0, dt * 5.0)


func _over_hider(at: Vector2) -> bool:
	return title.visible and village.is_on_hider(at / _ratio())


## The place in the picture under the mouse, or "".
func _place_at(at: Vector2) -> String:
	if places.visible:
		for s in signs:
			var ends := village.where(s.place.id)
			if Rect2(ends[1] * _ratio() - Vector2(85, 5), Vector2(170, (ends[0].y - ends[1].y) * _ratio() + 5)).has_point(at):
				return s.place.id
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var id := _place_at(e.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if id or _over_hider(e.position) else CURSOR_ARROW
		if id:
			village.point_at(id)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _over_hider(e.position):
			village.find()
		elif _place_at(e.position):
			_picked(_place_at(e.position), 0)


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if visible and k and k.pressed and not k.echo and k.keycode == KEY_ESCAPE and not settings.visible:
		get_viewport().set_input_as_handled()
		if places.visible:
			leave_places()
