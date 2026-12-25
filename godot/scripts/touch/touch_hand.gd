class_name TouchHand
extends Control
## Fingers on the picture, for main.gd: it turns them into the tile that is pointed at, the job that is done and the view that
## moves, and shows in a glass above the finger what the finger hides. What a job may do is still decided where it always was.

const SHOWS := 0.13 ## Seconds before the glass comes: a tap needs none.
const WIDE := 124.0
const ABOVE := 104.0 ## From the finger to the middle of the glass.
const TILE := 58.0 ## How large the tile is in the glass, at the least.
const SMALL := 22.0 ## Points. A tap on smaller tiles does nothing but show the tile: nobody hits those blindly.
const LOOKS := 2.2 ## Seconds that a tile stays marked after such a tap.

var game: Node ## main.gd
var fingers := Fingers.new()
var crawl: SwitchButton ## Only in the hay: what Shift does on a keyboard.

var _glass: ColorRect
var _paint: ShaderMaterial
var _copy: BackBufferCopy
var _looks := 0.0
var _told_small := false


func _init(game_: Node) -> void:
	game = game_
	mouse_filter = MOUSE_FILTER_IGNORE
	process_priority = 2 # after the game, which puts the words beside the tile


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copy.visible = false
	add_child(_copy)
	_glass = ColorRect.new()
	_glass.size = Vector2(WIDE, WIDE)
	_glass.mouse_filter = MOUSE_FILTER_IGNORE
	_glass.visible = false
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://shaders/glass.gdshader")
	_glass.material = _paint
	add_child(_glass)
	crawl = SwitchButton.new("Crawl along")
	crawl.toggled.connect(func(on_: bool) -> void:
		game.hud.say("Pull, crawl in and stuff shut, in one go." if on_ else "One job at a time again."))
	crawl.visible = false
	add_child(crawl)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## True when this event is not for anybody else. The mouse that Godot makes out of the first finger is for buttons only.
func takes(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.canceled:
			_does(fingers.cancel())
		elif t.pressed and game.hud.touch.over(t.position):
			return true # for a button; fingers that were down before go on
		elif t.pressed:
			_does(fingers.press(t.index, t.position, _now()))
		else:
			_does(fingers.lift(t.index, t.position, _now()))
		return true
	if e is InputEventScreenDrag:
		_does(fingers.move((e as InputEventScreenDrag).index, (e as InputEventScreenDrag).position, _now()))
		return true
	return e is InputEventMouse


func let_go() -> void:
	_does(fingers.cancel())
	_looks = 0.0


func _does(what: int) -> void:
	match what:
		Fingers.AIM:
			if game.phase == "build":
				_looks = 0.0
				game.hud.touch.unpin()
				_aim()
		Fingers.LET_GO:
			game._hover = null
		Fingers.DO:
			if game.phase == "build":
				_do()
			else:
				game._hurry()
		Fingers.VIEW:
			game.rig.slide(fingers.slide)
			game.rig.zoom(1.0 / fingers.pinch, fingers.middle)
			if fingers.twist != 0.0:
				game.rig.turn(Vector2(-fingers.twist, 0.0))


func _aim() -> void:
	game._hover = game.view.tile_under(fingers.at, game.layer)
	game._keys_hover = false


## How large a tile is here, in points.
func tile_points(p: Vector3i) -> float:
	var r: Rect2 = game.view.tile_rect(p)
	return minf(r.size.x, r.size.y) * Touch.point


func _do() -> void:
	_aim()
	var p: Variant = game._hover
	if p == null:
		return
	var quick := _now() - fingers._since < Fingers.QUICK
	if quick and tile_points(p) < SMALL:
		_looks = LOOKS
		if not _told_small:
			_told_small = true
			game.hud.say("The tiles are small here. Hold and slide to choose one, or bring them closer with two fingers.")
		return
	var c: Dictionary = game.place.check(game.state, game.job, p)
	game._struck = false
	if crawl.visible and crawl.button_pressed:
		game._crawl(p, true)
	else:
		game._try_tile(p, true)
	game._struck = false
	game._hover = null
	if not c.ok: # the words beside the finger go with it, so they are said once more
		game.hud.say(game.view.refusal(game.job, p, str(c.reason)))


func _process(dt: float) -> void:
	if fingers.count() > 0 and (game.hud.covered() or not is_visible_in_tree()):
		let_go()
	if _looks > 0.0:
		_looks -= dt
		if _looks <= 0.0 and not fingers.aiming():
			game._hover = null
	crawl.visible = game.phase == "build" and HayCrawl.can(game.place, game.job)
	if crawl.visible:
		crawl.position = game.hud.touch.clear_part().position + Vector2(8, game.hud.touch.clear_part().size.y - crawl.size.y)
	_show()


func _show() -> void:
	var p: Variant = game._hover
	var shows: bool = game.phase == "build" and p != null and (_looks > 0.0 or fingers.aiming() and fingers.held(_now()) >= SHOWS)
	_glass.visible = shows
	_copy.visible = shows
	if not shows:
		return
	var r: Rect2 = game.view.tile_rect(p)
	var larger := maxf(1.5, TILE / maxf(1.0, minf(r.size.x, r.size.y)))
	var room: Rect2 = game.hud.touch.clear_part()
	var at := glass_at(fingers.at, room)
	_glass.position = (at - _glass.size * 0.5).round()
	_paint.set_shader_parameter("centre", r.get_center() / size)
	_paint.set_shader_parameter("reach", Vector2(WIDE, WIDE) * 0.5 / larger / size)
	var tip: Control = game.hud.tip
	if tip.visible:
		tip.position = tip_at(tip.size, _glass.get_rect(), Rect2(Vector2.ZERO, size).grow(-8.0), room, fingers.at)


## Above the finger. Where there is no room, beside it, on the side with more of it.
static func glass_at(finger: Vector2, room: Rect2) -> Vector2:
	var half := WIDE * 0.5
	var at := finger - Vector2(0, ABOVE)
	if at.y - half < room.position.y:
		at.y = room.position.y + half
		if finger.y - at.y < half + 14.0: # it would lie under the finger
			at.x += (ABOVE + 14.0) * (1.0 if finger.x < room.get_center().x else -1.0)
	return at.clamp(room.position + Vector2(half, half), (room.end - Vector2(half, half)).max(room.position + Vector2(half, half)))


## Beside the glass, away from the finger's hand, and inside the screen.
static func tip_at(tip: Vector2, glass: Rect2, all: Rect2, room: Rect2, finger: Vector2) -> Vector2:
	var right := Vector2(glass.end.x + 10.0, glass.get_center().y - tip.y * 0.5)
	var left := Vector2(glass.position.x - tip.x - 10.0, right.y)
	var hides_right := absf(finger.y - glass.get_center().y) < glass.size.y * 0.5 and finger.x > glass.get_center().x
	var at := left if right.x + tip.x > room.end.x or hides_right else right
	at = at.clamp(all.position, (all.end - tip).max(all.position)).round()
	if Rect2(at, tip).intersects(glass): # no room on that side
		at.x = clampf(right.x, all.position.x, all.end.x - tip.x) if at.x < glass.get_center().x and right.x + tip.x <= all.end.x else at.x
	if Rect2(at, tip).intersects(glass):
		at.y = glass.position.y - tip.y - 6.0 if glass.position.y - tip.y - 6.0 >= all.position.y else glass.end.y + 6.0
	return at.round()
