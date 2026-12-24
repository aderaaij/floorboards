class_name Cellar
extends Node3D
## The cellar round the barrel: stone, a flight of steps, a ladder, other people's wine, and a row of barred windows at
## street level, where the lantern on its way here is the clock.

const GROUND := -6.6
const BACK := -9.0
const SILL := 9.7
const HEAD := 11.0
const WINDOWS := 7
const FIRST := -5.6 ## The middle of the first window.
const GAP := 4.0
const STREET := Vector3(0, 10.25, -10.4)
const DOOR := Vector3(21.2, 2.2, -8.2) ## The landing at the top of the steps.
const FOOT := Vector3(13.4, GROUND, -7.6)
const LADDER_FOOT := Vector3(14.0, GROUND, -1.7)
const LADDER_TOP := Vector3(10.75, 8.7, -1.7)
const STEPS := 17
const TURN := 0.86 ## The part of the clock that is spent in the street; the rest is the door.

var _stone: ShaderMaterial
var _wood: ShaderMaterial
var _matte: ShaderMaterial
var _rider: Node3D
var _glow: Sprite3D
var _core: Sprite3D
var _lamp: OmniLight3D
var _preview: MeshInstance3D
var _posts: Array[MeshInstance3D] = []


func _ready() -> void:
	_stone = ShaderMaterial.new()
	_stone.shader = preload("res://shaders/cellar.gdshader")
	_stone.set_shader_parameter("rock_color", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	_wood = BarrelBody.material()
	_matte = _flat(Color.WHITE)
	_walls()
	_steps()
	_ladder()
	_casks()
	_clutter()
	_make_rider()


func _flat(tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/matte.gdshader")
	m.set_shader_parameter("mask_mode", 0)
	m.set_shader_parameter("tint", tint)
	return m


func _add(kit: MeshKit, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	add_child(m)
	return m


# --- Stone -------------------------------------------------------------------------------------------------------

const _WALL := Color(0, 0.5, 0)
const _FLAG := Color(1, 0.5, 0)


static func _block(kit: MeshKit, low: Vector3, high: Vector3, colour := _WALL) -> void:
	kit.box(Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low, colour)


static func window_x(i: int) -> float:
	return FIRST + i * GAP


func _walls() -> void:
	var kit := MeshKit.new()
	var west := -34.0
	var east := 46.0
	var deep := BACK - 0.9
	_block(kit, Vector3(west, GROUND - 1.0, deep), Vector3(DOOR.x - 1.15, SILL, BACK))
	_block(kit, Vector3(DOOR.x + 1.15, GROUND - 1.0, deep), Vector3(east, SILL, BACK))
	_block(kit, Vector3(DOOR.x - 1.15, GROUND - 1.0, deep), Vector3(DOOR.x + 1.15, DOOR.y, BACK))
	_block(kit, Vector3(DOOR.x - 1.15, DOOR.y + 4.2, deep), Vector3(DOOR.x + 1.15, SILL, BACK))
	_block(kit, Vector3(west, HEAD, deep), Vector3(east, 24.0, BACK))
	var x := west
	for i in WINDOWS + 1:
		var to := window_x(i) - 1.25 if i < WINDOWS else east
		_block(kit, Vector3(x, SILL, deep), Vector3(to, HEAD, BACK))
		x = window_x(i) + 1.25
	_block(kit, Vector3(west, GROUND - 1.0, BACK), Vector3(east, GROUND, 4.2), _FLAG)
	# two buttresses, so that the wall is not one long sheet
	for at: float in [-9.2, 13.6]:
		_block(kit, Vector3(at - 0.8, GROUND, BACK), Vector3(at + 0.8, 24.0, BACK + 0.8))
		_block(kit, Vector3(at - 1.0, GROUND, BACK), Vector3(at + 1.0, GROUND + 1.1, BACK + 1.1))
	_add(kit, _stone)
	var trim := MeshKit.new() # dressed stone round the openings
	for i in WINDOWS:
		var w := window_x(i)
		_block(trim, Vector3(w - 1.5, SILL - 0.28, BACK - 0.6), Vector3(w + 1.5, SILL, BACK + 0.16), Color(0.5, 0.7, 0))
		_block(trim, Vector3(w - 1.5, HEAD, BACK - 0.6), Vector3(w + 1.5, HEAD + 0.34, BACK + 0.1), Color(0.5, 0.45, 0))
	for k in 5:
		for side: float in [-1.0, 1.0]:
			_block(trim, Vector3(DOOR.x + side * 1.3 - 0.26, DOOR.y + k * 0.84, BACK - 0.5), Vector3(DOOR.x + side * 1.3 + 0.26, DOOR.y + k * 0.84 + 0.8, BACK + 0.14),
				Color(0.5, 0.35 + 0.4 * MeshKit.rnd(k, int(side) + 2), 0))
	_block(trim, Vector3(DOOR.x - 1.6, DOOR.y + 4.2, BACK - 0.5), Vector3(DOOR.x + 1.6, DOOR.y + 4.7, BACK + 0.18), Color(0.5, 0.6, 0))
	_add(trim, _stone)
	var bars := MeshKit.new()
	for i in WINDOWS:
		for k in 5:
			var b := window_x(i) - 0.84 + k * 0.42
			bars.bar(Vector3(b, SILL, BACK - 0.35), Vector3(b, HEAD, BACK - 0.35), 0.045, 0.045, 6, Color("27303a"))
	_add(bars, _matte)
	# the street and the sky behind the bars, and the dark beyond the door
	var night := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(80, 8)
	night.mesh = sheet
	night.position = Vector3(6, 11, BACK - 4.0)
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("2c4257")
	night.material_override = sky
	night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(night)


func _steps() -> void:
	var kit := MeshKit.new()
	var rise := (DOOR.y - GROUND) / STEPS
	var run := (DOOR.x - 1.3 - FOOT.x) / STEPS
	for i in STEPS:
		var x := FOOT.x + i * run
		_block(kit, Vector3(x, GROUND, BACK), Vector3(x + run + 0.02, GROUND + (i + 1) * rise, BACK + 2.1), Color(0.5, 0.3 + 0.6 * MeshKit.rnd(i, 31), 0))
	_block(kit, Vector3(DOOR.x - 1.3, GROUND, BACK), Vector3(DOOR.x + 1.9, DOOR.y, BACK + 2.1), _WALL)
	_add(kit, _stone)


func _ladder() -> void:
	var kit := MeshKit.new()
	var way := LADDER_TOP - LADDER_FOOT
	for z: float in [-0.5, 0.5]:
		kit.bar(LADDER_FOOT + Vector3(0, 0, z), LADDER_TOP + way * 0.06 + Vector3(0, 0, z), 0.085, 0.075, 7, Color("8b7862"))
	for i in 21:
		var at := LADDER_FOOT + way * ((i + 0.7) / 21.0)
		kit.bar(at - Vector3(0, 0, 0.5), at + Vector3(0, 0, 0.5), 0.05, 0.05, 6, Color("a08b70") * (0.8 + 0.3 * MeshKit.rnd(i, 2)))
	_add(kit, _matte)


# --- What else is kept here ---------------------------------------------------------------------------------------

static func cask(kit: MeshKit, iron: MeshKit, t: Transform3D, r: float, long: float, seed_: int) -> void:
	var sides := 16
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var shade := MeshKit.rnd(i, seed_)
		for k in 6:
			var p := [k / 6.0, (k + 1) / 6.0]
			var q: Array[Vector3] = []
			for s: float in p:
				var w := r * (0.82 + 0.18 * sin(s * PI))
				for a: float in [a0, a1]:
					q.append(t * Vector3(cos(a) * w, (s - 0.5) * long, sin(a) * w))
			BarrelBody.plank(kit, q[0], q[1], q[3], q[2], (q[0] + q[3]) * 0.5 - t * Vector3(0, (p[0] - 0.5) * long, 0), 0.0, shade, Vector2(0, 1), Vector2(p[0] * long, p[1] * long))
	for e: float in [-0.46, 0.46]:
		var n := t.basis * Vector3(0, signf(e), 0)
		for i in range(-4, 4):
			var x0 := i * r * 0.21
			var x1 := x0 + r * 0.2
			var h0 := sqrt(maxf(0.0, pow(r * 0.83, 2) - x0 * x0))
			var h1 := sqrt(maxf(0.0, pow(r * 0.83, 2) - x1 * x1))
			BarrelBody.plank(kit, t * Vector3(x0, e * long, -h0), t * Vector3(x1, e * long, -h1), t * Vector3(x1, e * long, h1), t * Vector3(x0, e * long, h0), n, 0.0, MeshKit.rnd(i, seed_, 5), Vector2(0, 1), Vector2(0, r))
	for h: float in [-0.4, -0.2, 0.2, 0.4]:
		var w := r * (0.82 + 0.18 * sin((h + 0.5) * PI)) + 0.03
		iron.lathe(t, [Vector2(w, h * long - 0.07), Vector2(w, h * long + 0.07)], sides, BarrelBody.IRON)


func _casks() -> void:
	var wood := MeshKit.new()
	var iron := MeshKit.new()
	var lying := Basis(Vector3.RIGHT, PI / 2)
	for c: Array in [[-13.6, 0.0], [-10.4, 0.0], [-12.0, 2.62], [-7.2, 0.0]]:
		cask(wood, iron, Transform3D(lying, Vector3(c[0], GROUND + 1.95 + c[1], -5.9)), 1.55, 3.5, int(c[0] * 3.0))
	for z: float in [-7.0, -4.8]: # the rack they lie on
		BarrelBody.beam(wood, Vector3(-15.6, GROUND, z - 0.2), Vector3(-5.2, GROUND + 0.5, z + 0.2), 0, 0.0, 0.4)
	cask(wood, iron, Transform3D(Basis.IDENTITY, Vector3(18.6, GROUND + 1.25, -3.2)), 0.95, 2.5, 12)
	_add(wood, _wood)
	_add(iron, _matte)


func _clutter() -> void:
	var wood := MeshKit.new()
	var kit := MeshKit.new()
	# a crate of bottles, and more of them on the floor
	var at := Vector3(-7.6, GROUND, -0.6)
	for y in 3:
		for s: Array in [[Vector3(0, 0.1 + y * 0.42, 0.85), Vector3(2.0, 0.3 + y * 0.42 + 0.06, 0.95)], [Vector3(0, 0.1 + y * 0.42, -0.95), Vector3(2.0, 0.36 + y * 0.42, -0.85)]]:
			BarrelBody.beam(wood, at + s[0], at + s[1], 0, 0.5, MeshKit.rnd(y, 6))
		BarrelBody.beam(wood, at + Vector3(-0.05, 0.1 + y * 0.42, -0.95), at + Vector3(0.05, 0.36 + y * 0.42, 0.95), 2, 0.5, 0.3)
		BarrelBody.beam(wood, at + Vector3(1.95, 0.1 + y * 0.42, -0.95), at + Vector3(2.05, 0.36 + y * 0.42, 0.95), 2, 0.5, 0.6)
	BarrelBody.beam(wood, at + Vector3(0, 0.05, -0.9), at + Vector3(2, 0.12, 0.9), 0, 0.5, 0.2)
	var glass := [Color("3f6457"), Color("2f4a4d"), Color("4c5f44")]
	for i in 12:
		_bottle(kit, at + Vector3(0.3 + (i % 4) * 0.46, 0.14, -0.55 + (i / 4) * 0.52), glass[i % 3], Basis.IDENTITY)
	_bottle(kit, Vector3(-4.6, GROUND, 0.9), glass[0], Basis.IDENTITY)
	_bottle(kit, Vector3(-4.0, GROUND, 0.4), glass[1], Basis.IDENTITY)
	_bottle(kit, Vector3(-3.2, GROUND + 0.17, 1.4), glass[2], Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2))
	# the bucket for bailing, and a mallet
	var pail := Vector3(16.6, GROUND, 0.7)
	kit.lathe(Transform3D(Basis.IDENTITY, pail), [Vector2(0.36, 0.0), Vector2(0.46, 0.8)], 12, Color("7d6a57"), 1.0, 0.3)
	kit.lathe(Transform3D(Basis.IDENTITY, pail), [Vector2(0.405, 0.25), Vector2(0.415, 0.34)], 12, BarrelBody.IRON)
	kit.lathe(Transform3D(Basis.IDENTITY, pail), [Vector2(0.455, 0.62), Vector2(0.465, 0.71)], 12, BarrelBody.IRON)
	kit.lathe(Transform3D(Basis.IDENTITY, pail), [Vector2(0.001, 0.55), Vector2(0.42, 0.55)], 12, Color("4c1420"))
	_add(wood, _wood)
	_add(kit, _matte)


static func _bottle(kit: MeshKit, at: Vector3, colour: Color, turn: Basis) -> void:
	kit.lathe(Transform3D(turn, at), [Vector2(0.15, 0.0), Vector2(0.16, 0.62), Vector2(0.06, 0.82), Vector2(0.055, 1.08), Vector2(0.075, 1.09), Vector2(0.075, 1.16)], 9, colour, 1.0, 0.25)


# --- The clock ---------------------------------------------------------------------------------------------------

func _make_rider() -> void:
	_rider = Node3D.new()
	add_child(_rider)
	_glow = Scenery.glow_sprite(4.6)
	(_glow.material_override as StandardMaterial3D).no_depth_test = false
	_rider.add_child(_glow)
	_core = Scenery.glow_sprite(3.0) # seen a little even between two windows, or the clock would vanish
	_core.modulate.a = 0.4
	_rider.add_child(_core)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffb060")
	_lamp.omni_range = 15.0
	_lamp.light_energy = 5.5
	_lamp.omni_attenuation = 0.9
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.05
	_lamp.shadow_normal_bias = 1.0
	_rider.add_child(_lamp)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.45
	_preview = MeshInstance3D.new()
	_preview.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffcf8a")
	mat.no_depth_test = true
	_preview.material_override = mat
	_preview.rotation.x = PI / 2
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview)


## Along the windows, and then down some steps to the door.
static func street(way: float) -> Vector3:
	way = clampf(way, 0.0, 1.0)
	var last := window_x(WINDOWS - 1) + 0.6
	if way < TURN:
		return Vector3(lerpf(window_x(0) - 0.7, last, way / TURN), STREET.y, STREET.z)
	var k := (way - TURN) / (1.0 - TURN)
	return DOOR + Vector3(0.7, 2.9, -2.4).lerp(Vector3(0, 1.9, -1.2), k)


## A mark on the sill for every four minutes.
func set_night(minutes: float) -> void:
	for p in _posts:
		p.queue_free()
	_posts.clear()
	var m := 4.0
	while m < minutes:
		var way := 1.0 - m / minutes
		var at := street(way)
		if way < TURN:
			at = Vector3(at.x, SILL - 0.62, BACK + 0.1)
		else:
			at.z = BACK + 0.1
		var kit := MeshKit.new()
		kit.bar(Vector3(0, -0.2, 0), Vector3(0, 0.2, 0), 0.055, 0.055, 5, Color.WHITE)
		var post := MeshInstance3D.new()
		post.mesh = kit.mesh()
		var mat := _flat(Color("b9c9d0"))
		mat.set_shader_parameter("glow", Color(0.6, 0.72, 0.8, 0.45))
		post.material_override = mat
		post.position = at
		post.set_meta("way", way)
		add_child(post)
		_posts.append(post)
		m += 4.0


func set_clock(way: float, ghost: float, on_road: bool) -> void:
	_rider.visible = on_road
	_rider.position = street(way)
	for p in _posts:
		p.visible = not on_road or float(p.get_meta("way")) > way
	_preview.visible = on_road and ghost >= 0.0
	if _preview.visible:
		_preview.position = street(ghost)
