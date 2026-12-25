class_name FarmLens
extends Node3D
## The camera of the visit, its focus, its edges, and its light. It hardly ever moves in a way that can be seen happening: every
## shot is a place to drift to over many seconds, and one shot is a cut.
##
## One rule stands above all the shots: whoever can still make a sound is in the picture, whole, for as long as the player can do
## something about it. So are his boots and his head, and none of them behind paper. A shot only says what it would like to see; fit()
## makes room for the rest. Close is only for the seconds of the key, and there their rings stay, at the edge.
##
## Every frame: lens.watch(visit, dt), after the people have moved. The scene multiplies the time of the visit by lens.pace.

signal heart(strength: float) ## A beat, while they hold their breath. The sound and the edges of the picture beat together.
signal cut ## The one cut. For a sound that should end or begin with it.

const FOV := 26.0
const SOFT := 0.07 ## The room that a shot leaves around what must be seen, in parts of half the window.
const HARD := 0.015 ## And the least there ever is, also when he walks faster than the camera likes.
const COMES := 1.0 / 70.0 ## The push-in, in parts per second: it starts when he sits down again, long before the turn,
const COMES_ON := 1.0 / 17.0 ## and goes on through the turn. By the time one sees that it is close, it has been going for a minute.
const TOP := 92.0 ## What the words need, in pixels: his line on top,
const LOW := 92.0 ## the breath at the bottom,
const CRACK := 11 ## The key falls through at the left of this board,
const CRACK_Z := -0.95 ## about here.
const COMING := 0.35 ## A cough this far on brings its owner into the picture. It is more than four seconds from being heard.
const STAYS := 4.5 ## Seconds that the picture stays with what he looked at.

## The parts of a view. Where it looks (on the plane where the house is cut open), how much it sees from top to bottom, how
## far the eye is above and beside that, the angle of the lens, how deep it is still sharp, and how unsharp it gets behind that.
enum {X, Y, TALL, LIFT, SIDE, ANGLE, DEPTH, BLUR, PARTS}

## What the rules call a beat, and the shot that goes with it. A beat that is not here gets the whole house.
const SHOT_OF: Dictionary[StringName, StringName] = {
	&"arrive": &"whole", &"sit": &"sink", &"milk": &"glass", &"dresser": &"gaze", &"window": &"window", &"stove": &"gaze",
	&"again": &"push", &"turn": &"push", &"table": &"under", &"leave": &"under",
}

var calm: bool: ## A plain, steady view of both floors: no close shots, no cut, no slow motion, no pulse.
	get: return Settings.get_value("calm")
var pace := 1.0 ## How fast the visit should go by. A little under 1 at the end of the turn, which gives the player time too.
var open := Rect2(0, 0, 1, 1) ## The part of the window that no panel covers.
var paper := Rect2() ## His notebook, in parts of the window. No head goes behind it.
var also: Array[Vector3] = [] ## Other points that have to be seen: where the answers hang, for example.
var aspect := 0.0 ## Width by height. 0: that of the window.
var shot: StringName = &"whole"
var cuts := 0
var black := 0.0 ## 1: the end, after the light has fallen on them.
var spots: Dictionary = {} ## Where things are, by name. Anything the room does not know is worked out from the boards.

# The house, until a room says otherwise. The floor is at y 0 and the house is cut open at z 0.
const BOARDS := 14
const WALK := -1.55 ## How far back he walks,
const SEAT := -2.8 ## and sits.
const LIE := -1.2 ## How far back the three lie,
const HEADS := -0.55 ## and how high they come, against the floor.
var board := 1.0 ## How wide a board is.
var hollow := 1.2 ## How deep it is under the floor.
var ceiling := 5.3
var stands := 3.3 ## How high his eyes are,
var sits := 2.6 ## and when he sits.

var camera := Camera3D.new()
var key: Node3D ## The little key of his watch. Without it, the lens guesses where it is.

var _now := PackedFloat64Array()
var _speed := PackedFloat64Array()
var _for := 0.0 ## Seconds in this shot.
var _beat: StringName
var _ended: StringName
var _gaze: StringName
var _gaze_for := 0.0
var _gaze_at := Vector3.INF
var _key_for := 0.0
var _key_was: Variant = null
var _back := 0.0 ## In the shot of the key: 0 close to it, 1 back, with everybody who is in the light.
var _push := 0.0
var _push_speed := 0.0
var _since := 0.0 ## Seconds since it ended.
var _was_board := 0.0
var _walks := 0.0
var _held := 0.0
var _close := 0.0 ## 1: everything but the three and his boots is dark.
var _needs: Array[bool] = [] ## For each of the three: do they have to be seen?
var _inside: Array[bool] = [] ## Who the camera has reached. These it does not lose again.
var _soon := Rect2(0, 0, 1, 1) ## What will be open when the answers are there. The camera goes there while he asks.
var _asks := false
var _head := Vector3.INF
var _head_in := false
var _aim := Vector3.INF ## The head that fit() keeps clear of paper: where it is, or where it will be in a moment.
var _under_paper := false ## His head goes below the notebook, and not beside it.
var _dark := 0.0
var _next_beat := 0.0
var _pulse := 0.0
var _clear := Rect2(0, 0, 1, 1)
var _visit: Object
var _edges: ColorRect
var _mat := ShaderMaterial.new()
var _glint := OmniLight3D.new() ## A little more light on what he looks at.
var _fall := SpotLight3D.new() ## What falls through the boards when the table is moved.
var _env: Environment
var _was_grade := Vector3.ONE


func _init() -> void:
	_now.resize(PARTS)
	_speed.resize(PARTS)
	camera.near = 0.1
	camera.far = 80.0
	add_child(camera)
	_glint.light_color = Color("dfe6ee")
	_glint.omni_range = 1.9
	_glint.light_energy = 0.0
	add_child(_glint)
	_fall.light_color = Color("ffc37a")
	_fall.rotation.x = -PI / 2
	_fall.spot_angle = 68.0
	_fall.light_energy = 0.0
	_fall.light_projector = _stripes()
	_fall.shadow_enabled = true # without it the lamp does not throw its picture
	add_child(_fall)


func _ready() -> void:
	_ink()
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_edges = ColorRect.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = preload("res://shaders/farm_edges.gdshader")
	_edges.material = _mat
	layer.add_child(_edges)
	_edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The lines round everything. OpenGL has no picture of which way things face, so there it goes without.
func _ink() -> void:
	if Graphics.old_renderer() or DisplayServer.get_name() == "headless":
		return
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	sheet.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = Ink.shader()
	mat.render_priority = -120 # before the rain and the light in the cracks
	sheet.material_override = mat
	sheet.position.z = -1.0
	sheet.extra_cull_margin = 16384.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(sheet)
	var fit_taps := func() -> void: mat.set_shader_parameter("taps", [6, 8, 12][Graphics.level])
	fit_taps.call()
	Graphics.bus.changed.connect(fit_taps)
	tree_exiting.connect(func() -> void: Graphics.bus.changed.disconnect(fit_taps))


## A new visit: the whole house, at once.
func begin(visit: Object) -> void:
	if _visit and _visit != visit:
		_let_go()
	if visit != _visit:
		_visit = visit
		visit.beat_began.connect(_on_beat)
		visit.ended.connect(_on_ended)
		visit.noted.connect(_on_noted)
	_beat = visit.beat
	_ended = &""
	cuts = 0
	black = 0.0
	pace = 1.0
	_gaze = &""
	_gaze_for = INF
	_key_was = null
	_back = 0.0
	_push = 0.0
	_push_speed = 0.0
	_since = 0.0
	_held = 0.0
	_close = 0.0
	_needs.resize(visit.state.folk.size())
	_needs.fill(true)
	_inside.resize(_needs.size())
	_inside.fill(false)
	_was_board = visit.officer.board
	_soon = open
	_asks = false
	_head = _head_at()
	_aim = _head
	_walks = 0.0
	_fall.light_energy = 0.0
	_take(SHOT_OF.get(_beat, &"whole"))
	snap()


## The whole house and nobody to follow: for the evening.
func rest() -> void:
	_let_go()
	_visit = null
	_ended = &""
	black = 0.0
	pace = 1.0
	_held = 0.0
	_fall.light_energy = 0.0
	_needs.clear()
	_inside.clear()
	_head = Vector3.INF
	open = Rect2(0, 0, 1, 1)
	_soon = open
	paper = Rect2()
	_take(&"whole")


## In the morning: the whole house right of the card, so that the road is in the picture too. left: a part of the window.
func beside(left: float) -> void:
	_soon = Rect2(left, 0.0, 1.0 - left, 1.0)


## Straight to where the shot is now, without drifting.
func snap() -> void:
	_inside.fill(true)
	_now = fit(_wish(), _must(0.0), SOFT)
	_speed.fill(0.0)
	_put(_now)


func watch(visit: Object, dt: float) -> void:
	if visit != _visit:
		begin(visit)
	# While he listens nothing moves by itself, the camera neither. Only the push-in goes on.
	if not _visit.officer.pose in [&"still", &"listen"]:
		_for += dt
	if _ended != &"":
		_since += dt
	if shot == &"push":
		_push_speed = move_toward(_push_speed, COMES_ON if _beat == &"turn" else COMES, dt * 0.02)
		_push = minf(1.0, _push + _push_speed * dt)
	_follow_him(dt)
	_follow_key(dt)
	_choose()
	_nod(dt)
	_who()
	var to := _head_at()
	_aim = Vector3(clampf(_head.x + _walks * 1.6, 0.5, BOARDS - 0.5), to.y, to.z) if _head.is_finite() and to.is_finite() else to
	var want := fit(_wish(), _must(0.9), SOFT, _soon)
	# The nearer something is to leaving the picture, the sooner the camera goes. Mostly there is time enough.
	var slow := 1.1 if calm else lerpf(0.6, _patience(), clampf(_room_left(_now) / 0.12, 0.0, 1.0))
	if _asks and _visit.answers.is_empty():
		slow = minf(slow, 1.0) # it has to be there before the answers are
	for i in PARTS:
		_drift(i, want[i], slow, dt)
	_aim = _head
	_now = fit(_now, _must(0.0, true), HARD)
	_put(_now)
	_time(dt)
	_light(dt)
	_edge(dt)


## Frames without a visit: the evening.
func idle(dt: float) -> void:
	_for += dt
	var want := fit(_wish(), PackedVector3Array(also), SOFT)
	for i in PARTS:
		_drift(i, want[i], 0.8, dt)
	_put(_now)
	_light(dt)
	_edge(dt)


## Every frame of a visit, before watch(): how large the window is and where the notebook lies, in pixels. The rest of the paper
## is known: his line, the breath, and the answers, for which room is made while he is still asking.
func leave_room(window: Vector2, notebook := Rect2()) -> void:
	if _visit == null or window.x < 1.0 or window.y < 1.0:
		return
	paper = Rect2(notebook.position / window, notebook.size / window)
	_asks = not _visit.answers.is_empty() or String(_visit.said.get("id", "")).begins_with("ask_")
	_soon = _between_papers(window, FarmHud.earth() + 2.0 if _asks or calm else _low())
	open = _between_papers(window, FarmHud.earth() + 2.0 if not _visit.answers.is_empty() or calm else _low())


func _low() -> float:
	return LOW + Touch.margins.w if not Touch.compact else 76.0 + Touch.margins.w


func _between_papers(window: Vector2, low: float) -> Rect2:
	var top := TOP if not Touch.compact else 62.0
	return Rect2(0.0, top / window.y, 1.0, 1.0 - (top + low) / window.y)


## Where a point of the house is in the window, in parts of it.
func on_screen(at: Vector3) -> Vector2:
	var n := _project(_now, at)
	return Vector2(0.5 + n.x * 0.5, 0.5 - n.y * 0.5)


## Where the middle of a board is, on the floor.
func board_at(b: float) -> Vector3:
	return Vector3((b + 0.5) * board, 0, 0)


func spot(what: StringName) -> Vector3:
	if spots.has(what):
		return spots[what]
	match what:
		&"door": return Vector3(1.05, 1.7, -5.1)
		&"stove": return Vector3(3.45, 1.4, -4.3)
		&"table": return Vector3(_table() + 1.5, 1.42, -2.8)
		&"glass": return Vector3(_table() + 1.2, 1.55, -2.3)
		&"blanket": return Vector3(_table() + 2.7, 1.4, -2.8)
		&"mitten": return Vector3(4.1, 0.1, -3.2)
		&"sawdust": return Vector3(5.5, 0.05, -1.8)
		&"dresser", &"cups", &"cup": return Vector3(10.2, 2.7, -4.7)
		&"window": return Vector3(12.65, 2.7, -5.1)
	return Vector3.INF


func _table() -> float:
	return _visit.state.table if _visit else 6.0


## A view that has all these points in it, changed as little as possible, and with his head clear of the notebook. It never comes
## closer than the view it is given.
func fit(view: PackedFloat64Array, points: PackedVector3Array, margin: float, into := Rect2()) -> PackedFloat64Array:
	if points.is_empty():
		return view.duplicate()
	if into.size == Vector2.ZERO:
		into = open
	var v := _fit(view, points, margin, into, Rect2())
	if paper.size.x <= 0.0 or not _aim.is_finite() or not points.has(_aim):
		return v
	var n := _project(v, _aim)
	if not paper.grow(0.01 if margin == HARD else 0.03).has_point(Vector2(0.5 + n.x * 0.5, 0.5 - n.y * 0.5)):
		return v
	if margin == HARD:
		# it was clear of it a moment ago, and stays on the side where it was
		if _project(_now, _aim).y < 1.0 - paper.end.y * 2.0:
			return _fit(view, points, margin, into, Rect2(into.position.x, paper.end.y + 0.01, into.size.x, into.end.y - paper.end.y - 0.01))
		return _fit(view, points, margin, into, Rect2(into.position, Vector2(paper.position.x - 0.01 - into.position.x, into.size.y)))
	# beside it, or below it: whichever keeps the people larger, and not one way now and the other way then
	var beside := _fit(view, points, margin, into, Rect2(into.position, Vector2(paper.position.x - 0.035 - into.position.x, into.size.y)))
	var top := paper.end.y + 0.045
	var below := _fit(view, points, margin, into, Rect2(into.position.x, top, into.size.x, into.end.y - top))
	_under_paper = below[TALL] < beside[TALL] * (1.12 if _under_paper else 0.9)
	return below if _under_paper else beside


## for_head: the part of the window for his head, when that is a smaller one.
func _fit(view: PackedFloat64Array, points: PackedVector3Array, margin: float, into: Rect2, for_head: Rect2) -> PackedFloat64Array:
	var v := view.duplicate()
	var lo := Vector2(into.position.x * 2.0 - 1.0 + margin, 1.0 - into.end.y * 2.0 + margin)
	var hi := Vector2(into.end.x * 2.0 - 1.0 - margin, 1.0 - into.position.y * 2.0 - margin)
	var apart := for_head.size.x > 0.0 and for_head.size.y > 0.0
	var most := Vector2(for_head.end.x * 2.0 - 1.0, 1.0 - for_head.position.y * 2.0).min(hi) if apart else hi
	for pass_ in 14:
		var a := Vector2(INF, INF)
		var b := Vector2(-INF, -INF)
		for p in points:
			var n := _project(v, p)
			a = a.min(n)
			b = b.max(n)
		var span := (b - a) / (hi - lo)
		var h := b
		if apart:
			h = _project(v, _aim)
			span = span.max((h - a) / (most - lo))
		var big := maxf(span.x, span.y)
		if big > 1.0:
			v[TALL] *= big * 1.0005
			continue
		var by := (a - lo).min(Vector2.ZERO) + (b - hi).max(Vector2.ZERO)
		if apart:
			by = by.max(h - most)
		if by.length() < 0.0004:
			break
		v[X] += by.x * v[TALL] * 0.5 * _aspect()
		v[Y] += by.y * v[TALL] * 0.5
	return v


# ---- what he does, and the shot that goes with it ----

func _let_go() -> void:
	if _visit and is_instance_valid(_visit) and _visit.beat_began.is_connected(_on_beat):
		_visit.beat_began.disconnect(_on_beat)
		_visit.ended.disconnect(_on_ended)
		_visit.noted.disconnect(_on_noted)


func _on_beat(id: StringName) -> void:
	_beat = id
	var next: StringName = SHOT_OF.get(id, &"whole")
	if next != shot:
		_take(next)


## What he writes down he has looked at, and so do we, for as long as it takes to be sorry.
func _on_noted(note: Dictionary) -> void:
	var there := spot(note.cause)
	if not there.is_finite() and note.id == &"nails":
		there = board_at(note.board) + Vector3(0, 0.05, WALK)
	if there.is_finite():
		_gaze = note.cause
		_gaze_at = there
		_gaze_for = 0.0


func _on_ended(how: StringName) -> void:
	_ended = how
	if how == &"found":
		if shot != &"under":
			_take(&"under")
	elif how == &"suspicious":
		_take(&"door")
	else:
		_take(&"left")


func _take(next: StringName) -> void:
	shot = next
	_for = 0.0
	# The one cut. All the time the player has been sitting with him; now, when it is decided, we lie below with the others and
	# see only his boots. They go, or they stay. The picture is the same for both.
	if next == &"under" and cuts == 0 and not calm:
		cuts = 1
		_close = 1.0
		snap()
		cut.emit()


## Where his boots are, or will be when he is some boards further.
func _boots(further := 0.0) -> Vector3:
	var b := clampf(_visit.officer.board + further, 0.0, BOARDS - 1.0)
	var seated: bool = absf(b - _table()) < 0.1 and not _visit.officer.pose in [&"walk", &"shift"]
	return Vector3(_table() + 0.5 if seated else board_at(b).x, 0.0, SEAT if seated else WALK)


func _follow_him(dt: float) -> void:
	var at: float = _visit.officer.board
	if dt > 0.0:
		_walks = lerpf(_walks, (at - _was_board) / dt, 1.0 - exp(-dt * 6.0))
	_was_board = at
	var looks: StringName = _visit.officer.looks_at
	var there := shot == &"gaze" and looks != &"" and spot(looks).is_finite() and not looks in [&"table", &"door"]
	if there and (_gaze_for >= STAYS or looks == _gaze):
		_gaze = looks
		_gaze_at = spot(looks)
		_gaze_for = minf(_gaze_for, STAYS * 0.4) if _gaze_for < STAYS else 0.0
	_gaze_for += dt


func _choose() -> void:
	if _beat == &"window":
		var on_the_way: bool = _key_was in [&"rolls", &"below", &"up"]
		if on_the_way and shot != &"key":
			_take(&"key")
		elif not on_the_way and shot == &"key":
			_take(&"window")
	elif shot == &"under" and _beat == &"leave":
		if _visit.officer.pose == &"turn_round":
			_take(&"door")
		elif _for > 4.0 and _visit.officer.board < _first() - 0.5:
			_take(&"rise")
	elif shot == &"rise" and _visit.officer.pose == &"turn_round":
		_take(&"door")


## The key, and whether it is time to come back from it. Close is for the seconds in which there is nothing to do yet; before he
## listens, everybody that he could hear is in the picture.
func _follow_key(dt: float) -> void:
	var now: Variant = _visit.get("key")
	_key_for = _key_for + dt if now == _key_was else 0.0
	_key_was = now
	var close: bool = now == &"rolls" or now == &"below" and _key_for < 1.7
	_back = move_toward(_back, 0.0 if close else 1.0, dt * 1.7) if shot == &"key" else 0.0


func _key_at() -> Vector3:
	if key and key.is_inside_tree() and key.is_visible_in_tree():
		return key.global_position
	var there := Vector3(CRACK * board, 0.05, CRACK_Z)
	if _key_was == &"rolls":
		return Vector3(12.4 * board, 0.05, WALK).lerp(there, smoothstep(0.3, 2.2, _key_for))
	return there + Vector3(0, -hollow * smoothstep(0.0, 0.4, _key_for), 0) if _key_was == &"below" else there


## Does the picture stay with something he has seen?
func _gazes() -> bool:
	return _gaze_for < STAYS and _gaze_at.is_finite() and shot in [&"whole", &"sink", &"glass", &"gaze", &"window"] and _ended == &""


## The leftmost board that somebody lies under.
func _first() -> int:
	var first := 13
	for b: int in _visit.state.folk:
		first = mini(first, b)
	return first


## Who has to be in the picture now: everybody, but for the seconds that the key takes. Then too, if a cough is coming.
func _who() -> void:
	var lost: bool = _beat == &"table" or _ended == &"found"
	for i in _needs.size():
		_needs[i] = not lost and (shot != &"key" or _back > 0.0 or _visit.folk[i].cough > COMING or _far_from_crack(_visit.state.folk[i]) <= 0.0)
		_inside[i] = _needs[i] and (_inside[i] or _sees(i))
	var at := on_screen(_head) if _head.is_finite() else Vector2.INF
	_head_in = open.grow(-HARD * 0.5).has_point(at) and not paper.grow(0.012).has_point(at)


## Where his head is. It goes up and down as he does, and not at once.
func _head_at() -> Vector3:
	var pose: StringName = _visit.officer.pose
	if pose == &"outside":
		return Vector3.INF
	var boots := _boots()
	if pose in [&"kneel", &"peer", &"stoop", &"bend"]:
		return Vector3(boots.x, 1.7, CRACK_Z)
	return boots + Vector3(0.0, sits + 0.75 if boots.z == SEAT else stands + 0.4, 0.0)


func _nod(dt: float) -> void:
	var to := _head_at()
	_head = _head.move_toward(to, dt * 3.0) if _head.is_finite() and to.is_finite() else to


## Boards between the crack and somebody who lies from this board on. 0: right under it.
func _far_from_crack(b: int) -> float:
	return maxf(0.0, maxf(b - CRACK, CRACK - b - 2.0))


## Is one of the three whole in the picture?
func _sees(i: int) -> bool:
	for p in _lies(i):
		var at := on_screen(p)
		if not open.grow(-HARD).has_point(at):
			return false
	return true


func _lies(i: int) -> PackedVector3Array:
	var b: int = _visit.state.folk[i]
	return PackedVector3Array([Vector3(b * board, HEADS, LIE), Vector3((b + 2) * board, -hollow, LIE), Vector3((b + 1) * board, -hollow, LIE + 0.4)])


func _last() -> int:
	var last := 0
	for b: int in _visit.state.folk:
		last = maxi(last, b)
	return last


## How slowly a shot is reached, in seconds. Long: a camera that is seen to move asks for attention that belongs to him.
func _patience() -> float:
	match shot:
		&"whole": return 3.0
		&"sink": return 1.6 # it moves by itself, over many seconds
		&"push": return 6.0
		&"glass": return 3.6
		&"key": return lerpf(0.8, 1.3, _back)
		&"under": return 2.2
		&"rise", &"left", &"door": return 3.2
	return 2.8


## What the shot would like to see. The rest is up to fit().
func _wish() -> PackedFloat64Array:
	var him := _boots().x if _visit else 7.0
	var middle := BOARDS * board * 0.5
	var table := spot(&"table").x
	var all := ceiling + hollow
	var v := _view(Vector2(middle, (ceiling - hollow) * 0.5), all, 1.4, 0.0)
	if shot in [&"whole", &"rise"] or calm or _visit == null:
		# the whole house, whatever the window is like and wherever the panels are
		v = fit(v, [Vector3(0.1, -hollow, 0), Vector3(BOARDS * board - 0.1, ceiling, 0)], SOFT + 0.01, Rect2(_soon.position, Vector2(paper.position.x - 0.02, _soon.size.y)) if calm and paper.size.x > 0.0 else _soon)
	if calm or _visit == null:
		return v
	if _gazes():
		# Between him and what he looks at, and not a word about it.
		v = _view(Vector2(lerpf(him, _gaze_at.x, 0.6), 1.25), all * 0.76, 0.9, clampf((him - _gaze_at.x) * 0.3, -1.4, 1.4))
		v[DEPTH] = _gaze_at.z - 0.4
		v[BLUR] = 0.7
		return v
	match shot:
		&"whole":
			v[TALL] *= 1.0 - 0.05 * smoothstep(0.0, 25.0, _for)
			v[DEPTH] = -9.0
		&"sink":
			# From over the table down past the edge of the boards, until the eye is level with theirs.
			var down := _ease(_for / 20.0)
			v = _view(Vector2(lerpf(him, _between(him), down), lerpf(1.5, 0.75, down)), lerpf(all * 0.76, all * 0.62, down), lerpf(2.2, -1.5, down), 0.0)
			v[ANGLE] = lerpf(FOV, 40.0, down)
			v[DEPTH] = -3.4
			v[BLUR] = 0.5 + 0.3 * down
		&"glass":
			# The glass, the edge of the floor and the three are equally near; he sits behind them all and loses his face.
			v = _view(Vector2(table, (sits + 0.8 - hollow) * 0.5), sits + hollow + 0.9, 1.3, -0.8 + 1.2 * smoothstep(0.0, 30.0, _for))
			v[ANGLE] = 38.0
			v[DEPTH] = -2.45
			v[BLUR] = 1.0
		&"gaze":
			v = _view(Vector2(_between(him), 1.25), all * 0.8, 0.8, 0.0)
			v[DEPTH] = -4.0
			v[BLUR] = 0.6
		&"window":
			# He stands at one end and the empty chair at the other; the camera does not go with him.
			v = _view(Vector2(lerpf(table, him, 0.4), 1.5), all * 0.86, 0.3, -1.1)
			v[DEPTH] = -5.6
			v[Y] -= 0.45 * smoothstep(2.0, 14.0, _for)
			v[BLUR] = 0.3
		&"key":
			# With it over the boards, through the crack, and down to whoever lies there; then back, until all are in the
			# picture that the light falls on. One movement, and it goes through the floor as if there were none.
			var at := _key_at()
			var under := smoothstep(0.1, -hollow * 0.6, at.y)
			v = _view(Vector2(at.x, lerpf(0.75, -0.25, under)), lerpf(3.4, 2.3, under), lerpf(0.9, -0.25, under), 0.0)
			v[ANGLE] = lerpf(32.0, 44.0, under)
			v[DEPTH] = -3.0
			v[BLUR] = 1.0
			if _back > 0.0:
				var all_of_it := _view(Vector2(CRACK * board, 0.35), 3.9, -0.55, 0.0)
				all_of_it[ANGLE] = 40.0
				all_of_it[DEPTH] = -3.4
				all_of_it[BLUR] = 0.8
				for i in PARTS:
					v[i] = lerpf(v[i], all_of_it[i], _ease(_back))
		&"push":
			var k := _pushed()
			v = _view(Vector2(lerpf(_between(him), him, k * 0.6), lerpf(1.6, (sits + 0.6 - hollow) * 0.5, k)), lerpf(all * 1.4, sits + hollow + 0.7, k), lerpf(0.3, -0.5, k), 0.0)
			# The lens opens while the camera comes nearer: he stays as large as he was, and the room goes away behind him.
			v[ANGLE] = lerpf(FOV, 44.0, k)
			v[DEPTH] = -3.5
			v[BLUR] = 0.4 + 0.6 * k
		&"under":
			var wide := maxf(hollow + 1.7, (_last() + 2 - _first()) * board * 1.1 / _aspect())
			v = _view(Vector2(_between(him), wide * 0.5 - hollow * 1.05), wide, hollow * 1.05 - wide * 0.5 - hollow * 0.6, 0.0)
			v[ANGLE] = 46.0
			v[DEPTH] = -3.2
			v[BLUR] = 0.8
		&"rise":
			v[LIFT] = 0.6
		&"left":
			var glass := spot(&"glass")
			v = _view(Vector2(glass.x, 0.35), all * 0.6, 0.8, 0.0)
			v[DEPTH] = -2.6
			v[BLUR] = 1.0
		&"door":
			v = _view(Vector2(him + 2.0, 1.3), all * 0.84, -0.6, 0.6)
			v[DEPTH] = -5.6
	return v


func _view(at: Vector2, tall: float, lift: float, side: float) -> PackedFloat64Array:
	return PackedFloat64Array([at.x, at.y, tall, lift, side, FOV, -9.0, 0.0])


## Between him and the three of them.
func _between(x: float) -> float:
	var sum := 0.0
	var folk: Array = _visit.state.folk
	for b: int in folk:
		sum += board_at(b + 0.5).x
	return lerpf(x, sum / maxi(1, folk.size()), 0.5) if folk.size() > 0 else x


func _pushed() -> float:
	return smoothstep(0.0, 1.0, _push)


## Slow at both ends, and at the start so slow that nobody sees it begin.
func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)


## Everything the player has to act on: who counts below, his boots, and where these will be a moment from now. reached: only
## who the camera has come to already; the others it still has to drift to, and may not jump.
func _must(ahead: float, reached := false) -> PackedVector3Array:
	var list := PackedVector3Array(also)
	if _visit == null or _ended == &"clean": # nothing more to do: only to look at the glass he left
		return list
	for i in _needs.size():
		if _needs[i] and (_inside[i] or not reached):
			list.append_array(_lies(i))
	if shot == &"key":
		var crack := Vector3(CRACK * board, 0.0, CRACK_Z)
		list.append(_key_at())
		list.append(crack + Vector3(-0.3, 0.0, 0.0))
		list.append(crack + Vector3(0.3, 0.75 if _back > 0.0 else 0.3, 0.0)) # and his face, when it comes down
		if _back > 0.0 and _aim.is_finite() and (_head_in or not reached):
			list.append(_aim)
		return list
	for more: float in ([0.0, _walks * ahead] if ahead > 0.0 else [0.0]):
		var at := _boots(more)
		list.append(at + Vector3(-0.4, 0.0, 0.3))
		list.append(at + Vector3(0.4, 0.7, 0.0))
	if _head.is_finite() and shot != &"under" and not _ended == &"found" and (_head_in or not reached):
		list.append(_aim)
	return list


# ---- the camera ----

func _aspect() -> float:
	if aspect > 0.0:
		return aspect
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1440, 900)
	return size.x / maxf(1.0, size.y)


func _where(v: PackedFloat64Array) -> Transform3D:
	var far := v[TALL] * 0.5 / tan(deg_to_rad(v[ANGLE]) * 0.5)
	var beside := Vector2(v[SIDE], v[LIFT]).limit_length(far * 0.7)
	var at := Vector3(v[X], v[Y], 0.0)
	var eye := at + Vector3(beside.x, beside.y, sqrt(far * far - beside.length_squared()))
	return Transform3D(Basis.looking_at(at - eye), eye)


## Where a view has a point: -1 to 1 from left to right and from bottom to top.
func _project(v: PackedFloat64Array, p: Vector3) -> Vector2:
	var q := _where(v).affine_inverse() * p
	var t := tan(deg_to_rad(v[ANGLE]) * 0.5) * maxf(0.05, -q.z)
	return Vector2(q.x / (t * _aspect()), q.y / t)


## How far the nearest of what must be seen now is from the edge. Below 0: outside.
func _room_left(v: PackedFloat64Array) -> float:
	var least := INF
	if _head.is_finite() and not _head_in and shot != &"under":
		return -1.0
	var points := _must(0.5)
	for p in points:
		var n := _project(v, p)
		least = minf(least, minf(minf(n.x - (open.position.x * 2.0 - 1.0), open.end.x * 2.0 - 1.0 - n.x), minf(n.y - (1.0 - open.end.y * 2.0), 1.0 - open.position.y * 2.0 - n.y)))
	return least


## A spring that never swings past, so no movement has a corner in it.
func _drift(i: int, to: float, slow: float, dt: float) -> void:
	var w := 2.0 / maxf(0.05, slow)
	var k := 1.0 / (1.0 + w * dt + 0.48 * w * w * dt * dt + 0.235 * w * w * w * dt * dt * dt)
	var by := _now[i] - to
	var step := (_speed[i] + w * by) * dt
	_speed[i] = (_speed[i] - w * step) * k
	_now[i] = to + (by + step) * k


func _put(v: PackedFloat64Array) -> void:
	camera.transform = _where(v)
	camera.fov = v[ANGLE]


# ---- time, light and edges ----

func _time(dt: float) -> void:
	var want := 1.0
	if not calm and shot == &"push":
		want = lerpf(1.0, 0.86, _pushed())
	elif not calm and _ended == &"found":
		want = 0.7
	pace = move_toward(pace, want, dt * 0.4)


func _light(dt: float) -> void:
	var looking := _gazes() and not calm
	if looking:
		_glint.position = _gaze_at + Vector3(0, 0.4, 0.9)
	_glint.light_energy = move_toward(_glint.light_energy, 0.55 if looking else 0.0, dt * 0.3)
	_glint.visible = _glint.light_energy > 0.0
	if _ended == &"found" and _visit:
		_fall.position = Vector3(_between(_boots().x), -0.1, LIE + 0.1)
		_fall.spot_range = hollow * 4.0
		_fall.light_energy = 7.0 * _ease((_since - 0.4) / 2.4)
		black = clampf((_since - 4.5) / 2.0, 0.0, 1.0)
	_fall.visible = _fall.light_energy > 0.0
	_grade()


func _grade() -> void:
	if not is_inside_tree():
		return
	var env := get_viewport().find_world_3d().environment
	if env != _env:
		_env = env
		if env:
			_was_grade = Vector3(env.adjustment_brightness, env.adjustment_contrast, env.adjustment_saturation) if env.adjustment_enabled else Vector3.ONE
	if _env == null or Graphics.level == Graphics.LOW:
		return
	# set once and left on: switching it would stop the picture to build another shader
	var cold: float = _pushed() if shot == &"push" else 0.0
	_env.adjustment_enabled = true
	_env.adjustment_brightness = _was_grade.x
	_env.adjustment_contrast = _was_grade.y * (1.0 + 0.05 * cold + 0.05 * _held)
	_env.adjustment_saturation = _was_grade.z * (1.0 - 0.45 * _held) * (1.0 - 0.3 * cold)


## The dark around what matters. While they hold their breath it closes until only they and his boots are left.
func _edge(dt: float) -> void:
	var holding := false
	var left_over := 1.0
	if _visit:
		left_over = _visit.hold
		for f: Dictionary in _visit.folk:
			holding = holding or f.state == &"holding"
	holding = holding and _ended == &""
	_held = lerpf(_held, 1.0 if holding else 0.0, 1.0 - exp(-dt * (2.2 if holding else 3.5)))
	var dim := 0.0 if calm else 1.0 if shot == &"under" else 0.75 if shot == &"key" and _key_was != &"rolls" else 0.0
	_close = move_toward(_close, dim, dt * (4.0 if shot == &"under" else 0.6))
	var shut := maxf(_held, _close)
	_pulse = maxf(0.0, _pulse - dt * 2.2)
	if holding:
		_next_beat -= dt
		if _next_beat <= 0.0:
			# the heart hurries when the breath runs out: the end of it can be heard coming
			_next_beat = lerpf(0.5, 0.95, left_over)
			_pulse = 0.0 if calm else 1.0
			heart.emit(lerpf(1.0, 0.55, left_over))
	else:
		_next_beat = 0.0
	var push := _pushed() if shot == &"push" and not calm else 0.0
	var base := 0.0 if _visit == null else (0.25 if calm else 0.5 + 0.25 * push)
	_dark = lerpf(_dark, lerpf(base, 0.62 if calm else 0.93, shut), 1.0 - exp(-dt * 3.0))
	var want := Rect2(open.position + open.size * 0.1, open.size * 0.8)
	if shut > 0.01:
		var close := _around(false)
		want = Rect2(want.position.lerp(close.position, shut), want.size.lerp(close.size, shut))
	elif push > 0.0:
		var close := _around(true)
		want = Rect2(want.position.lerp(close.position, push * 0.8), want.size.lerp(close.size, push * 0.8))
	var soon := 1.0 - exp(-dt * 6.0)
	_clear = Rect2(_clear.position.lerp(want.position, soon), _clear.size.lerp(want.size, soon))
	if _edges == null:
		return
	_edges.visible = _dark > 0.005 or black > 0.0
	_mat.set_shader_parameter("aspect", _aspect())
	_mat.set_shader_parameter("centre", _clear.get_center())
	_mat.set_shader_parameter("half_size", _clear.size * 0.5)
	_mat.set_shader_parameter("soft", lerpf(lerpf(0.75, 0.34, shut), 0.22, _close) - 0.035 * _pulse)
	_mat.set_shader_parameter("dark", _dark)
	_mat.set_shader_parameter("black", black)


## The part of the window with his boots and everybody below who is in the picture. face: and with his face.
func _around(face: bool) -> Rect2:
	var points := _must(0.0)
	for i in _needs.size():
		points.append_array(_lies(i))
	if points.is_empty():
		return open
	if face:
		points.append(Vector3(_boots().x, sits + 0.7, SEAT))
	var a := Vector2(INF, INF)
	var b := Vector2(-INF, -INF)
	for p in points:
		a = a.min(on_screen(p).clamp(Vector2.ZERO, Vector2.ONE))
		b = b.max(on_screen(p).clamp(Vector2.ZERO, Vector2.ONE))
	return Rect2(a, b - a).grow(0.02)


## Light between boards, as the picture that the lamp throws.
func _stripes() -> Texture2D:
	var image := Image.create_empty(128, 8, false, Image.FORMAT_RGB8)
	for x in 128:
		var at := fposmod(x / 128.0 * 9.0, 1.0)
		var on := smoothstep(0.62, 0.72, at) * (1.0 - smoothstep(0.88, 0.98, at))
		image.fill_rect(Rect2i(x, 0, 1, 8), Color(on, on, on))
	return ImageTexture.create_from_image(image)
