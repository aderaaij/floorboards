class_name Shutters
extends CanvasLayer
## From one screen to another: boards are pushed in front of the picture from both sides, something changes behind them,
## and they go away again. A lantern passes on the other side while they are closed. Calm: a short fade.

const IN := 0.24
const OUT := 0.34
const ROWS := 9

static var leaving := false ## The program is on its way out: nothing new is opened any more.
static var _running: Shutters

var _face: Control
var _shut := 0.0
var _gleam := 0.0
var _calm := false
var _opening := false


## Ends the program a moment later, once the sound thread has let go of the loops. The tree does the waiting: whoever asked may
## be gone by then. False when it was asked before.
static func leave(tree: SceneTree) -> bool:
	if leaving:
		return false
	leaving = true
	tree.create_timer(0.25).timeout.connect(tree.quit)
	return true


## Closes, calls the change, and opens. A second wish while they close is not heard. While they open it turns them round.
static func through(from: Node, change: Callable) -> void:
	if leaving:
		return
	var s := Shutters.new()
	if is_instance_valid(_running):
		if not _running._opening:
			s.free()
			return
		s._shut = _running._shut
		_running.queue_free()
	_running = s
	from.get_tree().root.add_child(s) # it outlives the scene it was asked from
	s._go(change)


func _init() -> void:
	layer = 50
	_face = Control.new()
	_face.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_face)
	_face.draw.connect(_paint)


func _ready() -> void:
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_calm = bool(Settings.get_value("calm"))


func _go(change: Callable) -> void:
	var t := create_tween()
	t.tween_method(_set_shut, _shut, 1.0, IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished
	await get_tree().process_frame
	if leaving:
		return
	Graphics.unseen()
	if change.is_valid():
		change.call()
	for i in 3: # the first pictures of something new come late
		await get_tree().process_frame
	_opening = true
	t = create_tween()
	t.tween_method(_set_shut, 1.0, 0.0, OUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await t.finished
	_running = null
	queue_free()


func _set_shut(v: float) -> void:
	_shut = v
	_face.queue_redraw()


func _process(dt: float) -> void:
	_gleam += dt
	if _shut >= 1.0:
		_face.queue_redraw()


func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton) and _face.mouse_filter == Control.MOUSE_FILTER_STOP:
		get_viewport().set_input_as_handled() # nothing gets through while they are closed


func _paint() -> void:
	var size := _face.size
	if _calm:
		_face.draw_rect(Rect2(Vector2.ZERO, size), Color(GameTheme.NIGHT, _shut))
		return
	var tall := size.y / ROWS
	if _shut >= 0.999: # the night outside, and the lantern in the chinks
		_face.draw_rect(Rect2(Vector2.ZERO, size), Color("0b1018"))
		for k in 9:
			_face.draw_circle(Vector2(size.x * (0.2 + _gleam * 0.7), size.y * 0.55), 330.0 - k * 34.0, Color(GameTheme.LANTERN, 0.07), true, -1, true)
	for i in ROWS:
		var part := clampf(_shut * 1.45 - 0.45 * MeshKit.rnd(i, 77), 0.0, 1.0)
		if part <= 0.0:
			continue
		var wide := size.x + 90.0
		var x := lerpf(-wide - 20.0, -30.0, part) if i % 2 == 0 else lerpf(size.x + 20.0, -30.0, part)
		PlankBoard.plank(_face, Rect2(x, i * tall + 1.5, wide, tall - 3.0), i + 3)
