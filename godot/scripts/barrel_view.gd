class_name BarrelView
extends PlaceView
## The barrel: how the cellar, the wine and the works are kept up to date, and how the soldier goes about his checks.

const SIZE := 1.65 ## The soldier, against the one in the well.
const ME := 2.25 ## The player. They need a room two tiles wide and two high.
const HATCH_Z := -1.45 ## Where rod and lantern come down.
const STAND_Z := -3.05 ## Where he stands behind the hatch.
const LID_Y := BarrelBody.TOP + BarrelBody.LID
const AT_TAP := Vector3(12.7, Cellar.GROUND, 0.5)
const WARM := Color("ffd28a")

var cellar: Cellar
var body: BarrelBody
var wine: Wine
var tap: BarrelTap
var friends: Comrades

var _walls: MeshInstance3D
var _hoses: MeshInstance3D
var _dust: Dust
var _rod: Node3D
var _threat: MeshInstance3D
var _threat_mat: ShaderMaterial
var _moon: DirectionalLight3D
var _env: Environment
var _dim := 0.0
var _lit_a: ImageTexture3D
var _lit_b: ImageTexture3D
var _lit_on: Array[ShaderMaterial] = []
var _shown := -1
var _wine_shown := PackedFloat32Array()
var _ends := []
var _drawn: BarrelState
var _doing := "walk" ## What he was at, which he keeps doing when he finds something.
var _gaze := Vector3.LEFT
var _was_at := Vector3.ZERO
var _tip := 100.0
var _knocked := false
var _look := 0.4
var _asked := [] ## The hovered job and tile that the dashes were drawn for.


func _init() -> void:
	ending_title = "Good vintage"
	ending_text = "Four nights in a barrel, and all they ever found was wine. In the morning the innkeeper wonders who has been at his hoses."
	start_words = "Climb in"
	first_words = "You and the wine share one barrel. Point at what he will do to see how far it reaches."
	air_hint = "How long the room you are in would last. It has to outlast his visit. A hose from one dry space to another lets the air through."
	fresh_words = "Start this night with a fresh barrel"
	vented_words = "Air gets in\nby the hatch"


func _ready() -> void:
	_light()
	cellar = Cellar.new()
	add_child(cellar)
	body = BarrelBody.new()
	add_child(body)
	wine = Wine.new()
	add_child(wine)
	tap = BarrelTap.new()
	add_child(tap)
	var wood := BarrelBody.material()
	_walls = _mesh(wood)
	var rubber := _matte(1)
	_hoses = _mesh(rubber)
	hider = HiderFigure.new()
	add_child(hider)
	hider.grow(ME)
	soldier = SoldierFigure.new()
	add_child(soldier)
	soldier.scale = Vector3.ONE * SIZE
	soldier.light.omni_range = 13.0
	soldier.power = 9.0
	soldier.over_reach = Vector3(0.1, -0.62, (HATCH_Z - STAND_Z) / SIZE)
	soldier.visible = false
	soldier.shine(0.0)
	friends = Comrades.new()
	add_child(friends)
	marks = Marks.new()
	add_child(marks)
	_dust = Dust.new()
	add_child(_dust)
	_make_rod()
	_threat = MeshInstance3D.new()
	_threat_mat = ShaderMaterial.new()
	_threat_mat.shader = preload("res://shaders/mark.gdshader")
	_threat_mat.set_shader_parameter("colour", WARM)
	_threat_mat.render_priority = 4
	_threat.material_override = _threat_mat
	_threat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_threat)
	_lit_on = [body.inner, wood, rubber, wine.material()]
	cellar.falls_on(body.outer)


func open(place_: Place, rig_: CameraRig, audio_: GameAudio) -> void:
	super(place_, rig_, audio_)
	rig.settle(Vector3(5.6, 1.6, 0), Vector2(16.8, 11.7), 0.3, 0.19, Rect2(-12, -6, 34, 16), 15.0, 0.62)
	audio.night("cellar")
	has_dawn = true
	var s := place.new_game() as BarrelState
	_lit_a = _volume(s)
	_lit_b = _volume(s)
	for m in _lit_on:
		m.set_shader_parameter("lit_a", _lit_a)
		m.set_shader_parameter("lit_b", _lit_b)
		m.set_shader_parameter("lit_size", Vector3(s.width, s.height, 1))


func _light() -> void:
	_env = Diorama.night_air()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("0d131c")
	_env.fog_enabled = true
	_env.fog_light_color = Color("1b2836")
	_env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color("c3d6f0")
	_moon.shadow_enabled = true
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_moon.directional_shadow_max_distance = 80.0
	_moon.shadow_blur = 0.6
	_moon.shadow_bias = 0.05
	_moon.shadow_normal_bias = 2.0
	add_child(_moon)
	_moon.look_at_from_position(Vector3(-8, 13, 12), Vector3.ZERO)
	_set_dim(0.0)


func _set_dim(d: float) -> void:
	_moon.light_energy = lerpf(0.92, 0.32, d) * (1.0 + 0.9 * _light_in)
	_moon.light_color = Color("c3d6f0").lerp(Color("ffe6dc"), _light_in)
	_env.ambient_light_energy = lerpf(0.4, 0.2, d) * (1.0 + 2.2 * _light_in)
	_env.background_color = Color("0d131c").lerp(Color("2c3340"), _light_in)
	if wine:
		wine.material().set_shader_parameter("room", lerpf(1.0, 0.82, d))
	for m in _lit_on:
		if m.shader == body.inner.shader:
			m.set_shader_parameter("room_light", Vector3(0.42, 0.55, 0.74) * lerpf(1.0, 0.42, d))


func _matte(mask: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/matte.gdshader")
	m.set_shader_parameter("mask_mode", mask)
	m.set_shader_parameter("sky_y", BarrelBody.TOP)
	return m


func _mesh(mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = mat
	add_child(m)
	return m


static func _volume(s: BarrelState) -> ImageTexture3D:
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_R8, s.width, s.height, 1, false, [Image.create_empty(s.width, s.height, false, Image.FORMAT_R8)])
	return t


func _upload(t: ImageTexture3D, lit: PackedInt32Array) -> void:
	var b := state as BarrelState
	var data := PackedByteArray()
	data.resize(b.grid.size())
	for i in lit:
		data[i] = 255
	t.update([Image.create_from_data(b.width, b.height, false, Image.FORMAT_R8, data)])


## A long iron-shod pole. It shows through the wine, or the tension would be over the moment it goes under.
func _make_rod() -> void:
	_rod = Node3D.new()
	add_child(_rod)
	var kit := MeshKit.new()
	kit.bar(Vector3(0, 0.5, 0), Vector3(0, 16.0, 0), 0.075, 0.075, 8, Color("a3886a"))
	kit.bar(Vector3(0, 0.0, 0), Vector3(0, 0.55, 0), 0.03, 0.1, 8, Color("b9c6cf"))
	for i in 15:
		kit.bar(Vector3(0, 1.0 + i, 0), Vector3(0, 1.07 + i, 0), 0.083, 0.083, 8, Color("5c4a3a"))
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	var mat := _matte(0)
	var through := ShaderMaterial.new()
	through.shader = preload("res://shaders/xray.gdshader")
	through.set_shader_parameter("colour", Color(0.98, 0.80, 0.70, 0.62))
	mat.next_pass = through
	m.material_override = mat
	_rod.add_child(m)
	_rod.visible = false


# --- Building ----------------------------------------------------------------------------------------------------

func begin_night(s: GameState) -> void:
	super(s)
	cellar.set_night(s.minutes_total)
	var amount := 0
	for c in place.night_info(s.night, s.visit).checks:
		if c.kind == "pour":
			amount = c.amount
	tap.bring(amount)
	cellar.company([1, 1, 3, 4][clampi(s.night, 1, 4) - 1] if s.visit == 0 else 2)
	cellar.spill(0.0)
	_night_again()
	_drawn = null


func set_clock(way: float, ghost: float, on_road: bool) -> void:
	cellar.set_clock(way, ghost, on_road)


func show_state(s: GameState, layer: int, open_view: bool, building: bool) -> void:
	super(s, layer, open_view, building)
	if result:
		return
	var b := s as BarrelState
	wine.show_wine(b, b.wine, _drawn == null)
	_draw_works(b)
	_drawn = b
	_asked = []


func _draw_works(b: BarrelState) -> void:
	if _drawn == null or _drawn.grid != b.grid:
		_walls.mesh = BarrelWorks.walls(b)
	var ends := _hose_ends(b)
	if _drawn == null or _drawn.hoses != b.hoses or _drawn.grid != b.grid or ends != _ends:
		_ends = ends
		_hoses.mesh = BarrelWorks.hoses(b)


static func _hose_ends(b: BarrelState) -> Array:
	var out := []
	for line in b.hose_lines():
		for i: int in [line[0], line[-1]]:
			out.append([BarrelWorks.end_of(b, i), snappedf(BarrelWorks.droop(b, i), 0.04)])
	return out


func seat_player(s: GameState, at_once: bool) -> void:
	hider.afloat = (s as BarrelState).at_hatch()
	hider.place_at(_seat(s as BarrelState), at_once)


## Up to the chest in wine at the hatch, or on the floor of the room.
static func _seat(b: BarrelState) -> Vector3:
	if b.at_hatch():
		return Vector3(b.player.x + 0.5, 5.75, -1.7)
	var x := b.player.x + 1.0
	for p in b.seat: # out of the way of a hose, or it hides the face
		if b.hoses[b.idx(p)]:
			x += 0.42 if p.x == b.player.x else -0.42
			break
	return Vector3(x, 6.03 - b.player.y, -1.1)


func me() -> Vector3:
	return _seat(state as BarrelState) + Vector3(0, 0.9, 0)


func hover(job: int, at: Variant, ok: bool) -> void:
	var ask := [job, at, ok]
	if ask == _asked:
		return
	var first := _asked.is_empty()
	_asked = ask
	if at == null or not ok:
		marks.hover(at, ok)
		if not first or at != null:
			wine.preview(null, PackedFloat32Array())
		return
	var b := state as BarrelState
	var next := place.apply(state, job, at) as BarrelState
	if job == Place.Job.MOVE and next and not next.at_hatch():
		marks.hover_block(next.player, 2, 2, ok)
	else:
		marks.hover(at, ok)
	if next and next.wine != b.wine:
		wine.preview(next, next.wine)
	else:
		wine.preview(null, PackedFloat32Array())


func job_name(job: int, at: Vector3i, name_: String) -> String:
	match job:
		Place.Job.MOVE:
			return "Move here"
		Place.Job.REMOVE:
			return "Remove hose" if (state as BarrelState).hoses[state.idx(at)] else "Remove wall"
	return name_


func job_hint(job: int) -> String:
	match job:
		Place.Job.WALL:
			return "Planks and pitch. They keep wine out and air in. The wine has to go somewhere"
		Place.Job.BAIL:
			return "A few buckets from the surface of one body of wine"
		Place.Job.HOSE:
			return "Joins what lies at its two ends, wine or air. It runs through walls"
		Place.Job.REMOVE:
			return "One wall, or a whole hose"
	return ""


func worked(job: int, at: Vector3i, before: GameState, after: GameState) -> void:
	var b := before as BarrelState
	var i := b.idx(at)
	_hands_on(job, at)
	match job:
		Place.Job.WALL:
			audio.play("wall")
			_dust.burst(at, Wine.ICON if b.wine[i] > 0.02 else Works.WOOD)
			wine.disturb(at.x + 0.5, 1.2)
		Place.Job.BAIL:
			audio.play("bail")
			wine.disturb(at.x + 0.5, 2.4)
		Place.Job.HOSE:
			audio.play("hose")
		Place.Job.REMOVE:
			audio.play("remove")
			_dust.burst(at, BarrelWorks.HOSE if b.hoses[i] else Works.WOOD)
			if (after as BarrelState).wine != b.wine:
				audio.play("rod", -5.0)
		Place.Job.MOVE:
			audio.play("move")


## Where the rod goes, how far down the wine may stand, or where it will stand once he has had his drink.
func show_check(check: Dictionary) -> void:
	_threat.mesh = null
	wine.preview(null, PackedFloat32Array())
	_asked = []
	var kit := MeshKit.new()
	match check.get("kind", ""):
		"poke":
			for x: int in check.columns:
				_threaten(kit, x, int(check.depth))
		"look":
			# the wine must stand above this line
			var y := 6.0 - int(check.level)
			for k in 18:
				kit.box(Transform3D(Basis.IDENTITY, Vector3(0.25 + k * 0.5, y, 0.31)), Vector3(0.3, 0.05, 0.01), Color(1, 1, 1, 0.9))
			for x: float in [0.9, 8.1]:
				kit.tri(Vector3(x - 0.14, y + 0.16, 0.31), Vector3(x + 0.14, y + 0.16, 0.31), Vector3(x, y + 0.38, 0.31), Vector3.BACK, Color(1, 1, 1, 0.9))
		"pour":
			var alone := check.duplicate()
			alone.minutes = 0
			var checks: Array[Dictionary] = [alone]
			wine.preview(state as BarrelState, BarrelSearch.new(state as BarrelState, checks).run().frames[-1].wine)
	if not kit.is_empty():
		_threat.mesh = kit.mesh()


## One column that the rod comes down in, open at the top and closed where it stops.
static func _threaten(kit: MeshKit, x: int, depth: int) -> void:
	var low := BarrelBody.TOP - depth
	var high := BarrelBody.TOP + 0.4
	kit.quad(Vector3(x + 0.06, low, 0.3), Vector3(x + 0.94, low, 0.3), Vector3(x + 0.94, high, 0.3), Vector3(x + 0.06, high, 0.3), Vector3.BACK, Color(1, 1, 1, 0.09))
	for side: float in [0.06, 0.94]:
		var y := high
		while y > low + 0.1:
			kit.box(Transform3D(Basis.IDENTITY, Vector3(x + side, y - 0.13, 0.31)), Vector3(0.03, 0.2, 0.01), Color(1, 1, 1, 0.6))
			y -= 0.4
	kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, low, 0.31)), Vector3(0.9, 0.06, 0.01), Color(1, 1, 1, 0.95))


# --- The morning -------------------------------------------------------------------------------------------------

var _morning: BarrelMorning
var _light_in := 0.0 ## How much of the day has come in.


func let_in(k: float) -> void:
	_light_in = k
	cellar.set_day(k)
	_set_dim(_dim)


func _night_again() -> void:
	if _morning:
		_morning.queue_free()
		_morning = null
	hider.visible = true
	let_in(0.0)


## When the end of the hose stands in plain view of the player, it was the dark that hid it and not the wine.
func near_words(r: SearchResult) -> String:
	if r.closest.contains("covered your hose"):
		for f in r.frames:
			if f.pose == "lean" and not (f.lit as PackedInt32Array).is_empty() and Film.hose_in_dark(state as BarrelState, f).y >= 0:
				return Film.HOSE_IN_DARK
	return r.closest


func first_light(k: float) -> void:
	if absf(k * 0.16 - _light_in) > 0.003:
		let_in(k * 0.16)


func begin_dawn(at_end: bool) -> void:
	if _morning == null:
		_morning = BarrelMorning.new()
		add_child(_morning)
		_morning.begin(self, ME)
	if at_end:
		_morning.finish()


func dawn(dt: float) -> bool:
	return _morning.go(dt) if _morning else true


# --- The search --------------------------------------------------------------------------------------------------

func start_search(r: SearchResult) -> void:
	var b := state as BarrelState
	super(r)
	_night_again()
	_shown = -1
	_wine_shown = b.wine
	wine.show_wine(b, b.wine, false)
	_drawn = null
	_draw_works(b)
	_drawn = b
	_knocked = false
	_tip = 100.0
	_doing = "walk"
	soldier.visible = true
	soldier.shine(1.0)
	_was_at = _spot(r.frames[0])
	soldier.place(_was_at)
	friends.come(soldier.who == Cast.SERGEANT) # the third night: He brought friends
	hover(0, null, false)
	rig.standard(0)


func end_search() -> void:
	super()
	_drawn = null
	soldier.visible = false
	soldier.shine(0.0)
	friends.come(false)
	cellar.show_visitor(CellarLife.NOBODY, CellarLife.NOBODY)
	_rod.visible = false
	tap.turn(false)
	tap.run(0.0, 0.0)
	audio.pour(0.0)
	marks.clear_giveaway()
	if state:
		_upload(_lit_a, PackedInt32Array())
		_upload(_lit_b, PackedInt32Array())


## From the rules' flat walk to one that fits the cellar: down the steps, over the floor, up the ladder, over the lid.
static func _spot(f: Dictionary) -> Vector3:
	var p: Vector3 = f.soldier
	var ladder := Cellar.LADDER_FOOT + Vector3(0.35, 0, 0)
	if p.y <= -0.99:
		return Vector3(p.x + 0.5, LID_Y, STAND_Z).lerp(Vector3(10.3, LID_Y, -1.9), smoothstep(5.2, 9.5, p.x))
	if p.x < 10.0 and p.y < 11.0:
		return ladder.lerp(Vector3(10.95, LID_Y, -1.7), (11.0 - p.y) / 12.0)
	var foot := Cellar.FOOT + Vector3(-0.4, 0, 1.3)
	if p.x > 13.0:
		return foot.lerp(Cellar.DOOR + Vector3(-0.8, 0, 0.9), (p.x - 13.0) / 4.0)
	if p.x > 10.0:
		return foot.lerp(AT_TAP, (13.0 - p.x) / 3.0)
	return AT_TAP.lerp(ladder, (10.0 - p.x) / 0.5)


## Slow where it hurts.
func tempo(playhead: float) -> float:
	var i := mini(int(playhead), result.frames.size() - 1)
	var a := result.frames[i]
	var b := result.frames[mini(i + 1, result.frames.size() - 1)]
	match a.pose:
		"climb":
			return 0.24
		"walk":
			return 0.5 if a.check < 0 and i < 20 else 0.75
		"lean":
			return 0.6
		"pour":
			return 0.85
		"poke":
			var now: float = a.rod.get("depth", 0.0)
			var then: float = b.rod.get("depth", 0.0)
			return 0.55 if then > now else 0.3 if then == now else 1.0
	return 1.0


func play(dt: float, playhead: float, phase: String, fast: bool) -> float:
	var frames := result.frames
	var i := int(playhead)
	var part := playhead - i
	var a := frames[i]
	var b := frames[mini(i + 1, frames.size() - 1)]
	if a.pose != "found":
		_doing = a.pose
	if i != _shown:
		_shown = i
		_upload(_lit_a, a.lit)
		_upload(_lit_b, b.lit)
		if a.wine != _wine_shown:
			_wine_shown = a.wine
			wine.show_wine(state as BarrelState, a.wine, false)
			var now := state.copy() as BarrelState
			now.wine = a.wine
			_draw_works(now)
	for m in _lit_on:
		m.set_shader_parameter("lit_mix", part)

	var at := _spot(a).lerp(_spot(b), part)
	if a.pose in ["lean", "found"] and _doing == "lean" and (state as BarrelState).at_hatch():
		at.x += 1.3 # his lantern hangs beside the player, not in their lap
	var step := (at - _was_at) * Vector3(1, 0, 1)
	_was_at = at
	match _doing:
		"poke", "lean":
			_gaze = Vector3(0, 0, 1)
		"pour":
			_gaze = Vector3(-1, 0, -0.25)
		"climb":
			_gaze = Vector3.LEFT
		_:
			if step.length() > 0.004:
				_gaze = step.normalized()
	soldier.set_down = Vector3(6.75 - at.x, 0.21, -1.0 - at.z) / SIZE # on the lid, beside the hatch
	_direct(a, i, phase)
	if _rod.visible:
		soldier.grip(_rod.position, Vector3.UP, 0.3, -0.25 * soldier.push)
	elif _doing == "pour" and tap.opening():
		soldier.hold(BarrelTap.KEY)
	soldier.act(dt, at, "found" if a.pose == "found" and not _rod.visible else _doing, _gaze, _doing == "lean", 1.0 if not fast else 2.5)
	cellar.show_visitor(soldier.lantern.global_position, at)
	friends.act(dt, at, a.pose == "found", soldier.going, 1.0 if not fast else 2.5)
	_push_rod(a, b, part, phase)
	_run_tap(a, i, phase)
	if a.pose == "found" and not _knocked:
		_knocked = true
		if result.kind in ["rod", "wall"]:
			audio.play("knock")
			if result.kind == "wall":
				_dust.burst(result.at, Works.WOOD)

	var mine := me()
	var near := maxf(0.0, 1.0 - at.distance_to(mine) / 17.0)
	if _doing == "poke" and _rod.visible: # it is the rod that is near
		near = maxf(near, 1.0 - _rod.position.distance_to(mine) / 9.0)
	if phase == "survived":
		near = 0.0
	var seen := 0.0
	for p in (state as BarrelState).seat:
		if (a.lit as PackedInt32Array).has(state.idx(p)):
			seen = 1.0
	var gone: bool = result.found and a.pose == "found" and result.kind in ["rod", "seen", "air"]
	var breath := 1.0 - float(a.air) if a.air >= 0.0 else 0.0
	_look = clampf((at.x - mine.x) * 0.16, -1.0, 1.0)
	hider.act(dt, near, breath * breath, _look, mood_of(result.kind) if gone else "", seen, 0.3)
	return near


func _push_rod(a: Dictionary, b: Dictionary, part: float, phase: String) -> void:
	_rod.visible = not a.rod.is_empty()
	if not _rod.visible:
		_tip = 100.0
		return
	var depth: float = a.rod.depth
	if b.rod.get("column", -1) == a.rod.column:
		depth = lerpf(depth, b.rod.depth, part)
	var x: float = a.rod.column + 0.5
	var y := BarrelBody.TOP - depth
	var z := HATCH_Z
	if result.kind == "rod" and int(a.rod.column) == result.at.x: # down beside the head, and onto the shoulder
		var side := 1.0 if x > hider.position.x + 0.05 else -1.0
		var on := shoulder(side)
		x = hider.position.x + side * maxf(absf(on.x - hider.position.x), past_head(0.1))
		var last := _last_depth() # 0 when they sit right under the hatch
		y = lerpf(BarrelBody.TOP, on.y, 1.0 if last < 0.1 else depth / last)
		z = on.z
	var surface := wine.surface(x)
	if (_tip > surface) != (y > surface) and _tip < 50.0 and phase == "search":
		audio.play("rod", 0.0 if y < surface else -8.0)
		wine.disturb(x, 1.8)
	_tip = y
	_rod.position = Vector3(x, y, z)
	soldier.push = 0.5 - 0.5 * cos(depth * 2.7)


## How deep the rod is when the search ends.
func _last_depth() -> float:
	for k in range(result.frames.size() - 1, -1, -1):
		if not (result.frames[k].rod as Dictionary).is_empty():
			return result.frames[k].rod.depth
	return 0.0


func _run_tap(a: Dictionary, i: int, phase: String) -> void:
	var pours := 0
	for n in i + 1:
		if result.frames[n].pour > 0.0:
			pours += 1
	tap.turn(_doing == "pour")
	tap.run(a.pour, pours / float(BarrelSearch.POUR))
	audio.pour(a.pour if phase == "search" else 0.0)
	wine.stir(7.6, a.pour * 0.8, a.pour > 0.0)
	cellar.spill(pours / float(BarrelSearch.POUR))


func _process(dt: float) -> void:
	body.inner.set_shader_parameter("wine_now", wine.surface(4.5))
	var to := 1.0 if result else 0.0
	if absf(_dim - to) > 0.001:
		_dim = lerpf(_dim, to, 1.0 - exp(-dt * 1.8))
		_set_dim(_dim)


# --- The camera --------------------------------------------------------------------------------------------------

func guide(head: float, fast: bool) -> void:
	var a := result.frames[mini(int(head), result.frames.size() - 1)]
	var mine := me()
	rig.pace = 0.9 if not fast else 2.0
	match _doing:
		"poke": # down with the rod, but never without the player
			var y := BarrelBody.TOP - float(a.rod.get("depth", 0.0))
			rig.frame(Vector3(minf(mine.x - 1.2, 3.0), minf(mine.y - 1.0, y - 0.6), -0.5), Vector3(maxf(mine.x + 1.2, 6.0), 9.6, -0.5), 1.1, 0.16, 0.1)
		"lean":
			rig.frame(Vector3(minf(mine.x - 1.2, 2.0), mine.y - 1.2, -0.5), Vector3(maxf(mine.x + 1.2, 7.0), 10.2, -0.5), 1.0, 0.1, 0.05) # from below: a lantern, and then a face
		"pour":
			rig.frame(Vector3(minf(mine.x - 1.2, 1.0), Cellar.GROUND, -0.5), Vector3(13.0, maxf(mine.y + 1.2, wine.surface(4.5) + 1.0), -0.5), 0.9, 0.34, 0.12)
		_:
			if a.check >= 0 or head > 40.0:
				rig.frame(Vector3(-3.0, Cellar.GROUND, -1), Vector3(15.0, 9.5, -1), 1.0, 0.3, 0.13)
			else:
				rig.frame(Vector3(-3.0, Cellar.GROUND, -2), Vector3(19.0, 7.5, -2), 1.0, 0.24, 0.13)


## A rod shows its own way down.
func show_giveaway() -> void:
	var r := result
	if _rod.visible:
		r = SearchResult.new()
		r.found = true
		r.kind = result.kind
		r.at = result.at
	marks.show_giveaway(r)
	marks.ring_at(me() if result.kind in ["air", "seen"] else MeshKit.at(result.at))


func frame_result() -> void:
	var mine := me()
	var low := mine - Vector3(1.2, 1.2, 0)
	var high := mine + Vector3(1.2, 1.2, 0)
	if result.found:
		for p in result.path + ([result.at] as Array[Vector3i]):
			low = low.min(MeshKit.at(p))
			high = high.max(MeshKit.at(p))
		if result.kind == "tap":
			high.x = maxf(high.x, 11.5)
			low.y = minf(low.y, -5.5)
		rig.pace = 2.2
	else:
		high = high.max(Vector3(7, 8, 0))
		rig.pace = 0.8
	low.z = -0.5
	high.z = -0.5
	rig.frame(low, high, 1.9, 0.2, 0.15)
