class_name Village
extends Node3D
## The picture behind the title and the choice of a place: a village at night, with the name of the game standing on a floor
## of boards in the meadow before it. A soldier walks round the letters with his lantern, and somebody sits among them, every
## time somewhere else. When he comes they slip behind the letter and under the floor, and his boots go over their head: the
## player sees them and he does not.
## It has a world of its own, see FrontScreen.

const WORD: Array[String] = ["F", "l", "o", "o", "r", "b", "o", "a", "r", "d", "s"]
const CAPS := 2.75 ## How tall the F is.
const LIFT := 1.3 ## How high the floor lies that the letters stand on: room for somebody under it.
const DEEP := 0.42
const FLOOR_BACK := -2.3
const FLOOR_FRONT := 2.3
const HALF := 9.1 ## From the middle of the floor to where it ends.
const FARM := "farmhouse" ## Not one of Place: it has a scene of its own.
const FARM_SCENE := "res://scenes/farmhouse.tscn"
const FARM_TURN := 0.1
const FARM_SIZE := Vector3(5.6, 5.0, 4.2)
const PLACES: Dictionary[String, Vector3] = {"well": Vector3(-13.5, 0, -14.6), "barrel": Vector3(-2.4, 0, -20.5), "haystack": Vector3(12.4, 0, -14.5), "horse": Vector3(4.0, 0, -13.0), FARM: Vector3(-9.7, 0, -20.4)}
const TALL: Dictionary[String, float] = {"well": 4.4, "barrel": 5.2, "haystack": 5.4, "horse": 5.0, FARM: 5.0}
## For a place this picture has never heard of: something under a cloth, here.
const SPARE: Array[Vector3] = [Vector3(-6.2, 0, -12.8), Vector3(-19.0, 0, -12.6), Vector3(18.5, 0, -12.0)]

static var more: Array[String] = ["farmhouse"] ## Places to show besides those of Place, for trying them out.
const PACE := 1.75
## Round the letters, over the boards: before them to the right, behind them to the left.
const ROUND: Array[Vector3] = [Vector3(-12.5, 0, 1.75), Vector3(-9.9, 0, 1.75), Vector3(-8.9, LIFT, 1.75), Vector3(8.6, LIFT, 1.75), Vector3(8.8, LIFT, 0.8), Vector3(8.8, LIFT, -0.9), Vector3(8.6, LIFT, -1.5), Vector3(-8.9, LIFT, -1.5), Vector3(-9.9, 0, -1.5), Vector3(-12.5, 0, -1.5)]
const START := 3.2 ## Where on it he is when the title opens: on the boards, at the first letters.
## And through the village, when that is what is looked at.
const STREET: Array[Vector3] = [Vector3(-17, 0, -10.6), Vector3(-6, 0, -11.2), Vector3(5, 0, -10.6), Vector3(17, 0, -9.6), Vector3(17, 0, -8.4), Vector3(4, 0, -9.2), Vector3(-7, 0, -9.6), Vector3(-17, 0, -9.2)]

signal ducked ## The player found them.

var camera: Camera3D
var soldier: SoldierFigure
var hider: HiderFigure
var above := false ## Looking down on the village.
var spot := 0 ## Which letter they are hiding at.

var spots: Dictionary[String, Vector3] = {} ## Where each place stands.

var _moon: DirectionalLight3D
var _env: Environment
var _letters: Array[Dictionary] = [] ## {node, box: AABB, x}
var _smoke: Array[MeshInstance3D] = []
var _sitter: Node3D ## Whose shadow is at the table of the farmhouse.
var _lamps: Dictionary[String, OmniLight3D] = {}
var _up := 0.0 ## 0: before the letters, 1: above the village.
var _woke := 0.0 ## From the dark of the first moment to moonlight.
var _way := START ## How far round he is, in metres.
var _halt := 0.0
var _halted := -1
var _to_spot := -1
var _at := Vector3.ZERO
var _hurry := 0.0
var _look_at := "" ## The place that is pointed at.
var _peek := 0.0
var _peek_at := ""
var _time := 0.0


func _ready() -> void:
	var spare := 0
	for id: String in Place.all_ids() + (([FARM] as Array[String]) if has_farm() else ([] as Array[String])) + more:
		if spots.has(id):
			continue
		if PLACES.has(id):
			spots[id] = PLACES[id]
		else:
			spots[id] = SPARE[spare % SPARE.size()]
			spare += 1
	_sky()
	_ground()
	_houses()
	_landmarks()
	_plants()
	_title()
	soldier = SoldierFigure.new()
	add_child(soldier)
	soldier.scale = Vector3.ONE * 1.3
	soldier.power = 6.0
	soldier.light.omni_range = 11.0
	soldier.light.shadow_enabled = Graphics.level > Graphics.LOW
	soldier.place(_on_path(ROUND, _way))
	hider = HiderFigure.new()
	add_child(hider)
	hider.scale = Vector3.ONE * 1.18
	spot = randi() % WORD.size()
	_at = _peek_spot(spot)
	hider.place_at(_at, true)
	camera = Camera3D.new()
	Ink.on(camera)
	camera.near = 0.3
	camera.far = 400.0
	add_child(camera)
	camera.current = true
	if Settings.get_value("calm"):
		_woke = 1.0
	_aim()


static func has_farm() -> bool:
	return ResourceLoader.exists(FARM_SCENE)


static func _flat(tint: Color = Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/matte.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("mask_mode", 0)
	m.set_shader_parameter("cut_z", 1000.0) # nothing is cut open here
	return m


func _add(kit: MeshKit, mat: Material = null, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat if mat else _flat()
	parent.add_child(m)
	return m


# --- The night ---------------------------------------------------------------------------------------------------

func _sky() -> void:
	_env = Diorama.night_air()
	_env.ambient_light_energy = 0.4
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.fog_enabled = true
	_env.fog_light_color = Color("2c3e50")
	_env.fog_density = 0.006
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color("c4d6f0")
	_moon.shadow_enabled = true
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_moon.directional_shadow_max_distance = 70.0
	_moon.shadow_blur = 0.6
	_moon.shadow_normal_bias = 1.6
	add_child(_moon)
	_moon.look_at_from_position(Vector3(-13, 12, 9), Vector3.ZERO)


static func _height(x: float, z: float) -> float:
	var far := smoothstep(-24.0, -60.0, z) + smoothstep(22.0, 50.0, absf(x))
	return far * (2.6 + sin(x * 0.11) * 1.6 + sin(x * 0.05 + z * 0.09) * 1.8)


func _ground() -> void:
	var kit := MeshKit.new()
	var step := 2.6
	for j in 40:
		for i in 54:
			var x := -70.0 + i * step
			var z := 22.0 - j * step
			var p: Array[Vector3] = []
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var q := Vector2(x + c.x * step, z - c.y * step)
				p.append(Vector3(q.x, _height(q.x, q.y), q.y))
			var tone := Color("31463f").lerp(Color("2b3d42"), clampf(-z / 50.0, 0.0, 1.0))
			kit.tri(p[0], p[1], p[2], Vector3.UP, tone * (0.86 + 0.24 * MeshKit.rnd(i, j)))
			kit.tri(p[0], p[2], p[3], Vector3.UP, tone * (0.86 + 0.24 * MeshKit.rnd(i, j, 2)))
	_add(kit).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the street, and a path to each place
	var road := MeshKit.new()
	_path(road, [Vector2(-40, -11.5), Vector2(-17, -9.9), Vector2(-6, -10.4), Vector2(5, -9.9), Vector2(17, -9.0), Vector2(40, -10.5)], 1.5)
	_path(road, [Vector2(-11.5, -10.0), Vector2(-12.3, -12.6)], 0.8)
	_path(road, [Vector2(0.6, -10.0), Vector2(-0.4, -14.0), Vector2(-2.0, -17.6)], 0.9)
	_path(road, [Vector2(11.5, -9.5), Vector2(11.9, -12.0)], 0.8)
	_add(road, _flat(Color("8197a3"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in 3: # hills
		var far := 75.0 + r * 40.0
		var hill := MeshKit.new()
		var last := Vector3.ZERO
		for i in 70:
			var x := -190.0 + i * 5.6
			var p := Vector3(x, 5.0 + r * 5.0 + (sin(x * 0.03 + r * 2.4) * 3.0 + sin(x * 0.071 + r) * 1.3) * (1.0 + r * 0.3), -far)
			if i:
				hill.quad(last, p, p + Vector3(0, -40, 4), last + Vector3(0, -40, 4), Vector3.BACK, Color.WHITE)
			last = p
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
		mat.albedo_color = [Color("16222e"), Color("1a2936"), Color("203142")][r]
		_add(hill, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _path(kit: MeshKit, line: Array[Vector2], wide: float) -> void:
	var points := PackedVector2Array()
	for i in line.size() - 1:
		for k in 8:
			points.append(line[i].cubic_interpolate(line[i + 1], line[maxi(0, i - 1)], line[mini(line.size() - 1, i + 2)], k / 8.0))
	points.append(line[-1])
	for i in points.size() - 1:
		var side := (points[i + 1] - points[i]).normalized().orthogonal() * wide * 0.5
		var a := points[i]
		var b := points[i + 1]
		var at := func(p: Vector2) -> Vector3: return Vector3(p.x, _height(p.x, p.y) + 0.03, p.y)
		kit.quad(at.call(a - side), at.call(a + side), at.call(b + side), at.call(b - side), Vector3.UP, Color.WHITE * (0.4 + 0.08 * MeshKit.rnd(i, 3)))


# --- The village -------------------------------------------------------------------------------------------------

## at: the middle of its floor. size: along the ridge, to the ridge, and across.
static func _house(kit: MeshKit, at: Vector3, turn: float, size: Vector3, seed_: int, barn: bool = false) -> void:
	var t := Transform3D(Basis(Vector3.UP, turn), at)
	var wall := size.y * 0.52
	var plaster := (Color("77777a") if not barn else Color("4e4743")) * (0.85 + 0.3 * MeshKit.rnd(seed_, 1))
	var beam := Color("3c3634")
	kit.box(t.translated_local(Vector3(0, wall / 2, 0)), Vector3(size.x, wall, size.z), plaster)
	kit.box(t.translated_local(Vector3(0, 0.15, 0)), Vector3(size.x + 0.12, 0.3, size.z + 0.12), Color("59646c"), 0.04, seed_)
	for s: float in [-1.0, 1.0]: # the gables
		var x := s * size.x / 2
		kit.tri(t * Vector3(x, wall, -size.z / 2), t * Vector3(x, wall, size.z / 2), t * Vector3(x, size.y, 0), t.basis * Vector3(s, 0, 0), plaster * 0.94)
		for z: float in [-size.z / 2, size.z / 2]:
			kit.box(t.translated_local(Vector3(x, wall / 2, z)), Vector3(0.2, wall, 0.2), beam, 0.03, seed_ + 2)
		# shingles, a little uneven
		var across := Vector2(size.z / 2 + 0.35, size.y - wall + 0.22)
		var slope := atan2(across.y, across.x)
		var rows := 5
		var many := int(size.x / 0.75) + 1
		for row in rows:
			for k in many:
				var f := (row + 0.5) / rows
				var p := Vector3(lerpf(-size.x / 2 - 0.2, size.x / 2 + 0.2, (k + 0.5) / many), size.y + 0.1 - across.y * f, s * across.x * f)
				var tone := 0.74 + 0.34 * MeshKit.rnd(k, row, seed_ + int(s))
				kit.box(t * Transform3D(Basis(Vector3.RIGHT, s * slope), p), Vector3((size.x + 0.4) / many * 0.97, 0.08, across.length() / rows * 1.14),
					Color("4f5e6b") * tone, 0.05, seed_ * 31 + k * 7 + row)
	if barn:
		kit.box(t.translated_local(Vector3(0, wall * 0.42, size.z / 2)), Vector3(size.x * 0.34, wall * 0.84, 0.1), Color("23262c"))
		return
	kit.box(t.translated_local(Vector3(size.x * 0.28, size.y + 0.1, -size.z * 0.12)), Vector3(0.5, 1.3, 0.5), Color("5d6268"), 0.06, seed_ + 5)
	kit.box(t.translated_local(Vector3(-size.x * 0.08, 0.85, size.z / 2 + 0.02)), Vector3(0.8, 1.6, 0.12), beam * 1.3, 0.02, seed_ + 6)
	for w in 2:
		var p := Vector3(size.x * (-0.33 if w == 0 else 0.24), wall * 0.58, size.z / 2 + 0.01)
		kit.box(t.translated_local(p), Vector3(0.72, 0.72, 0.06), Color("131a24"))
		var ajar := 0.5 if MeshKit.rnd(seed_, w, 8) > 0.6 else 0.06
		for s: float in [-1.0, 1.0]: # shutters: everybody has closed them, or nearly
			var hinge := Transform3D(Basis(Vector3.UP, -s * ajar * 1.4), p + Vector3(s * 0.38, 0, 0.05))
			kit.box(t * hinge.translated_local(Vector3(-s * 0.19, 0, 0)), Vector3(0.37, 0.78, 0.05), Color("5a6f70") * (0.8 + 0.3 * MeshKit.rnd(seed_, w)), 0.02, seed_ + w)


func _houses() -> void:
	var kit := MeshKit.new()
	var list := [[Vector3(-6.4, 0, -14.6), 0.12, Vector3(5, 4.6, 4)], [Vector3(5.8, 0, -14.8), -0.15, Vector3(4.6, 4.8, 3.8)],
		[Vector3(-17.8, 0, -17.6), 0.4, Vector3(5.4, 4.6, 4.2)], [Vector3(-9.0, 0, -22.5), -0.1, Vector3(6, 5.4, 4.4)],
		[Vector3(9.8, 0, -23.0), 0.2, Vector3(5.6, 4.9, 4.2)], [Vector3(-15.4, 0, -26.5), 0.25, Vector3(5, 4.6, 4)],
		[Vector3(3.6, 0, -29.5), 0.05, Vector3(5.4, 4.8, 4)], [Vector3(-3.8, 0, -31.0), -0.3, Vector3(4.6, 4.6, 4)], [Vector3(18.4, 0, -24.8), -0.35, Vector3(5, 4.6, 4)]]
	for i in list.size():
		var taken := false # a place may want the ground of a house
		for id in spots:
			taken = taken or (spots[id] - (list[i][0] as Vector3)).length() < 3.6 or (id == FARM and i in [0, 3])
		if taken:
			continue
		_house(kit, list[i][0], list[i][1], list[i][2], i * 3 + 1)
	_house(kit, Vector3(18.6, 0, -16.6), -0.55, Vector3(8.0, 7.0, 5.6), 40, true)
	_house(kit, Vector3(1.6, 0, -24.0), 0.0, Vector3(8.4, 6.4, 5.0), 50) # the inn, behind its barrel
	_add(kit)


func _landmarks() -> void:
	# the well
	var kit := MeshKit.new()
	var mid := spots.well
	var stone := Color("8b9aa4")
	for row in 3:
		for k in 12:
			var turn := Basis(Vector3.UP, TAU * (k + row * 0.5) / 12)
			kit.box(Transform3D(turn, mid + turn * Vector3(0, 0.22 + row * 0.4, -1.3)), Vector3(0.7, 0.39, 0.42), stone * (0.7 + 0.32 * MeshKit.rnd(k, row, 5)), 0.09, row * 20 + k)
	kit.lathe(Transform3D(Basis.IDENTITY, mid), [Vector2(1.15, 0.7), Vector2(0.01, 0.69)], 12, Color("0c1017"))
	var wood := Color("a08d70")
	for x: float in [-1.3, 1.3]:
		kit.box(Transform3D(Basis.IDENTITY, mid + Vector3(x, 1.9, 0)), Vector3(0.2, 3.4, 0.2), Color("65594b"), 0.03, 3)
	kit.bar(mid + Vector3(-1.5, 2.7, 0), mid + Vector3(1.75, 2.7, 0), 0.1, 0.1, 8, wood)
	kit.bar(mid + Vector3(-0.35, 2.7, 0), mid + Vector3(0.35, 2.7, 0), 0.17, 0.17, 8, Color("b5a98e"))
	kit.bar(mid + Vector3(0, 2.7, 0.1), mid + Vector3(0, 0.7, 0.1), 0.035, 0.035, 5, Color("b5a98e"))
	for s: float in [-1.0, 1.0]:
		for row in 3:
			for k in 6:
				kit.box(Transform3D(Basis(Vector3.RIGHT, s * 0.62), mid + Vector3(-1.65 + k * 0.66, 4.35 - row * 0.35, s * (0.3 + row * 0.5))), Vector3(0.63, 0.08, 0.7),
					wood * (0.72 + 0.28 * MeshKit.rnd(k, row, int(s) + 4)), 0.05, k * 9 + row)
	# the barrel, as tall as the inn's door is not
	mid = spots.barrel
	var profile := PackedVector2Array()
	for i in 9:
		var t := i / 4.0 - 1.0
		profile.append(Vector2(1.95 - 0.42 * t * t, 0.35 + (t + 1.0) * 2.1))
	for s in 18:
		for i in 8:
			var a := TAU * s / 18
			var b := TAU * (s + 1) / 18
			var p := func(turn: float, r: Vector2) -> Vector3: return mid + Vector3(cos(turn) * r.x, r.y, sin(turn) * r.x)
			var way := Vector3(cos((a + b) / 2), 0, sin((a + b) / 2))
			kit.quad(p.call(a, profile[i]), p.call(b, profile[i]), p.call(b, profile[i + 1]), p.call(a, profile[i + 1]), way, Color("8f6f52") * (0.72 + 0.34 * MeshKit.rnd(s, 2)))
	for h: float in [0.7, 1.55, 3.35, 4.2]:
		var t := (h - 0.35) / 2.1 - 1.0
		var r := 1.95 - 0.42 * t * t + 0.05
		kit.lathe(Transform3D(Basis.IDENTITY, mid), [Vector2(r, h - 0.1), Vector2(r, h + 0.1)], 18, Color("56636e"))
	kit.lathe(Transform3D(Basis.IDENTITY, mid), [Vector2(1.5, 4.42), Vector2(0.01, 4.42)], 18, Color("6d5541"))
	kit.box(Transform3D(Basis(Vector3.FORWARD, 0.2), mid + Vector3(1.1, 4.62, 0)), Vector3(1.5, 0.12, 1.3), Color("8a6a4c"), 0.04, 2) # the hatch, pushed aside
	kit.lathe(Transform3D(Basis.IDENTITY, mid), [Vector2(0.75, 4.44), Vector2(0.01, 4.44)], 10, Color("14101a"))
	kit.bar(mid + Vector3(0, 1.0, 1.75), mid + Vector3(0, 1.0, 2.35), 0.1, 0.08, 7, Color("a9b0ae"))
	kit.bar(mid + Vector3(0, 1.0, 2.28), mid + Vector3(0, 0.72, 2.28), 0.07, 0.07, 7, Color("a9b0ae"))
	for i in 3: # small ones, waiting
		var b := mid + Vector3(2.7 + (i % 2) * 1.05, 0, 0.9 - i * 0.8)
		kit.lathe(Transform3D(Basis.IDENTITY, b), [Vector2(0.36, 0.0), Vector2(0.48, 0.55), Vector2(0.36, 1.1), Vector2(0.01, 1.1)], 10, Color("77593f"), 1.0, 0.15)
	_add(kit)
	# the stack
	mid = spots.haystack
	var straw := HayProps.hay(0.02)
	straw.set_shader_parameter("hay", Color(0.72, 0.65, 0.47))
	for part: Array in [[Vector3(3.0, 2.6, 2.4), Vector3(0, -0.1, 0), 3, 150], [Vector3(2.2, 3.2, 1.8), Vector3(0.1, 1.5, 0), 8, 110], [Vector3(1.2, 1.0, 1.0), Vector3(-3.1, -0.1, 1.1), 5, 50]]:
		var m := HayProps.instance(HayProps.mound(part[0], part[2], part[3]), straw, self)
		m.position = mid + part[1]
	var pole := MeshKit.new()
	pole.bar(mid + Vector3(0.1, 4.2, 0), mid + Vector3(0.2, 5.6, 0), 0.07, 0.05, 6, Color("65594b"))
	pole.bar(mid + Vector3(3.6, 0.0, 1.6), mid + Vector3(2.5, 3.0, 1.0), 0.06, 0.05, 6, wood) # a fork, left where it was
	_add(pole)
	if spots.has("horse"):
		_horse(spots.horse)
	if spots.has(FARM):
		_farm(spots[FARM])
	for id in spots:
		if not PLACES.has(id):
			_covered(spots[id])
	for id in spots:
		var l := OmniLight3D.new()
		l.light_color = Color("a9cdf2")
		l.omni_range = 9.0
		l.light_energy = 0.0
		l.position = spots[id] + Vector3(-1.5, 6.0, 5.0)
		add_child(l)
		_lamps[id] = l


## The horse itself, as it is in its own nights, only small. It is boarded up on this side, but for one gap to look out of.
func _horse(mid: Vector3) -> void:
	const SMALL := 0.4
	var body := HorseBody.new()
	add_child(body)
	body.dress(1)
	body.scale = Vector3.ONE * SMALL
	body.basis = (Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.UP, 0.1)).scaled(Vector3.ONE * SMALL) # a little on its back wheels, or one would only see its crown
	body.position = mid - body.basis * Vector3(6.0, HorseBody.GROUND, -1.6)
	var boards := MeshKit.new()
	var board := func(from: float, to: float, top: float, z: float, seed_: int) -> void:
		BarrelBody.beam(boards, Vector3(from, top - 0.96, z), Vector3(to, top, z + 0.12), 0, 0.0, MeshKit.rnd(seed_, 5))
	for row in 6: # across everything that is open towards us
		var in_ := 0.55 if row in [0, 5] else 0.0
		board.call(0.5 + in_, 4.3 if row in [1, 2, 3] else 6.0, 3.0 - row * 0.99, 0.03, row)
		board.call(7.6 if row in [1, 2, 3] else 6.05, 11.5 - in_, 3.0 - row * 0.99, 0.03, row + 20)
	for row in 4: # and the neck and the head, behind the eye
		board.call([9.4, 9.4, 8.8, 7.8][row], [12.6, 13.9, 13.9, 12.7][row], 7.0 - row * 0.99, -0.2, row + 40)
	HayProps.instance(boards, body.outer, body)
	var rope := MeshKit.new() # nobody is pulling at the moment
	rope.bar(mid + Vector3(2.5, 0.5, 1.0), mid + Vector3(3.7, 0.06, 1.5), 0.045, 0.045, 5, Color("a99b7c"))
	rope.bar(mid + Vector3(3.7, 0.06, 1.5), mid + Vector3(4.5, 0.05, 1.1), 0.045, 0.045, 5, Color("a99b7c"))
	_add(rope)


## The only house with a light on. Somebody sits at the table, and nobody can see from here who.
func _farm(mid: Vector3) -> void:
	var t := Transform3D(Basis(Vector3.UP, FARM_TURN), mid)
	var kit := MeshKit.new()
	_house(kit, mid, FARM_TURN, FARM_SIZE, 70)
	var front := FARM_SIZE.z / 2
	var beam := Color("4a423d")
	# the hatch of the cellar, open a hand's width
	kit.box(t.translated_local(Vector3(-0.2, 0.12, front + 0.75)), Vector3(1.7, 0.24, 1.3), Color("59646c"), 0.05, 3)
	kit.box(t.translated_local(Vector3(-0.2, 0.245, front + 0.75)), Vector3(1.4, 0.02, 1.05), Color("0c1017"))
	kit.box(t * Transform3D(Basis(Vector3.BACK, 1.15), Vector3(-1.25, 0.72, front + 0.75)), Vector3(1.15, 0.08, 1.1), Color("8a6a4c"), 0.03, 4)
	# the frame of the window, and a bench under it
	var pane := Vector3(FARM_SIZE.x * 0.25, 1.42, front + 0.09)
	for s: float in [-1.0, 1.0]:
		kit.box(t.translated_local(pane + Vector3(s * 0.94, 0, 0.02)), Vector3(0.12, 1.42, 0.12), beam, 0.02, 5)
		kit.box(t.translated_local(pane + Vector3(0, s * 0.68, 0.02)), Vector3(2.0, 0.12, 0.12), beam, 0.02, 6)
		kit.box(t.translated_local(pane + Vector3(s * 1.4, 0, 0.0)), Vector3(0.74, 1.4, 0.07), Color("5a6f70"), 0.02, 7)
	_add(kit)
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.disable_fog = true
	lit.albedo_color = Color("f0d9ab")
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.8, 1.28)
	glass.mesh = quad
	glass.material_override = lit
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.transform = t.translated_local(pane)
	add_child(glass)
	var dark := lit.duplicate() as StandardMaterial3D
	dark.albedo_color = Color("2a2329")
	var table := MeshKit.new() # with a jug and a glass on it
	table.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0.012)), Vector3(1.78, 0.27, 0.01), Color.WHITE)
	table.box(Transform3D(Basis.IDENTITY, Vector3(0.52, -0.24, 0.012)), Vector3(0.2, 0.3, 0.01), Color.WHITE)
	table.box(Transform3D(Basis.IDENTITY, Vector3(0.16, -0.3, 0.012)), Vector3(0.1, 0.16, 0.01), Color.WHITE)
	_add(table, dark, glass)
	_sitter = Node3D.new()
	glass.add_child(_sitter)
	_sitter.position = Vector3(-0.38, -0.4, 0.0)
	var man := MeshKit.new()
	man.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0.014)), Vector3(0.17, 0.2, 0.004), 6, 12, Color.WHITE)
	man.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0.014)), Vector3(0.36, 0.34, 0.004), 6, 12, Color.WHITE)
	_add(man, dark, _sitter)
	var spill := OmniLight3D.new()
	spill.light_color = Color("f0d9ab")
	spill.light_energy = 1.1
	spill.omni_range = 4.2
	add_child(spill)
	spill.position = t * (pane + Vector3(0, 0.1, 1.2))
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = fade
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 64
	soft.height = 64
	var puff := QuadMesh.new()
	puff.size = Vector2(1.5, 1.5)
	for i in 10:
		var p := MeshInstance3D.new()
		p.mesh = puff
		var grey := StandardMaterial3D.new()
		grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		grey.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		grey.billboard_keep_scale = true
		grey.albedo_texture = soft
		grey.albedo_color = Color("8fa3b3", 0.0)
		p.material_override = grey
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_smoke.append(p)


## Smoke from the chimney, and whoever sits there leans over the table now and then.
func _live_farm() -> void:
	if not _sitter:
		return
	var t := Transform3D(Basis(Vector3.UP, FARM_TURN), spots[FARM])
	var top := t * Vector3(FARM_SIZE.x * 0.28, FARM_SIZE.y + 0.8, -FARM_SIZE.z * 0.12)
	for i in _smoke.size():
		var age := fposmod(_time * 0.11 + float(i) / _smoke.size(), 1.0)
		_smoke[i].position = top + Vector3(age * age * 2.6 + sin(_time * 0.5 + i) * 0.12 * age, age * 3.4, -age * 0.5)
		_smoke[i].scale = Vector3.ONE * lerpf(0.35, 1.5, age)
		(_smoke[i].material_override as StandardMaterial3D).albedo_color.a = 0.34 * smoothstep(0.0, 0.12, age) * (1.0 - age)
	var lean := smoothstep(0.55, 0.95, sin(_time * 0.45))
	_sitter.position.x = -0.38 + lean * 0.13
	_sitter.rotation.z = -lean * 0.16


func _covered(mid: Vector3) -> void:
	var kit := MeshKit.new()
	kit.ball(Transform3D(Basis.IDENTITY, mid), Vector3(1.9, 2.6, 1.6), 6, 9, Color("6f7b80"), 0.22, 4)
	for x: float in [-1.3, 0.2, 1.4]:
		kit.box(Transform3D(Basis(Vector3.UP, x), mid + Vector3(x, 0.15, 1.5)), Vector3(0.5, 0.4, 0.4), Color("59646c"), 0.1, int(x * 5.0))
	_add(kit)


func _many(path: String, places: Array[Transform3D], tint: Color, texture: String) -> void:
	var mesh := Scenery.model(path)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i].scaled_local(Vector3.ONE / mesh.get_aabb().size.y))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	var mat := _flat(tint)
	mat.set_shader_parameter("palette", load("res://assets/models/" + texture))
	mat.set_shader_parameter("recolour", 1.0)
	inst.material_override = mat
	add_child(inst)


func _plants() -> void:
	var kinds: Array[String] = ["tree_pine_orange_large", "tree_pine_orange_medium", "tree_pine_orange_small"]
	for k in 3:
		var places: Array[Transform3D] = []
		for i in 90:
			var x := -62.0 + MeshKit.rnd(i, k, 1) * 124.0
			var z := -12.0 - MeshKit.rnd(i, k, 2) * 48.0
			if absf(x) < 23.0 and z > -34.0:
				continue
			places.append(Transform3D(Basis(Vector3.UP, MeshKit.rnd(i, k, 4) * TAU).scaled(Vector3.ONE * (4.5 + 3.5 * MeshKit.rnd(i, k, 3))), Vector3(x, _height(x, z) - 0.1, z)))
		_many(kinds[k], places, Color("26403f"), "halloweenbits_texture.png")
	_many("tree_dead_large", [Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 8.0), Vector3(-14.6, 0, -5.4)), Transform3D(Basis(Vector3.UP, 2.0).scaled(Vector3.ONE * 5.4), Vector3(14.4, 0, -20.0))] as Array[Transform3D],
		Color("434d55"), "halloweenbits_texture.png")
	var rails: Array[Transform3D] = []
	var broken: Array[Transform3D] = []
	var box := Scenery.model("fence").get_aabb().size
	var wide := box.x / box.y * 1.05
	for i in 34:
		var x := -28.0 + i * wide * 0.98
		if absf(x) < 1.6 or absf(x + 11.6) < 1.4 or absf(x - 11.6) < 1.4 or i % 9 == 4:
			continue
		(broken if i % 7 == 2 else rails).append(Transform3D(Basis(Vector3.UP, (MeshKit.rnd(i, 3) - 0.5) * 0.1).scaled(Vector3.ONE * 1.05), Vector3(x, -0.03, -6.9 + sin(x * 0.4) * 0.2)))
	_many("fence", rails, Color("77736e"), "halloweenbits_texture.png")
	_many("fence_broken", broken, Color("77736e"), "halloweenbits_texture.png")
	_grass()


func _grass() -> void:
	var kit := MeshKit.new()
	for b in 3:
		var turn := Basis(Vector3.UP, b * 2.1)
		var lean := turn * Vector3(0.05, 0.0, 0.03)
		var foot := turn * Vector3(0.026, 0, 0)
		kit.verts.append_array([lean * 0.6 - foot, lean * 0.6 + foot, lean * 2.2 + Vector3(0, 0.17 + b * 0.05, 0)])
		kit.normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
		kit.colors.append_array([Color.WHITE, Color.WHITE, Color.WHITE])
		kit.uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = kit.mesh()
	mm.instance_count = [2500, 7000, 13000][Graphics.level]
	for i in mm.instance_count:
		var x := -17.0 + MeshKit.rnd(i, 51) * 34.0
		var z := 18.6 - MeshKit.rnd(i, 52) * 25.6
		if i % 4 == 3:
			z = -6.0 - MeshKit.rnd(i, 54) * 24.0
			x = -26.0 + MeshKit.rnd(i, 55) * 52.0
		var tall := 1.1 + MeshKit.rnd(i, 56) * 1.5
		if sin(x * 0.7) * sin(x * 0.23 + z) > 0.4:
			tall *= 1.5
		tall *= lerpf(1.0, 0.55, smoothstep(5.0, 11.0, z)) # not in the face of whoever looks
		if absf(x) < HALF + 0.3: # nor before whoever lies under the floor
			tall *= lerpf(0.4, 1.0, smoothstep(FLOOR_FRONT, 7.0, z))
		var on_road := (z < -8.0 and z > -12.0) or (absf(x) < HALF + 0.1 and z < FLOOR_FRONT + 0.1 and z > FLOOR_BACK - 0.1)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * (0.001 if on_road else tall)), Vector3(x, 0, z)))
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 57), 0, 0))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/grass.gdshader")
	mat.set_shader_parameter("cut_z", 100.0)
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)


# --- The name ----------------------------------------------------------------------------------------------------

static func _glyph(text: String) -> TextMesh:
	var m := TextMesh.new()
	m.font = GameTheme.SIGN
	m.font_size = 96
	m.pixel_size = CAPS / (96.0 * 0.7)
	m.depth = DEEP
	m.curve_step = 1.5
	m.text = text
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	m.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return m


func _title() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/menu_letter.gdshader")
	var em := CAPS / 0.7
	var total := 0.0
	for c in WORD:
		total += GameTheme.SIGN.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x / 96.0 * em
	var pen := -total / 2
	var foot := _glyph("F").get_aabb().position.y # where the line is that they stand on
	var props := MeshKit.new()
	for i in WORD.size():
		var c := WORD[i]
		var node := Node3D.new()
		add_child(node)
		node.position = Vector3(pen, LIFT, (MeshKit.rnd(i, 61) - 0.5) * 0.2)
		var m := MeshInstance3D.new()
		m.mesh = _glyph(c)
		m.material_override = paint
		m.position.y = -foot
		node.add_child(m)
		var box := m.mesh.get_aabb()
		box.position.y -= foot
		# put up by hand, by people in a hurry
		node.rotation = Vector3(0, (MeshKit.rnd(i, 62) - 0.5) * 0.12, (MeshKit.rnd(i, 63) - 0.5) * 0.045)
		var mid := pen + box.get_center().x
		_letters.append({"box": box, "x": mid})
		props.bar(Vector3(mid, LIFT + 1.1, node.position.z - 0.25), Vector3(mid, LIFT, node.position.z - 1.0), 0.07, 0.07, 6, Color("4f4b48"))
		pen += GameTheme.SIGN.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x / 96.0 * em
	_add(props)
	_floor()


## What they stand on: boards laid from the back to the front, with light between them, and a hollow below.
func _floor() -> void:
	var kit := MeshKit.new()
	var many := 34
	var wide := HALF * 2 / many
	for i in many:
		var x := -HALF + (i + 0.5) * wide
		var out := MeshKit.rnd(i, 71) * 0.22
		var tone := Color("8d8375") * (0.66 + 0.4 * MeshKit.rnd(i, 72))
		kit.box(Transform3D(Basis(Vector3.BACK, (MeshKit.rnd(i, 73) - 0.5) * 0.05), Vector3(x, LIFT - 0.065, (FLOOR_FRONT + FLOOR_BACK + out) / 2)), Vector3(wide - 0.055, 0.12, FLOOR_FRONT - FLOOR_BACK + out), tone, 0.02, i)
	for z: float in [FLOOR_BACK + 0.3, 0.0]:
		kit.box(Transform3D(Basis.IDENTITY, Vector3(0, LIFT - 0.23, z)), Vector3(HALF * 2 - 0.2, 0.2, 0.16), Color("5f5a55"), 0.02, 9)
	var legs: Array[float] = [-HALF + 0.25, HALF - 0.25] # what it rests on: never under the middle of a letter, somebody may be there
	for i: int in [1, 3, 6, 8]:
		legs.append((_letters[i].x + _letters[i + 1].x) / 2)
	for k in legs.size():
		var x := legs[k]
		for z: float in [FLOOR_BACK + 0.3, FLOOR_FRONT - 0.25]:
			kit.box(Transform3D(Basis.IDENTITY, Vector3(x, (LIFT - 0.13) / 2, z)), Vector3(0.24, LIFT - 0.13, 0.24), Color("5f5a55"), 0.04, k)
	for s: float in [-1.0, 1.0]: # the way up, where he walks
		kit.box(Transform3D(Basis(Vector3.BACK, 0.92), Vector3(-HALF - 0.42, LIFT * 0.47, 1.75 if s > 0.0 else -1.5)), Vector3(1.65, 0.1, 0.9), Color("77706a"), 0.03, 12)
	_add(kit)
	var dark := MeshKit.new() # the back of the hollow
	dark.box(Transform3D(Basis.IDENTITY, Vector3(0, LIFT / 2 - 0.1, FLOOR_BACK + 0.1)), Vector3(HALF * 2, LIFT - 0.2, 0.08), Color("20262d"))
	dark.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(HALF * 2, 0.04, FLOOR_FRONT - FLOOR_BACK), Color("2c2a2b"))
	_add(dark)


## Where they sit when nobody is near: on the l, on the arm of the r, or looking over the bowl of the others.
func _peek_spot(i: int) -> Vector3:
	var box: AABB = _letters[i].box
	var x: float = _letters[i].x
	match WORD[i]:
		"l":
			return Vector3(x, LIFT + box.end.y + 0.02, 0.02)
		"F": # on the lower arm
			return Vector3(x + box.size.x * 0.16, LIFT + CAPS * 0.56, 0.02)
		"b": # beside the stem
			return Vector3(x + box.size.x * 0.2, LIFT + CAPS * 0.735, 0.0)
		"d":
			return Vector3(x - box.size.x * 0.2, LIFT + CAPS * 0.735, 0.0)
	return Vector3(x, LIFT + box.end.y - 0.02, 0.0)


## Under the floor, below their letter, near enough to the front to be seen.
func _shelter(i: int) -> Vector3:
	return Vector3(_letters[i].x, 0.06, 1.35)


## The next place on the way to goal. They do not go through a letter or a board: always behind the letter, down or up
## there, and only then forward.
func _way_to(goal: Vector3) -> Vector3:
	const BEHIND := -0.75
	var down := goal.y < LIFT
	var under := _at.y < LIFT - 0.6
	if down == under:
		return goal
	if under and absf(_at.x - goal.x) > 0.2: # to another letter they crawl
		return Vector3(goal.x, 0.06, 1.35)
	if _at.z > BEHIND + 0.12:
		return Vector3(_at.x, _at.y, BEHIND)
	return Vector3(_at.x if down else goal.x, -0.1 if down else LIFT + 0.4, BEHIND)


# --- Playing it --------------------------------------------------------------------------------------------------

static func _length(line: Array[Vector3]) -> float:
	var long := 0.0
	for i in line.size():
		long += line[i].distance_to(line[(i + 1) % line.size()])
	return long


static func _on_path(line: Array[Vector3], way: float) -> Vector3:
	var left := fposmod(way, _length(line))
	for i in line.size():
		var b := line[(i + 1) % line.size()]
		var part := line[i].distance_to(b)
		if left <= part:
			return line[i].lerp(b, left / part)
		left -= part
	return line[0]


## Up to the village and back. at_once: no travelling.
func go(up: bool, at_once: bool = false) -> void:
	if up != above:
		above = up
		_way = 9.0 if up else START
		_halt = 0.0
		soldier.place(_on_path(STREET if up else ROUND, _way))
		if not up:
			spot = randi() % WORD.size()
			_at = _peek_spot(spot)
	if at_once:
		_up = 1.0 if up else 0.0
		_aim()


## True when the camera has arrived.
func settled() -> bool:
	return _up == (1.0 if above else 0.0)


func point_at(id: String) -> void:
	_look_at = id


## Where a place is in the picture: its foot and its top.
func where(id: String) -> Array[Vector2]:
	return [camera.unproject_position(spots[id] + Vector3(0, 0, 4.0 if id == FARM else 1.8)), camera.unproject_position(spots[id] + Vector3(0, TALL.get(id, 3.0), 0))]


## True when the mouse is on whoever is hiding.
func is_on_hider(mouse: Vector2) -> bool:
	if above or not hider.visible:
		return false
	var mid := camera.unproject_position(hider.position + Vector3(0, 0.45, 0))
	var top := camera.unproject_position(hider.position + Vector3(0, 1.1, 0))
	return mouse.distance_to(mid) < maxf(22.0, mid.distance_to(top) * 1.3)


func hider_on_screen() -> Vector2:
	return camera.unproject_position(hider.position + Vector3(0, 1.15, 0))


## Found: off to another letter.
func find() -> void:
	if _to_spot >= 0:
		return
	_to_spot = (spot + 1 + randi() % (WORD.size() - 1)) % WORD.size()
	_hurry = 1.5
	ducked.emit()


func _aim() -> void:
	var k := _up * _up * (3.0 - 2.0 * _up)
	var size := get_viewport().get_visible_rect().size
	var narrow := maxf(1.0, 1.6 / maxf(0.5, size.x / maxf(1.0, size.y)))
	var drift := Vector3.ZERO if Settings.get_value("calm") else Vector3(sin(_time * 0.17) * 0.25, sin(_time * 0.23) * 0.08, 0)
	var eye := Vector3(0, 2.0, 21.0 * narrow) + drift
	var gaze := Vector3(0, 1.7, 0)
	camera.fov = lerpf(32.0, 34.0, k)
	eye = eye.lerp(Vector3(0, 27.0 * narrow, 11.6 * narrow), k)
	gaze = gaze.lerp(Vector3(0, 0, -16.2), k)
	eye.y += sin(k * PI) * 3.0
	camera.look_at_from_position(eye, gaze)


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_time += dt
	_woke = minf(1.0, _woke + dt / 4.5)
	var light := smoothstep(0.15, 1.0, _woke)
	_moon.light_energy = lerpf(0.1, lerpf(0.62, 0.95, _up), light)
	_env.ambient_light_energy = lerpf(0.16, lerpf(0.3, 0.42, _up), light)
	var to := 1.0 if above else 0.0
	_up = to if Settings.get_value("calm") else move_toward(_up, to, dt / 1.25)
	_aim()
	_walk(dt)
	_live_farm()
	if above or _up > 0.6:
		_peep(dt)
	else:
		_hide(dt)
	for id in _lamps:
		_lamps[id].light_energy = move_toward(_lamps[id].light_energy, 2.6 if above and id == _look_at else 0.0, dt * 9.0)


func _walk(dt: float) -> void:
	var line := STREET if above else ROUND
	var pose := "walk"
	if _halt > 0.0:
		_halt -= dt
		pose = "look"
	else:
		_way += dt * PACE
	var here := _on_path(line, _way)
	var ahead := _on_path(line, _way + 0.4) - here
	# he stops at the letter that is not quite right, and then he goes on
	if not above and here.z > 1.0 and here.y >= LIFT and _halted != spot and absf(here.x - float(_letters[spot].x)) < 0.12:
		_halted = spot
		_halt = 1.9
	elif here.z < 0.0:
		_halted = -1
	soldier.act(dt, here, pose, Vector3(0, 0, -signf(here.z)) if _halt > 0.0 else ahead, false, 1.0)


func _hide(dt: float) -> void:
	var from := soldier.position
	var gone := from.x - float(_letters[spot].x)
	var near := absf(gone) < 3.6
	var goal := _peek_spot(spot)
	if near or _to_spot >= 0:
		goal = _shelter(spot)
	if _to_spot >= 0:
		_hurry -= dt
		if _hurry <= 0.0:
			spot = _to_spot
			_to_spot = -1
	var k := 1.0 - exp(-dt * (7.5 if near or _to_spot >= 0 else 2.6))
	_at = _at.lerp(_way_to(goal), k)
	hider.visible = true
	hider.place_at(_at, true)
	var look := clampf(atan2(from.x - _at.x, maxf(0.6, from.z - _at.z + 2.0)), -1.1, 1.1)
	hider.act(dt, 0.9 if near else 0.15, 0.5 if near else 0.1, look, "", 0.25 if near else 0.0, 0.4)


## Above the village they look out of the place that is pointed at.
func _peep(dt: float) -> void:
	if _look_at != _peek_at:
		_peek = maxf(0.0, _peek - dt * 6.0)
		if _peek <= 0.0:
			_peek_at = _look_at
	elif _peek_at != "":
		_peek = minf(1.0, _peek + dt * 3.2)
	hider.visible = _peek_at != "" and _peek > 0.0
	if not hider.visible:
		return
	var out: Vector3 = {"well": Vector3(0, 0.95, 0.35), "barrel": Vector3(-0.1, 4.3, 0.2), "haystack": Vector3(-1.2, 2.3, 1.75), "horse": Vector3(-0.05, 1.75, 0.55), FARM: Vector3(0.05, 0.25, 2.8)}.get(_peek_at, Vector3(0, 0.1, 1.9))
	var ease_ := 1.0 - pow(1.0 - _peek, 3.0)
	hider.place_at(spots[_peek_at] + out + Vector3(0, -1.1 * (1.0 - ease_), 0), true)
	hider.act(dt, 0.1, 0.1, sin(_time * 1.3) * 0.6, "", 0.0, 0.7)
