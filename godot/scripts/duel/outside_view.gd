class_name OutsideView
extends Node3D
## A place as the searcher sees it: whole, not sliced open. It knows only the book, which holds what was learned and
## nothing else, so nothing can leak through the picture: no light, shadow, move of the camera or length of a film depends
## on anything but the action and its reply. See DESIGN-DUEL.md.

const WARM := Color("ffd28a")
const MOON := Color("d5e1e6")

signal _gone ## Never comes. A film that lost its picture waits for it, and goes away together with the view.
signal breath(on: bool) ## Just before an answer everybody holds their breath. As long for every action and every answer.

const BREATH := 0.55 ## Seconds.

var id := ""
var rig: CameraRig
var audio: GameAudio
var book: RefCounted ## The SearchBook.
var busy := false ## A film is running.
var room := Vector4(330, 100, 24, 110) ## What the interface covers: left, top, right, bottom.

var soldier: SoldierFigure
var _signs: MeshInstance3D ## What was learned, chalked on the place itself.
var _grid: MeshInstance3D ## The quiet grid, only while he aims.
var _aim: MeshInstance3D
var _aim_mat: ShaderMaterial
var _dust: Dust
var _asked := [] ## The hovered method and aim that are drawn now.
var _answers: Array[MeshInstance3D] = []
var hider: HiderFigure ## Only once the player has been found.
var who := 0 ## Which of the two that is, for their clothes.
var _beam: SpotLight3D
var _mood := "seen"
var _turn := 0 ## Counts the films.

# where the soldier is wanted, and what he is at
var _to := Vector3.ZERO
var _pose := "walk"
var _gaze := Vector3.FORWARD
var _over := false
var _pace := 1.0
var _was := Vector3.ZERO

static var _lit: ImageTexture3D


## The view that belongs to a place, not yet in the tree.
static func make(place_id: String) -> OutsideView:
	return BarrelOutside.new() if place_id == "barrel" else HaystackOutside.new()


## For the shaders of the single player, which light a room only where the soldier looks. Here every opened room is in sight.
static func all_lit() -> ImageTexture3D:
	if _lit == null:
		var one := Image.create_empty(1, 1, false, Image.FORMAT_R8)
		one.fill(Color.WHITE)
		_lit = ImageTexture3D.new()
		_lit.create(Image.FORMAT_R8, 1, 1, 1, false, [one])
	return _lit


## Called once, when it is in the tree.
func open(place_id: String, rig_: CameraRig, audio_: GameAudio) -> void:
	id = place_id
	rig = rig_
	audio = audio_
	_signs = _sheet(OutsideChalk.material(preload("res://shaders/outside_chalk.gdshader"), 1))
	(_signs.material_override as ShaderMaterial).set_shader_parameter("grain_tex", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	var quiet := OutsideChalk.material(preload("res://shaders/mark.gdshader"), 3)
	quiet.set_shader_parameter("behind", 0.0)
	quiet.set_shader_parameter("colour", MOON)
	_grid = _sheet(quiet)
	_grid.visible = false
	_aim_mat = OutsideChalk.material(preload("res://shaders/mark.gdshader"), 4)
	_aim = _sheet(_aim_mat)
	_dust = Dust.new()
	add_child(_dust)
	soldier.dress(Cast.DUEL[place_id])
	soldier.spoke.connect(func(key: String) -> void: audio.cue(key))
	get_viewport().size_changed.connect(settle)
	settle()
	rig.snap()


func close() -> void:
	if get_viewport().size_changed.is_connected(settle):
		get_viewport().size_changed.disconnect(settle)


func _sheet(mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Draws what is known. Call it after every reply, and at the start.
func show_book(book_: RefCounted) -> void:
	book = book_


## What the method would be aimed at with the mouse here, as it goes into action.at, or null.
func aim_under(_mouse: Vector2, _method: String) -> Variant:
	return null


## Points out what the method would reach. aim null takes it away, but for a method without an aim (pour, dog): that shows
## as long as ok is true.
func hover(_method: String, _aim: Variant, _ok: bool) -> void:
	pass


## The film of one action and its answer. Await it, and call show_book after it.
func play_action(_action: Dictionary, _reply: Dictionary) -> void:
	await _frame()


## He comes to this place. Await it.
func arrive() -> void:
	await _frame()


## He goes. Await it.
func leave() -> void:
	await _frame()


# --- The camera --------------------------------------------------------------------------------------------------

## The box that must be in sight while he thinks: its low and high corner, and how the camera is turned.
func _stage() -> Array:
	return [Vector3.ZERO, Vector3.ONE, 0.0, 0.1]


## The standard view, in the part of the window that the interface leaves free.
func settle() -> void:
	if not is_inside_tree(): # the window may still change after we were taken away
		return
	var s := _stage()
	var f := fit(s[0], s[1], s[2], s[3])
	var half := tan(deg_to_rad(CameraRig.FOV_V / 2))
	rig.settle(f[0], Vector2(0.0, f[1] * half), s[2], s[3], Rect2(-12, -7, 42, 20), 6.0)
	rig.standard(0)


## Where the camera must look from what distance to have a box fill the free part of the window: [focus, distance].
func fit(low: Vector3, high: Vector3, yaw: float, pitch: float) -> Array:
	var win := get_viewport().get_visible_rect().size
	var free := Rect2(room.x, room.y, win.x - room.x - room.z, win.y - room.y - room.w)
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	var per := win.y / (2.0 * tan(deg_to_rad(CameraRig.FOV_V / 2))) # pixels for one unit at distance 1
	var focus := (low + high) * 0.5
	var far := 40.0
	for round_ in 24:
		var box := Rect2()
		for i in 8:
			var p := Vector3(high.x if i & 1 else low.x, high.y if i & 2 else low.y, high.z if i & 4 else low.z)
			var v := turn.inverse() * (p - focus) - Vector3(0, 0, far)
			var at := Vector2(v.x, -v.y) * per / -v.z + win * 0.5
			box = Rect2(at, Vector2.ZERO) if i == 0 else box.expand(at)
		focus += (turn.x * (box.get_center().x - free.get_center().x) - turn.y * (box.get_center().y - free.get_center().y)) * far / per
		far *= lerpf(1.0, maxf(box.size.x / free.size.x, box.size.y / free.size.y), 0.8)
	return [focus, far]


## Shows these for a moment, too small to see, so that the first film does not stutter while their materials are made ready.
func _warm(nodes: Array[Node3D]) -> void:
	var s := _stage()
	var copies: Array[Node3D] = []
	for n in nodes:
		var c: Node3D = n.duplicate()
		add_child(c)
		c.scale = Vector3.ONE * 0.002
		c.position = ((s[0] as Vector3) + (s[1] as Vector3)) * 0.5 + Vector3(0, 0, 4.0)
		c.visible = true
		copies.append(c)
	for i in 3:
		await _frame()
	for c in copies:
		c.queue_free()


## Moves the camera to have this box in sight.
func _look(low: Vector3, high: Vector3, yaw: float, pitch: float, pace := 2.2) -> void:
	var f := fit(low, high, yaw, pitch)
	rig.to_focus = f[0]
	rig.to_distance = f[1]
	rig.to_yaw = yaw
	rig.to_pitch = pitch
	rig.pace = pace


func _look_home(pace := 2.4) -> void:
	rig.standard(0)
	rig.pace = pace


# --- What was learned --------------------------------------------------------------------------------------------

## Methods after which something may have moved.
func _changing() -> Array[String]:
	return []


## Tile to {is, method, old} of everything he found out here, from the book. Old: it may have changed since.
func _facts() -> Dictionary:
	var out := {}
	if book == null:
		return out
	for h: Dictionary in book.history:
		if h.action.place != id:
			continue
		if h.action.method in _changing():
			for p: Vector2i in out:
				out[p].old = true
		for c: Dictionary in h.reply.clues:
			out[Vector2i(int(c.at[0]), int(c.at[1]))] = {"is": c.is, "method": h.action.method, "old": false}
	return out


## The last time he did this here, as {reply, old}, or empty.
func _last(method: String) -> Dictionary:
	var out := {}
	for h: Dictionary in book.history if book else []:
		if h.action.place != id:
			continue
		if h.action.method in _changing() and not out.is_empty():
			out.old = true
		if h.action.method == method:
			out = {"reply": h.reply, "old": false}
	return out


# --- The answer --------------------------------------------------------------------------------------------------

## A sign that jumps out of the place where he found it, big at first, and then settles on it.
func _answer(what: String, at: Vector3, big := 2.6) -> void:
	var flat := func(p: Vector2, l: float) -> Vector3: return Vector3(p.x, -p.y, l)
	var c := OutsideChalk.new(flat, 0.0)
	c.disc(Vector2.ZERO, 0.42, Color(0.05, 0.075, 0.11, 0.78))
	c.sign_(Vector2.ZERO, "sheaf" if what == "hay" and big > 2.0 else what)
	var m := _sheet(OutsideChalk.material(preload("res://shaders/outside_sign.gdshader"), 8))
	m.mesh = c.kit.mesh()
	m.position = at + Vector3(0, 0, 0.3)
	m.scale = Vector3.ONE * 0.01
	_answers.append(m)
	var t := create_tween()
	t.tween_property(m, "scale", Vector3.ONE * big, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.42)
	t.tween_property(m, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_CUBIC)


func _clear_answers() -> void:
	for m in _answers:
		m.queue_free()
	_answers.clear()


## Rings that go out from where a sound comes from.
func _rings(at: Vector3, colour: Color, reach := 2.6, count := 3) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	for i in count:
		var mat := OutsideChalk.material(preload("res://shaders/mark.gdshader"), 7)
		mat.set_shader_parameter("colour", Color(colour, 0.0))
		var m := _sheet(mat)
		m.mesh = torus
		m.position = at
		m.rotation.x = PI / 2
		m.scale = Vector3.ONE * 0.05
		var t := create_tween()
		t.tween_interval(i * 0.16)
		t.tween_property(m, "scale", Vector3.ONE * reach, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.parallel().tween_method(func(k: float) -> void: mat.set_shader_parameter("colour", Color(colour, k)), 0.85, 0.0, 0.75)
		t.tween_callback(m.queue_free)


## Somebody coughs, here or in another place. It says where in the yard, and no more. The flow plays the sound when the film
## is over, whatever the action was; these rings go with it.
func _hear(reply: Dictionary) -> void:
	if reply.get("cough", "") == "":
		return
	var s := _stage()
	var mid := ((s[0] as Vector3) + (s[1] as Vector3)) * 0.5
	if reply.cough == id:
		_rings(mid + Vector3(0, 0, 3.0), Color.WHITE, 6.5, 4)
	else: # somewhere out of the picture
		_rings(Vector3((s[1] as Vector3).x + 3.0, mid.y, 1.0), Color.WHITE, 3.5, 4)


## The light falls on the player, who made himself small in vain. The film ends as the light comes on, so that the sound the
## flow plays then falls together with it.
func _reveal(face: Vector3, mood := "seen") -> void:
	_clear_answers()
	if hider == null:
		hider = HiderFigure.new()
		add_child(hider)
		hider.grow(_figure())
		hider.belong(id)
		DuelHat.dress(hider, who)
	if _beam == null:
		_beam = SpotLight3D.new()
		_beam.light_color = Color("ffb765")
		_beam.spot_angle = 24.0
		_beam.spot_range = 14.0
		_beam.spot_attenuation = 0.7
		_beam.shadow_enabled = false
		_beam.light_energy = 0.0
		add_child(_beam)
	hider.place_at(face - Vector3(0, 0.6 * _figure(), 0), true)
	hider.visible = true
	_mood = mood
	_beam.look_at_from_position(face + Vector3(-1.8, 1.8, 6.5), face)
	_rings(face + Vector3(0, 0, 1.4), WARM, 2.4, 2)
	_look(face - Vector3(3.4, 2.6, 0), face + Vector3(3.4, 2.8, 0), 0.08, 0.1, 3.2)
	create_tween().tween_property(_beam, "light_energy", 7.0, 0.7)


## How big the player is here.
func _figure() -> float:
	return 2.25


# --- Films -------------------------------------------------------------------------------------------------------

func _begin_film() -> void:
	busy = true
	_turn += 1
	hover("", null, false)
	_clear_answers()


## The moment before the answer. It comes at a fixed place in every film, before anything that depends on the reply.
func _hold() -> void:
	breath.emit(true)
	await _during(BREATH)
	breath.emit(false)


func _end_film() -> void:
	busy = false


## The next frame. When the view was taken off the screen meanwhile, the film ends here.
func _frame() -> void:
	if is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		await _gone


## Calls step(t) with t from 0 to 1 for so many seconds.
func _during(seconds: float, step := Callable()) -> void:
	var t := 0.0
	while t < 1.0:
		await _frame()
		t = minf(1.0, t + get_process_delta_time() / maxf(seconds, 0.001))
		if step.is_valid():
			step.call(t)


## He goes somewhere, in a straight line, and looks where he goes. A later film takes him out of an earlier one.
func _go(to: Vector3, seconds: float, pose := "walk") -> void:
	var from := _to
	var mine := _turn
	_pose = pose
	if (to - from).length() > 0.3 and pose == "walk":
		_gaze = ((to - from) * Vector3(1, 0, 1)).normalized()
	await _during(seconds, func(t: float) -> void:
		if mine == _turn:
			_to = from.lerp(to, smoothstep(0.0, 1.0, t)))


## Puts him somewhere at once: a cut in the film.
func _stand_at(at: Vector3) -> void:
	_to = at
	soldier.place(at)


## Walks up to a place that may be far away: a cut brings him near it first.
func _come(to: Vector3, from: Vector3, seconds := 0.45) -> void:
	if _to.distance_to(to) > 4.5:
		_stand_at(from)
	await _go(to, seconds)


func _process(dt: float) -> void:
	if soldier and soldier.visible:
		soldier.easy = not busy and _pose == "look"
		soldier.watch_for = hider.to_global(Vector3(0, 0.55, 0.2)) if hider and hider.visible else SoldierFigure.NOWHERE
		_take_hold()
		soldier.act(dt, _to, _pose, _gaze, _over, 1.6)
	if hider and hider.visible:
		if _beam: # nobody shines on whoever sat there in plain sight from the start
			hider.watch_for = _beam.global_position
		hider.act(dt, 0.9, 0.0, -0.5, _mood, 0.3, 0.3)


## His hands go to the tool he uses.
func _take_hold() -> void:
	pass


## Chips and crumbs that fly from a point.
func _burst(at: Vector3, colour: Color) -> void:
	_dust.burst(Vector3i.ZERO, colour)
	var p: GPUParticles3D = _dust._bits[(_dust._next + _dust._bits.size() - 1) % _dust._bits.size()]
	p.position = at
