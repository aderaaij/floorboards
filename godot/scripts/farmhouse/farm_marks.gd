class_name FarmMarks
extends Node3D
## While a line of the evening's list is pointed at: where he walks, what he looks at, and how far down he can hear. All of it
## comes from the plan of the rules and from the state. What would give them away is warm; the rest is moonlight.

const EYE := 2.75 ## How high his eyes are, standing and sitting.
const EYE_SITS := 2.1
const SEATED: Array[StringName] = [&"sit", &"milk", &"again", &"turn"]

var caught: Array[StringName] = [] ## What he finds there as things are: "creak", "nail", "breath", or a clue. For the words, and for tests.

var _warm := ShaderMaterial.new()
var _cold := ShaderMaterial.new()
var _dark := ShaderMaterial.new()
var _made: Node3D
var _under: MeshKit ## A dark edge under every line, for the wall is as warm as the lines are.


func _init() -> void:
	for m: ShaderMaterial in [_dark, _cold, _warm]:
		m.shader = preload("res://shaders/mark.gdshader")
		m.set_shader_parameter("colour", Marks.WARM if m == _warm else Marks.COLD if m == _cold else Color(0.06, 0.06, 0.09, 0.62))
		m.render_priority = 6 if m == _warm else 5 if m == _cold else 4


func show_beat(room: FarmRoom, beat: Dictionary) -> void:
	caught.clear()
	if _made:
		_made.queue_free()
		_made = null
	if beat.is_empty():
		return
	_made = Node3D.new()
	add_child(_made)
	_under = MeshKit.new()
	var cold := MeshKit.new()
	var warm := MeshKit.new()
	var at := int(beat.at)
	var from := int(beat.get("from", at))
	_way(room, cold, warm, from, at, beat.path)
	var sits: bool = beat.id in SEATED
	var eye := Vector3(FarmRoom.board_x(at), EYE, FarmRoom.WALK)
	if sits:
		eye = room.spot(&"his_chair") + Vector3(0.15, EYE_SITS, 0)
	if not (beat.sees as Array).is_empty() or not (beat.clues as Array).is_empty():
		_eye(cold, eye)
	_floor(room, cold, warm, eye, beat.sees)
	_clues(room, cold, warm, eye, beat.clues)
	if beat.has("key"):
		_key(room, cold, warm)
	if int(beat.listens) >= 0:
		_ear(room, cold, warm, at, int(beat.listens))
	_mesh(_under, _dark)
	_mesh(cold, _cold)
	_mesh(warm, _warm)


## Where the chosen job would go: these boards of the floor, or, under them, whoever lies from this board on.
func show_aim(boards: Array, below: bool, good: bool) -> void:
	if _made:
		_made.queue_free()
		_made = null
	if boards.is_empty():
		return
	_made = Node3D.new()
	add_child(_made)
	_under = MeshKit.new()
	var kit := MeshKit.new()
	var wide := boards.size() * 0.5
	var x := FarmRoom.board_x(float(boards[0])) + wide - 0.5
	if below:
		_corners(kit, Vector3(x, FarmRoom.GROUND + 0.5, 0.04), Vector2(wide - 0.04, 0.46), Color.WHITE)
	else:
		_corners(kit, Vector3(x, 0.03, 0.05), Vector2(wide - 0.03, 0.2), Color.WHITE)
	_mesh(_under, _dark)
	_mesh(kit, _cold if good else _warm)


## While he listens: the same frame under the floor as in the evening. far: Visit.reach. at -1: he does not.
func show_ear(room: FarmRoom, at: int, far: int) -> void:
	if _made:
		_made.queue_free()
		_made = null
	if at < 0:
		return
	_made = Node3D.new()
	add_child(_made)
	_under = MeshKit.new()
	var cold := MeshKit.new()
	var warm := MeshKit.new()
	_ear(room, cold, warm, at, far)
	_mesh(_under, _dark)
	_mesh(cold, _cold)
	_mesh(warm, _warm)


func _mesh(kit: MeshKit, mat: ShaderMaterial) -> void:
	if kit.is_empty():
		return
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_made.add_child(m)


## Prints of his boots, two on a board, and every end that stands up on his way.
func _way(room: FarmRoom, cold: MeshKit, warm: MeshKit, from: int, at: int, path: Array) -> void:
	if from == at:
		return
	var way := signi(at - from)
	var steps := absi(at - from) * 2
	for i in steps:
		var x := FarmRoom.board_x(from) + way * (i + 0.5) * 0.5
		_print(cold, Vector3(x, 0.05, FarmRoom.WALK + (0.24 if i % 2 else -0.24)), way)
	var tip := Vector3(FarmRoom.board_x(at) + way * 0.10, 0.05, FarmRoom.WALK)
	for side: float in [-1.0, 1.0]:
		_strip(cold, tip, tip + Vector3(-way * 0.30, 0, side * 0.30), 0.045, Color.WHITE)
	for b: int in path:
		if not room.creaks(b):
			continue
		if not caught.has(&"creak"):
			caught.append(&"creak")
		var y := 0.20 # it calls out where it stands up
		for k in 3:
			var r := 0.30 + 0.17 * k
			for j in 6:
				var a0 := lerpf(PI * 0.25, PI * 0.75, j / 6.0)
				var a1 := lerpf(PI * 0.25, PI * 0.75, (j + 1) / 6.0)
				var c := Vector3(b + 0.5, y, 0.06)
				_line(warm, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, 0.034, Color(1, 1, 1, 1.0 - 0.2 * k))
		_round(warm, b + 0.03, b + 0.97, 0.03, 0.035, Color.WHITE)


## One boot, from above.
func _print(kit: MeshKit, at: Vector3, way: int) -> void:
	var c := Color(1, 1, 1, 1)
	var sole: Array[Vector2] = [Vector2(-0.02, 0.10), Vector2(0.10, 0.15), Vector2(0.19, 0.09), Vector2(0.19, -0.09), Vector2(0.10, -0.15), Vector2(-0.02, -0.10)] # broad, for the floor is seen from low
	for i in range(1, sole.size() - 1):
		kit.tri(at + Vector3(sole[0].x * way, 0, sole[0].y), at + Vector3(sole[i].x * way, 0, sole[i].y), at + Vector3(sole[i + 1].x * way, 0, sole[i + 1].y), Vector3.UP, c)
	kit.quad(at + Vector3(-0.17 * way, 0, 0.09), at + Vector3(-0.07 * way, 0, 0.10), at + Vector3(-0.07 * way, 0, -0.10), at + Vector3(-0.17 * way, 0, -0.09), Vector3.UP, c)


## The boards he looks at, as one field with a line round it, and the nails that shine in it.
func _floor(room: FarmRoom, cold: MeshKit, warm: MeshKit, eye: Vector3, sees: Array) -> void:
	if sees.is_empty():
		return
	var low := FarmRoom.BOARDS
	var high := -1
	for b: int in sees:
		if b >= 0 and b < FarmRoom.BOARDS:
			low = mini(low, b)
			high = maxi(high, b)
	if high < 0:
		return
	var y := 0.03
	cold.quad(Vector3(low, y, 0), Vector3(high + 1, y, 0), Vector3(high + 1, y, -3.6), Vector3(low, y, -3.6), Vector3.UP, Color(1, 1, 1, 0.20))
	_round(cold, low, high + 1, y, 0.035, Color(1, 1, 1, 0.95))
	for x: float in [low + 0.02, high + 0.98]:
		_dashes(cold, eye, Vector3(x, y, -0.02), 0.026, Color(1, 1, 1, 0.75))
	for b in range(low, high + 1):
		if room.shows_nails(b):
			if not caught.has(&"nail"):
				caught.append(&"nail")
			_round(warm, b + 0.06, b + 0.94, y + 0.01, 0.04, Color.WHITE)
			_line(warm, eye, Vector3(b + 0.5, 0.05, -0.05), 0.022, Color(1, 1, 1, 0.8))


func _clues(room: FarmRoom, cold: MeshKit, warm: MeshKit, eye: Vector3, clues: Array) -> void:
	for c: Variant in clues:
		var id := StringName(String(c))
		var lies := room.lies(id)
		var kit := warm if lies else cold
		var p := room.spot(id)
		var high := 0.0
		match id:
			&"cup":
				high = 0.12
			&"blanket":
				p += Vector3(0.36, 0, 0)
				high = 1.45
			_:
				high = 0.08
		var half := Vector2(0.24, 0.24) if id == &"cup" else Vector2(0.22, 0.66) if id == &"blanket" else Vector2(0.44, 0.24) if id == &"mitten" else Vector2(0.80, 0.26)
		p.y += high
		_corners(kit, p, half, Color(1, 1, 1, 1.0 if lies else 0.5))
		if lies:
			caught.append(id)
			_line(kit, eye, p + (eye - p).normalized() * half.y, 0.022, Color(1, 1, 1, 0.8))


## The key of his watch: how it rolls, where it falls, and what is seen through the crack by whoever looks after it.
func _key(room: FarmRoom, cold: MeshKit, warm: MeshKit) -> void:
	var covered := room.crack_covered()
	var was := FarmRoom.key_at(0.18, covered)
	for i in range(1, 15):
		var now := FarmRoom.key_at(lerpf(0.18, 0.6, i / 14.0), covered)
		if i % 2:
			_strip(cold if covered else warm, Vector3(was.x, 0.09, was.z), Vector3(now.x, 0.09, now.z), 0.055, Color.WHITE)
		was = now
	if covered:
		_corners(cold, was + Vector3(0, 0.10, 0), Vector2(0.2, 0.16), Color.WHITE)
		return
	if not caught.has(&"key"):
		caught.append(&"key")
	var crack := Vector3(FarmRoom.KEY_CRACK, 0.0, FarmRoom.WALK)
	_strip(warm, crack + Vector3(0, 0.03, -0.45), crack + Vector3(0, 0.03, 0.45), 0.075, Color.WHITE)
	var lies := FarmRoom.KEY_LIES
	_dashes(cold, crack, lies, 0.026, Color.WHITE)
	for i in 4: # a small star where it glints
		var d := Vector3(cos(i * PI / 4.0), sin(i * PI / 4.0), 0) * (0.22 if i % 2 == 0 else 0.12)
		_line(warm, lies - d, lies + d, 0.024, Color.WHITE)
	var seen := room.seen_below()
	if seen.is_empty():
		return
	var x0 := float(seen[0])
	var x1 := float(seen[seen.size() - 1] + 1)
	var y := FarmRoom.GROUND + 0.05
	var top := Vector3(FarmRoom.KEY_CRACK, FarmShell.UNDER, 0.02)
	cold.tri(top, Vector3(x0, y, 0.02), Vector3(x1, y, 0.02), Vector3.BACK, Color(1, 1, 1, 0.03))
	_line(cold, top, Vector3(x0, y, 0.03), 0.03, Color.WHITE)
	_line(cold, top, Vector3(x1, y, 0.03), 0.03, Color.WHITE)
	_line(cold, Vector3(x0, y, 0.03), Vector3(x1, y, 0.03), 0.03, Color.WHITE)
	for i in room.folk_count():
		var p := room.spot(StringName("folk_%d" % i))
		if p.x + 1.0 > x0 and p.x - 1.0 < x1:
			if not caught.has(&"seen"):
				caught.append(&"seen")
			_corners(warm, Vector3(p.x, p.y + 0.44, 0.04), Vector2(0.96, 0.42), Color.WHITE)


## How far under the floor he hears somebody breathe. The line is broken: only for as long as he listens.
func _ear(room: FarmRoom, cold: MeshKit, warm: MeshKit, at: int, far: int) -> void:
	var x0 := maxf(2.0, at - far)
	var x1 := minf(13.0, at + far + 1)
	var y0 := FarmRoom.GROUND + 0.04
	var y1 := FarmShell.UNDER - 0.03
	cold.quad(Vector3(x0, y0, 0.02), Vector3(x1, y0, 0.02), Vector3(x1, y1, 0.02), Vector3(x0, y1, 0.02), Vector3.BACK, Color(1, 1, 1, 0.035))
	for e: Array in [[x0, y0, x1, y0], [x1, y0, x1, y1], [x1, y1, x0, y1], [x0, y1, x0, y0]]:
		_dashes(cold, Vector3(e[0], e[1], 0.03), Vector3(e[2], e[3], 0.03), 0.03, Color(1, 1, 1, 0.9))
	for i in room.folk_count():
		var p := room.spot(StringName("folk_%d" % i))
		if maxf(0.0, maxf(p.x - 1.0 - at, at - p.x)) > far: # as the rules count it
			continue
		if not caught.has(&"breath"):
			caught.append(&"breath")
		_corners(warm, Vector3(p.x, p.y + 0.44, 0.04), Vector2(0.96, 0.42), Color.WHITE)


func _eye(kit: MeshKit, at: Vector3) -> void:
	var p := at + Vector3(0, 0, 0.5)
	for side: float in [-1.0, 1.0]:
		for i in 10:
			var a := -1.0 + i * 0.2
			var b := a + 0.2
			_line(kit, p + Vector3(a * 0.26, side * 0.13 * (1.0 - a * a), 0), p + Vector3(b * 0.26, side * 0.13 * (1.0 - b * b), 0), 0.022, Color.WHITE)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		kit.tri(p, p + Vector3(cos(a), sin(a), 0) * 0.075, p + Vector3(cos(b), sin(b), 0) * 0.075, Vector3.BACK, Color.WHITE)


## A frame that lies on the floor, as deep as the picture shows it.
func _round(kit: MeshKit, x0: float, x1: float, y: float, half: float, c: Color) -> void:
	var p: Array[Vector3] = [Vector3(x0, y, -0.02), Vector3(x1, y, -0.02), Vector3(x1, y, -3.6), Vector3(x0, y, -3.6)]
	_line(kit, p[0], p[1], half, c)
	_strip(kit, p[1], p[2], half, c)
	_line(kit, p[2], p[3], half, c)
	_strip(kit, p[3], p[0], half, c)


func _corners(kit: MeshKit, m: Vector3, half: Vector2, c: Color) -> void:
	var long := minf(half.x, half.y) * 0.75
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var p := m + Vector3(sx * half.x, sy * half.y, 0)
			_line(kit, p + Vector3(sx * 0.026, 0, 0), p - Vector3(sx * long, 0, 0), 0.026, c)
			_line(kit, p, p - Vector3(0, sy * long, 0), 0.026, c)


func _dashes(kit: MeshKit, a: Vector3, b: Vector3, half: float, c: Color) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / 0.24))
	for i in n:
		_line(kit, a.lerp(b, (i + 0.2) / n), a.lerp(b, (i + 0.8) / n), half, c)


## A flat line that faces the front.
func _line(kit: MeshKit, a: Vector3, b: Vector3, half: float, c: Color) -> void:
	var w := (b - a).normalized().cross(Vector3.BACK)
	if w.length() < 0.05:
		w = Vector3.RIGHT
	w = w.normalized() * half
	kit.quad(a - w, a + w, b + w, b - w, Vector3.BACK, c)
	var e := w * (1.0 + 0.022 / half)
	var l := (b - a).normalized() * 0.02
	_under.quad(a - e - l, a + e - l, b + e + l, b - e + l, Vector3.BACK, Color(1, 1, 1, c.a))


## And one that lies on the floor.
func _strip(kit: MeshKit, a: Vector3, b: Vector3, half: float, c: Color) -> void:
	var w := (b - a).normalized().cross(Vector3.UP).normalized() * half
	kit.quad(a - w, a + w, b + w, b - w, Vector3.UP, c)
	var e := w * (1.0 + 0.022 / half)
	_under.quad(a - e, a + e, b + e, b - e, Vector3.UP, Color(1, 1, 1, c.a))
