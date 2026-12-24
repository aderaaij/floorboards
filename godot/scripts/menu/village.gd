class_name Village
extends Node3D
## The picture behind the title and the choice of a place: a village at night, with the name of the game standing on stilts
## in the meadow before it. A soldier walks round the letters with his lantern, and somebody is hiding among them, every
## time somewhere else. They keep a letter between themselves and the lantern, so the player sees them and he does not.
## It has a world of its own, see FrontScreen.

const WORD: Array[String] = ["H", "i", "d", "i", "n", "g"]
const CAPS := 3.0 ## How tall the H is.
const LIFT := 0.96 ## How far the letters stand above the grass: room for the tail of the g.
const DEEP := 0.42
const PLACES: Dictionary[String, Vector3] = {"well": Vector3(-12.5, 0, -15), "barrel": Vector3(-0.4, 0, -20.5), "haystack": Vector3(12.0, 0, -14.5), "horse": Vector3(4.6, 0, -12.6)}
const TALL: Dictionary[String, float] = {"well": 4.4, "barrel": 5.2, "haystack": 5.4, "horse": 5.0}
## For a place this picture has never heard of: something under a cloth, here.
const SPARE: Array[Vector3] = [Vector3(-6.2, 0, -12.8), Vector3(-19.0, 0, -12.6), Vector3(18.5, 0, -12.0)]

static var more: Array[String] = [] ## Places to show besides those of Place, for trying them out.
const PACE := 1.75
## Round the letters: before them to the right, behind them to the left.
const ROUND: Array[Vector3] = [Vector3(-15.5, 0, 2.7), Vector3(7.4, 0, 2.7), Vector3(8.6, 0, 1.2), Vector3(8.6, 0, -1.6), Vector3(7.4, 0, -2.9), Vector3(-15.5, 0, -2.9)]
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
var _dots: Array[Node3D] = []
var _dot_home: Array[Transform3D] = []
var _lamps: Dictionary[String, OmniLight3D] = {}
var _up := 0.0 ## 0: before the letters, 1: above the village.
var _woke := 0.0 ## From the dark of the first moment to moonlight.
var _way := 5.5 ## How far round he is, in metres.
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
	for id: String in Place.all_ids() + more:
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
	soldier.power = 8.0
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
	camera.near = 0.3
	camera.far = 400.0
	add_child(camera)
	camera.current = true
	if Settings.get_value("calm"):
		_woke = 1.0
	_aim()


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
	_moon.shadow_blur = 1.6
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
	_path(road, [Vector2(0.6, -10.0), Vector2(1.0, -14.0), Vector2(0.0, -17.6)], 0.9)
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
			taken = taken or (spots[id] - (list[i][0] as Vector3)).length() < 3.6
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


## A horse of planks on wheels, before a gate that is just too low for it.
func _horse(mid: Vector3) -> void:
	var kit := MeshKit.new()
	var wood := Color("a3835f")
	var dark := Color("6a5645")
	var t := Transform3D(Basis(Vector3.UP, 0.22), mid)
	var part := func(at: Vector3, size: Vector3, lean: float, tone: Color, seed_: int) -> void:
		kit.box(t * Transform3D(Basis(Vector3.BACK, lean), at), size, tone * (0.84 + 0.22 * MeshKit.rnd(seed_, 3)), 0.05, seed_)
	part.call(Vector3(0, 0.62, 0), Vector3(4.0, 0.2, 1.7), 0.0, dark, 1) # what it stands on
	for x: float in [-1.45, 1.45]:
		for z: float in [-0.98, 0.98]:
			kit.bar(t * Vector3(x, 0.45, z - 0.09), t * Vector3(x, 0.45, z + 0.09), 0.45, 0.45, 12, dark * 1.15)
			kit.bar(t * Vector3(x, 0.45, z - 0.13), t * Vector3(x, 0.45, z + 0.13), 0.12, 0.12, 8, wood)
	for i in 4:
		var x := -1.15 if i < 2 else 1.0
		var z := -0.42 if i % 2 else 0.42
		part.call(Vector3(x, 1.35, z), Vector3(0.36, 1.4, 0.34), 0.06 if i < 2 else -0.05, wood, 10 + i)
	for row in 5: # the belly, in planks around
		for side: float in [-1.0, 1.0]:
			var a := (row + 0.5) / 5.0 * PI
			kit.box(t * Transform3D(Basis(Vector3.RIGHT, side * a), Vector3(-0.1, 2.55 + cos(a) * 0.78, side * sin(a) * 0.72)), Vector3(3.1, 0.09, 0.52), wood * (0.72 + 0.34 * MeshKit.rnd(row, int(side), 6)), 0.04, row * 2 + int(side))
	for x: float in [-1.62, 1.42]:
		part.call(Vector3(x, 2.55, 0), Vector3(0.12, 1.25, 1.15), 0.0, dark * 1.2, 20)
	part.call(Vector3(1.75, 3.55, 0), Vector3(0.72, 1.9, 0.56), -0.5, wood, 21) # neck and head
	part.call(Vector3(2.45, 4.3, 0), Vector3(1.25, 0.56, 0.5), -0.42, wood * 1.05, 22)
	for z: float in [-0.16, 0.16]:
		part.call(Vector3(2.08, 4.82, z), Vector3(0.14, 0.42, 0.12), 0.15, dark, 23)
		kit.ball(t * Transform3D(Basis.IDENTITY, Vector3(2.4, 4.45, z * 1.7)), Vector3(0.07, 0.08, 0.04), 4, 6, Color("14181f"))
	for i in 5: # the mane and the tail
		part.call(Vector3(1.05 + i * 0.2, 3.15 + i * 0.38, 0), Vector3(0.34, 0.3, 0.14), -0.5, dark * 0.9, 30 + i)
	part.call(Vector3(-1.95, 2.45, 0), Vector3(0.2, 1.3, 0.2), -0.28, dark * 0.9, 40)
	kit.bar(t * Vector3(2.0, 0.6, 0), t * Vector3(3.6, 0.08, 0.5), 0.04, 0.04, 5, Color("b5a98e")) # the rope it was pulled by
	for z: float in [-2.0, 2.4]: # the gate
		kit.box(Transform3D(Basis.IDENTITY, mid + Vector3(3.9, 1.9, z)), Vector3(0.5, 3.8, 0.5), Color("6c757c"), 0.08, int(z * 3.0))
	kit.box(Transform3D(Basis.IDENTITY, mid + Vector3(3.9, 3.9, 0.2)), Vector3(0.45, 0.34, 5.6), dark, 0.05, 9)
	_add(kit)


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
		var x := -17.0 + MeshKit.rnd(i, 51) * 32.0
		var z := 18.6 - MeshKit.rnd(i, 52) * 25.6
		if i % 4 == 3:
			z = -6.0 - MeshKit.rnd(i, 54) * 24.0
			x = -26.0 + MeshKit.rnd(i, 55) * 52.0
		var tall := 1.1 + MeshKit.rnd(i, 56) * 1.5
		if sin(x * 0.7) * sin(x * 0.23 + z) > 0.4:
			tall *= 1.5
		tall *= lerpf(1.0, 0.55, smoothstep(5.0, 11.0, z)) # not in the face of whoever looks
		var on_road := z < -8.0 and z > -12.0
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
	var foot := _glyph("H").get_aabb().position.y # where the line is that they stand on
	var posts := MeshKit.new()
	for i in WORD.size():
		var c := WORD[i]
		var wide := GameTheme.SIGN.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x / 96.0 * em
		var node := Node3D.new()
		add_child(node)
		node.position = Vector3(pen, LIFT, (MeshKit.rnd(i, 61) - 0.5) * 0.2)
		var m := MeshInstance3D.new()
		m.mesh = _glyph("ı" if c == "i" else c)
		m.material_override = paint
		m.position.y = -foot
		node.add_child(m)
		var box := m.mesh.get_aabb()
		box.position.y -= foot
		# put up by hand, by people in a hurry
		node.rotation = Vector3(0, (MeshKit.rnd(i, 62) - 0.5) * 0.12, (MeshKit.rnd(i, 63) - 0.5) * 0.045)
		_letters.append({"node": node, "box": box, "x": pen + box.get_center().x})
		if c == "i":
			var full := _glyph("i").get_aabb()
			var side := box.size.x
			var dot := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(side, side * 0.94, DEEP)
			dot.mesh = b
			dot.material_override = paint
			dot.position = Vector3(box.get_center().x, full.end.y - foot - side * 0.47, 0)
			dot.rotation.z = -0.07 if i == 1 else 0.05
			node.add_child(dot)
			_dots.append(dot)
			_dot_home.append(dot.transform)
		for x: float in ([box.get_center().x] if c == "i" else [box.position.x + 0.32, box.end.x - 0.32]):
			if c == "g" and x > box.get_center().x:
				continue
			posts.box(Transform3D(Basis.IDENTITY, Vector3(pen + x, LIFT * 0.5 + 0.2, node.position.z - 0.06)), Vector3(0.2, LIFT + 0.6, 0.18), Color("5f5a55"), 0.03, i)
			posts.bar(Vector3(pen + x, LIFT + 1.1, node.position.z - 0.25), Vector3(pen + x, 0, node.position.z - 1.5), 0.07, 0.07, 6, Color("4f4b48"))
		pen += wide
	_add(posts)


func dot_of(i: int) -> int:
	return 0 if i == 1 else 1 if i == 3 else -1


## Where they sit when nobody is near: on top of the i for its dot, in the bend of the others.
func _peek_spot(i: int) -> Vector3:
	var l := _letters[i]
	var box: AABB = l.box
	var x: float = l.x
	match WORD[i]:
		"i":
			return Vector3(x, LIFT + box.end.y + 0.02, 0.02)
		"H": # on the crossbar
			return Vector3(x, LIFT + CAPS * 0.585, 0.02)
		"d": # looking over the bowl
			return Vector3(x - box.size.x * 0.26, LIFT + CAPS * 0.735, 0.0)
		"n": # under the arch
			return Vector3(x, LIFT + 0.02, 0.05)
	return Vector3(x + box.size.x * 0.12, LIFT + CAPS * 0.735, 0.0) # on the back of the g


func _shelter(i: int, side: float) -> Vector3:
	var box: AABB = _letters[i].box
	var x: float = _letters[i].x
	if WORD[i] != "i":
		x += box.size.x * (0.5 if WORD[i] == "d" else -0.5) - signf(1.0 if WORD[i] == "d" else -1.0) * 0.3
	return Vector3(x, 0.05, side * 0.78)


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
		_way = 9.0 if up else 5.5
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
	return [camera.unproject_position(spots[id] + Vector3(0, 0, 1.8)), camera.unproject_position(spots[id] + Vector3(0, TALL.get(id, 3.0), 0))]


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
	var eye := Vector3(-3.3, 2.0, 20.5 * narrow) + drift
	var gaze := Vector3(-3.3, 2.15, 0)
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
	if not above and absf(here.z) > 2.0 and _halted != spot and absf(here.x - float(_letters[spot].x)) < 0.12:
		_halted = spot
		_halt = 1.9
	elif absf(here.x) > 9.0:
		_halted = -1
	soldier.act(dt, here, pose, Vector3(0, 0, -signf(here.z)) if _halt > 0.0 else ahead, false, 1.0)


func _hide(dt: float) -> void:
	var from := soldier.position
	var gone := from.x - float(_letters[spot].x)
	var near := absf(gone) < 3.4 and absf(from.z) < 4.0
	var goal := _peek_spot(spot)
	if near or _to_spot >= 0:
		goal = _shelter(spot, -signf(from.z) if absf(from.z) > 0.5 else signf(_at.z + 0.01))
	if _to_spot >= 0:
		_hurry -= dt
		if _hurry <= 0.0:
			spot = _to_spot
			_to_spot = -1
			_at = _shelter(spot, -1.0)
	# down on the near side of the letter first, then to where they want to be
	var k := 1.0 - exp(-dt * (7.5 if near or _to_spot >= 0 else 2.6))
	_at = _at.lerp(goal, k)
	hider.visible = true
	hider.place_at(_at, true)
	var look := clampf(atan2(from.x - _at.x, maxf(0.6, from.z - _at.z + 2.0)), -1.1, 1.1)
	hider.act(dt, 0.9 if near else 0.15, 0.5 if near else 0.1, look, "", 0.25 if near else 0.0, 0.4)
	for d in _dots.size(): # whoever sits on an i is its dot; the real one lies in the grass
		var is_there: bool = spot == [1, 3][d]
		var want := _dot_home[d]
		if is_there:
			want = Transform3D(Basis(Vector3.BACK, 1.4), Vector3(_dot_home[d].origin.x + 0.95, -LIFT + 0.36, 0.9))
		_dots[d].transform = want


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
	var out: Vector3 = {"well": Vector3(0, 0.95, 0.35), "barrel": Vector3(-0.1, 4.3, 0.2), "haystack": Vector3(-1.2, 2.3, 1.75), "horse": Vector3(-0.3, 3.0, 0.25)}.get(_peek_at, Vector3(0, 0.1, 1.9))
	var ease_ := 1.0 - pow(1.0 - _peek, 3.0)
	hider.place_at(spots[_peek_at] + out + Vector3(0, -1.1 * (1.0 - ease_), 0), true)
	hider.act(dt, 0.1, 0.1, sin(_time * 1.3) * 0.6, "", 0.0, 0.7)
