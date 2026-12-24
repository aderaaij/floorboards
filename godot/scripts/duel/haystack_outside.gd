class_name HaystackOutside
extends OutsideView
## The haystack with its skin on. Its front lies before the grid, tile for tile. A line into it begins at the edge that is
## nearest to the mouse: from the left, from the right or from above.

const SIZE := 2.1
const REST := Vector3(-2.3, Farmyard.GROUND, 1.8)
const LIFT := 0.2 ## Of what is drawn on the hay: clear of the stalks.
const MARKS: Array[int] = [0, 62, 175] ## How disturbed the three steps of outside() look.
const TORN := 190
const FORK_Z := 0.35
const SHAFT := 5.0

var yard: Farmyard
var hay: OutsideHay
var dog: DogFigure

var _wide := 0
var _foot := 0 ## The first row of the ground.
var _whole := PackedByteArray() ## The grid of a stack that nobody has been at.
var _now := PackedByteArray() ## The same, as far as he knows it.
var _loose := PackedByteArray()
var _marks := PackedByteArray()
var _shell := {} ## The tiles that he sees from outside, as Vector2i.
var _carts := [0, 0]
var _heaps: Array[MeshInstance3D] = []
var _fork: Node3D
var _shaft: MeshInstance3D
var _step: MeshInstance3D
var _cart: Node3D
var _leash: MeshInstance3D
var _planks: MeshInstance3D
var _counts: Array[Label3D] = []
var _grid_of := PackedByteArray() ## The hay that the quiet grid was drawn on.
var _nose := Vector3.ZERO ## Where the dog is wanted.
var _dog_gaze := Vector3.RIGHT
var _sniffs := true
var _sits := false


func open(place_id: String, rig_: CameraRig, audio_: GameAudio) -> void:
	_light()
	yard = Farmyard.new()
	add_child(yard)
	yard.set_clock(0.0, -1.0, false)
	hay = OutsideHay.new()
	add_child(hay)
	var fresh := HaystackPlace.new().new_game() as HaystackState # nobody's stack, only for its outline
	_wide = fresh.width
	_whole = fresh.grid
	hay.build(fresh.width, fresh.height, fresh.grid)
	_foot = hay.stack.floor_row
	_learn({})
	hay.show_hay(_now.duplicate(), _loose, _marks, true)
	soldier = SoldierFigure.new()
	add_child(soldier)
	soldier.scale = Vector3.ONE * SIZE
	soldier.light.omni_range = 16.0
	soldier.power = 10.0
	dog = DogFigure.new()
	add_child(dog)
	dog.scale = Vector3.ONE * SIZE
	dog.visible = false
	_make_tools()
	_stand_at(REST)
	_gaze = Vector3(0.8, 0, -0.4)
	super(place_id, rig_, audio_)
	audio.night("yard")
	_warm([_fork, _cart, _step])


func _make_tools() -> void:
	_fork = Node3D.new()
	add_child(_fork)
	var through := ShaderMaterial.new() # how far in it is can be seen through the hay
	through.shader = preload("res://shaders/xray.gdshader")
	through.set_shader_parameter("colour", Color(1.0, 0.86, 0.62, 0.75))
	var iron := HayProps.matte()
	iron.next_pass = through
	HayProps.instance(HayProps.fork(), iron, _fork)
	_shaft = HayProps.instance(HayProps.shaft(), iron, _fork)
	_shaft.position.y = HayProps.SHAFT
	_shaft.scale.y = SHAFT
	_step = HayProps.instance(MeshKit.new(), HayProps.matte(), self)
	_cart = HayProps.cart()
	add_child(_cart)
	var kit := MeshKit.new()
	kit.bar(Vector3.ZERO, Vector3(0, 1, 0), 0.022, 0.022, 5, Color("8d8168"))
	_leash = HayProps.instance(kit, HayProps.matte(), self)
	for i in 2: # what the hider had left in his arms
		var heap := HayProps.instance(HayProps.mound(Vector3(0.95, 0.75, 0.9), 8 + i, 110), HayProps.hay(0.16), self)
		heap.visible = false
		_heaps.append(heap)
	_planks = HayProps.instance(MeshKit.new(), HayProps.matte(), self)
	for n: Node3D in [_fork, _step, _cart, _leash]:
		n.visible = false


func _light() -> void:
	var env := Diorama.night_air()
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color("2c3e50")
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.0
	env.ambient_light_energy = 0.34
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("c9d8ee")
	moon.light_energy = 0.8
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 75.0
	moon.shadow_blur = 1.8
	moon.shadow_bias = 0.05
	moon.shadow_normal_bias = 2.0
	add_child(moon)
	moon.look_at_from_position(Vector3(-9, 13, 12), Vector3.ZERO)


func _stage() -> Array:
	return [Vector3(-3.0, -3.4, 0.5), Vector3(19.0, 7.0, 0.5), 0.14, 0.16]


func _figure() -> float:
	return SIZE


# --- What is known -----------------------------------------------------------------------------------------------

func _changing() -> Array[String]:
	return ["dig", "cart"]


func _index(p: Vector2i) -> int:
	return p.y * _wide + p.x


## The stack as it looks from outside, with hay wherever nobody has looked, and laid open where he dug.
func _learn(o: Dictionary) -> void:
	_now = _whole.duplicate()
	_loose.resize(_now.size())
	_loose.fill(0)
	_marks.resize(_now.size())
	_marks.fill(0)
	_shell = {}
	_carts = o.get("carts", [0, 0])
	for k in 2:
		for n: int in _carts[k] * DuelHaystack.CART_COLUMNS:
			for y in _foot:
				_now[_index(Vector2i(1 + n if k == 0 else _wide - 2 - n, y))] = HaystackState.Tile.OPEN
	for t: Array in o.get("open", []):
		_now[_index(Vector2i(t[0], t[1]))] = HaystackState.Tile.OPEN
	for t: Array in o.get("boards", []):
		_now[_index(Vector2i(t[0], t[1]))] = HaystackState.Tile.BOARD
		_shell[Vector2i(t[0], t[1])] = true
	for t: Array in o.get("hay", []):
		var i := _index(Vector2i(t[0], t[1]))
		_now[i] = HaystackState.Tile.HAY
		_marks[i] = MARKS[t[2]]
		_loose[i] = 1 if t[2] else 0
		_shell[Vector2i(t[0], t[1])] = true


## The hay that he had in his hands is torn, and a hollow or a board that he dug up lies open.
func _lay_open(p: Vector2i, what: String) -> void:
	var i := _index(p)
	if _now[i] == HaystackState.Tile.OPEN:
		return
	match what:
		"hollow":
			_now[i] = HaystackState.Tile.OPEN
		"wood":
			_now[i] = HaystackState.Tile.BOARD
		_:
			_marks[i] = TORN
			_loose[i] = 1


func _on_stack(p: Vector2i) -> bool:
	return _now[_index(p)] != HaystackState.Tile.OPEN or _shell.has(p)


func show_book(book_: RefCounted) -> void:
	super(book_)
	_clear_answers()
	var o: Dictionary = book.outsides.get(id, {})
	_learn(o)
	var facts := _facts()
	var c := OutsideChalk.new(hay.point, LIFT)
	for n in _counts:
		n.queue_free()
	_counts.clear()
	var tags: Array[Array] = []
	for p: Vector2i in facts:
		if not _on_stack(p):
			continue
		var f: Dictionary = facts[p]
		if f.method == "dig":
			_lay_open(p, f.is)
			if f.is == "loose":
				tags.append([p, f])
		elif f.method == "stab":
			tags.append([p, f])
	if hider == null:
		hay.show_hay(_now.duplicate(), _loose, _marks, false)
	for t in tags:
		if not _by_the_hole(t[0]):
			_pin(c, t[0], t[1])
	for h: Dictionary in book.history: # how many tiles of a soft line were none
		if h.action.place == id and h.action.method == "stab" and h.reply.film.soft > 0 and not h.reply.found:
			@warning_ignore("integer_division")
			var k: int = h.reply.film.length / 2
			var p := Vector2i(h.reply.clues[k].at[0], h.reply.clues[k].at[1])
			if facts.get(p, {}).get("is", "") == "soft" and not _by_the_hole(p):
				_count(p, h.reply.film.soft, 0.45 if facts[p].old else 1.0)
	for t: Array in o.get("holes", []):
		_chalk_hole(c, t)
	_chalk_scent(c)
	_signs.mesh = c.kit.mesh()
	var heap: Array = o.get("heap", [0, 0])
	for k in 2:
		_heaps[k].visible = heap[k] > 0
		var edge := _edges()
		_heaps[k].position = Vector3(edge.x - 0.6 if k == 0 else edge.y + 0.6, Farmyard.GROUND, 0.2)
		_heaps[k].scale = Vector3.ONE * (0.45 + 0.17 * heap[k])
	_drop_planks()
	if o.get("seen", false) and hider == null:
		_show_seen(o)


## A small slate pinned to the hay, with what the fork felt there.
func _pin(c: OutsideChalk, p: Vector2i, f: Dictionary) -> void:
	var mid := Vector2(p) + Vector2(0.5, 0.5)
	c.fade = 0.45 if f.old and f.is != "wood" else 1.0
	if f.is == "hay":
		c.disc(mid, 0.13, Color(0.05, 0.075, 0.11, 0.6))
	else:
		c.disc(mid, 0.4, Color(0.05, 0.075, 0.11, 0.72))
	var over := OutsideChalk.new(hay.point, LIFT + 0.05)
	over.kit = c.kit
	over.fade = c.fade
	over.sign_(mid, f.is)
	c.fade = 1.0


## A number in the middle of a line.
func _count(p: Vector2i, n: int, strong: float) -> void:
	for old in _counts:
		if old.get_meta("tile") == p:
			return
	var label := Label3D.new()
	label.text = str(n)
	label.font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	label.font_size = 64
	label.pixel_size = 0.0062
	label.modulate = Color(OutsideChalk.PALE, strong)
	label.outline_size = 0
	label.shaded = false
	label.render_priority = 3
	label.position = hay.point(Vector2(p) + Vector2(0.5, 0.5), LIFT + 0.12)
	label.set_meta("tile", p)
	add_child(label)
	_counts.append(label)


## Nothing is pinned to hay that was thrown aside.
func _by_the_hole(p: Vector2i) -> bool:
	if hider == null or not book.found or not book.history[-1].reply.film.has("at"):
		return false
	var at: Array = book.history[-1].reply.film.at
	return absi(p.x - int(at[0])) < 3 and absi(p.y - int(at[1])) < 3


## Two slots where the fork went in.
func _chalk_hole(c: OutsideChalk, t: Array) -> void:
	var l := _line(t, 1)
	if l.is_empty() or _by_the_hole(l.tiles[0]):
		return
	var way: Vector2 = l.way
	var side := way.orthogonal()
	for s: float in [-0.17, 0.17]:
		var from: Vector2 = l.mouth + side * s
		c.line(from + way * 0.04, from + way * 0.46, 0.1, Color(0.03, 0.03, 0.03, 0.92))


## What the dog made of it, at the foot of the stack on the side where it pulled.
func _chalk_scent(c: OutsideChalk) -> void:
	var l := _last("dog")
	if l.is_empty():
		return
	var film: Dictionary = l.reply.film
	var edge := _edges()
	var at := Vector2(edge.x + 1.0 if film.side == "left" else edge.y - 1.0 if film.side == "right" else (edge.x + edge.y) * 0.5, _foot - 0.55)
	c.fade = 0.45 if l.old else 1.0
	for k in maxi(1, film.level):
		var mid := at + Vector2(k * (0.75 if film.side == "left" else -0.75), 0)
		c.disc(mid, 0.38, Color(0.05, 0.075, 0.11, 0.72))
		c.sign_(mid, "scent" if film.level else "no_scent")
	c.fade = 1.0


## Boards that went down with a load of hay stay behind.
func _drop_planks() -> void:
	var kit := MeshKit.new()
	var edge := _edges()
	for h: Dictionary in book.history:
		if h.action.place != id or h.action.method != "cart" or h.reply.film.wood == 0:
			continue
		var left: bool = h.action.at == "left"
		for k in mini(5, 2 * h.reply.film.wood):
			var turn := Basis(Vector3.UP, (MeshKit.rnd(k, 5) - 0.5) * 1.1)
			var at := Vector3(edge.x - 1.5 if left else edge.y + 1.5, Farmyard.GROUND + 0.07 + k * 0.1, 1.6 - 0.15 * k)
			kit.box(Transform3D(turn, at), Vector3(1.7, 0.09, 0.3), HayProps.WOOD * (0.8 + 0.3 * MeshKit.rnd(k, 6)), 0.02, k)
	_planks.mesh = kit.mesh()


## The left and the right side of what stands there, in columns.
func _edges() -> Vector2:
	return Vector2(1 + _carts[0] * DuelHaystack.CART_COLUMNS, _wide - 1 - _carts[1] * DuelHaystack.CART_COLUMNS)


func _show_seen(o: Dictionary) -> void:
	var at := Vector3(-0.2, Farmyard.GROUND, 1.0)
	if not o.open.is_empty():
		at = hay.point(Vector2(o.open[0][0] + 0.5, o.open[0][1] + 1.0), 0.0)
	hider = HiderFigure.new()
	add_child(hider)
	hider.grow(_figure())
	hider.place_at(at, true)


# --- Lines -------------------------------------------------------------------------------------------------------

## The line that an aim stands for, in the grid: where it meets the stack, which way it goes, and its tiles. Empty when it
## misses everything.
func _line(at: Array, count: int) -> Dictionary:
	var step := Vector2i(0, 1) if at[1] == 0 else Vector2i(1, 0) if at[0] == 0 else Vector2i(-1, 0)
	var p := Vector2i(at[0], at[1])
	while not _shell.has(p):
		p += step
		if p.x < 0 or p.x >= _wide or p.y >= _foot:
			return {}
	var tiles: Array[Vector2i] = []
	var q := p
	while tiles.size() < count and q.x > 0 and q.x < _wide - 1 and q.y < _foot:
		tiles.append(q)
		q += step
	return {"mouth": Vector2(p) + Vector2(0.5, 0.5) - Vector2(step) * 0.5, "way": Vector2(step), "tiles": tiles}


func aim_under(mouse: Vector2, method: String) -> Variant:
	if method == "dog":
		return null
	var at: Variant = hay.hit(rig.project_ray_origin(mouse), rig.project_ray_normal(mouse))
	if at == null:
		return null
	if method == "cart":
		var edge := _edges()
		if at.y < -1.0 or at.y > _foot + 0.6 or at.x < edge.x - 2.5 or at.x > edge.y + 2.5:
			return null
		return "left" if at.x < (edge.x + edge.y) * 0.5 else "right"
	return line_at(at)


## The line whose beginning is nearest to a point of the grid, also when the point is beside the stack or above it.
func line_at(at: Vector2) -> Variant:
	var best: Variant = null
	var near := 99.0
	var x := floori(at.x)
	var y := floori(at.y)
	var tries: Array[Array] = []
	if y >= 1 and y < _foot:
		tries.append([0, y])
		tries.append([_wide - 1, y])
	if x >= 1 and x < _wide - 1:
		tries.append([x, 0])
	for t in tries:
		var l := _line(t, 1)
		if l.is_empty():
			continue
		var d := absf((at - (l.mouth as Vector2)).dot(l.way))
		if d < near:
			near = d
			best = t
	return best


func hover(method: String, aim: Variant, ok: bool) -> void:
	var ask := [method, aim, ok]
	if ask == _asked:
		return
	_asked = ask
	var none: bool = method == "" or busy or (aim == null and not (method == "dog" and ok))
	_aim.visible = not none
	_grid.visible = not none and method != "dog"
	if none:
		return
	if _grid.visible:
		_draw_grid()
	_aim_mat.set_shader_parameter("colour", WARM if ok else Color(0.62, 0.7, 0.76, 0.6))
	var c := OutsideChalk.new(hay.point, LIFT + 0.05)
	match method:
		"dog":
			var edge := _edges()
			var y := _foot - 0.25
			for s: float in [-1.0, 1.0]: # along the foot, both ways
				var tip := Vector2(edge.x - 0.2 if s < 0.0 else edge.y + 0.2, y)
				c.dashes(Vector2((edge.x + edge.y) * 0.5, y), tip, 0.09, Color.WHITE)
				c.arrow(tip + Vector2(s * 0.3, 0), Vector2(s, 0), 0.5, Color.WHITE)
		"cart":
			_draw_cart(c, aim, ok)
		_:
			_draw_line(c, aim, method, ok)
	_aim.mesh = c.kit.mesh()


func _draw_line(c: OutsideChalk, aim: Array, method: String, ok: bool) -> void:
	var l := _line(aim, DuelHaystack.REACH if method == "stab" else DuelHaystack.DIG_DEPTH)
	if l.is_empty():
		return
	var tiles: Array[Vector2i] = l.tiles
	var low := Vector2(tiles[0]).min(Vector2(tiles[-1]))
	var high := Vector2(tiles[0]).max(Vector2(tiles[-1])) + Vector2.ONE
	var way: Vector2 = l.way
	var mouth: Vector2 = l.mouth
	if ok:
		for k in tiles.size(): # it fades as it gets deeper
			c.box(Vector2(tiles[k]) + Vector2(0.03, 0.03), Vector2(tiles[k]) + Vector2(0.97, 0.97), Color(1, 1, 1, lerpf(0.24, 0.1, k / 7.0)))
	c.frame(low, high, 0.07, Color(1, 1, 1, 1.0 if ok else 0.7))
	c.line(mouth - way * 1.35, mouth - way * 0.45, 0.16, Color.WHITE)
	c.arrow(mouth - way * 0.05, way, 0.55, Color.WHITE)
	if ok:
		var end := mouth + way * (tiles.size() - 0.35)
		c.dashes(mouth + way * 0.25, end, 0.06, Color(1, 1, 1, 0.9))
		c.arrow(end + way * 0.1, way, 0.3, Color.WHITE)


func _draw_cart(c: OutsideChalk, side: String, ok: bool) -> void:
	var edge := _edges()
	var from := edge.x if side == "left" else edge.y - DuelHaystack.CART_COLUMNS
	for x in range(int(from), int(from) + DuelHaystack.CART_COLUMNS):
		for y in _foot:
			var p := Vector2i(x, y)
			if not _on_stack(p):
				continue
			if ok:
				c.box(Vector2(p) + Vector2(0.03, 0.03), Vector2(p) + Vector2(0.97, 0.97), Color(1, 1, 1, 0.2))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := p + d
				if q.y < _foot and q.x >= from and q.x < from + DuelHaystack.CART_COLUMNS and q.y >= 0 and _on_stack(q):
					continue
				var m := Vector2(p) + Vector2(0.5, 0.5) + Vector2(d) * 0.5
				var u := Vector2(d).orthogonal() * 0.52
				c.line(m - u, m + u, 0.08, Color.WHITE)
	var s := -1.0 if side == "left" else 1.0
	var start := Vector2(edge.x if side == "left" else edge.y, 6.5) + Vector2(s * 0.2, 0)
	c.line(start, start + Vector2(s * 1.0, 0), 0.18, Color.WHITE)
	c.arrow(start + Vector2(s * 1.6, 0), Vector2(s, 0), 0.65, Color.WHITE)


func _draw_grid() -> void:
	if _grid_of == _now:
		return
	_grid_of = _now.duplicate()
	var c := OutsideChalk.new(hay.point, LIFT)
	for y in range(1, _foot):
		for x in range(1, _wide - 1):
			var p := Vector2i(x, y)
			if not _on_stack(p):
				continue
			c.line(Vector2(x, y), Vector2(x + 1, y), 0.03, Color(1, 1, 1, 0.26))
			c.line(Vector2(x, y), Vector2(x, y + 1), 0.03, Color(1, 1, 1, 0.26))
			if x + 1 >= _wide - 1 or not _on_stack(p + Vector2i(1, 0)):
				c.line(Vector2(x + 1, y), Vector2(x + 1, y + 1), 0.03, Color(1, 1, 1, 0.26))
	_grid.mesh = c.kit.mesh()


# --- Films -------------------------------------------------------------------------------------------------------

func play_action(action: Dictionary, reply: Dictionary) -> void:
	_begin_film()
	match action.method:
		"stab":
			await _stab(action.at, reply)
		"dog":
			await _smell(reply)
		"dig":
			await _dig(action.at, reply)
		"cart":
			await _load(action.at, reply)
	if reply.found:
		_found(reply)
	else:
		_retire()
		_look_home()
		_hear(reply)
	_end_film()


func _mid(p: Vector2i) -> Vector3:
	return hay.point(Vector2(p) + Vector2(0.5, 0.5), LIFT)


static func _flat(at: Vector2, z := 0.0) -> Vector3:
	return Vector3(at.x, 7.0 - at.y, z)


func _top(x: int) -> float:
	if x < 0 or x >= _wide:
		return Farmyard.GROUND
	for y in _foot:
		if _now[y * _wide + x] != HaystackState.Tile.OPEN:
			return 7.0 - y
	return Farmyard.GROUND


## Beside the stack, a few rungs up when it is high in the side, or on top of it.
func _take_place(l: Dictionary) -> void:
	var m := _flat(l.mouth)
	var way: Vector2 = l.way
	var tiles: Array[Vector2i] = l.tiles
	_step.visible = false
	var end := _flat(l.mouth + way * tiles.size())
	_look(m.min(end) - Vector3(3.6, 2.6, 0), m.max(end) + Vector3(3.6, 3.4, 0), 0.1, 0.12)
	if way.y > 0.0:
		var x := tiles[0].x
		var side := 1.0 if x * 2 <= _wide else -1.0
		var at := Vector3(m.x + side * 1.05, maxf(_top(x + int(side)), _top(x) - 1.0), -0.55)
		await _come(at, at + Vector3(side * 1.6, -0.4, -0.6), 0.4)
		_gaze = Vector3(-side, 0, 0.3)
		_pose = "poke"
		soldier.set_down = Vector3(0.3, 0.52, -0.12)
		return
	var low := m.y - 2.0 <= Farmyard.GROUND + 0.1
	var at := Vector3(m.x - way.x * (1.95 if low else 1.25), maxf(Farmyard.GROUND, m.y - 2.0), 0.6)
	if not low:
		var head := Vector3(m.x - way.x * 0.15, at.y + 1.5, 0.6)
		var rung := Vector3(at.x + way.x * 0.2, at.y, 0.6)
		_step.mesh = HayProps.ladder(rung + (rung - head) / 1.5 * (rung.y - Farmyard.GROUND), head).mesh()
		_step.visible = true
	var foot := Vector3(at.x - way.x * 0.6, Farmyard.GROUND, at.z)
	await _come(foot, foot - Vector3(way.x * 2.4, 0, -0.6), 0.35)
	if not low:
		await _go(at, 0.3, "climb")
	else:
		_to = at
	_gaze = Vector3(way.x, 0, 0.1)
	_pose = "stab"
	soldier.set_down = Vector3(0.5, 0.13, -0.25) if low else Vector3(0.3, 0.52, -0.12)


## The fork with its points so many tiles into a line.
func _thrust(l: Dictionary, depth: float) -> void:
	var way: Vector2 = l.way
	var along := Vector3(way.x, -way.y, 0)
	var across := Vector3(-along.y, along.x, 0)
	_fork.visible = true
	_fork.position = _flat(l.mouth, FORK_Z) + along * depth
	_fork.basis = Basis(-across, along, Vector3.BACK) if along.x > 0.0 or along.y < 0.0 else Basis(across, along, Vector3.FORWARD)
	_shaft.scale.y = maxf(SHAFT, depth + 1.4 + HayProps.SHAFT + 1.4)
	soldier.push = clampf(depth / 5.0, 0.0, 1.0)
	soldier.fork_at = clampf((_flat(l.mouth).y - soldier.position.y) / SIZE, 0.2, 1.1)


func _stab(at: Array, reply: Dictionary) -> void:
	var l := _line(at, _wide)
	if l.is_empty():
		return
	await _take_place(l)
	var film: Dictionary = reply.film
	var tiles: Array[Vector2i] = l.tiles
	var deep: float = film.length + (0.12 if film.end == "wood" else 0.45 if film.end == "you" else 0.0)
	await _during(0.22, func(t: float) -> void: _thrust(l, -0.35 - 0.6 * sin(t * PI * 0.5)))
	await _hold()
	audio.play("stab")
	_burst(_flat(l.mouth, 0.6), HayStack.HAY)
	# loose hay does not slow it down: it goes in with a rush
	await _during(0.16 + deep * (0.075 if film.soft == 0 else 0.045), func(t: float) -> void: _thrust(l, lerpf(-0.95, deep, 1.0 - pow(1.0 - t, 2.0))))
	var tip := _mid(tiles[clampi(film.length - (0 if film.end in ["wood", "you"] else 1), 0, tiles.size() - 1)])
	if film.end == "wood":
		audio.play("knock")
		_answer("wood", tip)
		_rings(tip, OutsideChalk.OCHRE, 1.7, 2)
		await _during(0.25, func(t: float) -> void: _thrust(l, deep + sin(t * 40.0) * 0.05 * (1.0 - t)))
	elif film.end != "you":
		if film.soft:
			audio.play("give")
			_answer("soft", tip)
		else:
			audio.play("hay", 1.0)
			_answer("hay", tip, 2.2)
	if film.end == "you":
		audio.play("move", 4.0)
		return
	for c: Dictionary in reply.clues:
		if c["is"] != "wood" and _mid(Vector2i(c.at[0], c.at[1])) != tip:
			_answer(c["is"], _mid(Vector2i(c.at[0], c.at[1])), 1.1)
	await _during(0.62)
	await _during(0.24, func(t: float) -> void: _thrust(l, lerpf(deep, -0.9, t * t)))
	_fork.visible = false


func _dig(at: Array, reply: Dictionary) -> void:
	var l := _line(at, DuelHaystack.DIG_DEPTH)
	if l.is_empty():
		return
	await _take_place(l)
	var clues: Array = reply.clues
	var strokes := maxi(2, ceili(clues.size() / 2.0))
	_thrust(l, -0.6)
	await _hold()
	for k in strokes:
		var deep := minf(clues.size(), k * 2.0 + 2.0)
		await _during(0.13, func(t: float) -> void: _thrust(l, lerpf(-0.6, deep, t)))
		audio.play("pitch")
		for n in range(k * 2, mini(clues.size(), k * 2 + 2)):
			var p := Vector2i(clues[n].at[0], clues[n].at[1])
			var what: String = clues[n]["is"]
			_burst(_mid(p), Works.WOOD if what == "wood" else HayStack.HAY)
			if what != "hay":
				audio.play("knock" if what == "wood" else "give", -3.0)
				_answer(what, _mid(p), 1.7)
			_lay_open(p, what)
		hay.show_hay(_now.duplicate(), _loose, _marks, false)
		await _during(0.17, func(t: float) -> void: _thrust(l, lerpf(deep, -0.6, t)))
	if reply.film.wood == 0 and reply.film.soft == 0 and not reply.found:
		_answer("hay", _mid(Vector2i(clues[-1].at[0], clues[-1].at[1])), 2.2)
	if not reply.found:
		await _during(0.7)
	_fork.visible = false


# --- The dog -----------------------------------------------------------------------------------------------------

func _take_hold() -> void:
	if _fork.visible:
		soldier.grip(_fork.position, _fork.basis.y, 0.3)
	elif dog and dog.visible:
		soldier.hold(soldier.to_global(Vector3(-0.2, 0.6, 0.2)))


func _lead(dt: float) -> void:
	dog.act(dt, _nose, _dog_gaze, _sniffs, _sits, 1.6)
	var hand := soldier.hand_l()
	var way := dog.collar() - hand
	var up := way.normalized()
	var side := up.cross(Vector3.BACK).normalized()
	_leash.global_transform = Transform3D(Basis(side, way, side.cross(up)), hand)


## Along the front with its nose down, and then to where the scent is, or nowhere.
func _smell(reply: Dictionary) -> void:
	var film: Dictionary = reply.film
	var edge := _edges()
	var g := Farmyard.GROUND
	var z := 3.4
	_step.visible = false
	_look(Vector3(edge.x - 2.6, g - 0.2, 1.0), Vector3(edge.y + 2.6, 5.0, 1.0), 0.1, 0.13)
	_stand_at(Vector3(edge.x - 1.9, g, z + 0.6))
	_nose = Vector3(edge.x - 0.2, g, z - 0.4)
	dog.place(_nose)
	dog.visible = true
	_leash.visible = true
	_sniffs = true
	_sits = false
	_pose = "walk"
	var middle := (edge.x + edge.y) * 0.5
	var from := _nose.x
	var sniffed := [0]
	await _during(1.25, func(t: float) -> void: # all the way along, whatever comes of it
		var x := lerpf(from, edge.y + 0.2, t)
		_dog_gaze = Vector3(1, 0, -0.5)
		_gaze = Vector3(1, 0, 0)
		_nose = Vector3(x, g, z - 0.4)
		_to = Vector3(x - 1.8, g, z + 0.6)
		if int(t * 4.0) != sniffed[0]:
			sniffed[0] = int(t * 4.0)
			audio.play("sniff", 3.0))
	await _hold()
	if film.level == 0:
		_pose = "look"
		_sniffs = false
		_sits = true
		dog.mood = "yawn"
		_dog_gaze = Vector3(0.1, 0, 1)
		_answer("no_scent", Vector3(_nose.x, g + 2.6, z), 2.2)
		audio.play("sniff", -6.0)
		await _during(0.95)
	else:
		var left: bool = film.side == "left"
		var goal := Vector3(edge.x + 0.9 if left else edge.y - 0.9, g, 2.2)
		_dog_gaze = Vector3(-1 if left else 1, 0, -0.3)
		_gaze = _dog_gaze
		var start := _nose
		await _during(0.5 if left else 0.25, func(t: float) -> void:
			_nose = start.lerp(goal, t)
			_to = _nose + Vector3(1.8 if left else -1.8, 0, 1.0))
		_pose = "look"
		_dog_gaze = Vector3(0.2 if left else -0.2, 0, -1)
		_sits = film.level == 2
		if _sits:
			audio.play("bark")
		else:
			audio.play("sniff", 4.0)
		for k: int in film.level:
			_answer("scent", goal + Vector3((1.0 if left else -1.0) * k * 1.3, 2.4, 0.6), 2.2)
		await _during(0.45)
		if _sits:
			audio.play("bark", -1.0)
		else:
			audio.play("sniff", 4.0)
		await _during(0.55)
	dog.visible = false
	_leash.visible = false


# --- The cart ----------------------------------------------------------------------------------------------------

func _load(side: String, reply: Dictionary) -> void:
	var left := side == "left"
	var s := -1.0 if left else 1.0
	var edge := _edges()
	var x0 := edge.x if left else edge.y
	var g := Farmyard.GROUND
	_step.visible = false
	var low := Vector3(minf(x0, x0 + s * 7.0) if left else x0 - 7.0, g - 0.2, 0)
	var high := Vector3(x0 + 7.0 if left else maxf(x0, x0 + s * 7.0), 6.4, 0)
	_look(low, high, 0.16 if left else 0.08, 0.14)
	var stop := Vector3(x0 + s * 4.4, g, -1.4)
	_cart.visible = true
	_cart.rotation.y = PI if left else 0.0
	var full: Node3D = _cart.get_node("Load")
	full.visible = false
	var feet := Vector3(x0 + s * 1.3, g, 1.0)
	_stand_at(feet + Vector3(s * 2.0, 0, 1.0))
	_go(feet, 0.45)
	audio.play("creak", -2.0)
	await _during(0.5, func(t: float) -> void: _cart.position = stop + Vector3(s * 9.0 * (1.0 - smoothstep(0.0, 1.0, t)), 0, 0))
	_pose = "stab"
	soldier.set_down = Vector3(0.5, 0.13, -0.25)
	var clues: Array = reply.clues
	await _hold()
	for k in DuelHaystack.CART_COLUMNS:
		var x := int(x0) + k if left else int(x0) - 1 - k
		var mouth := Vector2(x if left else x + 1, 8.1)
		var l := {"mouth": mouth, "way": Vector2(-s, 0)}
		_gaze = Vector3(-s, 0, 0.1)
		_to = Vector3(x + 0.5 + s * 1.8, g, 1.0)
		await _during(0.16, func(t: float) -> void: _thrust(l, lerpf(-0.6, 1.0, t)))
		audio.play("pitch")
		var stopped := false
		for c: Dictionary in clues:
			if int(c.at[0]) != x:
				continue
			var p := Vector2i(x, c.at[1])
			if c["is"] != "hay":
				_answer(c["is"], _mid(p), 1.7)
				audio.play("knock" if c["is"] == "wood" else "give", -4.0)
			if p.y % 2 == 0:
				_burst(_mid(p), HayStack.HAY)
		if reply.found and reply.film.at[0] == x:
			stopped = true
		if stopped:
			break
		for y in _foot:
			_now[_index(Vector2i(x, y))] = HaystackState.Tile.OPEN
			_shell.erase(Vector2i(x, y))
		hay.show_hay(_now.duplicate(), _loose, _marks, false)
		full.visible = true
		full.scale = Vector3.ONE * lerpf(0.5, 1.0, (k + 1) / 3.0)
		await _during(0.26, func(t: float) -> void: _thrust(l, lerpf(1.0, -1.4, t)))
	_fork.visible = false
	if reply.found:
		return
	if reply.film.soft == 0 and reply.film.wood == 0:
		_answer("hay", Vector3(x0 - s * 1.5, 0.5, 1.4), 2.2)
	_pose = "look"
	await _during(0.35)
	_roll_off(stop, s)
	await _during(0.35)


func _roll_off(stop: Vector3, s: float) -> void:
	var mine := _turn
	await _during(0.8, func(t: float) -> void:
		if mine == _turn:
			_cart.position = stop + Vector3(s * 14.0 * t * t, 0, 0))
	if mine == _turn:
		_cart.visible = false


# --- The end -----------------------------------------------------------------------------------------------------

## The hay is thrown aside in front of whoever it is.
func _found(reply: Dictionary) -> void:
	var at := Vector2i(reply.film.at[0], reply.film.at[1])
	audio.play("pitch", 3.0)
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var p := at + d
		if p.x > 0 and p.x < _wide - 1 and p.y > 0 and p.y < _foot:
			_burst(_mid(p), HayStack.HAY)
			_now[_index(p)] = HaystackState.Tile.OPEN
	hay.show_hay(_now.duplicate(), _loose, _marks, false)
	_fork.visible = false
	var face := _flat(Vector2(at) + Vector2(0.5, 0.25))
	_reveal(Vector3(face.x, maxf(face.y, Farmyard.GROUND + 0.6 * SIZE), -0.5))


func _retire() -> void:
	var mine := _turn
	_fork.visible = false
	soldier.push = 0.0
	if _to.y > Farmyard.GROUND + 0.3 and _step.visible:
		await _go(Vector3(_to.x, Farmyard.GROUND, _to.z), 0.25, "climb")
	if mine != _turn:
		return
	_step.visible = false
	await _come(REST, REST + Vector3(-2.6, 0, 0.6), 0.6)
	if mine == _turn:
		_pose = "look"
		_gaze = Vector3(0.8, 0, -0.4)
		if book and not book.history.is_empty():
			soldier.does("shrug")


func _process(dt: float) -> void:
	super(dt)
	if dog and dog.visible:
		_lead(dt)


## Over the field, and once along it with the lantern.
func arrive() -> void:
	_begin_film()
	_look(Vector3(-5.0, -3.6, 0.5), Vector3(20.0, 8.5, 0.5), 0.34, 0.2, 9.0)
	rig.snap()
	_stand_at(Vector3(-6.0, Farmyard.GROUND, 4.0))
	_look_home(2.6)
	await _go(REST, 1.0)
	_pose = "look"
	_gaze = Vector3(0.8, 0, -0.4)
	await _during(0.2)
	_end_film()
	if book and not book.history.is_empty():
		_hear(book.history[-1].reply)


func leave() -> void:
	_begin_film()
	if _to.distance_to(REST) > 4.0:
		_stand_at(REST)
	await _go(_to + Vector3(-3.6, 0, 1.4), 0.6)
	_end_film()
