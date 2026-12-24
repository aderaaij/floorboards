class_name HaystackView
extends PlaceView
## The haystack: how the hay is kept up to date, and how the soldier gets round it, up on it and into it with his fork.

const SIZE := 2.1 ## Of everybody here: lying down, the player is two tiles long.
const SEAT_Z := -0.95
const FORK_Z := 0.16 ## The fork runs over the cut, where it can be followed all the way in.
const SHAFT := 5.0
const PACE := 4.2 ## Tiles a second, on foot.
const CART := Vector3(-5.4, Farmyard.GROUND, -2.4)
const ROUND_Z := -7.0 ## How far behind the middle he passes when he walks round.

var yard: Farmyard
var _drift: StrawDrift
var stack: HayStack
var traces: HayMarks
var dog: DogFigure

var _dust: Dust
var _air: FarmAir
var _dim := 0.0
var _lit_a: ImageTexture3D
var _lit_b: ImageTexture3D
var _lit_on: Array[ShaderMaterial] = []
var _bundle: MeshInstance3D ## Hay in the player's arms.
var _heap: MeshInstance3D ## The same hay, thrown down beside the stack when he comes.
var _fork: Node3D
var _shaft: MeshInstance3D
var _ladder: MeshInstance3D
var _step: MeshInstance3D ## A short ladder, for a high place in the side.
var _cart: Node3D
var _clump: MeshInstance3D
var _leash: MeshInstance3D
var _drawn: HaystackState
var _asked := [] ## The hovered job and tile that were drawn.
var _pointed := {} ## The check that is pointed at.

# The search, worked out beforehand: where he is in every frame, and what he is at.
var _spots := PackedVector3Array()
var _dogs := PackedVector3Array()
var _poses: Array[String] = []
var _stab_of := PackedInt32Array() ## The frame whose fork says where this one aims, or -1.
var _ladder_from := -1
var _ladder_to := -1
var _shown := -1
var _shown_hay := PackedByteArray()
var _shown_loose := PackedByteArray()
var _shown_holes := -1
var _was_at := Vector3.ZERO
var _was_dog := Vector3.ZERO
var _gaze := Vector3.RIGHT
var _dog_gaze := Vector3.RIGHT
var _dog_yawns := -1 ## The frame from which it has lost interest.
var _tip := -1.0
var _tossed := -1
var _sniffed := 0.0
var _barks := 0.0
var _struck := false
var _look := 0.4
var _trail := PackedFloat32Array() ## The scent as last shown.


func _init() -> void:
	ending_title = "Just hay"
	ending_text = "Four nights in a haystack. They looked, they stabbed, they brought a dog and a cart, and they went home with hay. In the morning you pick straw out of your collar."
	start_words = "Crawl in"
	first_words = "He stabs where the hay looks disturbed. Point at what he will do to see where the fork would go now."
	air_hint = "Hay breathes. You can stay in it as long as you like."
	fresh_words = "Start this night with an untouched stack"
	vented_words = "Hay breathes.\nAir is no worry"
	muffled = true


func _ready() -> void:
	_air = FarmAir.new()
	add_child(_air)
	yard = Farmyard.new()
	add_child(yard)
	stack = HayStack.new()
	add_child(stack)
	hider = HiderFigure.new()
	add_child(hider)
	hider.grow(SIZE)
	hider._light.position.z = 1.15 # clear of the cut, or it burns a spot in it
	soldier = SoldierFigure.new()
	add_child(soldier)
	soldier.scale = Vector3.ONE * SIZE
	soldier.light.omni_range = 16.0
	soldier.light.shadow_caster_mask = 0xffffffff & ~2 # not the torn stalks: 100,000 triangles, six times over
	soldier.power = 10.0
	soldier.visible = false
	soldier.shine(0.0)
	marks = Marks.new()
	add_child(marks)
	traces = HayMarks.new()
	add_child(traces)
	_dust = Dust.new()
	add_child(_dust)
	_drift = StrawDrift.new()
	add_child(_drift)
	dog = DogFigure.new()
	add_child(dog)
	dog.scale = Vector3.ONE * SIZE
	dog.visible = false
	_bundle = HayProps.instance(HayProps.mound(Vector3(0.42, 0.34, 0.34), 3, 50), HayProps.hay(0.2), self)
	_heap = HayProps.instance(HayProps.mound(Vector3(0.95, 0.75, 0.9), 8, 110), HayProps.hay(0.16), self)
	_clump = HayProps.instance(HayProps.mound(Vector3(0.62, 0.42, 0.5), 4, 60), HayProps.hay(), self)
	_fork = Node3D.new()
	add_child(_fork)
	HayProps.instance(HayProps.fork(), HayProps.matte(), _fork)
	_shaft = HayProps.instance(HayProps.shaft(), HayProps.matte(), _fork)
	_shaft.position.y = HayProps.SHAFT
	_shaft.scale.y = SHAFT
	_ladder = HayProps.instance(MeshKit.new(), HayProps.matte(), self)
	_step = HayProps.instance(MeshKit.new(), HayProps.matte(), self)
	_cart = HayProps.cart()
	add_child(_cart)
	var kit := MeshKit.new()
	kit.bar(Vector3.ZERO, Vector3(0, 1, 0), 0.022, 0.022, 5, Color("8d8168"))
	_leash = HayProps.instance(kit, HayProps.matte(), self)
	_leash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: Node3D in [_bundle, _heap, _clump, _fork, _ladder, _step, _cart, _leash]:
		n.visible = false
	_lit_on = [stack.material, stack.straw, stack.planks]


func open(place_: Place, rig_: CameraRig, audio_: GameAudio) -> void:
	super(place_, rig_, audio_)
	rig.settle(Vector3(7.7, 2.1, 0), Vector2(12.9, 8.05), 0.26, 0.17, Rect2(-10, -4, 38, 16), 13.5)
	audio.night("yard")
	has_dawn = true
	var s := place.new_game() as HaystackState
	stack.build(s.width, s.height, s.grid)
	traces.build(s.width, s.height, stack.material.get_shader_parameter("tiles"))
	_lit_a = _volume(s)
	_lit_b = _volume(s)
	for m in _lit_on:
		m.set_shader_parameter("lit_a", _lit_a)
		m.set_shader_parameter("lit_b", _lit_b)
		m.set_shader_parameter("lit_size", Vector3(s.width, s.height, 1))
	_set_dim(0.0)


## 0: working light, 1: as dark as the search.
func _set_dim(d: float) -> void:
	_air.dim(d)
	for m: ShaderMaterial in [stack.material, stack.straw, stack.planks]:
		m.set_shader_parameter("room_light", Vector3(0.42, 0.55, 0.74) * lerpf(1.0, 0.5, d))


static func _volume(s: HaystackState) -> ImageTexture3D:
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_R8, s.width, s.height, 1, false, [Image.create_empty(s.width, s.height, false, Image.FORMAT_R8)])
	return t


func _upload(t: ImageTexture3D, lit: PackedInt32Array) -> void:
	var b := state as HaystackState
	var data := PackedByteArray()
	data.resize(b.grid.size())
	for i in lit:
		data[i] = 255
	t.update([Image.create_from_data(b.width, b.height, false, Image.FORMAT_R8, data)])


# --- Building ----------------------------------------------------------------------------------------------------

func begin_night(s: GameState) -> void:
	super(s)
	yard.set_night(s.minutes_total)
	_night_again()
	var cart := false
	for c in place.night_info(s.night, s.visit).checks:
		cart = cart or c.kind == "cart"
	yard.set_people(2 if cart else 1)
	_drawn = null


func set_clock(way: float, ghost: float, on_road: bool) -> void:
	yard.set_clock(way, ghost, on_road)


func show_state(s: GameState, layer: int, open_view: bool, building: bool) -> void:
	super(s, layer, open_view, building)
	if result:
		return
	var b := s as HaystackState
	stack.show_hay(b.grid, b.loose, b.marks, _drawn == null)
	traces.show_holes(b.holes, b.grid)
	_bundle.visible = b.carried > 0
	_bundle.scale = Vector3.ONE * (0.62 + 0.17 * b.carried)
	_drawn = b
	_asked = []
	if not _pointed.is_empty(): # the lines follow the work
		_point_out()


func seat_player(s: GameState, at_once: bool) -> void:
	var b := s as HaystackState
	hider.lie(b.seat.size() > 1 and b.seat[0].y == b.seat[1].y)
	hider.place_at(_seat(b), at_once)


static func _seat(b: HaystackState) -> Vector3:
	var x := 0.0
	var low := 0
	for p in b.seat:
		x += (p.x + 0.5) / b.seat.size()
		low = maxi(low, p.y)
	return Vector3(x, 6.05 - low, 0.0 if b.outside else SEAT_Z)


func me() -> Vector3:
	var b := state as HaystackState
	return _seat(b) + Vector3(0, 0.45 if b.seat[0].y == b.seat[1].y else 0.9, 0)


func can_point(p: Vector3i) -> bool:
	return p.y < stack.floor_row


func hover(job: int, at: Variant, ok: bool) -> void:
	var ask := [job, at, ok]
	if ask == _asked:
		return
	_asked = ask
	if at != null and ok and not _pointed.is_empty():
		show_check({})
		_asked = ask
	marks.hover(at, ok)
	if not _pointed.is_empty():
		return
	traces.clear()
	if at == null or not ok:
		return
	var b := state as HaystackState
	if job == Place.Job.MOVE:
		var next := place.apply(b, job, at) as HaystackState
		if next:
			var flat := next.seat[0].y == next.seat[1].y
			marks.hover_block(next.seat[0], 2 if flat else 1, 1 if flat else 2, true)
	elif job == Place.Job.PULL or job == Place.Job.REMOVE:
		var next := place.apply(b, job, at) as HaystackState
		if next: # what would come down with it
			var fallen: Array[Vector3i] = []
			for i in b.grid.size():
				if next.grid[i] == HaystackState.Tile.OPEN and b.grid[i] == HaystackState.Tile.HAY and b.pos(i) != at:
					fallen.append(b.pos(i))
			if not fallen.is_empty():
				traces.show_cart([], fallen, 0)


## Up a shaft they slide back to where they sat. The rules only see that nothing changed; the player saw room higher up.
func refusal(job: int, at: Vector3i, reason: String) -> String:
	var b := state as HaystackState
	if job != Place.Job.MOVE or b.outside or b.seat.has(at) or place.check(b, job, at).ok or b.tile(at) != HaystackState.Tile.OPEN \
			or not b.stack[b.idx(at)] or not b.in_reach(at) or (place as HaystackPlace).seat_at(b, at) != b.seat:
		return reason
	return "You would slide back down.\nPull out the hay beside it, and you can lie there"


func job_name(job: int, _at: Vector3i, name_: String) -> String:
	var b := state as HaystackState
	match job:
		Place.Job.MOVE:
			return "Move here"
		Place.Job.REMOVE:
			return "Remove board"
		Place.Job.PULL:
			return "Pull" if b.carried == 0 else "Pull (%d in your arms)" % b.carried
		Place.Job.STUFF:
			return "Stuff (%d in your arms)" % b.carried
	return name_


func job_hint(job: int) -> String:
	var b := state as HaystackState
	match job:
		Place.Job.PULL:
			return "Hay into your arms. They hold %d, and have %d now.\n%s" % [HaystackPlace.ARMS, b.carried, HayCrawl.TIP]
		Place.Job.STUFF:
			return "Hay from your arms into a hole. It stays loose. You have %d" % b.carried
		Place.Job.BOARD:
			return "Holds the hay up, and stops a fork with a thunk"
		Place.Job.COMB:
			return "Makes one outside tile look untouched again"
		Place.Job.REMOVE:
			return "One board"
		Place.Job.MOVE:
			return "Lying or sitting. Click where you are to change"
	return ""


func worked(job: int, at: Vector3i, before: GameState, after: GameState) -> void:
	var b := before as HaystackState
	var a := after as HaystackState
	_hands_on(job, at)
	match job:
		Place.Job.PULL:
			audio.play("hay")
			_dust.burst(at, HayStack.HAY)
			_drift.fall(at)
		Place.Job.STUFF:
			audio.play("hay", -2.0)
			_dust.burst(at, HayStack.HAY)
		Place.Job.BOARD:
			audio.play("boards")
			_dust.burst(at, Works.WOOD)
		Place.Job.COMB:
			audio.play("comb")
			_dust.burst(at, HayStack.HAY * 0.7)
		Place.Job.REMOVE:
			audio.play("remove")
			_dust.burst(at, Works.WOOD)
		Place.Job.MOVE:
			audio.play("move")
	if job == Place.Job.PULL or job == Place.Job.REMOVE:
		_sagged(b.grid, a.grid, at)


## Dust and a thump where hay came down.
func _sagged(before: PackedByteArray, after: PackedByteArray, but: Vector3i) -> void:
	var some := false
	for i in before.size():
		if before[i] == HaystackState.Tile.OPEN and after[i] == HaystackState.Tile.HAY:
			var p := (state as HaystackState).pos(i)
			if p != but or true:
				_dust.burst(p, HayStack.HAY)
				_drift.fall(p)
				some = true
	if some:
		audio.play("sag")


# --- The morning -------------------------------------------------------------------------------------------------

var _morning: HayMorning
var _light := 0.0


func let_in(w: Weather) -> void:
	_air.set_weather(w)
	yard.set_weather(w)


func _night_again() -> void:
	if _morning:
		_morning.queue_free()
		_morning = null
		dog.visible = false
	hider.visible = true
	_light = 0.0
	let_in(Weather.of_night(state.night))


func first_light(k: float) -> void:
	if absf(k - _light) > 0.01:
		_light = k
		var night := Weather.of_night(state.night)
		let_in(Weather.mix(night, Weather.grey(night), k))


func begin_dawn(at_end: bool) -> void:
	if _morning == null:
		_bundle.visible = false
		_morning = HayMorning.new()
		add_child(_morning)
		_morning.begin(self, SIZE)
	if at_end:
		_morning.finish()


func dawn(dt: float) -> bool:
	return _morning.go(dt) if _morning else true


## Hay comes down at a tile, as when it is pulled.
func shed(at: Vector3i) -> void:
	_dust.burst(at, HayStack.HAY)
	_drift.fall(at)


# --- What a check reaches ----------------------------------------------------------------------------------------

func show_check(check: Dictionary) -> void:
	if check == _pointed and check.is_empty():
		return
	_pointed = check
	_asked = []
	if check.is_empty():
		traces.clear()
	else:
		_point_out()


## Works out the pointed check on the stack as the checks before it leave it: also for a patrol that comes later.
func _point_out() -> void:
	traces.clear()
	var s := state as HaystackState
	var checks: Array[Dictionary] = place.night_info(s.night, s.visit).checks
	var index := checks.find(_pointed)
	while index < 0:
		s = place.next_visit(s) as HaystackState
		if s == null:
			return
		checks = place.night_info(s.night, s.visit).checks
		index = checks.find(_pointed)
	var before: Array[Dictionary] = checks.slice(0, index)
	var then := HaystackSearch.new(s, before).left_behind()
	match String(_pointed.kind):
		"stab":
			var list: Array[Dictionary] = []
			for a in (place as HaystackPlace).stabs_for(s, index):
				var t := HaystackSenses.thrust(then, a.from, a.dir, a.reach)
				var long: int = t.length
				while long > 1: # nothing to see once it is out on the other side
					var p: Vector3i = a.from + a.dir * (long - 1)
					if then.stack[then.idx(p)] or t.hit:
						break
					long -= 1
				list.append({"from": a.from, "dir": a.dir, "length": long, "marked": a.marked, "bad": t.hit or t.board})
			traces.show_stabs(list)
		"dog":
			var smell := (place as HaystackPlace).scent_for(s, index)
			var noses: Array[Dictionary] = []
			for side: String in ["left", "right"]:
				noses.append({"at": HaystackSenses.nose(then, side), "reached": smell[side] <= smell.strength})
			traces.show_scent(_scent_of(smell.cost, smell.strength), noses)
		"cart":
			var after := HaystackSearch.new(s, checks.slice(0, index + 1)).left_behind()
			var gone: Array[Vector3i] = []
			var fallen: Array[Vector3i] = []
			for i in then.grid.size():
				if then.grid[i] == HaystackState.Tile.OPEN or then.grid[i] == HaystackState.Tile.GROUND:
					continue
				if after.stack[i] == 0 and then.stack[i] == 1:
					gone.append(then.pos(i))
				elif after.grid[i] == HaystackState.Tile.OPEN:
					fallen.append(then.pos(i))
			traces.show_cart(gone, fallen, -1 if _pointed.side == "left" else 1)
		"look":
			var edges := []
			var open_: Array[Vector3i] = []
			for side in HaystackSenses.SIDES:
				for n in HaystackSenses.lines(then, side):
					var f := HaystackSenses.face(then, side, n)
					if f.at != null:
						edges.append([f.at, HaystackSenses.DIRS[side]])
						if then.tile(f.at) == HaystackState.Tile.BOARD:
							open_.append(f.at)
					var p := HaystackSenses.edge(then, side, n)
					while then.inside(p) and then.tile(p) == HaystackState.Tile.OPEN:
						if then.stack[then.idx(p)] and not open_.has(p):
							open_.append(p)
						p += HaystackSenses.DIRS[side]
			traces.show_sight(edges, open_)


static func _scent_of(cost: PackedFloat32Array, strength: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(cost.size())
	for i in cost.size():
		out[i] = clampf(1.0 - cost[i] / (strength + 1.0), 0.0, 1.0)
	return out


# --- The search, worked out ---------------------------------------------------------------------------------------

## Left and right of what stands there now, in the picture.
static func _ends(grid: PackedByteArray, w: int) -> Vector2:
	var low := w
	var high := -1
	for i in grid.size():
		if grid[i] == HaystackState.Tile.HAY or grid[i] == HaystackState.Tile.BOARD:
			low = mini(low, i % w)
			high = maxi(high, i % w)
	return Vector2(low, high + 1)


## The height of the stack in a column.
func _top(grid: PackedByteArray, x: int) -> float:
	var w := stack.width
	if x < 0 or x >= w:
		return Farmyard.GROUND
	for y in stack.floor_row:
		if grid[y * w + x] != HaystackState.Tile.OPEN:
			return 7.0 - y
	return Farmyard.GROUND


## The rules walk him in a straight line. Here he has to go round the stack, or up a ladder.
func _plan() -> void:
	var frames := result.frames
	var n := frames.size()
	_spots.resize(n)
	_dogs.resize(n)
	_poses.clear()
	_poses.resize(n)
	_stab_of.resize(n)
	_stab_of.fill(-1)
	_ladder_from = -1
	_ladder_to = -1
	_ladder.mesh = null
	var at := Vector3(-13.0, Farmyard.GROUND, 0.6)
	var dog_at := at + Vector3(1.5, 0, 0.3)
	var i := 0
	while i < n:
		var f := frames[i]
		var kind := _kind(f)
		var to := i
		while to + 1 < n and _kind(frames[to + 1]) == kind and (kind == "walk" or (frames[to + 1].soldier as Vector3) == (f.soldier as Vector3)):
			if kind == "walk" and frames[to].caption != "" and to > i and (frames[to].dog == null) != (frames[to + 1].dog == null):
				break
			if kind == "walk" and _turns(frames, to):
				break
			to += 1
		if kind == "walk":
			var goal := _goal(frames, to)
			var way := _route(at, goal, f.hay)
			for k in range(i, to + 1):
				var t := (k - i + 1.0) / (to - i + 1.0)
				_spots[k] = _along(way, t)
				var climbing := _spots[k].y > Farmyard.GROUND + 0.1 and _along(way, t - 0.02).y != _spots[k].y
				_poses[k] = "climb" if climbing else "walk"
			at = goal
			if f.dog != null:
				var nose: Vector3 = frames[to].dog
				var ends := _ends(f.hay, stack.width)
				var side := -1.0 if nose.x * 2 < stack.width else 1.0
				var stop := Vector3((ends.x if side < 0.0 else ends.y) + side * 0.75, Farmyard.GROUND, 0.1)
				if _dogs[maxi(0, i - 1)] == Vector3.ZERO:
					dog_at = _spots[i] + Vector3(1.4, 0, 0.3)
				var trail := _route(dog_at, stop, f.hay)
				for k in range(i, to + 1):
					_dogs[k] = _along(trail, (k - i + 1.0) / (to - i + 1.0))
				dog_at = stop
		else:
			if kind == "stab":
				for k in range(i, to + 1):
					if not (frames[k].fork as Dictionary).is_empty():
						_stab_of[k] = k
				for k in range(to, i - 1, -1):
					if _stab_of[k] < 0:
						_stab_of[k] = _stab_of[k + 1] if k < to else -1
				if _stab_of[i] >= 0:
					at = _stand(frames[_stab_of[i]].fork, f.hay)
			elif kind == "fork":
				at = _ground(f.soldier.x)
			for k in range(i, to + 1):
				_spots[k] = at
				_poses[k] = frames[k].pose
				if frames[k].dog != null:
					_dogs[k] = dog_at
		i = to + 1


static func _kind(f: Dictionary) -> String:
	match String(f.pose):
		"walk", "climb":
			return "walk"
		"aim", "stab":
			return "stab"
	return f.pose


## Does another errand begin after this frame? The rules put walks end to end.
static func _turns(frames: Array[Dictionary], i: int) -> bool:
	var a: Vector3 = frames[i].soldier
	var b: Vector3 = frames[i + 1].soldier
	var before: Vector3 = frames[i - 1].soldier if i > 0 else a
	if (frames[i].dog == null) != (frames[i + 1].dog == null) or frames[i].check != frames[i + 1].check:
		return true
	return a.distance_to(before) > 0.01 and absf(a.distance_to(b) - a.distance_to(before)) > 0.05


func _ground(x: float) -> Vector3:
	return Vector3(x + 0.5, Farmyard.GROUND, 0.35)


## Where the walk that ends with this frame leads: the place where the next thing is done.
func _goal(frames: Array[Dictionary], i: int) -> Vector3:
	if i + 1 < frames.size() and _kind(frames[i + 1]) == "stab":
		for k in range(i + 1, frames.size()):
			if not (frames[k].fork as Dictionary).is_empty():
				return _stand(frames[k].fork, frames[k].hay)
	var p: Vector3 = frames[i].soldier
	if frames[i].dog != null: # a leash behind his dog
		var x: float = frames[i].dog.x
		return _ground(x - 1.9 if x * 2 < stack.width else x + 1.9)
	return _ground(p.x)


## Where he stands for a stab: beside the stack, on a few rungs when it is high up, or on top.
func _stand(fork: Dictionary, grid: PackedByteArray) -> Vector3:
	var d: Vector3i = fork.dir
	var from: Vector3i = fork.from
	var m := HayMarks.mouth(from, d)
	if d.y != 0:
		var side := 1.0 if from.x * 2 <= stack.width else -1.0
		return Vector3(m.x + side * 1.05, maxf(_top(grid, from.x + int(side)), _top(grid, from.x) - 1.0), -0.55)
	var low := m.y - 2.0 <= Farmyard.GROUND + 0.1
	return Vector3(m.x - d.x * (1.95 if low else 1.25), maxf(Farmyard.GROUND, m.y - 2.0), 0.3)


func _high(p: Vector3) -> bool:
	return p.y > Farmyard.GROUND + 0.3 and p.z < 0.0


## A way that does not go through the hay.
func _route(from: Vector3, to: Vector3, grid: PackedByteArray) -> PackedVector3Array:
	var way := PackedVector3Array([from])
	var g := Farmyard.GROUND
	var ends := _ends(grid, stack.width)
	var middle := (ends.x + ends.y) * 0.5
	if _high(from) and _high(to):
		way.append(to)
		return way
	var here := from
	if _high(from): # down again
		var rungs := _lean_ladder(grid, -1.0 if to.x < middle else 1.0)
		way.append_array([rungs[1], rungs[0]])
		here = rungs[0]
	elif from.y > g:
		here = Vector3(from.x - 0.4 * signf(middle - from.x), g, from.z)
		way.append(here)
	var goal := to
	if _high(to):
		goal = _lean_ladder(grid, -1.0 if here.x < middle else 1.0)[0]
	elif to.y > g:
		goal = Vector3(to.x - 0.4 * signf(middle - to.x), g, to.z)
	if (here.x < middle) != (goal.x < middle): # round the back
		var s := signf(goal.x - here.x)
		var a := ends.x if s > 0.0 else ends.y
		var b := ends.y if s > 0.0 else ends.x
		way.append_array([Vector3(a - s * 1.1, g, -1.5), Vector3(a - s * 0.4, g, -4.5), Vector3(a + s * 2.0, g, ROUND_Z), Vector3(b - s * 2.0, g, ROUND_Z),
			Vector3(b + s * 0.4, g, -4.5), Vector3(b + s * 1.1, g, -1.5)])
	way.append(goal)
	if _high(to):
		way.append(_lean_ladder(grid, -1.0 if here.x < middle else 1.0)[1])
	if goal != to:
		way.append(to)
	return way


## Lays the long ladder against the stack from one side, clear of its shoulders. Its foot and its head.
func _lean_ladder(grid: PackedByteArray, side: float) -> PackedVector3Array:
	var ends := _ends(grid, stack.width)
	var most := Farmyard.GROUND
	for x in stack.width:
		most = maxf(most, _top(grid, x))
	var x := int(ends.x) if side < 0.0 else int(ends.y) - 1
	var corners := PackedVector2Array()
	while _top(grid, x) < most - 0.1:
		corners.append(Vector2(x if side < 0.0 else x + 1, _top(grid, x)))
		x -= int(side)
	var head := Vector2((x if side < 0.0 else x + 1) - side * 0.15, most + 0.75)
	var steep := 2.4
	for c in corners:
		steep = minf(steep, (head.y - c.y - 0.25) / absf(head.x - c.x))
	steep = maxf(steep, 0.8)
	var foot := Vector2(head.x + side * (head.y - Farmyard.GROUND) / steep, Farmyard.GROUND)
	var z := -0.75
	_ladder.mesh = HayProps.ladder(Vector3(foot.x, foot.y, z), Vector3(head.x, head.y, z)).mesh()
	return PackedVector3Array([Vector3(foot.x + side * 0.3, foot.y, z), Vector3(head.x - side * 0.4, most, z)])


static func _along(way: PackedVector3Array, t: float) -> Vector3:
	var all := 0.0
	for i in range(1, way.size()):
		all += way[i].distance_to(way[i - 1])
	var d := clampf(t, 0.0, 1.0) * all
	for i in range(1, way.size()):
		var step := way[i].distance_to(way[i - 1])
		if d <= step:
			return way[i - 1].lerp(way[i], d / maxf(step, 0.0001))
		d -= step
	return way[-1]


# --- The search, played ------------------------------------------------------------------------------------------

func start_search(r: SearchResult) -> void:
	var b := state as HaystackState
	super(r)
	_night_again()
	_plan()
	_shown = -1
	_shown_hay = b.grid
	_shown_loose = b.loose
	_shown_holes = b.holes.size()
	stack.show_hay(b.grid, b.loose, b.marks, true)
	traces.show_holes(b.holes, b.grid)
	traces.clear()
	_pointed = {}
	_drawn = null
	_struck = false
	_tip = -1.0
	_tossed = -1
	_barks = 0.0
	_dog_yawns = -1
	for n in r.frames.size():
		if r.frames[n].caption == "The dog yawns.":
			_dog_yawns = n
	if not dog.spoke.is_connected(_say):
		dog.spoke.connect(_say)
	_trail = PackedFloat32Array()
	_bundle.visible = false
	_heap.visible = b.carried > 0
	if _heap.visible:
		var side := HaystackSenses.heap_side(b)
		var x := MeshKit.at(HaystackSenses.nose(b, side)).x
		_heap.position = Vector3(x, Farmyard.GROUND, -0.75)
		_heap.scale = Vector3.ONE * (0.45 + 0.17 * b.carried)
	soldier.visible = true
	soldier.shine(1.0)
	_was_at = _spots[0]
	soldier.place(_was_at)
	hover(0, null, false)
	rig.standard(0)


func end_search() -> void:
	super()
	_drawn = null
	soldier.visible = false
	soldier.shine(0.0)
	for n: Node3D in [_fork, _ladder, _step, _cart, _clump, _leash, _heap, dog]:
		n.visible = false
	marks.clear_giveaway()
	traces.clear()
	if state:
		_upload(_lit_a, PackedInt32Array())
		_upload(_lit_b, PackedInt32Array())


## The film runs so that he walks at a man's pace, and slows down where it hurts.
func tempo(playhead: float) -> float:
	var i := mini(int(playhead), result.frames.size() - 1)
	var j := mini(i + 1, result.frames.size() - 1)
	var a := result.frames[i]
	match _poses[i]:
		"walk", "climb":
			var step := maxf(_spots[i].distance_to(_spots[j]), _dogs[i].distance_to(_dogs[j]) if a.dog != null and result.frames[j].dog != null else 0.0) * FPS_
			var pace := PACE if a.check >= 0 or i > 20 else PACE * 0.8
			if _poses[i] == "climb":
				pace = 3.4
			elif _spots[i].z < -3.0: # behind the stack there is less to see
				pace *= 1.5
			return clampf(pace / maxf(step, 0.01), 0.2, 1.6)
		"look":
			return 0.75
		"aim":
			return 0.35
		"stab":
			var now: float = a.fork.get("depth", 0.0)
			var then: float = result.frames[j].fork.get("depth", 0.0)
			return 0.62 if then > now else 0.4 if then == now else 0.9
		"fork":
			return 0.55
	return 1.0


const FPS_ := 10.0


func play(dt: float, playhead: float, phase: String, fast: bool) -> float:
	var frames := result.frames
	var i := int(playhead)
	var part := playhead - i
	var j := mini(i + 1, frames.size() - 1)
	var a := frames[i]
	var b := frames[j]
	if i != _shown:
		_shown = i
		_upload(_lit_a, a.lit)
		_upload(_lit_b, b.lit)
		_show_hay(a, phase)
	for m in _lit_on:
		m.set_shader_parameter("lit_mix", part)
	var speed := 1.0 if not fast else 2.5
	var doing := _doing(i)
	var at := _spots[i].lerp(_spots[j], part)
	var step := (at - _was_at) * Vector3(1, 0, 1)
	_was_at = at
	var mine := me()
	_use_fork(a, b, i, part, phase, doing, dt)
	if step.length() > 0.004 and doing != "stab" and doing != "poke":
		_gaze = step.normalized()
	match doing:
		"stab", "poke":
			pass
		"look":
			_gaze = Vector3(a.facing, 0, 0.12)
		"fork":
			pass
	var ground := at.y <= Farmyard.GROUND + 0.05
	soldier.set_down = Vector3(0.5, 0.13, -0.25) if ground else Vector3(0.3, 0.52, -0.12)
	_direct(a, i, phase)
	if _fork.visible and doing in ["stab", "poke", "fork"]:
		soldier.grip(_fork.position, _fork.basis.y, 0.3)
	elif _fork.visible:
		soldier.hold(_fork.position - _fork.basis.y.normalized() * 4.75)
	elif a.dog != null:
		soldier.hold(soldier.to_global(Vector3(-0.2, 0.6, 0.2)))
	soldier.act(dt, at, "stab" if doing == "fork" else "found" if a.pose == "found" and doing in ["look", "walk"] else doing, _gaze, false, speed)
	_walk_dog(dt, a, i, j, part, phase, speed)
	_load_cart(a, b, i, part, phase)

	var near := maxf(0.0, 1.0 - at.distance_to(mine) / 15.0)
	if _fork.visible and (doing == "stab" or doing == "poke"): # it is the fork that is near
		near = maxf(near, 1.0 - _fork.position.distance_to(mine) / 7.5)
	if a.dog != null:
		near = maxf(near, 1.0 - dog.position.distance_to(mine) / 11.0)
	if phase == "survived":
		near = 0.0
	var seen := 1.0 if (state as HaystackState).outside and at.distance_to(mine) < 7.0 else 0.0
	for p in (state as HaystackState).seat:
		if (a.lit as PackedInt32Array).has(state.idx(p)):
			seen = 1.0
	var gone: bool = result.found and a.pose == "found"
	_look = clampf((at.x - mine.x) * 0.16, -1.0, 1.0)
	hider.act(dt, near, 0.0, _look, mood_of(result.kind) if gone and result.kind != "thunk" else "", seen, 0.3)
	return near


## What he is at, which he keeps doing when he finds something.
func _doing(i: int) -> String:
	var k := i
	while k > 0 and result.frames[k].pose == "found":
		k -= 1
	var pose := _poses[k]
	if pose == "found":
		return "look"
	if pose == "aim" or pose == "stab":
		return "poke" if result.frames[_stab_of[k]].fork.dir.y != 0 else "stab"
	return pose


func _show_hay(a: Dictionary, phase: String) -> void:
	if a.hay == _shown_hay and a.loose == _shown_loose and a.holes.size() == _shown_holes:
		return
	var s := state as HaystackState
	var now := s.copy() as HaystackState
	now.grid = a.hay
	now.loose = a.loose
	now.holes.assign(a.holes)
	for x in now.width: # a column that went on the cart
		var empty := true
		for y in stack.floor_row:
			empty = empty and now.grid[y * now.width + x] == HaystackState.Tile.OPEN
		for y in stack.floor_row:
			if empty:
				now.stack[y * now.width + x] = 0
	if now.grid != s.grid: # the heap at the foot went with it, or would lie in the way
		now.carried = 0
		_heap.visible = false
	HaystackSenses.refresh(now)
	if a.hay != _shown_hay:
		var fell := false
		for i in now.grid.size():
			if _shown_hay[i] == HaystackState.Tile.OPEN and now.grid[i] == HaystackState.Tile.HAY:
				_dust.burst(now.pos(i), HayStack.HAY)
				_drift.fall(now.pos(i))
				fell = true
		if fell and phase == "search":
			audio.play("sag")
	_shown_hay = a.hay
	_shown_loose = a.loose
	_shown_holes = a.holes.size()
	stack.show_hay(now.grid, now.loose, now.marks, false)
	traces.show_holes(now.holes, now.grid)


func _use_fork(a: Dictionary, b: Dictionary, i: int, part: float, phase: String, doing: String, dt: float) -> void:
	var stabbing := false
	if a.check >= 0:
		stabbing = place.night_info(state.night, state.visit).checks[a.check].kind == "stab"
	_fork.visible = stabbing or doing == "fork"
	_step.visible = false
	soldier.on_rung = false
	_ladder.visible = _ladder.mesh != null and stabbing
	if doing == "fork":
		return # see _load_cart
	if not _fork.visible:
		return
	_fork.scale = Vector3.ONE
	_shaft.scale.y = SHAFT
	if doing != "stab" and doing != "poke": # over his shoulder, points up
		var way := soldier.global_basis.orthonormalized()
		var lean := (Vector3.UP + way.z * 0.16 - way.x * 0.05).normalized()
		_fork.basis = HayStack._point(lean)
		_fork.position = soldier.to_global(Vector3(-0.3, 0.62, 0.22)) + lean * 5.2
		_tip = -1.0
		return
	var k := i
	while result.frames[k].pose == "found":
		k -= 1
	var f: Dictionary = result.frames[_stab_of[k]].fork
	var along := HayMarks.way(f.dir)
	var across := Vector3(-along.y, along.x, 0)
	var depth := -0.45 + sin(playhead_time() * 2.2) * 0.06
	if not (a.fork as Dictionary).is_empty():
		depth = a.fork.depth
		if not (b.fork as Dictionary).is_empty() and b.fork.from == a.fork.from and b.fork.dir == a.fork.dir:
			depth = lerpf(depth, b.fork.depth, part)
	elif not (b.fork as Dictionary).is_empty():
		depth = lerpf(depth, b.fork.depth, part * part)
	depth = maxf(depth, -0.45)
	var m := HayMarks.mouth(f.from, f.dir)
	if depth > 0.05 and _tip <= 0.05 and phase == "search":
		audio.play("stab")
		_dust.burst(f.from, HayStack.HAY)
		_drift.fall(f.from)
	elif depth < _tip and _tip > 0.4 and depth <= 0.4 and phase == "search":
		audio.play("hay", -6.0)
		_dust.burst(f.from, HayStack.HAY)
		_drift.fall(f.from)
	_tip = depth
	var shake := 0.0
	if a.pose == "found" and result.kind == "thunk":
		shake = sin(playhead_time() * 60.0) * 0.03 * maxf(0.0, 1.0 - (i - k) / 6.0)
	if result.kind == "fork" and _last_stab() == f.from:
		var rest := _rest(f.dir, m)
		var goal := (rest - m).dot(along)
		var deep := depth if depth < 0.0 else depth / _last_depth() * goal
		_fork.position = m + along * deep + across * (rest - m).dot(across) + Vector3(0, 0, FORK_Z)
	else: # one hand short is short, also of the hair
		_fork.position = m + along * minf(minf(depth, _hit_depth(f, depth)), _way_to_seat(f) - 0.4) + across * shake + Vector3(0, 0, FORK_Z)
	_fork.basis = Basis(-across, along, Vector3(0, 0, 1)) if along.x > 0.0 or along.y < 0.0 else Basis(across, along, Vector3(0, 0, -1))
	_shaft.scale.y = maxf(SHAFT, depth + 1.4 + HayProps.SHAFT + 1.4) # the end of it stays in his hands
	soldier.push = clampf(depth / 5.0, 0.0, 1.0)
	soldier.fork_at = (m.y - soldier.position.y) / SIZE
	_gaze = (_fork.position - soldier.position) * Vector3(1, 0, 1) if doing == "poke" else Vector3(along.x, 0, 0.1)
	_gaze = _gaze.normalized() if _gaze.length() > 0.1 else Vector3.LEFT
	if doing == "stab" and _spots[k].y > Farmyard.GROUND + 0.1:
		_step.visible = true
		soldier.on_rung = true
		# under his feet, and against the hay above them
		var head := Vector3(m.x - along.x * 0.15, _spots[k].y + 1.5, 0.3)
		var rung := Vector3(_spots[k].x + along.x * 0.2, _spots[k].y, 0.3)
		var foot := rung + (rung - head) / 1.5 * (rung.y - Farmyard.GROUND)
		var key := [foot, head]
		if _step.get_meta("key", []) != key:
			_step.set_meta("key", key)
			_step.mesh = HayProps.ladder(foot, head).mesh()
	if a.pose == "found" and not _struck:
		_struck = true
		if result.kind == "thunk":
			audio.play("knock")
			_dust.burst(result.at, Works.WOOD)
		elif result.kind == "fork":
			_dust.burst(result.at, HayStack.HAY)


## Where the points come to rest when they find the player: at a shoulder, and both of them clear of the head.
func _rest(dir: Vector3i, from: Vector3) -> Vector3:
	var at := hider.position
	if not hider.lying:
		if dir.y != 0:
			var side := -1.0 if from.x < at.x - 0.05 else 1.0
			return Vector3(at.x + side * past_head(0.21), shoulder(side).y, 0)
		var side := -signf(dir.x)
		var on := shoulder(side)
		return Vector3(at.x + side * past_head(0.12), minf(from.y, on.y - 0.12), 0)
	# stretched out, the head on the right
	if dir.y != 0:
		return at + Vector3(minf(from.x - at.x, 0.05 * SIZE - 0.2), 0.32 * SIZE, 0) * Vector3(1, 1, 0)
	if dir.x > 0:
		return Vector3(at.x - 0.47 * SIZE, from.y, 0) # the soles of the boots
	return Vector3(at.x + 0.14 * SIZE, at.y + 0.45 * SIZE + 0.2, 0) # over the head


func close_up(by: float) -> void:
	traces.fade_holes(1.0 - by)


## The points stop at a board, or at a coat.
func _hit_depth(f: Dictionary, depth: float) -> float:
	if not result.found or not result.kind in ["fork", "thunk"] or _stab_of[-1] < 0 and _last_stab() != f.from:
		return depth
	if _last_stab() == f.from:
		var long := float(result.path.size())
		return long - (0.88 if result.kind == "thunk" else 0.55)
	return depth


## How far in along this line the player begins. Far, when they are not on it.
func _way_to_seat(f: Dictionary) -> float:
	for k in 20:
		if (state as HaystackState).seat.has(f.from + f.dir * k):
			return float(k)
	return 99.0


func _last_depth() -> float:
	for k in range(result.frames.size() - 1, -1, -1):
		if not (result.frames[k].fork as Dictionary).is_empty():
			return maxf(0.1, result.frames[k].fork.depth)
	return 1.0


func _last_stab() -> Vector3i:
	for k in range(result.frames.size() - 1, -1, -1):
		if not (result.frames[k].fork as Dictionary).is_empty():
			return result.frames[k].fork.from
	return Vector3i(-1, -1, -1)


static func playhead_time() -> float:
	return Time.get_ticks_msec() * 0.001


func _walk_dog(dt: float, a: Dictionary, i: int, j: int, part: float, phase: String, speed: float) -> void:
	var here: bool = a.dog != null
	if here and not dog.visible:
		dog.place(_dogs[i])
		_was_dog = _dogs[i]
	dog.visible = here
	_leash.visible = here
	if here:
		var to := _dogs[i].lerp(_dogs[j], part) if result.frames[j].dog != null else _dogs[i]
		var step := (to - _was_dog) * Vector3(1, 0, 1)
		_was_dog = to
		var found: bool = a.pose == "found"
		if step.length() > 0.004:
			_dog_gaze = step.normalized()
		else:
			_dog_gaze = Vector3(1.0 if to.x < 8.0 else -1.0, 0, 0.25)
		var bored := _dog_yawns >= 0 and i >= _dog_yawns
		dog.mood = "yawn" if bored and step.length() < 0.004 else ""
		dog.act(dt, to, _dog_gaze, not bored, (found and result.kind == "scent") or dog.mood == "yawn", speed)
		var hand := soldier.hand_l()
		var way := dog.collar() - hand
		var up := way.normalized()
		var side := up.cross(Vector3.BACK).normalized()
		_leash.global_transform = Transform3D(Basis(side, way, side.cross(up)), hand)
		_sniffed -= dt * speed
		if phase == "search" and not found and _sniffed <= 0.0:
			_sniffed = 0.62
			audio.play("sniff", -4.0 if _dogs[i].z < -2.0 else 2.0)
		if found and phase == "search":
			_barks -= dt * speed
			if _barks <= 0.0:
				_barks = 1.25
				audio.play("bark")
	var scent: PackedFloat32Array = a.scent
	if scent != _trail:
		_trail = scent
		traces.set_scent(scent, 1.0)


## The cart backs in, and is filled one forkful at a time.
func _load_cart(a: Dictionary, b: Dictionary, i: int, part: float, phase: String) -> void:
	var first := -1
	var last := -1
	var side := -1.0
	var checks: Array = place.night_info(state.night, state.visit).checks
	for c in checks.size():
		if checks[c].kind == "cart":
			first = c
			side = -1.0 if checks[c].side == "left" else 1.0
	_cart.visible = first >= 0 and (a.check >= first or (a.check < 0 and i > 20))
	_clump.visible = false
	if not _cart.visible:
		return
	var came := 0
	for k in range(i, -1, -1):
		if result.frames[k].check == first and result.frames[k].pose == "walk" and result.frames[k].cart == 0.0:
			came = k
			break
	last = came
	while came > 0 and result.frames[came - 1].check == first and result.frames[came - 1].pose == "walk":
		came -= 1
	var in_ := smoothstep(0.0, 1.0, clampf((i + part - came) / maxf(1.0, last - came), 0.0, 1.0))
	var x := CART.x if side < 0.0 else 17.0 - CART.x
	_cart.position = Vector3(lerpf(x + side * 12.0, x, in_), CART.y, CART.z)
	_cart.rotation.y = 0.0 if side > 0.0 else PI
	var full := 1.0 if a.cart < 0.0 else maxf(0.0, lerpf(a.cart, maxf(b.cart, a.cart), part))
	var load_: Node3D = _cart.get_node("Load")
	load_.visible = full > 0.02
	load_.scale = Vector3(lerpf(0.55, 1.0, sqrt(full)), maxf(0.05, full), lerpf(0.6, 1.0, sqrt(full)))
	if _doing(i) != "fork":
		return
	# one forkful: into the hay, up, and over
	var turn := (i + part) / 4.5
	var t := fposmod(turn, 1.0)
	if a.pose == "found":
		t = 0.25
	elif int(turn) != _tossed and phase == "search":
		_tossed = int(turn)
		audio.play("pitch")
	var swing := smoothstep(0.32, 0.72, t) * (1.0 - smoothstep(0.88, 1.0, t))
	var feet := soldier.position
	var hands := feet + Vector3(0, 1.75, 0.35)
	var into := Vector3(-side * 0.95, 0.12 - 0.25 * smoothstep(0.0, 0.25, t), 0.05)
	var over := Vector3(side * 0.8, 0.95, -0.55)
	var up := Vector3(0, 1.0, 0.15)
	var aim := (into.lerp(up, smoothstep(0.0, 0.5, swing)) if swing < 0.5 else up.lerp(over, smoothstep(0.5, 1.0, swing))).normalized()
	_fork.visible = true
	_fork.scale = Vector3.ONE
	_shaft.scale.y = SHAFT
	var tip := hands + aim * 2.1
	if a.pose == "found" and (state as HaystackState).seat.has(result.at): # under them, and not into them
		tip = Vector3(hider.position.x + side * 0.35, maxf(hider.position.y - 0.4, Farmyard.GROUND + 0.1), FORK_Z)
		aim = (tip - hands).normalized()
	_fork.basis = HayStack._point(aim) * Basis.from_scale(Vector3(1, 0.55, 1))
	_fork.position = tip
	_gaze = Vector3(-side, 0, 0.2).lerp(Vector3(side * 0.7, 0, -0.6), smoothstep(0.3, 0.7, swing)).normalized()
	soldier.fork_at = 0.85
	soldier.push = 0.3 + 0.3 * sin(t * TAU)
	_clump.visible = t > 0.25 and t < 0.92 and a.pose != "found"
	var off := smoothstep(0.78, 0.92, t)
	_clump.position = _fork.position.lerp(_cart.position + Vector3(0, 2.0 + full * 1.2, 0), off) - Vector3(0, 0.2, 0)


func _process(dt: float) -> void:
	var to := 1.0 if result else 0.0
	if absf(_dim - to) > 0.001:
		_dim = lerpf(_dim, to, 1.0 - exp(-dt * 1.8))
		_set_dim(_dim)
	hider.carrying = _bundle.visible
	if _bundle.visible: # held against the chest
		_bundle.position = hider.position + (Vector3(0, 0.62, 0.72) if not hider.lying else Vector3(-0.25, 0.42, 0.55))
	if rig:
		_air.reach(rig.distance)


# --- The camera --------------------------------------------------------------------------------------------------

func guide(head: float, fast: bool) -> void:
	var i := mini(int(head), result.frames.size() - 1)
	var a := result.frames[i]
	var mine := me()
	var g := Farmyard.GROUND
	rig.pace = 0.9 if not fast else 2.0
	var low := Vector3(minf(mine.x - 1.4, _spots[i].x - 1.4), g, -0.5)
	var high := Vector3(maxf(mine.x + 1.4, _spots[i].x + 1.4), maxf(mine.y + 1.4, _spots[i].y + 3.4), -0.5)
	match _doing(i):
		"stab":
			var f: Dictionary = result.frames[_stab_of[i]].fork if _stab_of[i] >= 0 else {}
			if not f.is_empty():
				var tip := HayMarks.mouth(f.from, f.dir) + HayMarks.way(f.dir) * (float(a.fork.get("depth", 0.0)) + 1.0)
				low = low.min(tip)
				high = high.max(tip)
			rig.frame(low, high, 0.9, 0.12, 0.10)
		"poke":
			rig.frame(low, high, 0.9, 0.16, 0.14)
		"fork":
			rig.frame(Vector3(minf(low.x, CART.x - 2.4), g, -0.5), Vector3(maxf(high.x, 9.0), 6.5, -0.5), 0.8, 0.22, 0.13)
		"look":
			rig.frame(low, Vector3(high.x, maxf(high.y, 4.0), -0.5), 1.2, 0.2 if a.facing > 0 else 0.3, 0.12)
		_:
			if a.dog != null and _spots[i].z > -2.0:
				rig.frame(low, Vector3(high.x, maxf(high.y, 2.5), -0.5), 1.0, 0.16, 0.10)
			else:
				rig.frame(Vector3(minf(low.x, -3.0), g, -1), Vector3(maxf(high.x, 17.0), 8.0, -1), 0.8, 0.24, 0.16)
				if _spots[i].z < -2.5 and a.check >= 0: # out of sight. Only the one who listens is left to look at
					rig.lean_in(mine, mine, 0.62)
					rig.pace = 0.75 if not fast else 2.0


func show_giveaway() -> void:
	var r := SearchResult.new()
	r.found = true
	r.kind = "smoke" if result.kind == "scent" else result.kind # the same beads as for smoke
	r.at = result.at
	if not result.kind in ["fork", "thunk", "cart"] and result.path.size() > 2: # a fork shows its own way in, and at the cart he stands right there
		r.path = result.path
	marks.show_giveaway(r)
	match result.kind:
		"thunk":
			marks.ring_at(MeshKit.at(result.at) + Vector3(0, 0, 0.6))
		"cart":
			marks.ring_at(me() if (state as HaystackState).seat.has(result.at) else MeshKit.at(result.at) + Vector3(0, 0, 0.6))
		"scent":
			marks.ring_at(dog.position + Vector3(0, 0.7, 0))
		_:
			marks.ring_at(me())


func frame_result() -> void:
	var mine := me()
	var low := mine - Vector3(1.4, 1.4, 0)
	var high := mine + Vector3(1.4, 1.4, 0)
	if result.found:
		for p in result.path + ([result.at] as Array[Vector3i]):
			low = low.min(MeshKit.at(p) - Vector3(0.5, 0.5, 0))
			high = high.max(MeshKit.at(p) + Vector3(0.5, 0.5, 0))
		var last := _spots[-1]
		if last.z > -3.0:
			low = low.min(last - Vector3(0.8, 0, 0))
			high = high.max(last + Vector3(0.8, 3.0, 0))
			if last.x < mine.x: # clear of the list of checks
				low.x -= (high.x - low.x) * 0.28
		rig.pace = 2.2
	else:
		low = Vector3(minf(low.x, 0.0), Farmyard.GROUND, 0)
		high = Vector3(maxf(high.x, 17.0), 7.0, 0)
		rig.pace = 0.8
	low.z = -0.5
	high.z = -0.5
	rig.frame(low, high, 1.0, 0.18, 0.14)
