class_name Cellar
extends Node3D
## The cellar round the barrel: piers and arches of rough stone, a flight of steps, a ladder, other people's wine and the
## things of whoever works here. High up is a row of barred windows at street level: the moon comes in there, and so does
## the lantern on its way here, which is the clock. What the light of both does is in windows.gdshaderinc.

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

const PIERS: Array[float] = [-7.6, 12.4] ## Between the windows.
const TUNNEL := -17.2 ## The middle of the vault that leads on under the house.
const TUNNEL_HALF := 2.6
const PUDDLE := Vector3(11.3, 1.5, 0.8)
const MEN := 1.35 ## How big they are in the street.
const LAMP_UP := Vector3(0, 17.0, -12.6) ## Their light falls in as if it came from here.

var life: CellarLife
var _stone: ShaderMaterial
var _wood: ShaderMaterial
var _iron: ShaderMaterial
var _matte: ShaderMaterial
var _rider: Node3D
var _glow: Sprite3D
var _core: Sprite3D
var _lamp: OmniLight3D
var _preview: MeshInstance3D
var _posts: Array[MeshInstance3D] = []
var _men: Array[SoldierFigure] = [] ## Seen through the bars. The first one has the lantern.
var _company := 1
var _under_light: Array[ShaderMaterial] = [] ## What the lantern in the street falls on.
var _shafts: Array[MeshInstance3D] = []
var _motes: MultiMeshInstance3D
var _was_x := -100.0
var _skies: Array[StandardMaterial3D] = [] ## Behind the bars, and at the end of the tunnel.
var _outside: StandardMaterial3D
var _day := 0.0
var _door_light: OmniLight3D
var _still := 1.0


func _ready() -> void:
	_stone = ShaderMaterial.new()
	_stone.shader = preload("res://shaders/cellar.gdshader")
	_stone.set_shader_parameter("rock_color", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	_stone.set_shader_parameter("puddle", PUDDLE)
	_wood = BarrelBody.material()
	_iron = BarrelBody.iron_material()
	_matte = _flat(Color.WHITE)
	_matte.set_shader_parameter("rim", Color(0.5, 0.66, 0.85, 0.10))
	falls_on(_stone)
	falls_on(_wood)
	_walls()
	_tunnel()
	_steps()
	_ladder()
	_casks()
	_clutter()
	_make_light()
	_make_rider()
	life = CellarLife.new()
	add_child(life)


## The light of the windows falls on this too. Only for wood.gdshader and what else reads windows.gdshaderinc.
func falls_on(m: ShaderMaterial) -> void:
	m.set_shader_parameter("cellar", 1.0)
	m.set_shader_parameter("rider_power", 0.0)
	_under_light.append(m)


## Where the lantern in the room is, for its light on wet stone, and whom the cat looks at. Far below for nobody.
func show_visitor(lantern_: Vector3, feet: Vector3) -> void:
	_stone.set_shader_parameter("lantern", lantern_)
	life.visitor = feet


## 0: the moon stands at the windows. 1: it is morning in the street.
func set_day(k: float) -> void:
	_day = k
	_skies[0].albedo_color = Color("48708f").lerp(Color("f2cfc6"), k)
	_skies[1].albedo_color = Color("7fa6c4").lerp(Color("f2cfc6"), k)
	_outside.albedo_color = Color("0d131c").lerp(Color("e9c9c4"), k)
	_door_light.visible = k > 0.01
	_door_light.light_energy = 3.2 * k
	var beam := Vector3(0.52, 0.74, 1.0).lerp(Vector3(1.5, 1.2, 1.1), k)
	for m in _under_light:
		m.set_shader_parameter("MOONBEAM", beam)


## How much wine lies under the tap, 0 to 1.
func spill(much: float) -> void:
	_stone.set_shader_parameter("puddle", Vector3(PUDDLE.x, PUDDLE.y, lerpf(PUDDLE.z, 1.3, clampf(much, 0.0, 1.0))))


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


## A ring of stones over an opening. power 2 makes it round, more makes it flatter in the middle.
static func _arch(kit: MeshKit, mid: Vector2, half: float, rise: float, thick: float, z0: float, z1: float, parts: int, power := 2.0) -> void:
	var at := func(k: int, more: float) -> Vector2:
		var a := PI * k / parts
		var e := 2.0 / power
		return mid + Vector2(-signf(cos(a)) * pow(absf(cos(a)), e) * (half + more), pow(sin(a), e) * (rise + more))
	for k in parts:
		var a: Vector2 = at.call(k, 0.0)
		var b: Vector2 = at.call(k + 1, 0.0)
		var c: Vector2 = at.call(k + 1, thick)
		var d: Vector2 = at.call(k, thick)
		var tone := Color(0.5, 0.35 + 0.4 * MeshKit.rnd(k, parts, int(mid.x)), 0)
		var out := (c + d - a - b) * 0.5
		var step := 0.05 * MeshKit.rnd(k, parts, 3)
		kit.quad(Vector3(a.x, a.y, z1 + step), Vector3(b.x, b.y, z1 + step), Vector3(c.x, c.y, z1 + step), Vector3(d.x, d.y, z1 + step), Vector3.BACK, tone)
		kit.quad(Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1 + step), Vector3(a.x, a.y, z1 + step), Vector3(-out.x, -out.y, 0), tone)
		kit.quad(Vector3(d.x, d.y, z0), Vector3(c.x, c.y, z0), Vector3(c.x, c.y, z1 + step), Vector3(d.x, d.y, z1 + step), Vector3(out.x, out.y, 0), tone)


func _walls() -> void:
	var kit := MeshKit.new()
	var west := -100.0 # further than anybody can turn. The shader lets it go dark
	var east := 110.0
	var deep := BACK - 0.9
	_block(kit, Vector3(west, GROUND - 1.0, deep), Vector3(TUNNEL - TUNNEL_HALF, SILL, BACK))
	_block(kit, Vector3(TUNNEL + TUNNEL_HALF, GROUND - 1.0, deep), Vector3(DOOR.x - 1.15, SILL, BACK))
	for k in 12: # over the mouth of the tunnel, down to its arch
		var x0 := -cos(PI * k / 12.0)
		var x1 := -cos(PI * (k + 1) / 12.0)
		var low := sin(PI * (k + 0.5) / 12.0) * TUNNEL_HALF + TUNNEL_SPRING
		_block(kit, Vector3(TUNNEL + x0 * TUNNEL_HALF, low, deep), Vector3(TUNNEL + x1 * TUNNEL_HALF, SILL, BACK))
	_block(kit, Vector3(DOOR.x + 1.15, GROUND - 1.0, deep), Vector3(east, SILL, BACK))
	_block(kit, Vector3(DOOR.x - 1.15, GROUND - 1.0, deep), Vector3(DOOR.x + 1.15, DOOR.y, BACK))
	_block(kit, Vector3(DOOR.x - 1.15, DOOR.y + 4.2, deep), Vector3(DOOR.x + 1.15, SILL, BACK))
	_block(kit, Vector3(west, HEAD, deep), Vector3(east, 24.0, BACK))
	var x := west
	for i in WINDOWS + 1:
		var to := window_x(i) - 1.25 if i < WINDOWS else east
		_block(kit, Vector3(x, SILL, deep), Vector3(to, HEAD, BACK))
		x = window_x(i) + 1.25
	_block(kit, Vector3(west, GROUND - 1.0, BACK), Vector3(east, GROUND, 42.0), _FLAG)
	_add(kit, _stone)
	var trim := MeshKit.new() # dressed stone: round the openings, the piers and the arches from one to the next
	for i in WINDOWS:
		var w := window_x(i)
		_block(trim, Vector3(w - 1.5, SILL - 0.28, BACK - 0.6), Vector3(w + 1.5, SILL, BACK + 0.16), Color(0.5, 0.7, 0))
		_block(trim, Vector3(w - 1.5, HEAD, BACK - 0.6), Vector3(w + 1.5, HEAD + 0.34, BACK + 0.1), Color(0.5, 0.45, 0))
	for k in 5:
		for side: float in [-1.0, 1.0]:
			_block(trim, Vector3(DOOR.x + side * 1.3 - 0.26, DOOR.y + k * 0.84, BACK - 0.5), Vector3(DOOR.x + side * 1.3 + 0.26, DOOR.y + k * 0.84 + 0.8, BACK + 0.14),
				Color(0.5, 0.35 + 0.4 * MeshKit.rnd(k, int(side) + 2), 0))
	_block(trim, Vector3(DOOR.x - 1.6, DOOR.y + 4.2, BACK - 0.5), Vector3(DOOR.x + 1.6, DOOR.y + 4.7, BACK + 0.18), Color(0.5, 0.6, 0))
	for at: float in [PIERS[0] - 40.0, PIERS[0] - 20.0, PIERS[0], PIERS[1], PIERS[1] + 20.0, PIERS[1] + 40.0]:
		for n in 9: # drums, one on the other
			var y0 := GROUND + 0.95 + n * 1.42
			var r := 0.78 + 0.03 * MeshKit.rnd(n, int(at))
			trim.lathe(Transform3D(Basis(Vector3.UP, n * 0.7), Vector3(at, 0, BACK + 0.45)), [Vector2(r - 0.05, y0), Vector2(r, y0 + 0.07), Vector2(r, y0 + 1.33), Vector2(r - 0.05, y0 + 1.42)], 14,
				Color(0.5, 0.35 + 0.45 * MeshKit.rnd(n, int(at), 2), 0))
		trim.lathe(Transform3D(Basis.IDENTITY, Vector3(at, 0, BACK + 0.45)), [Vector2(1.25, GROUND), Vector2(1.25, GROUND + 0.5), Vector2(1.05, GROUND + 0.62), Vector2(1.05, GROUND + 0.8), Vector2(0.8, GROUND + 0.98)], 14, Color(0.5, 0.5, 0))
		trim.lathe(Transform3D(Basis.IDENTITY, Vector3(at, 0, BACK + 0.45)), [Vector2(0.8, 6.1), Vector2(0.98, 6.25), Vector2(0.86, 6.4), Vector2(1.18, 7.1), Vector2(1.26, 7.15), Vector2(1.26, 7.5), Vector2(0.01, 7.5)], 14, Color(0.5, 0.75, 0))
	for mid: float in [-57.6, -37.6, -17.6, 2.4, 22.4, 42.4, 62.4]:
		_arch(trim, Vector2(mid, 7.5), 9.15, 6.0, 0.85, BACK, BACK + 1.0, 34, 4.4)
		_arch(trim, Vector2(mid, 7.5), 9.45, 6.3, 0.55, BACK, BACK + 1.25, 34, 4.4)
	_arch(trim, Vector2(TUNNEL, TUNNEL_SPRING), TUNNEL_HALF, TUNNEL_HALF, 0.55, BACK - 0.5, BACK + 0.22, 15)
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var y := GROUND + k * 1.2
			_block(trim, Vector3(TUNNEL + side * (TUNNEL_HALF + 0.28) - 0.28, y, BACK - 0.5), Vector3(TUNNEL + side * (TUNNEL_HALF + 0.28) + 0.28, minf(y + 1.17, TUNNEL_SPRING), BACK + 0.18),
				Color(0.5, 0.3 + 0.5 * MeshKit.rnd(k, int(side) + 5), 0))
	_add(trim, _stone)
	var bars := MeshKit.new()
	for i in WINDOWS:
		for k in 5:
			var b := window_x(i) - 0.84 + k * 0.42
			bars.bar(Vector3(b, SILL, BACK - 0.35), Vector3(b, HEAD, BACK - 0.35), 0.045, 0.045, 6, Color("1b222a"))
	_add(bars, _matte)
	# the street and the sky behind the bars, and the dark beyond the door
	var night := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(130, 8)
	night.mesh = sheet
	night.position = Vector3(6, 11, BACK - 4.0)
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("48708f")
	night.material_override = sky
	_skies.append(sky)
	night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(night)
	var beyond := MeshInstance3D.new() # what is seen through the door: nothing, until it is day
	var gap := QuadMesh.new()
	gap.size = Vector2(9, 9)
	beyond.mesh = gap
	beyond.position = DOOR + Vector3(0, 2.0, -5.0)
	_outside = StandardMaterial3D.new()
	_outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outside.albedo_color = Color("0d131c")
	beyond.material_override = _outside
	beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beyond)
	_door_light = OmniLight3D.new()
	_door_light.position = DOOR + Vector3(-0.4, 2.6, 0.6)
	_door_light.omni_range = 17.0
	_door_light.light_color = Color("ffdcd2")
	_door_light.visible = false
	add_child(_door_light)
	# a door that nobody has shut: planks, and two bands of iron
	var leaf := MeshKit.new()
	var hinge := Transform3D(Basis(Vector3.UP, -PI * 0.42), DOOR + Vector3(1.1, 0, -0.75))
	for i in 5:
		BarrelBody.beam(leaf, Vector3(0.02 + i * 0.42, 0.04, -0.07), Vector3(0.42 + i * 0.42, 4.05, 0.07), 1, 0.0, MeshKit.rnd(i, 41) * 0.8, hinge)
	for y: float in [0.7, 3.0]:
		BarrelBody.beam(leaf, Vector3(0.0, y, -0.13), Vector3(2.05, y + 0.26, 0.13), 0, 1.0, 0.4, hinge)
	_add(leaf, _wood)


const TUNNEL_SPRING := -1.0


## Under the house it goes on: a low vault with casks on both sides, and a grating far off that lets the moon in.
func _tunnel() -> void:
	var stone := MeshKit.new()
	var shade := Color(0.25, 0.5, 0)
	var z0 := BACK - 0.4
	var z1 := BACK - 13.0
	var ring := PackedVector2Array([Vector2(-TUNNEL_HALF, GROUND)])
	for k in 13:
		ring.append(Vector2(-cos(PI * k / 12.0) * TUNNEL_HALF, TUNNEL_SPRING + sin(PI * k / 12.0) * TUNNEL_HALF))
	ring.append(Vector2(TUNNEL_HALF, GROUND))
	for part in 4:
		var a := lerpf(z0, z1, part / 4.0)
		var b := lerpf(z0, z1, (part + 1) / 4.0)
		for k in ring.size() - 1:
			var p := ring[k]
			var q := ring[k + 1]
			stone.quad(Vector3(TUNNEL + p.x, p.y, a), Vector3(TUNNEL + q.x, q.y, a), Vector3(TUNNEL + q.x, q.y, b), Vector3(TUNNEL + p.x, p.y, b), Vector3(-p.x - q.x, TUNNEL_SPRING * 2.0 - p.y - q.y - 1.0, 0), shade)
		if part: # a rib at every bay
			_arch(stone, Vector2(TUNNEL, TUNNEL_SPRING), TUNNEL_HALF - 0.25, TUNNEL_HALF - 0.25, 0.3, a - 0.3, a + 0.3, 12)
	_block(stone, Vector3(TUNNEL - 4, GROUND - 1.0, z1 - 1.0), Vector3(TUNNEL + 4, GROUND, BACK), _FLAG)
	_block(stone, Vector3(TUNNEL - 4, GROUND, z1 - 0.5), Vector3(TUNNEL + 4, 3.0, z1), shade)
	_add(stone, _stone)
	var wood := MeshKit.new()
	var iron := MeshKit.new()
	var lying := Basis(Vector3.BACK, PI / 2)
	for n in 4:
		for side: float in [-1.0, 1.0]:
			cask(wood, iron, Transform3D(lying, Vector3(TUNNEL + side * 1.75, GROUND + 1.35, BACK - 2.0 - n * 2.7)), 1.1, 1.7, n * 2 + int(side))
	_add(wood, _wood)
	_add(iron, _iron)
	var grate := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.5, 1.0)
	grate.mesh = sheet
	grate.position = Vector3(TUNNEL, -0.4, z1 + 0.06)
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("7fa6c4")
	grate.material_override = sky
	_skies.append(sky)
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grate)
	var bars := MeshKit.new()
	for k in 4:
		bars.bar(Vector3(TUNNEL - 0.54 + k * 0.36, -0.95, z1 + 0.12), Vector3(TUNNEL - 0.54 + k * 0.36, 0.15, z1 + 0.12), 0.045, 0.045, 5, Color("10151b"))
	_add(bars, _matte)
	var pale := OmniLight3D.new()
	pale.light_color = Color("9cc4ea")
	pale.position = Vector3(TUNNEL, 0.3, z1 + 1.6)
	pale.omni_range = 9.0
	pale.light_energy = 1.5
	add_child(pale)


func _steps() -> void:
	var kit := MeshKit.new()
	var rise := (DOOR.y - GROUND) / STEPS
	var run := (DOOR.x - 1.3 - FOOT.x) / STEPS
	for i in STEPS:
		var x := FOOT.x + i * run
		_block(kit, Vector3(x, GROUND, BACK), Vector3(x + run + 0.02, GROUND + (i + 1) * rise - 0.16, BACK + 2.1), Color(0.25, 0.5, 0))
		_block(kit, Vector3(x - 0.07, GROUND + (i + 1) * rise - 0.16, BACK), Vector3(x + run + 0.02, GROUND + (i + 1) * rise, BACK + 2.2), Color(0.5, 0.55 + 0.45 * MeshKit.rnd(i, 31), 0))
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
	for c: Array in [[-13.0, 0.0], [-9.8, 0.0], [-11.4, 2.62], [-6.6, 0.0]]:
		cask(wood, iron, Transform3D(lying, Vector3(c[0], GROUND + 1.95 + c[1], -5.9)), 1.55, 3.5, int(c[0] * 3.0))
	for z: float in [-7.0, -4.8]: # the rack they lie on
		BarrelBody.beam(wood, Vector3(-15.0, GROUND, z - 0.2), Vector3(-4.7, GROUND + 0.5, z + 0.2), 0, 0.0, 0.4)
	cask(wood, iron, Transform3D(Basis.IDENTITY, CAT - Vector3(0, 1.25, 0)), 0.95, 2.5, 12)
	_add(wood, _wood)
	_add(iron, _iron)


const CAT := Vector3(17.4, GROUND + 2.5, -4.1) ## The top of a cask that stands in the light of a window.


func _clutter() -> void:
	var wood := MeshKit.new()
	var kit := MeshKit.new()
	CellarProps.crate(wood, kit, Vector3(-7.0, GROUND, -0.8))
	CellarProps.bottle(kit, Vector3(-4.6, GROUND, 0.2), 0, Basis.IDENTITY)
	CellarProps.bottle(kit, Vector3(-4.0, GROUND, -0.4), 1, Basis.IDENTITY)
	CellarProps.pail(kit, Vector3(16.6, GROUND, 0.7))
	CellarProps.table(wood, kit, Vector3(-13.4, GROUND, 0.7))
	CellarProps.rack(wood, kit, Vector3(18.0, GROUND, BACK + 2.1))
	CellarProps.larder(kit, Vector3(16.1, 3.4, BACK))
	CellarProps.apron(kit, Vector3(14.75, 2.7, BACK + 0.12))
	_add(wood, _wood)
	_add(kit, _matte)
	var chalk := OutsideChalk.material(preload("res://shaders/outside_chalk.gdshader"), 1)
	chalk.set_shader_parameter("grain_tex", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	chalk.set_shader_parameter("bright", 0.36)
	_add(CellarProps.tally(Vector3(15.5, 7.6, BACK + 0.03)), chalk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for w: Array in [[Vector3(PIERS[0] - 0.72, 6.05, BACK + 0.5), Vector3(-0.9, 0, -0.45), Vector3(0, -1.3, 0)], [Vector3(PIERS[1] + 0.72, 6.05, BACK + 0.5), Vector3(0.9, 0, -0.45), Vector3(0, -1.2, 0)],
			[Vector3(PIERS[1] - 0.85, HEAD, BACK + 0.05), Vector3(-1.1, 0, 0.0), Vector3(0, -1.3, 0)], [Vector3(1.15, -6.05, 0.3), Vector3(-1.0, 0, -0.2), Vector3(0, -0.5, 0)]]:
		add_child(CellarProps.web(w[0], w[1], w[2]))


# --- Light in the dust --------------------------------------------------------------------------------------------

func _make_light() -> void:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 3
	var dust := NoiseTexture2D.new()
	dust.width = 256
	dust.height = 256
	dust.seamless = true
	dust.noise = n
	for lamp in 2:
		var m := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/shaft.gdshader")
		mat.set_shader_parameter("lamp", float(lamp))
		mat.set_shader_parameter("dust", dust)
		mat.render_priority = -1
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-40, GROUND, -9), Vector3(90, 20, 14))
		add_child(m)
		_shafts.append(m)
		_under_light.append(mat)
	_motes = MultiMeshInstance3D.new()
	var mote := ShaderMaterial.new()
	mote.shader = preload("res://shaders/mote.gdshader")
	_motes.material_override = mote
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.custom_aabb = AABB(Vector3(-10, GROUND, -9), Vector3(40, 18, 12))
	add_child(_motes)
	_under_light.append(mote)
	_fit_light()
	Graphics.bus.changed.connect(_fit_light)


## As many sheets and motes as this computer can draw.
func _fit_light() -> void:
	var sheets := [2, 4, 6][clampi(Graphics.level, 0, 2)] as int
	for m in _shafts:
		m.mesh = _sheets(sheets, m == _shafts[0])
		(m.material_override as ShaderMaterial).set_shader_parameter("strength", (0.17 if m == _shafts[0] else 0.62) / sheets)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	mm.mesh = quad
	mm.instance_count = [0, 500, 1100][clampi(Graphics.level, 0, 2)]
	for i in mm.instance_count:
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 81), MeshKit.rnd(i, 82), MeshKit.rnd(i, 83), MeshKit.rnd(i, 84)))
	_motes.multimesh = mm


static func _sheets(count: int, moon: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in WINDOWS + (1 if moon else 0):
		var x := window_x(i) if i < WINDOWS else -21.5
		for k in count:
			var at := Vector2(x, lerpf(SILL, HEAD, (k + 0.5) / count))
			for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				verts.append(Vector3(at.x, at.y, 0))
				uvs.append(c)
				uv2.append(at)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# --- The clock ---------------------------------------------------------------------------------------------------

func _make_rider() -> void:
	_rider = Node3D.new()
	add_child(_rider)
	_glow = Scenery.glow_sprite(6.4)
	(_glow.material_override as StandardMaterial3D).no_depth_test = false
	_rider.add_child(_glow)
	_core = Scenery.glow_sprite(3.0) # seen a little even between two windows, or the clock would vanish
	_core.modulate.a = 0.55
	_rider.add_child(_core)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffb060")
	_lamp.omni_range = 13.0
	_lamp.light_energy = 5.0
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
	company(1)


## How many of them come. They walk behind the one with the lantern.
func company(count: int) -> void:
	_company = count
	while _men.size() < count:
		var man := SoldierFigure.new()
		add_child(man)
		man.scale = Vector3.ONE * MEN
		man.shine(0.0)
		man.visible = false
		if not _men.is_empty():
			man.lantern.visible = false
		for part: GeometryInstance3D in man.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_men.append(man)
	_was_x = -100.0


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
	_walk_men(way, on_road)
	for p in _posts:
		p.visible = _day < 0.5 and (not on_road or float(p.get_meta("way")) > way)
	_preview.visible = on_road and ghost >= 0.0
	if _preview.visible:
		_preview.position = street(ghost)
	var here := 1.0 - smoothstep(TURN, TURN + 0.05, way) if on_road else 0.0
	here *= 0.8 + 0.5 * way # it means more every minute
	var from := Vector3(_rider.position.x, LAMP_UP.y, LAMP_UP.z)
	for m in _under_light:
		m.set_shader_parameter("rider", from)
		m.set_shader_parameter("rider_power", here)
	_shafts[1].visible = here > 0.01


## Behind the bars they go by, and stand and wait when the clock does.
func _walk_men(way: float, on_road: bool) -> void:
	var dt := get_process_delta_time()
	var at := street(way)
	var inside := way >= TURN
	var feet := Vector3(at.x - 0.45, SILL - 0.42, STREET.z - 0.65)
	if inside:
		feet = DOOR + Vector3(0.9, 1.7, -2.9).lerp(Vector3(0.0, 0.0, -1.3), (way - TURN) / (1.0 - TURN))
	var jump := absf(feet.x - _was_x) > 2.6
	_still = 0.0 if absf(feet.x - _was_x) > 0.002 else _still + dt
	_was_x = feet.x
	for i in _men.size():
		var man := _men[i]
		man.visible = on_road and i < _company and (i == 0 or not inside)
		if not man.visible:
			continue
		var there := feet - Vector3(i * 1.25 + 0.3 * MeshKit.rnd(i, 3), 0, 0.12 * i)
		if jump:
			man.place(there)
		var walks := _still < 0.35
		var gaze := Vector3(1, 0, 0.05) if walks or i == 0 else Vector3(0.4 - 0.5 * i, 0, 0.8)
		if inside:
			gaze = Vector3(-0.2, 0, 1)
		man.act(dt, there, "walk" if walks or i > 0 else "look", gaze, false, 1.0)
	if on_road and not inside:
		_rider.position = _men[0].lantern.global_position
