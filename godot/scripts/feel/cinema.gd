class_name Cinema
extends Control
## The frame round a search: bars, one line of text as in a film, and the controls of a replay. While nobody touches the mouse the
## rest of the interface steps back; it returns with the first movement.

signal wanted(what: String) ## "back", "hold", "on" or "end", from the controls of a replay.

const TOP := 54.0
const BOTTOM := 84.0
const STAYS := 4.2 ## Seconds that a caption is up at the most.

var on := false: ## A search is coming or running.
	set(v):
		on = v
		_awake = 0.0
var replaying := false
var held := false:
	set(v):
		held = v
		_hold.text = "Resume" if v else "Pause"

var _top := TOP if not Touch.compact else 22.0
var _bottom := BOTTOM if not Touch.on else Touch.dock() + 6.0
var _hud: Hud
var _front := Control.new() ## The words lie over the interface, the bars under it.
var _in := 0.0
var _awake := 0.0
var _line: Label
var _for := 0.0 ## How much longer the line stays.
var _kept := 0.0 ## As long as this is above 0 the line may not be taken away by a caption.
var _next := "" ## What waits for its turn.
var _hint: Label
var _bar: HBoxContainer
var _hold: Button
var _quiet: Array[Dictionary] = [] ## {node, least}


func _init(hud: Hud) -> void:
	_hud = hud
	mouse_filter = MOUSE_FILTER_IGNORE
	_front.mouse_filter = MOUSE_FILTER_IGNORE
	_hold = Button.new()
	_hold.text = "Pause"
	_front.theme = GameTheme.build()
	_line = _words(36 if not Touch.compact else 25)
	_hint = _words(17 if not Touch.compact else 15)
	_hint.text = Touch.words("Press space or click to hurry")
	_hint.add_theme_color_override("font_color", GameTheme.MOON_DIM)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 26)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_front.add_child(_bar)
	for b: Array in [["Previous check", "back", "Left arrow"], ["", "hold", "P"], ["Next check", "on", "Right arrow"], ["Skip to the end", "end", "End"]]:
		var button: Button = _hold if b[1] == "hold" else Button.new()
		if b[0]:
			button.text = b[0]
		button.theme_type_variation = "PlainButton"
		button.tooltip_text = b[2]
		button.focus_mode = FOCUS_NONE # the keyboard belongs to the film
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var what: String = b[1]
		button.pressed.connect(func() -> void: wanted.emit(what))
		_bar.add_child(button)
	_bar.visible = false
	for n: Array in [[hud.night_title.get_parent(), 0.0], [hud.pressure.get_parent(), 0.0], [hud.layers, 0.0], [hud.fast, 1.0], [hud.checks, 0.55]]:
		_quiet.append({"node": n[0], "least": n[1], "now": 1.0})
	hud.caption.self_modulate.a = 0.0 # said here instead


func _ready() -> void:
	process_priority = 1 # after the hud, which has its own say in what is seen
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hud.add_sibling.call_deferred(_front)
	_front.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _words(size_: int) -> Label:
	var l := Label.new()
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.theme_type_variation = "Sign"
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.55))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_front.add_child(l)
	return l


## A caption. One that matters is not taken away until it could be read.
func say(text: String, matters := false) -> void:
	if text == "":
		return
	if not matters and _kept > 0.0:
		_next = text
		return
	_line.text = text
	_line.modulate.a = 0.0
	_for = STAYS + (0.0 if matters else 0.6)
	_kept = 2.3 if matters else 0.0
	_next = ""


func quiet() -> void:
	_for = 0.0
	_kept = 0.0
	_next = ""


## Tells the player once that they need not wait.
func offer_to_hurry(yes: bool) -> void:
	if yes:
		_hint.text = Touch.words("Press space or click to hurry")
	_hint.set_meta("on", yes)


## Tells why the film runs faster now.
func same_again(yes: bool) -> void:
	if yes:
		_hint.text = "The same as last time"
	_hint.set_meta("known", yes)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 1.5:
		_awake = 2.2


func _process(dt: float) -> void:
	_front.visible = not _hud.covered()
	var fade := 1.0 if on else 0.0
	_in = move_toward(_in, fade, dt * (1.5 if on else 2.2))
	_awake = maxf(0.0, _awake - dt)
	var calm := 1.0 if held else clampf(_awake * 3.0, 0.0, 1.0)
	for q in _quiet:
		var n: CanvasItem = q.node
		if is_instance_valid(n):
			var to := lerpf(1.0, lerpf(q.least, 1.0, calm), _in)
			if n in _hud._chrome: # the hud sets these anew in every frame, for a card
				q.now = move_toward(q.now, to, dt * 4.0)
				n.modulate.a = q.now * _hud._chrome_in
			else:
				n.modulate.a = move_toward(n.modulate.a, to, dt * 4.0)
	if _in > 0.0 or get_meta("drawn", 0.0) > 0.0:
		set_meta("drawn", _in)
		queue_redraw()

	if not held:
		_for -= dt
		_kept -= dt
	if _kept <= 0.0 and _next != "":
		say(_next)
	_line.modulate.a = move_toward(_line.modulate.a, 1.0 if _for > 0.0 and on else 0.0, dt * (4.5 if _for > 0.0 else 2.2))
	_line.reset_size()
	var low := size.y - _bottom - 26.0
	_line.position = Vector2((size.x - _line.size.x) * 0.5, low - _line.size.y).round()
	_hint.modulate.a = move_toward(_hint.modulate.a, 0.8 if on and (_hint.get_meta("on", false) or _hint.get_meta("known", false)) else 0.0, dt * 2.0)
	_hint.reset_size()
	if Touch.on and _bar.visible:
		_hint.modulate.a = 0.0
	_hint.position = Vector2((size.x - _hint.size.x) * 0.5, size.y - _bottom * 0.5 - _hint.size.y * 0.5).round()
	_bar.visible = on and replaying
	if _bar.visible:
		_bar.reset_size()
		_bar.position = Vector2((size.x - _bar.size.x) * 0.5, size.y - _bottom * 0.5 - _bar.size.y * 0.5).round()
		if Touch.on: # the buttons of the hud are on the right
			_bar.position = Vector2(Touch.inset(24.0).x, size.y - Touch.inset(10.0).w - _bar.size.y).round()


func _draw() -> void:
	if _in <= 0.0:
		return
	var k := _in * _in * (3.0 - 2.0 * _in)
	draw_rect(Rect2(0, 0, size.x, _top * k), Color(0.012, 0.016, 0.026))
	draw_rect(Rect2(0, size.y - _bottom * k, size.x, _bottom * k), Color(0.012, 0.016, 0.026))
