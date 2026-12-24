class_name HorseView
extends PlaceView
## The wooden horse: how it is kept up to date, and how it is dragged home. The horse and everything in it hang under one
## node that leans on the hills; the road, and everybody on it, move by underneath.

const SIZE := 2.1 ## Of everybody, as in the hay: lying down, the player is two tiles long.
const SEAT_Z := -0.8
const G := HorseBody.GROUND
const HILL_LEAN := 0.17 ## How far the horse leans when a hill is only pointed at.
const PULLERS: Array[Vector3] = [Vector3(17.6, 0, -0.5), Vector3(19.7, 0, -2.7), Vector3(21.8, 0, -0.8)]
const BEDS: Array[Vector3] = [Vector3(17.2, 0, 1.0), Vector3(18.0, 0, -4.6), Vector3(22.6, 0, -1.0), Vector3(-3.4, 0, -1.6), Vector3(20.6, 0, -7.2)]
const TABLE := Vector3(20.6, 0, -4.6) ## Where they drink.
## Who pulls, by night. The doubter is the careful one every time, and the sergeant is the sergeant.
const CREW: Array[Array] = [[Cast.THIRSTY, Cast.EAGER, Cast.TALL], [Cast.EAGER, Cast.TALL, Cast.EAGER], [Cast.TALL, Cast.THIRSTY, Cast.TALL], [Cast.EAGER, Cast.THIRSTY, Cast.EAGER]]
const DOUBTER := 3 ## The one nobody listens to.
const LEAD := 4 ## The place of the one with the lantern, in BEDS.
const EXIT: Array[Vector3] = [Vector3(6.0, 1.39, -0.75), Vector3(6.4, 1.39, 0.0), Vector3(6.9, 0, 1.1), Vector3(11.5, 0, 1.3), Vector3(14.2, 0, -2.6), Vector3(18.6, 0, -2.4), Vector3(23.5, 0, -3.0), Vector3(34.0, 0, -6.5)]

var horse: Node3D
var body: HorseBody
var cargo: HorseCargo
var road: HorseRoad
var lines: HorseMarks
var crew: Array[SoldierFigure] = [] ## Three who pull, and the doubter.
var sergeant: SoldierFigure
var walker: SmallWalker

var _dust: Dust
var _air: FarmAir
var _leaves: MultiMeshInstance3D ## In a gale.
var _dim := 0.0
var _lit_a: ImageTexture3D
var _lit_b: ImageTexture3D
var _lit_on: Array[ShaderMaterial] = []
var _shafts: MeshInstance3D ## Light between the planks.
var _ropes: Array[MeshInstance3D] = []
var _rope_down: MeshInstance3D
var _saw: MeshInstance3D
var _ladder: MeshInstance3D
var _spear: MeshInstance3D
var _drawn: HorseState
var _shown_seat: Array[Vector3i] = []
var _asked := []
var _pointed := {}
var _lean := 0.0 ## Of the horse, while building.
var _lean_to := 0.0
var _doing := "walk"
var _gazes: Array[Vector3] = []
var _was: Array[Vector3] = []
var _shown := -1
var _since_found := 0.0
var _after := 0.0 ## Since the film ended.
var _look := 0.4
var _head_off := -1.0 ## How far the horse had come when the head came off, and how long ago.
var _head_for := 0.0
var _tail_for := -1.0
var _way_out := PackedVector3Array()
var _shake := 0.0


func _init() -> void:
	ending_title = "Four presents"
	ending_text = "Four garrisons, and nobody looked inside. Well, one of them said so every night. In the morning there is a stove full of tail, a horse with an open belly, a rope that nobody can explain, and a very small horse."
	start_words = "Climb in"
	first_words = "They will drag this horse uphill, with you in it. Whatever is loose will slide. Point at what they will do to see it."
	air_hint = "How far the horse leans. A stone weighs as much as you do, and everything weighs more the further it is from the middle. The head counts for 3 in front."
	come_words = "Let them have it"
	clock_words = " until\nthey come for it"
	fresh_words = "Start this night with an empty horse"
	muffled = true
	they = true
	men = 4


func _ready() -> void:
	_light()
	road = HorseRoad.new()
	add_child(road)
	horse = Node3D.new()
	add_child(horse)
	body = HorseBody.new()
	horse.add_child(body)
	cargo = HorseCargo.new()
	horse.add_child(cargo)
	hider = HiderFigure.new()
	horse.add_child(hider)
	hider.grow(SIZE)
	var warmth := OmniLight3D.new() # No colour of its own: amber is for the lantern.
	warmth.light_color = Color(0.88, 0.89, 0.9)
	warmth.omni_range = 5.5
	warmth.light_energy = 0.75
	warmth.position = Vector3(0, 0.5, 0.45) / SIZE
	hider.add_child(warmth)
	marks = Marks.new()
	horse.add_child(marks)
	lines = HorseMarks.new()
	horse.add_child(lines)
	_dust = Dust.new()
	horse.add_child(_dust)
	for i in 6:
		var s := SoldierFigure.new()
		road.add_child(s)
		s.scale = Vector3.ONE * SIZE * (0.94 + 0.03 * ((i * 2) % 5))
		s.shine(0.0)
		s.lantern.visible = false
		s.visible = false
		if i < 4:
			crew.append(s)
		elif i == 4:
			sergeant = s
		else:
			soldier = s
	soldier.lantern.visible = true
	soldier.light.omni_range = 17.0
	soldier.power = 9.0
	soldier.over_reach = Vector3(0.0, 1.22, 0.62)
	walker = SmallWalker.new()
	add_child(walker)
	walker.scale = Vector3.ONE * SIZE * 0.92
	walker.visible = false
	_props()
	for i in 6:
		_gazes.append(Vector3.RIGHT)
		_was.append(Vector3.ZERO)
	_lit_on = [body.inner]
	_lit_on.append_array(cargo.lit_mats)


func open(place_: Place, rig_: CameraRig, audio_: GameAudio) -> void:
	super(place_, rig_, audio_)
	rig.settle(Vector3(7.0, 0.95, 0), Vector2(12.9, 9.8), 0.26, 0.13, Rect2(-8, -5, 34, 15), 13.5)
	audio.night("yard")
	has_dawn = true
	_lit_a = _volume()
	_lit_b = _volume()
	for m in _lit_on:
		m.set_shader_parameter("lit_a", _lit_a)
		m.set_shader_parameter("lit_b", _lit_b)
	_set_dim(0.0)


func _light() -> void:
	_air = FarmAir.new()
	add_child(_air)
	_air._sky.set_shader_parameter("moon_dir", null) # it hangs before the horse's nose here
	_leaves = Scenery.carried(70, Vector2(0.1, 0.06), Color(0.5, 0.45, 0.34, 0.9), Vector3(9.0, -0.7, 0.0), 5.0)
	_leaves.position = Vector3(-12, G, 4)
	_leaves.custom_aabb = AABB(Vector3(-20, -2, -30), Vector3(80, 16, 34))
	add_child(_leaves)


func _set_dim(d: float) -> void:
	_air.dim(d)
	for m: ShaderMaterial in [body.inner, cargo.lit_mats[1]]:
		m.set_shader_parameter("room_light", Vector3(0.46, 0.53, 0.64) * lerpf(1.0, 0.6, d))


static func _volume() -> ImageTexture3D:
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_R8, HorsePlace.W, HorsePlace.H, 1, false, [Image.create_empty(HorsePlace.W, HorsePlace.H, false, Image.FORMAT_R8)])
	return t


static func _upload(t: ImageTexture3D, lit: PackedInt32Array) -> void:
	var data := PackedByteArray()
	data.resize(HorsePlace.W * HorsePlace.H)
	for i in lit:
		data[i] = 255
	t.update([Image.create_from_data(HorsePlace.W, HorsePlace.H, false, Image.FORMAT_R8, data)])


func _thing(kit: MeshKit, parent: Node = self) -> MeshInstance3D:
	var m := HayProps.instance(kit, HayProps.matte(), parent)
	m.visible = false
	return m


func _props() -> void:
	for i in 4:
		var kit := MeshKit.new()
		kit.bar(Vector3.ZERO, Vector3(0, 1, 0), 0.045, 0.045, 6, HorseBody.ROPE)
		_ropes.append(_thing(kit))
	var down := MeshKit.new() # Knots all the way down.
	for i in 9:
		down.bar(Vector3(0, -i / 9.0, 0), Vector3(0, -(i + 1) / 9.0, 0), 0.05, 0.05, 6, HorseBody.ROPE)
		down.ball(Transform3D(Basis.IDENTITY, Vector3(0, -(i + 0.5) / 9.0, 0)), Vector3(0.1, 0.02, 0.1), 4, 7, HorseBody.ROPE * 0.9)
	_rope_down = _thing(down)
	var saw := MeshKit.new() # Long, for two, along x.
	saw.box(Transform3D.IDENTITY, Vector3(8.4, 0.34, 0.03), Color("aebbc4"))
	for i in 34:
		saw.tri(Vector3(-4.1 + i * 0.24, -0.17, 0), Vector3(-3.88 + i * 0.24, -0.17, 0), Vector3(-3.99 + i * 0.24, -0.33, 0), Vector3.BACK, Color("aebbc4"))
	for x: float in [-4.25, 4.25]:
		saw.bar(Vector3(x, -0.3, 0), Vector3(x, 0.6, 0), 0.07, 0.07, 6, HayProps.WOOD)
	_saw = _thing(saw, horse)
	_ladder = _thing(HayProps.ladder(Vector3(17.6, G, -0.9), Vector3(15.6, 4.4, -0.9)))
	var spear := MeshKit.new() # Its point is at the origin, and it flies to +x.
	spear.bar(Vector3(-0.75, 0, 0), Vector3.ZERO, 0.13, 0.01, 4, Color("c2ced6"))
	spear.bar(Vector3(-9.2, 0, 0), Vector3(-0.7, 0, 0), 0.055, 0.06, 7, HayProps.WOOD)
	_spear = _thing(spear)
	_shafts = MeshInstance3D.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.disable_fog = true
	_shafts.material_override = glow
	_shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horse.add_child(_shafts)


# --- Building ----------------------------------------------------------------------------------------------------

func begin_night(s: GameState) -> void:
	super(s)
	road.set_journey(place.night_info(s.night, s.visit).checks)
	road.set_night(s.minutes_total)
	road.set_clock(0.0, -1.0, true)
	_night_again()
	for i in 3:
		crew[i].dress(CREW[s.night - 1][i])
	crew[DOUBTER].dress(Cast.CAREFUL)
	sergeant.dress(Cast.SERGEANT)
	hider.holding = 0.0
	body.dress(s.night)
	_drawn = null
	_pointed = {}
	_stand(0.0, 0.0)


# --- The morning -------------------------------------------------------------------------------------------------

var _morning: HorseMorning
var _light_in := 0.0 ## How much of the grey before the day there is.


func let_in(w: Weather) -> void:
	_air.set_weather(w)
	road.set_weather(w)
	_leaves.visible = w.leaves > 0.0


func _night_again() -> void:
	if _morning:
		_morning.queue_free()
		_morning = null
		for i in 6:
			_figure(i).visible = false
		_rope_down.visible = false
		_spear.visible = false
		body.open_hatch(0.0)
	soldier.power = 9.0
	hider.visible = true
	_light_in = 0.0
	let_in(Weather.of_night(state.night))


func first_light(k: float) -> void:
	if absf(k - _light_in) > 0.01:
		_light_in = k
		var night := Weather.of_night(state.night)
		let_in(Weather.mix(night, Weather.grey(night), k))


func begin_dawn(at_end: bool) -> void:
	if _morning == null:
		_morning = HorseMorning.new()
		add_child(_morning)
		_morning.begin(self, SIZE)
		_drawn = null
		_draw(state as HorseState, null)
	if at_end:
		_morning.finish()


func dawn(dt: float) -> bool:
	return _morning.go(dt) if _morning else true


## The yard as the last night left it: everybody where they fell asleep, the hatch open, and the rope. up: how far the one
## who doubts has sat up. gaze: what he looks at then.
func asleep_still(dt: float, up: float, gaze: Vector3, lantern: float) -> void:
	hider.visible = false
	_stand(0.0, 0.0)
	body.open_hatch(1.0)
	_rope_down.visible = true
	_rope_down.position = Vector3(6.0, -1.0, -0.75)
	_rope_down.scale.y = 2.55
	for i in 6:
		var f := _figure(i)
		f.visible = i != 4 or _has("rider")
		if not f.visible:
			continue
		var bed := BEDS[i] if i < 4 else BEDS[LEAD] if i == 5 else Vector3(12.6, 0, -5.4)
		var down := 1.0 - (up if i == DOUBTER else 0.0)
		f.watch_for = gaze if i == DOUBTER and up > 0.3 else SoldierFigure.NOWHERE
		f.rotation = Vector3.ZERO
		f.act(dt, _on_road(bed, 0.0), "walk", Vector3.RIGHT if i == DOUBTER else ((bed - TABLE) * Vector3(1, 0, 1)).normalized(), false, 1.0)
		f.rotation.x = 0.0
		if i in [3, 5]:
			f.rotation.x = -PI / 2 * down * (0.72 if i == 5 else 0.97)
		else:
			f.rotation.z = PI / 2 * down * 0.97
		f.position.y += (0.42 if i == 5 else 0.36 if i == 3 else 0.5) * down
	soldier.shine(lantern)
	soldier.power = 2.6 * lantern
	var hand := crew[DOUBTER].to_global(Vector3(0.24, 0.82, 0.22))
	var turn := Basis(Vector3.BACK, 0.06)
	_spear.visible = true
	var beside := _on_road(BEDS[DOUBTER] + Vector3(2.6, 0.14, 1.15), 0.0)
	_spear.transform = Transform3D(Basis(Vector3.UP, 0.1), crew[DOUBTER].get_parent_node_3d().to_global(beside)).interpolate_with(
		Transform3D(turn, hand + turn * Vector3(3.6, 0, 0)), up)


func set_clock(way: float, ghost: float, on_road: bool) -> void:
	road.set_clock(way, ghost, on_road and result == null)


func show_state(s: GameState, layer: int, open_view: bool, building: bool) -> void:
	super(s, layer, open_view, building)
	if result:
		return
	_draw(s as HorseState, null)


func _draw(s: HorseState, from: Variant) -> void:
	if _morning: # as they left it
		s = (place as HorsePlace).horse_at(s, place.night_info(s.night, s.visit).checks.size())
	if _drawn == null or _drawn.grid != s.grid:
		cargo.show_grid(s.grid, from, _drawn == null)
	_drawn = s
	_asked = []
	body.skull.visible = s.head
	body.rump.visible = s.tail == 0
	body.trestle.visible = s.tail > 0
	if not _pointed.is_empty():
		_point_out()


func seat_player(s: GameState, at_once: bool) -> void:
	_sit((s as HorseState).seat, at_once)


func _sit(seat: Array[Vector3i], at_once: bool) -> void:
	_shown_seat = seat.duplicate()
	hider.lie(seat[0].y == seat[1].y)
	hider.place_at(_seat(seat), at_once)


static func _seat(seat: Array[Vector3i]) -> Vector3:
	return Vector3((seat[0].x + seat[1].x + 1) * 0.5, 6.03 - seat[0].y, SEAT_Z)


func me() -> Vector3:
	if walker.visible:
		return walker.position + Vector3(0, 1.2, 0)
	return horse.to_global(hider.position + Vector3(0, 0.45 if hider.lying else 0.9, 0))


func in_world(at: Vector3) -> Vector3:
	return horse.to_global(at)


func ends_at(job: int, at: Vector3i, before: GameState) -> Vector3i:
	if job == Place.Job.STONE or job == Place.Job.STRAW:
		while before.tile(at + Vector3i(0, 1, 0)) == HorseState.Tile.OPEN:
			at.y += 1
	return at


func stuff_at(s: GameState, p: Vector3i) -> Color:
	match s.tile(p):
		HorseState.Tile.STONE:
			return Color("93a5b0")
		HorseState.Tile.STRAW:
			return HayStack.HAY
	return Works.WOOD


func weight_of(job: int, at: Vector3i, before: GameState) -> float:
	match job:
		Place.Job.STONE:
			return 0.85
		Place.Job.BRACE:
			return 0.5
		Place.Job.STRAW:
			return 0.25
		Place.Job.REMOVE:
			return 0.6 if before.tile(at) == HorseState.Tile.STONE else 0.3
	return 0.12


func can_point(p: Vector3i) -> bool:
	return p.y < HorsePlace.H - 1


func hover(job: int, at: Variant, ok: bool) -> void:
	var ask := [job, at, ok]
	if ask == _asked:
		return
	if at != null and not _pointed.is_empty():
		show_check({})
	_asked = ask
	marks.hover(at, ok)
	if not _pointed.is_empty():
		return
	lines.clear()
	if at == null or not ok:
		return
	var s := state as HorseState
	if job == Place.Job.MOVE:
		var seat := (place as HorsePlace).seat_at(s, at)
		var flat := seat[0].y == seat[1].y
		marks.hover_block(seat[0], 2 if flat else 1, 1 if flat else 2, true)
	elif job == Place.Job.STONE or job == Place.Job.STRAW:
		var to: Vector3i = at
		while s.tile(to + Vector3i(0, 1, 0)) == HorseState.Tile.OPEN:
			to.y += 1
		lines.show_fall(at, to)


func job_name(job: int, at: Vector3i, name_: String) -> String:
	match job:
		Place.Job.MOVE:
			return "Move here"
		Place.Job.REMOVE:
			var t := (state as HorseState).tile(at)
			return "Remove " + ("stone" if t == HorseState.Tile.STONE else "straw" if t == HorseState.Tile.STRAW else "brace")
	return name_


func job_hint(job: int) -> String:
	match job:
		Place.Job.STONE:
			return "Weighs as much as you do. Falls, slides on a hill, and is heard when it hits wood"
		Place.Job.STRAW:
			return "Weighs nothing, and is soft. It falls and slides too, but nobody hears it"
		Place.Job.BRACE:
			return "Stays where it is, whatever the road does. Has to be nailed to the hull or to another brace"
		Place.Job.REMOVE:
			return "A stone, straw or a brace. What lay on it comes down"
		Place.Job.MOVE:
			return "Lying or upright. Click where you are to change"
	return ""


func air_words(s: GameState, info: Dictionary) -> String:
	var limit := -1
	for c: Dictionary in info.checks:
		if c.has("limit"):
			limit = maxi(limit, int(c.limit))
	var lean := HorseRide.lean(s as HorseState)
	var side := "in balance" if lean == 0 else "heavier in front" if lean > 0 else "heavier at the tail"
	return side + ("\nIt tips at %d" % (limit + 1) if limit >= 0 else "\nIt stands still now")


func worked(job: int, at: Vector3i, before: GameState, after: GameState) -> void:
	var b := before as HorseState
	match job:
		Place.Job.STONE:
			audio.play("stone")
		Place.Job.STRAW:
			audio.play("hay")
			_dust.burst(at, HayStack.HAY)
		Place.Job.BRACE:
			audio.play("wall")
			_dust.burst(at, Works.WOOD)
		Place.Job.REMOVE:
			audio.play("hay" if b.tile(at) == HorseState.Tile.STRAW else "remove")
			_dust.burst(at, HayStack.HAY if b.tile(at) == HorseState.Tile.STRAW else Works.WOOD)
		Place.Job.MOVE:
			audio.play("move")
	if job != Place.Job.MOVE:
		hider.works(MeshKit.at(ends_at(job, at, before)), job != Place.Job.REMOVE)
	_draw(after as HorseState, at)


# --- What a check reaches ----------------------------------------------------------------------------------------

func show_check(check: Dictionary) -> void:
	if check == _pointed:
		return
	_pointed = check
	_asked = []
	lines.clear()
	hider.visible = true
	if check.is_empty():
		_lean_to = 0.0
		if result == null and state:
			_restore()
	else:
		marks.hover(null, false)
		_point_out()


## Back to the horse as it is now.
func _restore() -> void:
	var s := state as HorseState
	var ids := PackedInt32Array()
	for i in s.grid.size():
		ids.append(i if s.grid[i] > HorseState.Tile.OPEN else -1)
	cargo.show_ids(ids)
	body.skull.visible = s.head
	body.rump.visible = s.tail == 0
	body.trestle.visible = s.tail > 0
	if _shown_seat != s.seat:
		_sit(s.seat, false)


## Shows the horse as it will be by then, also for a patrol that comes later, and draws the check on it.
func _point_out() -> void:
	lines.clear()
	var s := state as HorseState
	var checks: Array[Dictionary] = place.night_info(s.night, s.visit).checks
	var index := checks.find(_pointed)
	if index < 0: # The second patrol: the whole first one comes before it.
		var later := s.visit + 1
		if later >= place.visit_count(s.night):
			return
		var more: Array[Dictionary] = place.night_info(s.night, later).checks
		index = more.find(_pointed)
		if index < 0:
			return
		index += checks.size()
		checks = checks + more
	var hill: bool = _pointed.kind == "hill"
	var search := HorseSearch.new(s, checks)
	var then := search.left_after(index + (1 if hill else 0))
	cargo.show_ids(search.ids())
	_sit(then.seat, false)
	body.skull.visible = then.head
	body.rump.visible = then.tail == 0
	body.trestle.visible = then.tail > 0
	_lean_to = 0.0
	match String(_pointed.kind):
		"hill":
			_lean_to = -HILL_LEAN * int(_pointed.dir)
			lines.show_hill(_pointed.dir)
		"rut":
			lines.show_lean(HorseRide.lean(then), _pointed.limit, 0)
		"rider":
			lines.show_lean(HorseRide.lean(then) + HorseRide.rider(_pointed.column), _pointed.limit, HorseRide.rider(_pointed.column))
		"light":
			lines.show_light(then, _pointed.from, _pointed.to)
		"knock":
			lines.show_knock(then, _pointed.row, _pointed.from, _pointed.to)
		"spear":
			lines.show_spear(then, _pointed.from, _pointed.dir, _pointed.reach)
		"mouth":
			lines.show_cut(Vector3(16.4, 4.4, 0), Vector3(14.2, 4.4, 0), HorseRide.through_mouth(then))
		"gate":
			var seen: Array[Vector3i] = []
			for x in range(8, 12):
				_look_along(then, Vector3i(x, _pointed.rows, 0), Vector3i(0, 1, 0), seen)
			lines.show_cut(Vector3(6.6, 7.0 - int(_pointed.rows), 0), Vector3(13.4, 7.0 - int(_pointed.rows), 0), seen)
		"tail":
			var seen: Array[Vector3i] = []
			for y in then.height:
				_look_along(then, Vector3i(int(_pointed.columns) + 1, y, 0), Vector3i(1, 0, 0), seen)
			lines.show_cut(Vector3(int(_pointed.columns) + 1.0, 4.3, 0), Vector3(int(_pointed.columns) + 1.0, -2.2, 0), seen)
		"out":
			lines.show_way(HorseRide.way_out(then), Vector3(6.0, -0.5, 0))
	var says := HorseSearch.new(s, checks).verdict(index)
	if says.found:
		lines.say_found(says, then.seat)
	hider.visible = then.tile(then.seat[0]) != HorseState.Tile.HULL # gone with the end they were in


static func _look_along(s: HorseState, from: Vector3i, dir: Vector3i, into: Array[Vector3i]) -> void:
	var p := from
	while s.inside(p) and s.tile(p) == HorseState.Tile.OPEN:
		into.append(p)
		if s.seat.has(p):
			return
		p += dir


func idle(dt: float) -> void:
	super(dt)
	_lean = lerpf(_lean, _lean_to, 1.0 - exp(-dt * 5.0))
	_stand(0.0, _lean)


# --- The journey -------------------------------------------------------------------------------------------------

## Puts the horse on the road where it is by now. more: how far it leans besides; over: the wheel it tips on, or 0.
func _stand(way: float, more: float, over := 0) -> void:
	var y0 := road.height(way + HorseBody.REAR)
	var y1 := road.height(way + HorseBody.FRONT)
	road.position = Vector3(-way, G - (y0 + y1) * 0.5, 0)
	var turn := atan2(y1 - y0, HorseBody.FRONT - HorseBody.REAR) + (more if over == 0 else 0.0)
	var pivot := Vector3(6.0, G, 0)
	horse.transform = Transform3D(Basis(Vector3.BACK, turn), pivot - Basis(Vector3.BACK, turn) * pivot)
	if over:
		pivot = Vector3(HorseBody.FRONT if over > 0 else HorseBody.REAR, G, 0)
		horse.transform *= Transform3D(Basis(Vector3.BACK, more), pivot - Basis(Vector3.BACK, more) * pivot)
	horse.position.y += _shake
	body.roll(way)


func start_search(r: SearchResult) -> void:
	super(r)
	lines.clear()
	_pointed = {}
	hider.visible = true
	_drawn = null
	_draw(state as HorseState, null)
	_sit((state as HorseState).seat, true)
	road.set_clock(0.0, -1.0, false)
	_shown = -1
	_doing = "walk"
	_since_found = 0.0
	_after = 0.0
	_head_off = -1.0
	_tail_for = -1.0
	_lean = 0.0
	_lean_to = 0.0
	_way_out.clear()
	hover(0, null, false)
	soldier.visible = true
	soldier.shine(1.0)
	soldier.power = 9.0
	for i in 6:
		var f := _figure(i)
		if i != 5:
			f.visible = true
		var at := _post(i, r.frames[0], 0.0) + Vector3(9.0, 0, 0)
		if i == DOUBTER:
			at.x = -16.0
		_was[i] = at
		f.place(_on_road(at, 0.0))
		f.rotation = Vector3.ZERO
	sergeant.visible = _has("rider")
	_spear.visible = true
	rig.standard(0)


func _has(kind: String) -> bool:
	return place.night_info(state.night, state.visit).checks.any(func(c: Dictionary) -> bool: return c.kind == kind)


func end_search() -> void:
	super()
	_drawn = null
	hider.visible = true
	walker.visible = false
	for i in 6:
		_figure(i).visible = false
	soldier.shine(0.0)
	hider.holding = 0.0
	hider.thrown = 0.0
	audio.roll(0.0)
	for n: Node3D in _ropes + [_rope_down, _saw, _ladder, _spear]:
		n.visible = false
	_shafts.mesh = null
	body.open_hatch(0.0)
	body.skull.transform = Transform3D.IDENTITY
	body.rump.transform = Transform3D.IDENTITY
	marks.clear_giveaway()
	_shake = 0.0
	_stand(0.0, 0.0)
	if _lit_a:
		_upload(_lit_a, PackedInt32Array())
		_upload(_lit_b, PackedInt32Array())


## 0 to 3 the crew, 4 the sergeant, 5 the one with the lantern.
func _figure(i: int) -> SoldierFigure:
	return crew[i] if i < 4 else sergeant if i == 4 else soldier


## From the picture's own x to a place on the road.
func _on_road(p: Vector3, way: float) -> Vector3:
	return Vector3(p.x + way, road.height(p.x + way) + p.y, p.z)


## Where somebody belongs at this moment, as seen from the horse, y above the ground.
func _post(i: int, f: Dictionary, asleep: float) -> Vector3:
	var x: float = (f.soldier as Vector3).x
	var at := PULLERS[i] if i < 3 else Vector3(-4.6, 0, -2.8) if i == DOUBTER else Vector3(9.0, 0, -5.6)
	if asleep > 0.0:
		var bed := BEDS[i] if i < 4 else BEDS[LEAD] if i == 5 else Vector3(12.6, 0, -5.4)
		if asleep >= 0.4 + i * 0.05 or i == DOUBTER:
			return bed
		var a := i * 1.3
		return TABLE + Vector3(cos(a) * 2.0, 0, sin(a) * 1.3)
	var kind := _kind(f)
	var going: bool = f.check < 0 and result.frames[-1] != f and _shown > 40
	if going and i != 5: # In to eat.
		return Vector3(24.0 + i, 0, -9.0)
	match kind:
		"gate", "tail":
			if _doing == "saw":
				if i == 0:
					return Vector3(16.1, 7.0, -0.9) if kind == "gate" else Vector3(4.6, 1.5, 1.6)
				if i == 1:
					return Vector3(5.9, 3.7 - G, -1.0) if kind == "gate" else Vector3(4.9, 3.75 - G, -1.0)
			if i == 5:
				return Vector3(15.6, 0, 1.9) if kind == "gate" else Vector3(-0.4 if _doing != "look" else 0.6, 0, 1.6)
		"rider":
			if i == 4:
				return Vector3(9.0, 0, -5.6).lerp(Vector3(6.2, 3.75 - G, -0.75), smoothstep(0.0, 1.0, f.rider)) + Vector3(0, sin(float(f.rider) * PI) * 1.6, 0)
		"spear":
			if i == DOUBTER:
				return Vector3(x if x < 0.0 else -4.6, 0, -0.6)
			if i == 5:
				return Vector3(14.6, 0, 1.4)
		"light", "knock":
			if i == 5:
				return Vector3(x + 0.5, 0, 1.75)
		"mouth":
			if i == 5:
				return Vector3(16.4, 0, 0.2)
			if i == 0:
				return Vector3(18.4, 0, -1.4)
	if i == 5:
		return Vector3(24.6 if _doing in ["pull", "ride"] or (f.check < 0 and x <= 24.0) else x + 2.0, 0, -1.6)
	return at


func _kind(f: Dictionary) -> String:
	return place.night_info(state.night, state.visit).checks[f.check].kind if f.check >= 0 else ""


func tempo(playhead: float) -> float:
	var f := result.frames[mini(int(playhead), result.frames.size() - 1)]
	match String(f.pose):
		"pull":
			return 1.0
		"light", "knock":
			return 0.62
		"aim":
			return 0.75
		"saw":
			return 0.7
		"sleep":
			return 0.7 if f.escape == 0.0 else 0.75 if f.escape < 0.68 else 0.42
	return 0.85


func play(dt: float, playhead: float, phase: String, fast: bool) -> float:
	var frames := result.frames
	var i := int(playhead)
	var part := playhead - i
	var a := frames[i]
	var b := frames[mini(i + 1, frames.size() - 1)]
	var speed := 1.0 if not fast else 2.5
	if a.pose != "found":
		_doing = a.pose
	var way := lerpf(a.way, b.way, part)
	if i != _shown:
		for n in range(maxi(0, _shown + 1) if i > _shown else i, i + 1):
			_heard(frames[maxi(0, n - 1)], frames[n], n)
		_shown = i
		_upload(_lit_a, a.lit)
		_upload(_lit_b, b.lit)
		_shine_through(a.lit)
	for m in _lit_on:
		m.set_shader_parameter("lit_mix", part)
	if a.pose == "found":
		_since_found += dt * speed
	if phase != "search":
		_after += dt

	_move_horse(a, b, part, way, dt * speed)
	cargo.between(a.ids, b.ids, part)
	_move_player(a, b, part, dt, phase)
	_move_people(a, b, part, way, dt, speed)
	_move_props(a, b, part, way)

	var near := _nearness(a, phase)
	var seen := 0.0
	for p: Vector3i in a.seat:
		if (a.lit as PackedInt32Array).has((state as HorseState).idx(p)):
			seen = 1.0
	var found: bool = result.found and a.pose == "found"
	var speed_now := (float(b.way) - float(a.way)) if phase == "search" and dt > 0.0 and not found else 0.0
	audio.roll(clampf(speed_now * 1.15, 0.0, 1.0))
	# On the road they hold on, uphill to the front and downhill to the back.
	hider.holding = move_toward(hider.holding, 0.85 if speed_now > 0.0 else 0.0, dt * 2.5)
	hider.thrown = lerpf(hider.thrown, clampf(-horse.rotation.z * 4.0 + (0.0 if bool(Settings.get_value("calm")) else sin(way * 1.9) * 0.35), -1.0, 1.0), 1.0 - exp(-dt * 6.0))
	_direct(a, i, phase)
	_look = clampf((soldier.global_position.x - me().x) * 0.12, -1.0, 1.0)
	hider.act(dt, near, 0.0, _look, "seen" if found and result.kind != "stuck" else "", seen, 0.32)
	return near


func _nearness(a: Dictionary, phase: String) -> float:
	if phase == "survived":
		return 0.0
	match _doing:
		"light", "knock", "look":
			return clampf(1.0 - absf(soldier.global_position.x - me().x) / 11.0, 0.1, 1.0)
		"aim", "throw":
			return 0.85
		"saw":
			return 0.6
		"sleep":
			return 0.12
		"pull", "ride":
			return 0.4
	return 0.25


func _move_horse(a: Dictionary, _b: Dictionary, _part: float, way: float, dt: float) -> void:
	var calm := bool(Settings.get_value("calm"))
	_shake = 0.0 if calm else sin(way * 3.1) * 0.03 + sin(way * 7.7) * 0.016
	var sway := 0.0 if calm else sin(way * 1.9) * 0.006
	var over := 0
	var kind := _kind(a)
	if kind == "rider": # He is not a light man.
		_shake -= 0.06 * float(a.rider)
	if result.found and result.kind == "tips" and a.pose == "found":
		var t := clampf(_since_found / 1.5, 0.0, 1.0)
		over = 1 if result.title.contains("nose") else -1
		sway = -over * 0.36 * (1.0 - pow(1.0 - t * t, 2.0) if t < 1.0 else 1.0)
	_stand(way, sway, over)
	# What was sawn off comes down.
	var head_on: bool = a.head
	if not head_on and (state as HorseState).head:
		if _head_off < 0.0:
			_head_off = way
			_head_for = 0.0
		_head_for += dt
		var t := minf(1.0, _head_for / 0.95)
		var turn := Basis(Vector3.BACK, -1.35 * smoothstep(0.0, 1.0, t))
		var mid := Vector3(11.5, 5.2, 0)
		var lie := Vector3(17.2 - (way - _head_off), G + 2.0, -1.9)
		var fall := mid.lerp(lie, t) + Vector3(0, sin(t * PI) * 0.8 - 2.0 * t * (1.0 - t), 0)
		body.skull.visible = lie.x > -60.0
		body.skull.transform = horse.transform.affine_inverse() * Transform3D(turn, fall - turn * mid)
	if int(a.tail) > 0 and (state as HorseState).tail == 0:
		_tail_for = maxf(0.0, _tail_for) + dt
		var t := minf(1.0, _tail_for / 0.8)
		var turn := Basis(Vector3.BACK, 0.5 * t * t)
		var mid := Vector3(2.0, 0, 0)
		body.rump.transform = Transform3D(turn, mid + Vector3(-2.6 * t, -0.9 * t * t, 0) - turn * mid)
		body.trestle.visible = t > 0.4
		if _tail_for > 2.4:
			body.rump.position.x -= (_tail_for - 2.4) * 4.0 # Two of them carry it off.
			body.rump.visible = _tail_for < 6.0


func _move_player(a: Dictionary, b: Dictionary, part: float, dt: float, phase: String) -> void:
	var escape := lerpf(a.escape, b.escape, part)
	if escape <= 0.0:
		var now: Array[Vector3i] = []
		now.assign(a.seat)
		var then: Array[Vector3i] = []
		then.assign(b.seat)
		if (now[0].y == now[1].y) != hider.lying:
			hider.lie(now[0].y == now[1].y)
		hider.place_at(_seat(now).lerp(_seat(then), part), true)
		return
	if _way_out.is_empty():
		_plan_escape(a)
	var hatch := Vector3(6.05, -0.95, SEAT_Z)
	var open_ := smoothstep(0.3, 0.42, escape)
	body.open_hatch(open_)
	_rope_down.visible = escape > 0.42
	_rope_down.position = Vector3(6.0, -1.0, -0.75)
	_rope_down.scale.y = maxf(0.01, smoothstep(0.42, 0.5, escape) * 2.55)
	if escape < 0.52:
		var t := clampf(escape / 0.29, 0.0, 1.0) * (_way_out.size() - 1)
		var k := mini(int(t), _way_out.size() - 2)
		if hider.lying and escape > 0.02:
			hider.lie(false)
		hider.place_at(_way_out[k].lerp(_way_out[k + 1], t - k), true)
		return
	hider.visible = false
	walker.visible = true
	if escape < 0.68:
		var t := smoothstep(0.52, 0.68, escape)
		walker.position = Vector3(6.0, lerpf(hatch.y - 1.4, G + 1.39, t), -0.75)
		walker.rotation.y = PI
		walker.act(dt, 1.0, true)
		return
	var gone := (escape - 0.68) / 0.32 * 9.0 + _after * (1.9 if phase == "survived" else 0.0)
	var last := EXIT[0]
	for k in range(1, EXIT.size()):
		var long := last.distance_to(EXIT[k])
		if gone <= long:
			var to := last.lerp(EXIT[k], gone / long)
			walker.position = Vector3(to.x, G + to.y, to.z)
			var dir := EXIT[k] - last
			walker.rotation.y = lerp_angle(walker.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-dt * 6.0))
			walker.act(dt, 1.0, false)
			return
		gone -= long
		last = EXIT[k]
	walker.visible = false


## The tiles from where they lay to the hatch, on hands and knees.
func _plan_escape(a: Dictionary) -> void:
	var s := state.copy() as HorseState
	s.grid = a.grid
	s.seat.assign(a.seat)
	s.player = s.seat[0]
	_way_out.append(hider.position)
	for p in HorseRide.way_out(s):
		_way_out.append(Vector3(p.x + 0.5, 6.03 - p.y, SEAT_Z))
	_way_out.append(Vector3(6.0, -0.97, SEAT_Z))


func _move_people(a: Dictionary, b: Dictionary, part: float, way: float, dt: float, speed: float) -> void:
	var asleep := lerpf(a.asleep, b.asleep, part)
	var found: bool = a.pose == "found"
	for i in 6:
		var f := _figure(i)
		if not f.visible:
			continue
		var to := _post(i, a, asleep)
		var before := _was[i]
		var pace := 11.0 if _doing in ["light", "knock"] and i == 5 else 7.5 if i < 5 or not _doing in ["pull"] else 9.0
		if found and result.kind == "tips" and i != 4:
			to.x += (2.2 if i != DOUBTER else -1.5) # Out of the way.
		_was[i] = before.move_toward(to, pace * dt * speed) if before.distance_to(to) < 40.0 else to
		var there := Vector2(to.x - _was[i].x, to.z - _was[i].z).length() < 1.2
		_was[i].y = move_toward(before.y, to.y, 14.0 * dt * speed) if there or to.y < before.y or i == 4 else before.y # Walk first, then climb.
		var at := _on_road(_was[i], way)
		var step := (_was[i] - before) * Vector3(1, 0, 1)
		var pulled: bool = b.way > a.way and part < 1.0 and not found
		var walking := step.length() > 0.02 * speed or (pulled and i != 4)
		var gaze := _gazes[i]
		if step.length() > 0.02 and not pulled:
			gaze = step.normalized()
		elif pulled:
			gaze = Vector3.RIGHT
		elif asleep > 0.0:
			gaze = (TABLE - _was[i]).normalized() if asleep < 0.4 else gaze
		elif _doing in ["light", "knock"] and i == 5:
			gaze = Vector3(0, 0, -1)
		elif i == DOUBTER:
			gaze = Vector3.RIGHT
		elif i != 4:
			gaze = Vector3.LEFT
		if i == 4 and float(a.rider) > 0.3:
			gaze = Vector3.RIGHT
			walking = false
		if found and result.kind != "tips":
			gaze = ((me() - f.global_position) * Vector3(1, 0, 1)).normalized()
		_gazes[i] = gaze
		var pointing: bool = found or (i == DOUBTER and not walking) or (i == 5 and _doing in ["light", "knock"])
		var pose := "found" if pointing and not walking and asleep <= 0.5 else "walk"
		var over: bool = i == 5 and _doing == "light" and not found and absf(_was[i].x - to.x) < 2.0
		if i == 4 and float(a.rider) > 0.95: # He goes where the horse goes.
			at = (f.get_parent() as Node3D).to_local(horse.to_global(Vector3(to.x, to.y + G, to.z)))
		if i != 5:
			f.watch_for = me() if found and result.kind != "tips" else SoldierFigure.NOWHERE
		if i == 4:
			f.seated = smoothstep(0.8, 1.0, float(a.rider))
		f.act(dt, at, pose, gaze, over, speed)
		# Those who pull lean into it, and those who sleep lie down.
		var down := clampf((asleep - 0.52 - i * 0.06) * 9.0, 0.0, 1.0) if asleep > 0.0 else 0.0
		down = down * down * (3.0 - 2.0 * down)
		f.rotation.x = 0.3 if i < 3 and pulled and _doing == "pull" else 0.0
		if down > 0.0:
			if i in [3, 5]: # On his back, half upright: the one who doubts, and the one with the lantern.
				f.rotation.x = -PI / 2 * down * 0.72
			else: # On his side, an arm under him.
				f.rotation.z = PI / 2 * down * 0.97
			f.position.y += (0.42 if i in [3, 5] else 0.5) * down
	soldier.power = lerpf(9.0, 2.6, smoothstep(0.4, 1.0, asleep))
	soldier.shine(1.0)


func _between(m: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var up := to - from
	var y := up.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	m.transform = Transform3D(Basis(x, up, x.cross(y)), from)


func _move_props(a: Dictionary, b: Dictionary, part: float, way: float) -> void:
	var chest := horse.to_global(Vector3(12.9, -3.7, -1.3))
	var pulling: bool = _doing in ["pull", "ride"] or (a.check >= 0 and a.way < result.frames[-1].way)
	for i in 3: # One rope each, over the shoulder.
		_ropes[i].visible = pulling and a.asleep == 0.0
		if _ropes[i].visible:
			_between(_ropes[i], chest, crew[i].to_global(Vector3(0.05, 0.92, 0.16)))
	var kind := _kind(a)
	var sawing: bool = _doing == "saw" and a.pose != "found" and float(a.saw) > 0.0
	_saw.visible = sawing
	_ladder.visible = kind == "gate" and _doing in ["saw", "look"]
	if sawing:
		var pull := sin((float(a.saw) + (float(b.saw) - float(a.saw)) * part) * 34.0) * 0.8
		if kind == "gate":
			_saw.transform = Transform3D(Basis.IDENTITY, Vector3(10.6 + pull, 4.12, 0.3 - 1.4 * float(a.saw)))
		else:
			_saw.transform = Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(4.0, 0.9 + pull, 0.3 - 1.4 * float(a.saw)))
	# His spear: over his shoulder, then in the horse.
	var who := crew[DOUBTER]
	var flown: Dictionary = a.spear
	_spear.visible = who.visible
	if flown.is_empty():
		var hand := who.to_global(Vector3(0.24, 0.82, 0.22))
		var steep := 0.35 if _doing == "aim" else 1.25
		if a.asleep > 0.5:
			steep = 0.06
		var turn := Basis(Vector3.BACK, steep)
		_spear.transform = Transform3D(turn, hand + turn * Vector3(3.6, 0, 0))
	else:
		var from: Vector3i = flown.from
		var depth := float(flown.depth)
		if b.spear is Dictionary and not (b.spear as Dictionary).is_empty():
			depth = lerpf(depth, b.spear.depth, part)
		var tip := MeshKit.at(from) + Vector3(-0.5 + depth, 0, -0.38)
		var hum := 0.0 if bool(Settings.get_value("calm")) or not flown.stuck else sin(Time.get_ticks_msec() * 0.06) * 0.012 * exp(-_since_stuck(a))
		_spear.transform = horse.transform * Transform3D(Basis(Vector3.BACK, hum), tip)


## How long the spear has been in the wood, in frames.
func _since_stuck(_a: Dictionary) -> float:
	var n := 0
	while n < 12 and _shown - n > 0 and not result.frames[_shown - n].spear.is_empty() and result.frames[_shown - n].spear.stuck:
		n += 1
	return n * 0.22


## Light comes up between the floorboards.
func _shine_through(lit: PackedInt32Array) -> void:
	if lit.is_empty() or _doing != "light":
		_shafts.mesh = null
		return
	var kit := MeshKit.new()
	for i in lit:
		var p := (state as HorseState).pos(i)
		var low := Vector3(p.x, 6 - p.y, -0.7)
		for k in 3:
			var x := p.x + 0.2 + k * 0.31
			var wide := 0.05 + 0.03 * MeshKit.rnd(p.x, k)
			var c := Color(1.0, 0.56, 0.2, 0.2 * (0.7 + 0.5 * MeshKit.rnd(p.x, k, 3)) * (1.0 - 0.09 * (HorsePlace.FLOOR - p.y)))
			kit.quad(Vector3(x - wide, low.y, low.z), Vector3(x + wide, low.y, low.z), Vector3(x + wide, low.y + 1.0, low.z), Vector3(x - wide, low.y + 1.0, low.z), Vector3.BACK, c)
	_shafts.mesh = kit.mesh()


# --- Sound -------------------------------------------------------------------------------------------------------

## What is heard when the film gets to frame n. The wheels are a loop, see play().
func _heard(was: Dictionary, f: Dictionary, n: int) -> void:
	if f.pose == "found" and was.pose != "found":
		audio.cue("soldier_startle")
		match result.kind:
			"noise", "stuck":
				audio.play("knock")
				_dust.burst(result.at, Works.WOOD)
			"knock":
				audio.cue("horse_knock_full" if _dull(f, result.at) else "horse_knock_hollow", 2.0)
				_dust.burst(result.at, Works.WOOD)
			"tips":
				audio.cue("horse_creak", 4.0)
				audio.cue("horse_rattle", 4.0)
				audio.play("give")
			"spear":
				audio.cue("horse_spear")
			"spill":
				audio.play("sag")
				_dust.burst(result.at, HayStack.HAY)
		return
	match String(f.pose):
		"pull", "ride":
			if f.way <= was.way:
				return
			if n % 23 == 0 or f.check != was.check:
				audio.cue("horse_rope", -2.0)
			if n % 17 == 5:
				audio.cue("horse_creak", -5.0)
			if n % 29 == 11:
				audio.cue("horse_rattle", -3.0)
			if n % 5 == 0:
				audio.play("step", -9.0, true)
			for r in road.ruts(): # into it with the front wheels, and then with the others
				for x: float in [HorseBody.FRONT, HorseBody.REAR]:
					if was.way + x < r and f.way + x >= r:
						audio.cue("horse_creak", 2.0)
						audio.play("give", -8.0)
			if f.ids != was.ids or f.seat != was.seat:
				_slid(was, f)
			if f.pose == "ride" and f.rider == 1.0 and was.rider < 1.0:
				audio.cue("horse_creak", 3.0)
				audio.cue("soldier_laugh")
			if was.way < road.gate_at() and f.way >= road.gate_at():
				audio.cue("horse_gate")
		"saw":
			if was.pose != "saw" or (n % 28 == 0 and f.saw < 0.7):
				audio.cue("horse_saw")
		"look":
			if was.pose == "saw": # and down it comes
				audio.cue("horse_creak", 3.0)
				audio.play("boards", 4.0)
				audio.cue("horse_rattle", 5.0)
		"knock":
			if f.knock >= 0 and was.knock != f.knock:
				audio.cue("horse_knock_full" if _dull(f, Vector3i(f.knock, _row_knocked(f), 0)) else "horse_knock_hollow")
		"aim":
			if was.pose != "aim":
				audio.cue("soldier_grumble")
		"throw":
			if was.pose != "throw":
				audio.play("whoosh_soft")
			elif f.spear.stuck and not was.spear.stuck:
				audio.cue("horse_spear")
		"sleep":
			if was.pose != "sleep":
				audio.cue("horse_cheer_far")
			if n % 11 == 0 and f.asleep > 0.2 and f.asleep < 0.45:
				audio.cue("soldier_laugh", -4.0)
			if was.asleep < 0.6 and f.asleep >= 0.6:
				audio.cue("soldier_yawn")
			if f.asleep >= 0.8 and n % 27 == 0:
				audio.cue("horse_snore")
			if was.escape < 0.3 and f.escape >= 0.3:
				audio.cue("horse_hatch")
			if was.escape < 0.43 and f.escape >= 0.43:
				audio.cue("horse_rope")


## Is there something behind this place in the hull, or somebody?
func _dull(f: Dictionary, p: Vector3i) -> bool:
	return (f.grid as PackedByteArray)[(state as HorseState).idx(p)] != HorseState.Tile.OPEN or (f.seat as Array).has(p)


func _row_knocked(f: Dictionary) -> int:
	return place.night_info(state.night, state.visit).checks[f.check].row


## Straw whispers, stones do not.
func _slid(was: Dictionary, f: Dictionary) -> void:
	var stone := false
	for i in f.ids.size():
		if f.ids[i] != was.ids[i] and f.grid[i] == HorseState.Tile.STONE:
			stone = true
	audio.play("stone" if stone else "hay", -9.0)
	audio.cue("horse_rattle", 2.0 if stone else -4.0)


func _process(dt: float) -> void:
	if rig:
		_air.reach(rig.distance)
	var to := 1.0 if result else 0.0
	if absf(_dim - to) > 0.001:
		_dim = lerpf(_dim, to, 1.0 - exp(-dt * 1.8))
		_set_dim(_dim)


# --- The camera --------------------------------------------------------------------------------------------------

func guide(head: float, fast: bool) -> void:
	var a := result.frames[mini(int(head), result.frames.size() - 1)]
	rig.pace = 0.9 if not fast else 2.0
	var mine := me()
	match _doing:
		"pull", "ride":
			var next := result.frames[mini(int(head) + 6, result.frames.size() - 1)]
			if a.ids != next.ids or a.seat != next.seat or a.pose == "found": # In with the things that slide.
				rig.frame(Vector3(0.0, -3.0, -0.5), Vector3(12.6, 5.0, -0.5), 0.6, 0.12, 0.06)
			else:
				rig.frame(Vector3(-2.0, -5.0, -1), Vector3(23.5, 8.0, -1), 0.6, 0.3, 0.1)
		"saw", "look":
			if _kind(a) == "tail":
				rig.frame(Vector3(-4.0, -5.0, -0.5), Vector3(11.0, 6.0, -0.5), 0.5, 0.05, 0.12)
			else:
				rig.frame(Vector3(minf(3.0, 18.0 - (19.5 - mine.x) / 0.73), -1.0, -0.5), Vector3(18.0, 8.6, -0.5), 0.6, 0.28, 0.1)
		"light", "knock":
			rig.frame(Vector3(minf(mine.x - 2.0, 1.0), -4.8, -0.5), Vector3(maxf(mine.x + 2.0, 12.0), 4.2, -0.5), 0.6, 0.14, 0.04)
		"aim", "throw":
			rig.frame(Vector3(-6.5, -4.6, -0.5), Vector3(12.0, 4.4, -0.5), 0.5, -0.12, 0.08)
		"sleep":
			if a.escape == 0.0:
				rig.frame(Vector3(-4.0, -5.0, -2), Vector3(25.0, 8.0, -2), 0.8, 0.22, 0.17)
			elif a.escape < 0.66:
				rig.frame(Vector3(0.5, -5.0, -0.5), Vector3(13.0, 4.0, -0.5), 0.6, 0.2, 0.05)
			else:
				rig.frame(Vector3(0.0, -5.0, -2), Vector3(24.0, 7.6, -2), 0.6, 0.3, 0.14)
		_:
			rig.frame(Vector3(-3.0, -5.0, -1), Vector3(24.0, 8.4, -1), 0.8, 0.28, 0.12)
	var kind := _kind(a) # at the tail end there is always something to see
	_beside_list(Vector3(-1.2 if kind == "tail" else -5.4, 0, -0.5) if kind in ["tail", "spear"] and a.pose != "found" else mine - Vector3(1.4, 0, 0))


## The list lies over the left of the picture. Steps aside until this point is next to it.
func _beside_list(at: Vector3) -> void:
	rig.aside(clampf(covered + 14.0 - rig.lands_at(at).x, 0.0, covered))


## Marks move with the horse, so what points at a tile stays on it.
func show_giveaway() -> void:
	marks.show_giveaway(result)
	if result.kind in ["seen", "spear", "sawn"] or (result.kind == "noise" and result.title.begins_with("You")):
		marks.ring_at(horse.to_local(me()))


func frame_result() -> void:
	if not result.found:
		rig.pace = 0.7
		rig.frame(Vector3(0.0, -5.0, -2), Vector3(25.0, 8.2, -2), 0.8, 0.32, 0.16)
		return
	rig.pace = 2.2
	if result.kind == "tips":
		rig.frame(Vector3(-3.0, -5.0, -0.5), Vector3(16.0, 8.4, -0.5), 0.6, 0.2, 0.1)
		_beside_list(Vector3(-1.5, 0, -0.5))
		return
	var mine := me()
	var low := mine - Vector3(1.6, 1.6, 0)
	var high := mine + Vector3(1.6, 1.6, 0)
	for p in result.path + ([result.at] as Array[Vector3i]):
		var at := horse.to_global(MeshKit.at(p))
		low = low.min(at)
		high = high.max(at)
	low.z = -0.5
	high.z = -0.5
	rig.frame(low, high, 1.9, 0.18, 0.1)
	_beside_list(Vector3(low.x - 1.0, low.y, -0.5))
