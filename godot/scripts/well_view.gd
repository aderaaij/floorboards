class_name WellView
extends PlaceView
## The well: the block of earth, the road that is the clock, and how the soldier gets from the grass to the bottom of the shaft.

const FPS_POT := 4 ## Frames between lighting the pot and seeing it burn.
const SOUND: Dictionary[int, String] = {Place.Job.DIG: "dig", Place.Job.BOARDS: "boards", Place.Job.CLAY: "clay", Place.Job.PIPE: "pipe",
	Place.Job.REMOVE: "remove", Place.Job.MOVE: "move", Place.Job.SCATTER: "scatter"}

var world: Diorama
var scenery: Scenery
var _opens := 0 ## The frame that the picture opens with.
var _cut := false
var _rope := 3.4 ## How far down the rope hangs.
var _pot_from := -1
var _was := -1
var _look := 0.4
var _front := 2 ## The layer the block is cut at now.
var _standing := -1 ## How many bushes are shown.
var _stumps: Array[MeshInstance3D] = []
var _pointers: Node3D
var _signs: MouthSigns
var _preview: WellPreview
var _pointed := {}
var _shown_layer := 0


func _init() -> void:
	ending_title = "He stops coming"
	fresh_words = "Start with a clay room"
	ending_text = "Five nights, one hole in the ground, and he never found you. In the morning there is only an old well and some trodden grass."
	start_words = "Start digging"
	first_words = "The block has five layers. Q and E step through them."
	air_hint = "How long the space you are in would last if he stayed. More open room holds more air, and so does a way to the surface."


func _ready() -> void:
	world = Diorama.new()
	add_child(world)
	scenery = world.scenery
	hider = world.hider
	soldier = world.soldier
	marks = world.marks
	hider.bold(1.14, 1.16)
	soldier.bold(1.16)
	_pointers = Node3D.new()
	add_child(_pointers)
	_signs = MouthSigns.new()
	add_child(_signs)
	_preview = WellPreview.new()
	add_child(_preview)


func open(place_: Place, rig_: CameraRig, audio_: GameAudio) -> void:
	super(place_, rig_, audio_)
	rig.settle(Vector3(20.3, -5.35, 0), Vector2(17.6, 11.75), 0.3, 0.16, Rect2(0, -15, 40, 17), 14.0, 0.8)
	audio.night("yard")
	has_dawn = true
	scenery.life.startled.connect(func(who: String) -> void: audio.cue(who))
	scenery.buried.found.connect(func(key: String) -> void: audio.cue("coin" if key in ["coin", "spoon", "key", "horseshoe"] else "cloth"))


func begin_night(s: GameState) -> void:
	super(s)
	scenery.set_night(s.minutes_total)
	scenery.set_people(2 if s.night >= 5 and s.visit == 0 else 1)
	_night_again()


func set_clock(way: float, ghost: float, on_road: bool) -> void:
	scenery.set_clock(way, ghost, on_road)


func show_state(s: GameState, layer: int, open_view: bool, building: bool) -> void:
	var other := s != state
	super(s, layer, open_view, building)
	_front = s.well.y if open_view else layer
	_shown_layer = layer
	scenery.bush_layer = layer if building and not open_view else -1
	world.show_state(s, layer, open_view, building)
	_signs.show_state(s, layer, building and not open_view)
	_preview.set_layer(layer)
	if other and not _pointed.is_empty(): # undone, with the mouse still on the list
		var check := _pointed
		_pointed = {}
		show_check(check)
	if not result:
		_show_bushes(s.bushes)


## What still stands in the yard, and what is left of the rest.
func _show_bushes(standing: Array[Vector2i]) -> void:
	if standing.size() != _standing:
		_standing = standing.size()
		scenery.set_bushes(standing)
		for m in _stumps:
			m.queue_free()
		_stumps.clear()
		for n in Yard.BUSHES.size():
			if not standing.has(Yard.BUSHES[n]):
				_stumps.append(_stump(Yard.BUSHES[n], n))
	scenery.set_cut(-_front)
	for m in _stumps: # as the bushes: what stood before the cut is only hinted at
		var gone := m.position.z > -_front
		(m.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.6, 0.6, 0.6) if gone else Color.WHITE)
		m.transparency = 0.5 if gone else 0.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if gone else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Stubs cut off at a slant, pale where the blade went through, and the leaves that fell.
func _stump(at: Vector2i, n: int) -> MeshInstance3D:
	var kit := MeshKit.new()
	for i in 7:
		var turn := i * 2.4 + n
		var far := 0.0 if i == 0 else 0.1 + 0.16 * MeshKit.rnd(n, i, 1)
		var foot := Vector3(cos(turn) * far, 0, sin(turn) * far)
		var top := foot * 1.5 + Vector3(0, 0.12 + 0.12 * MeshKit.rnd(n, i, 2), 0)
		kit.bar(foot, top, 0.035, 0.028, 5, Color("5a4a3c"))
		kit.bar(top, top + (top - foot).normalized() * 0.02, 0.03, 0.026, 5, Color("d9c39a"))
	for i in 16:
		var turn := MeshKit.rnd(n, i, 5) * TAU
		var far := 0.3 + 0.55 * MeshKit.rnd(n, i, 6)
		kit.ball(Transform3D(Basis(Vector3.UP, turn), Vector3(cos(turn) * far, 0.03, sin(turn) * far * 0.8)), Vector3(0.1, 0.03, 0.06), 3, 5,
			Color("48695f") * (0.6 + 0.5 * MeshKit.rnd(n, i, 7)), 0.3, n * 20 + i)
	var m := scenery._add(kit.mesh(), Color.WHITE, 0)
	m.position = Vector3(at.x + 0.5, 0, -at.y - 0.5)
	return m


func can_point(p: Vector3i) -> bool:
	return p.y >= Sim.SURFACE


func job_name(job: int, at: Vector3i, name_: String) -> String:
	var stone := state.tile(at) == Sim.Tile.STONE
	match job:
		Place.Job.MOVE:
			return "Move here"
		Place.Job.DIG:
			return "Dig stone" if stone else "Dig"
		Place.Job.PIPE:
			return "Pipe through stone" if stone else "Pipe"
		Place.Job.REMOVE:
			return "Pull out pipe" if state.tile(at) == Sim.Tile.PIPE else name_
	return name_


func price_words(price: String) -> String:
	return super(price.replace(", stone ", " or "))


func job_hint(job: int) -> String:
	match job:
		Place.Job.SCATTER:
			return "Spread the heap over the yard. It holds %d now." % state.spoil
		Place.Job.REMOVE:
			return "Boards, clay, or the end of a pipe" if state.night >= Sim.PULL_NIGHT else ""
		Place.Job.DIG, Place.Job.PIPE:
			var stone := state.grid.find(Sim.Tile.STONE)
			return "%d min in dirt, %d in stone" % [place.check(state, job, Vector3i.ZERO).cost, place.check(state, job, Senses.pos_of(maxi(stone, 0))).cost]
	return ""


func air_words(s: GameState, info: Dictionary) -> String:
	if not info.has("stay"):
		return super(s, info)
	var longer := maxi(0, s.spoil - Sim.NORMAL_HEAP)
	return "minutes of air\nand he stays %d" % (info.stay + longer)


## The light, the smoke and the pipes of one check, on the hideout as he will find it, also for a patrol that comes later. The
## bushes, when they are to be cut, or when no pipe comes up between them.
func show_check(check: Dictionary) -> void:
	if check == _pointed:
		return
	_pointed = check
	var s := state
	while s and not check.is_empty() and not (place.night_info(s.night, s.visit).checks as Array).has(check):
		s = Sim.yard_after(s)
	_preview.show_check(s if s else state, check if s else {}, _shown_layer)
	for c in _pointers.get_children():
		_pointers.remove_child(c)
		c.queue_free()
	var spots: Array[Vector2i] = []
	match str(check.get("kind", "")):
		"cut":
			spots = state.bushes
		"yard":
			if WellPlace.mouths(state).is_empty():
				spots = Yard.BUSHES
	for p in spots:
		var m := MeshInstance3D.new()
		m.mesh = Marks._frame_mesh(0.62, 0.035)
		m.material_override = marks._mark(Marks.WARM, 6)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(p.x + 0.5, 0.5, -p.y - 0.5)
		_pointers.add_child(m)


func worked(job: int, at: Vector3i, before: GameState, _after: GameState) -> void:
	var was := before.tile(at)
	if job != Place.Job.SCATTER and job != Place.Job.MOVE:
		var colour := Color("77707b")
		if was == Sim.Tile.STONE:
			colour = Color("93a5b0")
		elif job == Place.Job.CLAY or was == Sim.Tile.CLAY:
			colour = Works.CLAY_LIGHT
		elif job == Place.Job.BOARDS or was == Sim.Tile.BOARDS:
			colour = Works.WOOD
		world.dust.burst(at, colour)
		scenery.life.noise()
	_hands_on(job, at)
	audio.play("stone" if job == Place.Job.DIG and was == Sim.Tile.STONE else SOUND[job])


## The face says it too, while a check that finds them is pointed at.
func idle(dt: float) -> void:
	dreads = mood_of(str(_pointed.kind)) if _preview.found else ""
	super(dt)


# --- The morning -------------------------------------------------------------------------------------------------

var _morning: WellMorning
var _light := 0.0


func _night_again() -> void:
	if _morning:
		_morning.queue_free()
		_morning = null
	hider.visible = true
	_light = 0.0
	world.set_weather(Weather.of_night(state.night))


func first_light(k: float) -> void:
	if absf(k - _light) > 0.01:
		_light = k
		var night := Weather.of_night(state.night)
		world.set_weather(Weather.mix(night, Weather.grey(night), k))


func begin_dawn(at_end: bool) -> void:
	if _morning == null:
		_morning = WellMorning.new()
		add_child(_morning)
		_morning.begin(self, 1.0)
	if at_end:
		_morning.finish()


func dawn(dt: float) -> bool:
	return _morning.go(dt) if _morning else true


# --- The search --------------------------------------------------------------------------------------------------

func start_search(r: SearchResult) -> void:
	super(r)
	show_check({})
	_night_again() # it was growing light, before they asked to see it once more
	world.start_search()
	_show_bushes(state.bushes)
	_was = -1
	_pot_from = -1
	for i in r.frames.size():
		if r.frames[i].pose == "smoke":
			_pot_from = i + FPS_POT
			break
	# the picture opens when he is on his way already, or he would have to run
	_opens = 0
	while _opens < 14 and r.frames[_opens + 1].pose != "look" and absf(r.frames[_opens + 1].soldier.x - r.frames[_opens].soldier.x) > 0.4:
		_opens += 1
	_cut = true
	soldier.place(_spot(r.frames[_opens]))
	rig.standard(state.well.y)


func end_search() -> void:
	super()
	world.end_search()
	if _rope != 3.4:
		_rope = 3.4
		scenery.set_rope(_rope)


## Where his feet are. He stands beside a hole he looks into, not over it.
func _spot(f: Dictionary) -> Vector3:
	var p: Vector3 = f.soldier
	if f.roams:
		# behind the well and the heap, and just short of what he is at
		var round_ := smoothstep(17.4, 18.8, p.x) * (1.0 - smoothstep(24.0, 25.6, p.x))
		return Vector3(p.x - 0.3, 0.0, -lerpf(maxf(p.z, 2.4), 4.9, round_) - 0.5)
	if p.y <= Sim.SURFACE - 0.99:
		var goal := float(result.at.x) - 0.75 if result.kind == "pipe" else state.well.x - 0.98
		return Vector3(minf(p.x, goal) + 0.5, 0.0, -p.z - 0.5)
	return Vector3(p.x + 0.5, Sim.SURFACE - 1.0 - p.y, -p.z - 0.42)


func play(dt: float, playhead: float, phase: String, fast: bool) -> float:
	var frames := result.frames
	var i := int(playhead)
	var part := playhead - i
	var a := frames[i]
	var b := frames[mini(i + 1, frames.size() - 1)]
	if _was < _pot_from and i >= _pot_from and phase == "search":
		audio.play("pot", 0.0, true)
	_was = i
	if (a.bushes as Array).size() != _standing:
		var bush: Vector2i = state.bushes[(a.bushes as Array).size()] if (a.bushes as Array).size() < _standing else Vector2i(-1, 0)
		_show_bushes(a.bushes)
		if bush.x >= 0:
			audio.play("scatter")
			world.dust.burst(Vector3i(bush.x, Sim.SURFACE - 1, bush.y), Color("48695f"))
	var at := _spot(a if i >= _opens else frames[_opens])
	var next := _spot(b if i >= _opens else frames[_opens])
	if at.y == next.y:
		at = at.lerp(next, part)
	var above: bool = (a.soldier as Vector3).y <= Sim.SURFACE - 0.99
	var over: bool = above and not a.pose in ["walk", "cut"]
	var me := MeshKit.at(state.player)
	var gaze := Vector3(a.facing, 0, 0)
	if not above:
		gaze = Vector3(a.facing * 0.85, 0, 0.55)
		if a.pose == "found" and result.kind == "seen":
			gaze = (me - at) * Vector3(1, 0, 1)
			gaze = gaze.normalized() * 0.7 + Vector3(0, 0, 0.9) if gaze.length() > 0.3 else Vector3(0.6, 0, 0.8)
	soldier.set_pot(_pot_from >= 0 and i >= _pot_from, Vector3(state.well.x + 0.5, _pot_floor(), -state.well.y - 0.2))
	_direct(a, i, phase)
	var pose: String = a.pose
	if pose == "found" and at.y < -0.5 and at.y > _pot_floor() + 0.35: # he has no floor there, so he stays on the rope
		pose = "climb"
	if not above and state.depth > 1:
		_let_down(dt, maxf(3.4, -_pot_floor() - 0.15))
	soldier.act(dt, at, pose, gaze, over, 1.0 if not fast else 2.5)
	world.show_frame(a, b, i, part)

	var near := maxf(0.0, 1.0 - (a.soldier as Vector3).distance_to(Vector3(state.player)) / 16.0)
	var me_lit := 1.0 if (a.lit as PackedInt32Array).has(state.idx(state.player)) else 0.0
	var gone: bool = result.found and a.pose == "found"
	if phase == "survived":
		near = 0.0
	var only := result.at.z if gone and result.kind == "pipe" else -1 # the bush behind it was in another layer
	if scenery.bush_layer != only:
		scenery.bush_layer = only
		scenery.set_cut(-_front)
	scenery.calm = phase == "survived"
	var breath := 1.0 - float(a.air) if a.air >= 0.0 else 0.0
	_look = clampf((at.x - me.x) * 0.22, -1.1, 1.1) if absf(at.x - me.x) > 0.4 else 0.3
	hider.act(dt, near, breath * breath, _look, mood_of(result.kind) if gone else "", me_lit, 0.3)
	return near


func _let_down(dt: float, to: float) -> void:
	if is_equal_approx(_rope, to):
		return
	_rope = move_toward(_rope, to, dt * 9.0)
	scenery.set_rope(_rope)


## Smoke that came in through an open mouth leaves nothing there to look at, so then the ring goes to the one who coughs.
func show_giveaway() -> void:
	super()
	if result.kind == "smoke" and state.tile(result.at) == Sim.Tile.OPEN:
		marks.ring_at(me())


## At a walk. The rules bring him in, and away again, faster than anybody goes on foot.
func tempo(playhead: float) -> float:
	var i := mini(int(playhead), result.frames.size() - 1)
	if i < _opens:
		return 8.0
	var a := result.frames[i]
	var p: Vector3 = a.soldier
	if not a.pose in ["walk", "yard"] or p.x < 8.0 and i > 60: # out of the picture
		return 1.0
	var step := p.distance_to(result.frames[mini(i + 1, result.frames.size() - 1)].soldier)
	return clampf(0.35 / maxf(0.01, step), 0.7, 1.0)


func _pot_floor() -> float:
	return Sim.SURFACE - 1.0 - Senses.shaft_bottom(state.grid, state.well)


## The camera closes in on the well and the player while he works his way down.
func guide(head: float, fast: bool) -> void:
	var a := result.frames[mini(int(head), result.frames.size() - 1)]
	var me := MeshKit.at(state.player)
	var well := Vector3(state.well.x + 0.5, 0, -state.well.y)
	var aside := 0.0 if state.player.z == state.well.y else 0.1 if me.x < well.x else -0.1
	var him := _spot(a if head >= _opens else result.frames[_opens])
	var low := Vector3(minf(me.x, well.x) - 0.6, minf(me.y, -4.6), well.z)
	var high := Vector3(maxf(me.x, well.x) + 0.6, 2.6, well.z)
	var down: bool = (a.soldier as Vector3).y > Sim.SURFACE - 0.9
	if a.roams: # the whole yard, and the player under it
		rig.pace = 1.6 if not fast else 3.0
		rig.frame(Vector3(minf(me.x, him.x) - 1.5, minf(me.y, -4.6), well.z), Vector3(maxf(me.x, him.x) + 1.5, 2.6, well.z), 0.9, 0.0, 0.1)
		_open_on()
		return
	var low_down := 0.15
	if down: # the picture narrows to the two of them as he comes down
		high.y = minf(0.6, _spot(a).y + 2.4)
	elif a.pose == "look": # from below, with the lantern over the rim
		low_down = 0.07
		if _pot_from >= 0 and head > _pot_from: # he waits, and so do you
			high.y = lerpf(2.6, -1.0, smoothstep(_pot_from + 30.0, _pot_from + 85.0, head))
	if result.kind == "pipe":
		high.x = maxf(high.x, result.at.x + 1.0)
		low.x = minf(low.x, result.at.x - 1.5)
	if a.pose == "walk": # with him, until he is there or out of the picture
		low.x = minf(low.x, maxf(him.x, 12.5) - 1.0 if head > 60.0 else him.x - 1.0)
		rig.pace = 1.5 if not fast else 3.0
		rig.frame(low, high, 1.2, aside, 0.09)
		_open_on()
		return
	var margin := 1.3
	if Touch.on: # there the list and the words lie over the picture: he stands beside the one, and you above the other
		low += Vector3(-7.0, -2.0, 0)
	margin *= 1.0 - 0.3 * clampf(head / result.frames.size(), 0.0, 1.0)
	rig.pace = 0.65 if not fast else 1.6
	rig.frame(low, high, margin, aside, low_down)


## A cut, from the lantern on the road to the man who carries it.
func _open_on() -> void:
	if _cut:
		_cut = false
		rig.snap()


func frame_result() -> void:
	var me := MeshKit.at(state.player)
	var low := me
	var high := me
	if result.found:
		for p in result.path + ([result.at] as Array[Vector3i]):
			low = low.min(MeshKit.at(p))
			high = high.max(MeshKit.at(p))
		rig.pace = 2.2
	else:
		low = low.min(Vector3(20, -4, -2))
		high = high.max(Vector3(21, 1.5, -2))
		if state.bushes.size() > (result.frames[-1].bushes as Array).size(): # what they did to the yard
			low.x = minf(low.x, 14.5)
			high.x = 35.5
		rig.pace = 0.8
	low.z = -state.well.y
	high.z = low.z
	var layers := {}
	for p in result.path:
		layers[p.z] = true
	var aside := state.player.x - state.well.x
	var behind := state.player.z > state.well.y and absi(aside) <= 1 # the shaft would hide the player
	rig.frame(low, high, 2.6, [-0.26, 0.5, 0.26][aside + 1] if behind else (0.16 if me.x < 20.5 else -0.16) if layers.size() > 1 else rig.to_yaw, 0.2 if layers.size() > 1 else 0.15)


## On the nights with one patrol the rules of the well only tell for the smoke.
func failed_check(checks: Array) -> int:
	if result.failed_check >= 0:
		return result.failed_check
	for i in checks.size():
		if result.kind == "smoke" and checks[i].kind == "smoke":
			return i
	return -1
