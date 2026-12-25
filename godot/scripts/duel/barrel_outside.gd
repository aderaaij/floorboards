class_name BarrelOutside
extends OutsideView
## The barrel, closed: its staves, its lid and its hatch. The nine staves at the front are the columns of the book, and a
## hoop runs after every third row. What he finds is chalked on the staves in front of it.

const SIZE := 1.65
const REST := Vector3(-3.3, Cellar.GROUND, 1.4)
const LID_Y := BarrelBody.TOP + BarrelBody.LID
const ON_LID := Vector3(4.5, LID_Y, -3.35) ## Behind the hatch.
const HATCH_Z := -1.45
const LIFT := 0.2 ## Of what is drawn on the staves: clear of the hoops.
const HANDS := 1.62 ## How high he holds a hammer.

var cellar: Cellar
var body: OutsideBarrel
var tap: BarrelTap

var _rod: Node3D
var _iron: Node3D ## The heavy bar he chops with.
var _hammer: Node3D
var _hit := Vector3.ZERO ## Where the head of the hammer is.
var _ladder: MeshInstance3D
var _quiet := {} ## The grid that was drawn for a method.


func open(place_id: String, rig_: CameraRig, audio_: GameAudio) -> void:
	_light()
	cellar = Cellar.new()
	add_child(cellar)
	cellar.set_clock(0.0, -1.0, false)
	body = OutsideBarrel.new()
	add_child(body)
	tap = BarrelTap.new()
	add_child(tap)
	tap.bring(11) # a cask: he takes a good deal at a time
	soldier = SoldierFigure.new()
	add_child(soldier)
	soldier.scale = Vector3.ONE * SIZE
	soldier.light.omni_range = 13.0
	soldier.power = 9.0
	soldier.over_reach = Vector3(0.1, -0.62, 1.15)
	_rod = _pole(0.075, Color("a3886a"), 0.1)
	_iron = _pole(0.12, Color("6d5a48"), 0.24)
	_make_hammer()
	_ladder = HayProps.instance(MeshKit.new(), HayProps.matte(), self)
	_ladder.rotation.y = -PI / 2
	_ladder.visible = false
	_stand_at(REST)
	_gaze = Vector3(0.7, 0, -0.5)
	super(place_id, rig_, audio_)
	audio.night("cellar")
	_warm([_rod, _iron, _hammer])


func close() -> void:
	audio.pour(0.0)
	super()


func _light() -> void:
	var env := Diorama.night_air()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d131c")
	env.fog_enabled = true
	env.fog_light_color = Color("1b2836")
	env.fog_density = 0.004
	env.ambient_light_energy = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("c3d6f0")
	moon.light_energy = 0.95
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 80.0
	moon.shadow_blur = 0.6
	moon.shadow_bias = 0.05
	moon.shadow_normal_bias = 2.0
	add_child(moon)
	moon.look_at_from_position(Vector3(-8, 13, 12), Vector3.ZERO)


func _stage() -> Array:
	return [Vector3(-2.2, -6.9, -1.6), Vector3(11.8, 9.0, -1.6), 0.2, 0.2]


## A long iron-shod pole. It shows through the staves, so that he sees how deep he is.
func _pole(r: float, colour: Color, shoe: float) -> Node3D:
	var pole := Node3D.new()
	add_child(pole)
	var kit := MeshKit.new()
	kit.bar(Vector3(0, 0.5, 0), Vector3(0, 15.0, 0), r, r, 8, colour)
	kit.bar(Vector3(0, 0.0, 0), Vector3(0, 0.55, 0), 0.03, shoe, 8, Color("b9c6cf"))
	for i in 14:
		kit.bar(Vector3(0, 1.0 + i, 0), Vector3(0, 1.07 + i, 0), r * 1.12, r * 1.12, 8, Color("5c4a3a"))
	var mat := HayProps.matte()
	var through := ShaderMaterial.new()
	through.shader = preload("res://shaders/xray.gdshader")
	through.set_shader_parameter("colour", Color(1.0, 0.86, 0.62, 0.7))
	mat.next_pass = through
	HayProps.instance(kit, mat, pole)
	pole.visible = false
	return pole


## Its head is at the origin and strikes along -z, and the haft comes back along +y.
func _make_hammer() -> void:
	_hammer = Node3D.new()
	add_child(_hammer)
	var kit := MeshKit.new()
	kit.bar(Vector3(0, 0, -0.24), Vector3(0, 0, 0.24), 0.15, 0.15, 9, Color("7d6a57"))
	for z: float in [-0.16, 0.16]:
		kit.bar(Vector3(0, 0, z - 0.03), Vector3(0, 0, z + 0.03), 0.165, 0.165, 9, BarrelBody.IRON)
	kit.bar(Vector3(0, 0, 0), Vector3(0, 1.0, 0), 0.045, 0.04, 6, Color("a08d70"))
	HayProps.instance(kit, HayProps.matte(), _hammer)
	_hammer.visible = false


# --- What is known -----------------------------------------------------------------------------------------------

func _changing() -> Array[String]:
	return ["pour"]


func show_book(book_: RefCounted) -> void:
	super(book_)
	_clear_answers()
	var facts := _facts()
	var open_ := {}
	for p: Vector2i in facts:
		if facts[p].method == "chop" or (facts[p].method == "prise" and (p.x == 0 or p.x == OutsideBarrel.COLUMNS - 1)):
			open_[p] = facts[p].is
	if hider == null:
		body.show_open(open_)
	var c := OutsideChalk.new(OutsideBarrel.point, LIFT)
	_chalk_sight(c, book.outsides.get(id, {}))
	_chalk_rods(c)
	for p: Vector2i in facts:
		var f: Dictionary = facts[p]
		if f.is == "clear" or (open_.has(p) and f.is != "wine"):
			continue
		c.fade = 0.38 if f.old and f.is != "wood" else 1.0
		c.sign_(Vector2(p) + Vector2(0.5, 0.5), f.is)
	_signs.mesh = c.kit.mesh()


## What he saw through the hatch, for nothing: how high the wine stands, bare walls and hoses.
func _chalk_sight(c: OutsideChalk, o: Dictionary) -> void:
	var level := 99.0
	for t: Array in o.get("surface", []):
		var y: float = t[1] + 1.0 - t[2] / float(DuelBarrel.STEPS)
		if t[0] >= OutsideBarrel.HATCH.x and t[0] < OutsideBarrel.HATCH.y:
			level = minf(level, y)
		for k in 3: # little waves along the surface
			var x: float = t[0] + k / 3.0
			c.path([Vector2(x, y), Vector2(x + 0.1, y - 0.07), Vector2(x + 0.23, y + 0.05), Vector2(x + 0.333, y)], 0.075, OutsideChalk.RED)
	body.show_level(level if level < 50.0 else OutsideBarrel.ROWS - 0.05)
	for t: Array in o.get("walls", []):
		c.sign_(Vector2(t[0] + 0.5, t[1] + 0.5), "wood")
	for t: Array in o.get("hoses", []):
		c.sign_(Vector2(t[0] + 0.5, t[1] + 0.5), "hose")
	for t: Array in o.get("open", []):
		if not o.hoses.has(t):
			c.disc(Vector2(t[0] + 0.5, t[1] + 0.5), 0.05, Color(OutsideChalk.PALE, 0.8))
	if o.get("seen", false) and hider == null: # he stands in the hatch for all to see
		_show_seen()


## A line down each column that the rod went through, with a foot where it stopped.
func _chalk_rods(c: OutsideChalk) -> void:
	for h: Dictionary in book.history:
		if h.action.place != id or h.action.method != "rod":
			continue
		var x: float = h.action.at[0] + 0.5
		var deep: float = h.reply.film.depth
		if deep > 0.0:
			c.dashes(Vector2(x, 0.05), Vector2(x, deep), 0.055, OutsideChalk.WHITE)
		if h.reply.film.end == "floor":
			c.line(Vector2(x - 0.3, deep - 0.06), Vector2(x + 0.3, deep - 0.06), 0.08, OutsideChalk.WHITE)


func _show_seen() -> void:
	hider = HiderFigure.new()
	add_child(hider)
	hider.grow(_figure())
	DuelHat.dress(hider, who)
	hider.place_at(Vector3(4.5, BarrelBody.TOP - 0.9, -1.5), true)


# --- Aiming ------------------------------------------------------------------------------------------------------

func aim_under(mouse: Vector2, method: String) -> Variant:
	if method == "pour":
		return null
	var from := rig.project_ray_origin(mouse)
	var way := rig.project_ray_normal(mouse)
	var at: Variant = OutsideBarrel.hit(from, way)
	var column := method == "rod" or method == "chop"
	if at == null and column: # over the hatch itself
		var p := from + way * ((HATCH_Z - from.z) / way.z)
		if p.y > BarrelBody.TOP and p.y < BarrelBody.TOP + 3.0:
			at = Vector2(p.x, 0.0)
	if at == null:
		return null
	var x := clampi(floori(at.x), 0, OutsideBarrel.COLUMNS - 1)
	if column:
		return [x, 0]
	if at.y < 0.0 or at.y >= OutsideBarrel.ROWS:
		return null
	return [x, floori(at.y)]


func hover(method: String, aim: Variant, ok: bool) -> void:
	var ask := [method, aim, ok]
	if ask == _asked:
		return
	_asked = ask
	var none: bool = method == "" or busy or (aim == null and not (method == "pour" and ok))
	_aim.visible = not none
	_grid.visible = not none and method != "pour"
	if none:
		return
	if _grid.visible:
		_draw_grid(method)
	_aim_mat.set_shader_parameter("colour", WARM if ok else Color(0.62, 0.7, 0.76, 0.6))
	var c := OutsideChalk.new(OutsideBarrel.point, LIFT + 0.02)
	if method == "pour":
		_ring_tap(c)
	elif not ok:
		var p := Vector2(aim[0], aim[1])
		if method == "rod" or method == "chop":
			c.frame(p, p + Vector2(1, OutsideBarrel.ROWS), 0.05, Color(1, 1, 1, 0.7))
		else:
			c.frame(p, p + Vector2(1, 1), 0.05, Color(1, 1, 1, 0.7))
	elif method == "rod" or method == "chop":
		var x: float = aim[0]
		c.box(Vector2(x + 0.03, 0.03), Vector2(x + 0.97, OutsideBarrel.ROWS - 0.03), Color(1, 1, 1, 0.16))
		c.frame(Vector2(x, 0), Vector2(x + 1, OutsideBarrel.ROWS), 0.07, Color.WHITE)
		c.line(Vector2(x + 0.5, -0.85), Vector2(x + 0.5, -0.3), 0.14, Color.WHITE)
		c.arrow(Vector2(x + 0.5, 0.1), Vector2.DOWN, 0.5, Color.WHITE)
	else:
		var left: bool = aim[0] == 0
		var deep := 1 if method == "knock" else DuelBarrel.PRISE_DEPTH
		var y: float = aim[1]
		var low := Vector2(0 if left else OutsideBarrel.COLUMNS - deep, y)
		var high := low + Vector2(deep, 1)
		c.box(low + Vector2(0.03, 0.03), high - Vector2(0.03, 0.03), Color(1, 1, 1, 0.12))
		if deep > 1: # what his arm reaches behind the stave he takes out
			c.frame(low, high, 0.045, Color(1, 1, 1, 0.75))
			var tip := Vector2(low.x + 2.75 if left else high.x - 2.75, y + 0.5)
			c.dashes(Vector2(1.1 if left else 7.9, y + 0.5), tip, 0.07, Color.WHITE)
			c.arrow(tip, Vector2.RIGHT if left else Vector2.LEFT, 0.32, Color.WHITE)
		var stave := Vector2(aim[0], y)
		c.box(stave + Vector2(0.03, 0.03), stave + Vector2(0.97, 0.97), Color(1, 1, 1, 0.16))
		c.frame(stave, stave + Vector2(1, 1), 0.08, Color.WHITE)
	_aim.mesh = c.kit.mesh()


func _ring_tap(c: OutsideChalk) -> void:
	c.surface = func(p: Vector2, _l: float) -> Vector3: return BarrelTap.OUT + Vector3(p.x - 0.3, -p.y + 0.15, 0.4)
	c.ring(Vector2.ZERO, 0.95, 0.08, Color.WHITE)
	c.line(Vector2(0.3, 1.15), Vector2(0.3, 1.6), 0.12, Color.WHITE)
	c.arrow(Vector2(0.3, 1.95), Vector2.DOWN, 0.42, Color.WHITE)


## Every line faint, and what this method can reach a little clearer.
func _draw_grid(method: String) -> void:
	var column := method == "rod" or method == "chop"
	if not _quiet.has(column):
		var c := OutsideChalk.new(OutsideBarrel.point, LIFT)
		for x in OutsideBarrel.COLUMNS + 1:
			c.line(Vector2(x, 0), Vector2(x, OutsideBarrel.ROWS), 0.028, Color(1, 1, 1, 0.2))
		for y in OutsideBarrel.ROWS + 1:
			c.line(Vector2(0, y), Vector2(OutsideBarrel.COLUMNS, y), 0.028, Color(1, 1, 1, 0.2))
		if column:
			for x in 3:
				c.frame(Vector2(3 + x, 0), Vector2(4 + x, OutsideBarrel.ROWS), 0.035, Color(1, 1, 1, 0.4))
		else:
			for x: int in [0, 8]:
				for y in range(1, 11):
					c.frame(Vector2(x, y), Vector2(x + 1, y + 1), 0.035, Color(1, 1, 1, 0.4))
		_quiet[column] = c.kit.mesh()
	_grid.mesh = _quiet[column]


# --- Films -------------------------------------------------------------------------------------------------------

func play_action(action: Dictionary, reply: Dictionary) -> void:
	_begin_film()
	match action.method:
		"knock":
			await _knock(action.at, reply)
		"rod":
			await _push(action.at[0], reply)
		"pour":
			await _pour(reply)
		"prise":
			await _prise(action.at, reply)
		"chop":
			await _chop(action.at[0], reply)
	if reply.found:
		_found(reply)
	else:
		_retire()
		_look_home()
		_hear(reply)
	_end_film()


func _tile(at: Array) -> Vector3:
	return OutsideBarrel.point(Vector2(at[0] + 0.5, at[1] + 0.5))


## Up a ladder beside the stave, on the side away from the middle, so that he does not stand before what he does.
func _climb_to(hit: Vector3, left: bool) -> void:
	var side := -1.0 if left else 1.0
	var feet := Vector3(hit.x + side * 1.25, maxf(Cellar.GROUND, hit.y - HANDS), hit.z + 0.95)
	var foot := Vector3(feet.x, Cellar.GROUND, feet.z + 0.35)
	var low := hit - Vector3(4.6, 3.4, 0)
	var high := hit + Vector3(4.6, 3.6, 0)
	_look(low, high, 0.12 if left else 0.24, 0.12)
	if feet.y > Cellar.GROUND + 0.4:
		var tall := feet.y + 2.3 - Cellar.GROUND
		_ladder.mesh = HayProps.ladder(Vector3(0.3, 0, 0), Vector3(-0.55, tall, 0)).mesh()
		_ladder.position = Vector3(foot.x, Cellar.GROUND, foot.z - 0.75)
		_ladder.visible = true
	else:
		_ladder.visible = false
	await _come(foot, foot + Vector3(side * 2.4, 0, 0.6), 0.32)
	_gaze = Vector3(-side * 0.85, 0, -0.6)
	if _ladder.visible:
		await _go(feet, 0.38, "climb")
	_pose = "pour" # one hand out in front of him


## The hammer in his free hand, drawn back by so much from what it hits.
func _swing(hit: Vector3, back: float) -> void:
	_hammer.visible = true
	var grip := soldier.hand_l()
	var head := hit + Vector3(0, 0.25 * back, 0.26 + 0.75 * back)
	var y := (grip - head).normalized()
	var z := (Vector3.BACK - y * y.dot(Vector3.BACK)).normalized()
	_hit = head
	_hammer.global_transform = Transform3D(Basis(y.cross(z), y, z).scaled_local(Vector3(1, clampf(grip.distance_to(head), 0.5, 1.9), 1)), head)


func _take_hold() -> void:
	if _rod.visible:
		soldier.grip(_rod.position, Vector3.UP, 0.3, -0.25 * soldier.push)
	elif _iron.visible:
		soldier.grip(_iron.position, Vector3.UP, 0.3, -0.25 * soldier.push)
	elif _hammer.visible:
		var shoulder := soldier.to_global(Vector3(-0.1, 0.85, 0.2))
		soldier.hold(_hit + (shoulder - _hit).limit_length(0.95))


func _strike(hit: Vector3, seconds: float) -> void:
	await _during(seconds * 0.6, func(t: float) -> void: _swing(hit, sin(t * PI * 0.5)))
	await _during(seconds * 0.4, func(t: float) -> void: _swing(hit, 1.0 - t * t))


func _knock(at: Array, reply: Dictionary) -> void:
	var hit := _tile(at)
	await _climb_to(hit, at[0] == 0)
	var what: String = reply.film["is"]
	await _hold()
	for k in 2:
		await _strike(hit, 0.3)
		audio.play({"wine": "tap_wine", "dry": "tap_hollow"}.get(what, "tap_wood"), 0.0 if k else -4.0)
		if what == "dry": # it goes on ringing
			_rings(hit + Vector3(0, 0, 0.3), OutsideChalk.PALE, 1.9, 2)
	_answer(what, hit)
	audio.play("chalk")
	await _during(0.7)
	_hammer.visible = false


## Onto the lid, behind the hatch.
func _up_there(x: float) -> void:
	_look(Vector3(-0.5, -5.8, -1.6), Vector3(9.5, 10.4, -1.6), 0.12, 0.17)
	var there := Vector3(x, ON_LID.y, ON_LID.z)
	_ladder.visible = false
	if _to.y < LID_Y - 1.0:
		_stand_at(Vector3(9.4, LID_Y, -2.4))
	await _go(there, 0.45)
	_gaze = Vector3.BACK
	soldier.set_down = Vector3(1.0, 0.13, 0.35)
	_pose = "poke"


func _push(column: int, reply: Dictionary) -> void:
	var x := column + 0.5
	await _up_there(x)
	var film: Dictionary = reply.film
	var deep: float = film.depth
	var surface: float = body.level()
	var was := [0.0]
	_rod.visible = true
	_rod.position = Vector3(x, BarrelBody.TOP + 1.2, HATCH_Z)
	await _hold()
	await _during(0.3 + deep * 0.07, func(t: float) -> void:
		var d := lerpf(-1.2, deep, t)
		_rod.position = Vector3(x, BarrelBody.TOP - d, HATCH_Z)
		soldier.push = 0.5 - 0.5 * cos(d * 2.0)
		if was[0] < surface and d >= surface:
			audio.play("rod", -2.0)
		was[0] = d)
	var end := OutsideBarrel.point(Vector2(x, minf(deep + 0.4, 11.6)))
	match film.end:
		"wood":
			audio.play("knock", -1.0)
			_answer("wood", end)
			_rings(end + Vector3(0, 0, 0.3), OutsideChalk.OCHRE, 1.6, 2)
		"floor":
			audio.play("wall", -6.0)
			_answer("floor", end)
		_:
			audio.play("move", 4.0)
	await _during(0.75)
	if film.end != "you":
		var from := _rod.position
		await _during(0.3, func(t: float) -> void: _rod.position = from.lerp(Vector3(x, BarrelBody.TOP + 1.0, HATCH_Z), t * t))
	_rod.visible = false


func _pour(reply: Dictionary) -> void:
	_look(Vector3(0.0, Cellar.GROUND - 0.2, -0.5), Vector3(13.6, 7.6, -0.5), 0.22, 0.14)
	_ladder.visible = false
	var there := BarrelTap.OUT + Vector3(1.75, 0, 1.0)
	there.y = Cellar.GROUND
	await _come(there, there + Vector3(3.0, 0, 0.8))
	_gaze = Vector3(-1, 0, -0.45)
	_pose = "pour"
	tap.turn(true)
	audio.play("creak", -4.0)
	await _hold()
	var got: float = reply.film.got / float(DuelBarrel.POUR_TILES)
	var from: float = body.level()
	var to: float = _level_of(reply.outside)
	if got > 0.0:
		audio.pour(1.0)
		await _during(0.35 + 1.15 * got, func(t: float) -> void:
			tap.run(1.0 if got >= 1.0 or t < 0.8 else 1.0 - (t - 0.8) * 3.5, got * t)
			audio.pour(1.0 if got >= 1.0 or t < 0.8 else 1.0 - (t - 0.8) * 3.5)
			body.show_level(lerpf(from, to, t)))
		audio.pour(0.0)
	var mouth := BarrelTap.OUT + Vector3(0, -0.3, 0.4)
	if got < 1.0: # it chokes, drips, and that is all
		audio.play("gurgle")
		await _during(0.5, func(t: float) -> void: tap.run(0.12 if fmod(t * 5.0, 1.0) < 0.35 else 0.0, got))
		tap.run(0.0, got)
		_answer("dry", mouth)
	else:
		_answer("wine", mouth)
	await _during(0.6)
	tap.turn(false)
	tap.run(0.0, got)


static func _level_of(o: Dictionary) -> float:
	var level := OutsideBarrel.ROWS - 0.05
	for t: Array in o.get("surface", []):
		if t[0] >= OutsideBarrel.HATCH.x and t[0] < OutsideBarrel.HATCH.y:
			level = minf(level, t[1] + 1.0 - t[2] / float(DuelBarrel.STEPS))
	return level


func _prise(at: Array, reply: Dictionary) -> void:
	var hit := _tile(at)
	var left: bool = at[0] == 0
	await _climb_to(hit, left)
	audio.play("prise")
	await _during(0.62, func(t: float) -> void: _swing(hit + Vector3(sin(t * 40.0) * 0.03, 0, 0), 0.05 + 0.1 * absf(sin(t * 12.0))))
	await _hold()
	_burst(hit + Vector3(0, 0, 0.3), Works.WOOD)
	_open_now({Vector2i(at[0], at[1]): reply.clues[0]["is"] if not reply.clues.is_empty() else "dry"})
	_hammer.visible = false
	await _during(0.22)
	for c: Dictionary in reply.clues: # his arm goes in, tile by tile
		var p := _tile(c.at)
		audio.play({"wine": "rod", "dry": "give"}.get(c["is"], "tap_wood"), -5.0)
		if c["is"] == "wine":
			_burst(p + Vector3(0, 0, 0.3), Wine.ICON)
		_answer(c["is"], p, 1.7)
		await _during(0.24)
	await _during(0.45)


func _chop(column: int, reply: Dictionary) -> void:
	var x := column + 0.5
	await _up_there(x)
	_iron.visible = true
	_iron.position = Vector3(x, BarrelBody.TOP + 1.9, HATCH_Z)
	await _hold()
	var clues: Array = reply.clues
	var rows: int = clues.size() + (1 if reply.found else 0)
	var strokes := maxi(1, ceili(rows / 4.0))
	var opened := {}
	for k in strokes:
		var from := k * 4.0 if k else -1.0
		var to := minf(rows, (k + 1) * 4.0)
		await _during(0.2, func(t: float) -> void:
			_iron.position = Vector3(x, BarrelBody.TOP - from + 0.9 * sin(t * PI * 0.5), HATCH_Z)
			soldier.push = 0.4 * (1.0 - t))
		await _during(0.13, func(t: float) -> void:
			_iron.position = Vector3(x, BarrelBody.TOP - lerpf(from - 0.9, to, t * t), HATCH_Z)
			soldier.push = t)
		audio.play("axe")
		for y in range(k * 4, mini(clues.size(), (k + 1) * 4)):
			var what: String = clues[y]["is"]
			opened[Vector2i(column, y)] = what
			_burst(_tile([column, y]) + Vector3(0, 0, 0.2), Wine.ICON if what == "wine" else Works.WOOD)
			if what != "wine" or y == clues.size() - 1 or clues[y + 1]["is"] != "wine": # one drop for a whole stretch of wine
				_answer(what, _tile([column, y]), 1.5)
		_open_now(opened)
		await _during(0.16)
	await _during(0.75)
	_iron.visible = false


## Opens staves in the middle of a film, beside those that were open.
func _open_now(more: Dictionary) -> void:
	var all := body.opened().duplicate()
	all.merge(more, true)
	body.show_open(all)


## Whatever hit the player, he breaks the staves away there and lifts the lantern.
func _found(reply: Dictionary) -> void:
	var at := Vector2i(reply.film.at[0], reply.film.at[1])
	var hit := _tile([at.x, at.y])
	audio.play("axe", -3.0)
	_burst(hit + Vector3(0, 0, 0.4), Works.WOOD)
	_burst(hit + Vector3(0, -0.7, 0.4), Works.WOOD)
	var gone := {at: "dry"}
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(-1, 1)]:
		var p := at + d
		if p.x >= 0 and p.x < OutsideBarrel.COLUMNS and p.y < OutsideBarrel.ROWS:
			gone[p] = "dry"
	_open_now(gone)
	body.show_level(OutsideBarrel.ROWS - 0.05)
	_rod.visible = false
	_iron.visible = false
	_reveal(Vector3(hit.x, hit.y - 0.15, hit.z - 0.85))


## He steps aside, so that nothing stands before the barrel, while the searcher already thinks on.
func _retire() -> void:
	_hammer.visible = false
	var mine := _turn
	soldier.push = 0.0
	if _to.y > Cellar.GROUND + 0.3 and _to.y < LID_Y - 0.5:
		await _go(Vector3(_to.x, Cellar.GROUND, _to.z), 0.3, "climb")
	if mine != _turn:
		return
	_ladder.visible = false
	await _come(REST, REST + Vector3(-2.6, 0, 0.4), 0.6)
	if mine == _turn:
		_pose = "look"
		_gaze = Vector3(0.7, 0, -0.5)
		if book and not book.history.is_empty():
			soldier.does("shrug")


## Down the cellar, and a look through the hatch with the lantern.
func arrive() -> void:
	_begin_film()
	_stand_at(Vector3(4.5, LID_Y, -4.2))
	rig.to_yaw = 0.05
	_look(Vector3(0.5, 4.4, -1.6), Vector3(8.5, 10.4, -1.6), 0.05, 0.62, 9.0)
	rig.snap()
	_gaze = Vector3.BACK
	_pose = "lean"
	_over = true
	await _go(Vector3(4.5, LID_Y, -3.35), 0.35, "lean")
	await _during(0.85)
	_over = false
	_retire()
	_look_home(3.0)
	await _during(0.6)
	_end_film()
	if book and not book.history.is_empty():
		_hear(book.history[-1].reply)


func leave() -> void:
	_begin_film()
	if _to.y > Cellar.GROUND + 1.0:
		_stand_at(REST)
	await _go(_to + Vector3(-3.2, 0, 0.6), 0.6)
	_end_film()
