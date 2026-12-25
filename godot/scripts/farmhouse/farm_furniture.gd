class_name FarmFurniture
extends Node3D
## What stands and hangs in the kitchen. Things that a job or the evening can change are nodes of their own.

const BACK := FarmShell.BACK
const STOVE := Vector3(3.45, 0, -4.35)
const DRESSER := Vector3(10.62, 0, -4.75)
const MILK := Vector3(9.3, 0, -4.3)
const CLOCK := Vector3(6.05, 3.55, BACK + 0.12)
const PAINT := Color("56707a")
const PAINT_LIGHT := Color("6d8890")
const CHINA := Color("e3e0d4")
const IRON := Color("353a42")
const OAK := Color("8f6a48")
const TABLE_WIDE := 3.0 ## With the chairs.
const TABLE_LEFT := 0.66 ## The top itself.
const SEAT := 0.27 ## The middle of a chair, from either end.
const TABLE_TOP := 1.42
const TABLE_Z := -2.8
const TABLE_DEEP := 0.8 ## Half of it.

var room: FarmRoom
var table: Node3D ## Its origin is the left edge of its leftmost board.
var chairs: Array[Node3D] = [] ## Left and right of the table, in it.
var clues: Dictionary[StringName, Node3D] = {}
var kettle: Node3D
var fire: OmniLight3D
var lamp: Node3D
var door: Node3D ## The leaf, with its hinge at its origin. Shut at 0, and turned inward when it is open.
var cups: Array[Node3D] = [] ## Those that hang on the dresser. One of them can be taken.
var hour: Node3D
var minute: Node3D
var pendulum: Node3D

var _steam: Array[MeshInstance3D] = []
var _coals: StandardMaterial3D
var _steam_mat: StandardMaterial3D
var _time := 0.0


func build(room_: FarmRoom) -> void:
	room = room_
	_stove()
	_dresser()
	_milk()
	_table()
	_hooks()
	_clock()
	_lamp()
	_bits()
	_clues()


static func _block(kit: MeshKit, low: Vector3, high: Vector3, c: Color, rough := 0.0, seed_ := 0) -> void:
	FarmShell.block(kit, low, high, c, rough, seed_)


func _node(at: Vector3, parent: Node = self) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


# --- The stove ---------------------------------------------------------------------------------------------------

func _stove() -> void:
	var n := _node(STOVE)
	var iron := MeshKit.new()
	_block(iron, Vector3(-0.72, 0.18, -0.55), Vector3(0.72, 1.42, 0.5), IRON)
	_block(iron, Vector3(-0.80, 1.42, -0.62), Vector3(0.80, 1.52, 0.58), IRON * Color(1.3, 1.3, 1.3))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.42, 0.38]:
			iron.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), [Vector2(0.05, 0), Vector2(0.09, 0.08), Vector2(0.06, 0.2)], 6, IRON)
	iron.bar(Vector3(0.35, 1.5, -0.3), Vector3(0.35, 4.1, -0.3), 0.13, 0.13, 10, IRON * Color(1.15, 1.15, 1.15))
	iron.bar(Vector3(0.35, 4.05, -0.3), Vector3(0.35, 4.35, -0.95), 0.13, 0.13, 10, IRON * Color(1.15, 1.15, 1.15))
	for y: float in [2.3, 3.4]:
		iron.bar(Vector3(0.35, y, -0.3), Vector3(0.35, y + 0.07, -0.3), 0.155, 0.155, 10, IRON * Color(1.5, 1.5, 1.5))
	_block(iron, Vector3(0.10, 0.62, 0.5), Vector3(0.62, 1.18, 0.55), IRON * Color(1.35, 1.35, 1.35)) # the oven
	iron.bar(Vector3(0.18, 1.08, 0.6), Vector3(0.54, 1.08, 0.6), 0.022, 0.022, 6, Color("a9a492"))
	iron.bar(Vector3(-0.78, 1.36, 0.66), Vector3(0.78, 1.36, 0.66), 0.024, 0.024, 6, Color("a9a492")) # the rail, for a cloth
	_block(iron, Vector3(0.30, 0.86, 0.665), Vector3(0.62, 1.37, 0.685), Color("b9c4c4"))
	_block(iron, Vector3(0.30, 0.93, 0.682), Vector3(0.62, 0.98, 0.69), Color("8c6a72"))
	for k in 5: # the bars before the fire
		var x := -0.56 + k * 0.11
		iron.bar(Vector3(x, 0.62, 0.55), Vector3(x, 1.10, 0.55), 0.02, 0.02, 5, IRON)
	_block(iron, Vector3(-0.64, 0.54, 0.5), Vector3(-0.04, 0.62, 0.57), IRON * Color(1.35, 1.35, 1.35))
	_block(iron, Vector3(-0.64, 1.10, 0.5), Vector3(-0.04, 1.18, 0.57), IRON * Color(1.35, 1.35, 1.35))
	room.add(iron, "plain", n)
	var glow := MeshKit.new()
	_block(glow, Vector3(-0.60, 0.62, 0.49), Vector3(-0.08, 1.10, 0.51), Color.WHITE)
	_coals = StandardMaterial3D.new()
	_coals.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_coals.albedo_color = Color(1.5, 0.52, 0.16)
	var g := MeshInstance3D.new()
	g.mesh = glow.mesh()
	g.material_override = _coals
	n.add_child(g)
	fire = OmniLight3D.new()
	fire.position = Vector3(-0.35, 0.8, 1.0)
	fire.light_color = Color("ff8a45")
	fire.omni_range = 3.6
	fire.light_energy = 1.5
	n.add_child(fire)
	kettle = _node(Vector3(-0.32, 1.52, -0.02), n)
	var k := MeshKit.new()
	var blue := Color("5f8796")
	k.lathe(Transform3D.IDENTITY, [Vector2(0.24, 0), Vector2(0.27, 0.08), Vector2(0.24, 0.25), Vector2(0.13, 0.36), Vector2(0.10, 0.37), Vector2(0.02, 0.42)], 12, blue)
	k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0)), Vector3(0.035, 0.035, 0.035), 4, 6, Color("2c3138"))
	k.bar(Vector3(0.2, 0.14, 0), Vector3(0.40, 0.33, 0), 0.05, 0.028, 7, blue)
	for i in 6:
		var a := PI * i / 6.0
		var b := PI * (i + 1) / 6.0
		k.bar(Vector3(cos(a) * 0.19, 0.30 + sin(a) * 0.26, 0), Vector3(cos(b) * 0.19, 0.30 + sin(b) * 0.26, 0), 0.016, 0.016, 5, Color("2c3138"))
	room.add(k, "plain", kettle)
	_steam_mat = StandardMaterial3D.new()
	_steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_steam_mat.billboard_keep_scale = true
	_steam_mat.albedo_texture = Scenery.glow_texture()
	_steam_mat.albedo_color = Color(0.85, 0.80, 0.74, 0.16)
	for i in 7:
		var s := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.5, 0.5)
		s.mesh = q
		s.material_override = _steam_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kettle.add_child(s)
		_steam.append(s)
	var logs := MeshKit.new()
	for i in 8:
		@warning_ignore("integer_division")
		var y := 0.10 + (i / 3) * 0.17
		var x := 1.02 + (i % 3) * 0.19 + 0.09 * float((i / 3) % 2)
		logs.bar(Vector3(x, y, -0.35), Vector3(x + 0.02, y, 0.35), 0.09, 0.085, 7, Color("6f5642") * (0.85 + 0.3 * MeshKit.rnd(i, 3)))
		logs.bar(Vector3(x + 0.02, y, 0.35), Vector3(x + 0.02, y, 0.355), 0.075, 0.075, 7, Color("c2a27a"))
	room.add(logs, "plain", n)


# --- The dresser -------------------------------------------------------------------------------------------------

func _dresser() -> void:
	var n := _node(DRESSER)
	var kit := MeshKit.new()
	_block(kit, Vector3(-0.95, 0.10, -0.42), Vector3(0.95, 1.42, 0.34), PAINT)
	_block(kit, Vector3(-1.02, 1.42, -0.44), Vector3(1.02, 1.52, 0.42), OAK)
	for x: float in [-0.92, 0.92]:
		_block(kit, Vector3(x - 0.04, 1.52, -0.42), Vector3(x + 0.04, 3.72, -0.06), PAINT)
	_block(kit, Vector3(-0.92, 1.52, -0.43), Vector3(0.92, 3.72, -0.38), PAINT * Color(0.62, 0.62, 0.62))
	for y: float in [2.22, 2.95]:
		_block(kit, Vector3(-0.92, y, -0.42), Vector3(0.92, y + 0.06, -0.05), PAINT_LIGHT)
	_block(kit, Vector3(-1.04, 3.72, -0.44), Vector3(1.04, 3.86, 0.0), PAINT_LIGHT)
	for i in 2:
		var x := -0.46 + i * 0.92
		_block(kit, Vector3(x - 0.39, 0.22, 0.34), Vector3(x + 0.39, 0.98, 0.37), PAINT_LIGHT)
		_block(kit, Vector3(x - 0.39, 1.06, 0.34), Vector3(x + 0.39, 1.34, 0.37), PAINT_LIGHT)
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(x, 1.20, 0.40)), Vector3(0.035, 0.035, 0.035), 4, 6, Color("cbb98a"))
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(x + (0.3 if i == 0 else -0.3), 0.62, 0.40)), Vector3(0.035, 0.035, 0.035), 4, 6, Color("cbb98a"))
	for i in 5: # plates on their edge
		plate(kit, Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(-0.70 + i * 0.35, 3.20, -0.28)), 0.17)
	for i in 3: # and three cups on hooks, for the two who live here and a guest
		var one := _node(Vector3(-0.62 + i * 0.4, 2.66, -0.14), n)
		var c := MeshKit.new()
		cup(c, Transform3D.IDENTITY)
		room.add(c, "plain", one)
		cups.append(one)
		kit.bar(Vector3(-0.62 + i * 0.4, 2.95, -0.14), Vector3(-0.62 + i * 0.4, 2.86, -0.14), 0.008, 0.008, 4, IRON)
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(0.62, 2.28, -0.2)), [Vector2(0.1, 0), Vector2(0.17, 0.12), Vector2(0.13, 0.3), Vector2(0.10, 0.36), Vector2(0.12, 0.42)], 10, Color("9fb4bb"))
	for i in 3:
		kit.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.72 + i * 0.27, 2.28, -0.2)), [Vector2(0.09, 0), Vector2(0.09, 0.2 + 0.05 * i), Vector2(0.10, 0.2 + 0.05 * i), Vector2(0.0, 0.24 + 0.05 * i)], 9, [Color("7b8f7a"), Color("a07f6c"), Color("8a7d94")][i])
	# a crock of salt and a loaf
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(0.66, 1.52, -0.05)), [Vector2(0.13, 0), Vector2(0.15, 0.22), Vector2(0.13, 0.30), Vector2(0.14, 0.31), Vector2(0.0, 0.36)], 10, Color("8a7568"))
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(-0.55, 1.60, 0.0)), Vector3(0.27, 0.15, 0.17), 5, 9, Color("a97a4d"), 0.15, 4)
	room.add(kit, "plain", n)


static func cup(kit: MeshKit, t: Transform3D, c := CHINA) -> void:
	kit.lathe(t, [Vector2(0.055, 0), Vector2(0.085, 0.05), Vector2(0.092, 0.16), Vector2(0.075, 0.155), Vector2(0.06, 0.05)], 10, c)
	kit.lathe(t, [Vector2(0.0935, 0.105), Vector2(0.0945, 0.135)], 10, Color("5c7f97"))
	for i in 4:
		var a := -PI * 0.5 + PI * i / 4.0
		var b := -PI * 0.5 + PI * (i + 1) / 4.0
		kit.bar(t * Vector3(0.085 + cos(a) * 0.05, 0.085 + sin(a) * 0.045, 0), t * Vector3(0.085 + cos(b) * 0.05, 0.085 + sin(b) * 0.045, 0), 0.011, 0.011, 4, c)


static func plate(kit: MeshKit, t: Transform3D, r: float) -> void:
	kit.lathe(t, [Vector2(0.0, 0.0), Vector2(r * 0.6, 0.0), Vector2(r, 0.035), Vector2(r * 0.96, 0.045)], 14, CHINA)
	kit.lathe(t, [Vector2(r * 0.74, 0.021), Vector2(r * 0.84, 0.032)], 14, Color("5c7f97"))


## A can as high as a table, with a pump on it that can be heard in the yard.
func _milk() -> void:
	var n := _node(MILK)
	var kit := MeshKit.new()
	var tin := Color("a9b4ba")
	kit.lathe(Transform3D.IDENTITY, [Vector2(0.25, 0), Vector2(0.27, 0.04), Vector2(0.25, 0.08), Vector2(0.25, 0.72), Vector2(0.27, 0.76), Vector2(0.15, 0.98), Vector2(0.15, 1.12), Vector2(0.18, 1.14), Vector2(0.17, 1.20), Vector2(0.0, 1.24)], 14, tin)
	kit.bar(Vector3(0, 1.2, 0), Vector3(0, 1.72, 0), 0.045, 0.035, 8, IRON * Color(1.5, 1.5, 1.5))
	kit.bar(Vector3(0, 1.62, 0), Vector3(0.20, 1.60, 0.12), 0.03, 0.03, 6, IRON * Color(1.5, 1.5, 1.5))
	kit.bar(Vector3(0.20, 1.60, 0.12), Vector3(0.21, 1.50, 0.12), 0.03, 0.026, 6, IRON * Color(1.5, 1.5, 1.5))
	kit.bar(Vector3(0.02, 1.72, 0), Vector3(-0.24, 1.94, 0.10), 0.02, 0.02, 5, IRON * Color(1.5, 1.5, 1.5))
	kit.bar(Vector3(-0.24, 1.94, 0.10), Vector3(-0.32, 1.90, 0.13), 0.035, 0.035, 6, OAK)
	room.add(kit, "plain", n)


# --- The table ---------------------------------------------------------------------------------------------------

func _table() -> void:
	table = _node(Vector3(6, 0, TABLE_Z))
	var kit := MeshKit.new()
	for i in 4:
		_block(kit, Vector3(TABLE_LEFT, TABLE_TOP - 0.10, -TABLE_DEEP + i * 0.4), Vector3(TABLE_WIDE - TABLE_LEFT, TABLE_TOP, -TABLE_DEEP + i * 0.4 + 0.385), OAK * (0.92 + 0.16 * MeshKit.rnd(i, 77)))
	room.add(kit, "beam", table)
	var legs := MeshKit.new()
	for x: float in [TABLE_LEFT + 0.14, TABLE_WIDE - TABLE_LEFT - 0.14]:
		for z: float in [-0.64, 0.64]:
			_block(legs, Vector3(x - 0.075, 0, z - 0.075), Vector3(x + 0.075, TABLE_TOP - 0.1, z + 0.075), OAK * 0.85)
	_block(legs, Vector3(TABLE_LEFT + 0.14, TABLE_TOP - 0.26, 0.60), Vector3(TABLE_WIDE - TABLE_LEFT - 0.14, TABLE_TOP - 0.1, 0.66), OAK * 0.8)
	room.add(legs, "post", table)
	for i in 2:
		var c := _node(Vector3(SEAT if i == 0 else TABLE_WIDE - SEAT, 0, 0.0), table)
		c.rotation.y = 0.0 if i == 0 else PI + 0.32 # pushed back a little: somebody just got up
		_chair(c, i)
		chairs.append(c)
	var on := MeshKit.new()
	plate(on, Transform3D(Basis.IDENTITY, Vector3(1.55, TABLE_TOP, -0.42)), 0.24)
	on.ball(Transform3D(Basis.IDENTITY, Vector3(1.48, TABLE_TOP + 0.10, -0.42)), Vector3(0.09, 0.08, 0.09), 4, 7, Color("8a9a62"), 0.1, 2)
	on.ball(Transform3D(Basis.IDENTITY, Vector3(1.66, TABLE_TOP + 0.10, -0.38)), Vector3(0.085, 0.08, 0.085), 4, 7, Color("a85f58"), 0.1, 3)
	room.add(on, "plain", table)


## Looks to +x, with the seat over its origin.
func _chair(n: Node3D, i: int) -> void:
	var kit := MeshKit.new()
	var c := OAK * (0.78 + 0.1 * i)
	_block(kit, Vector3(-0.32, 0.78, -0.32), Vector3(0.30, 0.86, 0.32), c)
	for z: float in [-0.27, 0.27]:
		kit.bar(Vector3(0.25, 0, z), Vector3(0.25, 0.8, z), 0.042, 0.042, 6, c)
		kit.bar(Vector3(-0.30, 0, z), Vector3(-0.38, 1.95, z), 0.045, 0.036, 6, c)
		kit.bar(Vector3(-0.31, 0.34, z), Vector3(0.25, 0.34, z), 0.026, 0.026, 5, c)
	for y: float in [1.28, 1.55, 1.82]:
		var x := -0.30 - 0.08 * y / 1.95
		_block(kit, Vector3(x - 0.025, y, -0.27), Vector3(x + 0.02, y + 0.12, 0.27), c)
	room.add(kit, "plain", n)


# --- On the walls ------------------------------------------------------------------------------------------------

func _hooks() -> void:
	var kit := MeshKit.new()
	var z := BACK + 0.07
	_block(kit, Vector3(2.02, 3.02, BACK), Vector3(2.02 + 2.9, 3.16, BACK + 0.07), FarmShell.TIMBER_LIGHT)
	var coats: Array[Array] = [[2.22, Color("4e5f6e"), 1.0], [2.72, Color("755f50"), 0.94], [4.28, Color("8c5f68"), 0.58]]
	for i in 6:
		var x := 2.2 + i * 0.5
		kit.bar(Vector3(x, 3.08, z), Vector3(x, 3.10, z + 0.14), 0.018, 0.014, 5, IRON)
	for c in coats: # two that belong here, and a small one that does not
		coat(kit, Vector3(c[0], 3.05, z + 0.10), c[1], c[2])
	# a scarf, and a hat with a feather
	_block(kit, Vector3(4.62, 2.1, z + 0.05), Vector3(4.76, 3.05, z + 0.12), Color("93a08d"))
	_block(kit, Vector3(4.72, 2.35, z + 0.04), Vector3(4.86, 3.05, z + 0.10), Color("83907d"))
	room.add(kit, "plain", self)


static func coat(kit: MeshKit, at: Vector3, c: Color, size: float) -> void:
	var t := Transform3D(Basis.from_scale(Vector3(size, size, size * 0.7)), at - Vector3(0, 1.62 * size, 0))
	kit.lathe(t, [Vector2(0.36, 0.0), Vector2(0.31, 0.5), Vector2(0.25, 1.0), Vector2(0.24, 1.36), Vector2(0.10, 1.56), Vector2(0.07, 1.64)], 9, c, 0.55)
	for side: float in [-1.0, 1.0]:
		kit.bar(t * Vector3(side * 0.21, 1.42, 0.03), t * Vector3(side * 0.33, 0.62, 0.07), 0.085 * size, 0.07 * size, 7, c * 0.88)
	for i in 4:
		kit.ball(Transform3D(Basis.IDENTITY, t * Vector3(0.02, 0.55 + i * 0.24, 0.17 - i * 0.014)), Vector3.ONE * 0.022, 3, 5, Color("d6cdb8"))


func _clock() -> void:
	var n := _node(CLOCK)
	var kit := MeshKit.new()
	_block(kit, Vector3(-0.30, -0.95, -0.12), Vector3(0.30, 0.42, 0.10), Color("6b4a38"))
	kit.tri(Vector3(-0.38, 0.42, 0.11), Vector3(0.38, 0.42, 0.11), Vector3(0, 0.74, 0.11), Vector3.BACK, Color("7d5842"))
	kit.quad(Vector3(-0.38, 0.42, 0.11), Vector3(0, 0.74, 0.11), Vector3(0, 0.74, -0.1), Vector3(-0.38, 0.42, -0.1), Vector3(-1, 1, 0), Color("7d5842"))
	kit.quad(Vector3(0.38, 0.42, 0.11), Vector3(0, 0.74, 0.11), Vector3(0, 0.74, -0.1), Vector3(0.38, 0.42, -0.1), Vector3(1, 1, 0), Color("7d5842"))
	kit.bar(Vector3(0, 0.1, 0.10), Vector3(0, 0.1, 0.125), 0.255, 0.255, 20, Color("d9d2bd"))
	for i in 12:
		var d := Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0)
		kit.bar(Vector3(0, 0.1, 0.13) + d * 0.195, Vector3(0, 0.1, 0.13) + d * 0.235, 0.012 if i % 3 == 0 else 0.007, 0.012 if i % 3 == 0 else 0.007, 4, Color("39332f"))
	_block(kit, Vector3(-0.21, -0.88, 0.095), Vector3(0.21, -0.22, 0.105), Color("2a2320"))
	room.add(kit, "plain", n)
	var hands: Array[Node3D] = []
	for i in 3:
		var h := _node(Vector3(0, 0.1 if i < 2 else -0.22, 0.14 + 0.01 * i), n)
		var hk := MeshKit.new()
		if i < 2:
			hk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.05 + 0.035 * i, 0)), Vector3(0.026 - 0.008 * i, 0.15 + 0.07 * i, 0.008), Color("2e2a28"))
		else:
			hk.bar(Vector3.ZERO, Vector3(0, -0.46, 0), 0.008, 0.008, 4, Color("c4ac74"))
			hk.bar(Vector3(0, -0.5, -0.01), Vector3(0, -0.5, 0.015), 0.07, 0.07, 12, Color("d6bd80"))
		room.add(hk, "plain", h)
		hands.append(h)
	hour = hands[0]
	minute = hands[1]
	pendulum = hands[2]


func _lamp() -> void:
	lamp = _node(Vector3(FarmRoom.LAMP.x, FarmShell.HIGH - 0.02, FarmRoom.LAMP.z))
	var drop := FarmShell.HIGH - 0.02 - FarmRoom.LAMP.y
	var kit := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		kit.bar(Vector3(0, 0, 0), Vector3(side * 0.24, -drop + 0.42, 0), 0.012, 0.012, 4, Color("7d725c"))
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(0, -drop, 0)), [Vector2(0.62, 0.16), Vector2(0.56, 0.24), Vector2(0.24, 0.44), Vector2(0.10, 0.50), Vector2(0.09, 0.62)], 18, Color("6f8f86"))
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(0, -drop, 0)), [Vector2(0.03, -0.34), Vector2(0.14, -0.28), Vector2(0.17, -0.18), Vector2(0.08, -0.10)], 10, Color("b39a62"))
	room.add(kit, "plain", lamp).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var inner := MeshKit.new()
	inner.lathe(Transform3D(Basis.IDENTITY, Vector3(0, -drop, 0)), [Vector2(0.60, 0.155), Vector2(0.54, 0.225), Vector2(0.23, 0.42)], 18, Color.WHITE)
	inner.lathe(Transform3D(Basis.IDENTITY, Vector3(0, -drop, 0)), [Vector2(0.06, -0.10), Vector2(0.085, 0.02), Vector2(0.05, 0.20), Vector2(0.045, 0.32)], 10, Color.WHITE)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.cull_mode = BaseMaterial3D.CULL_DISABLED
	hot.albedo_color = Color(1.9, 1.25, 0.62)
	room.lamp_glass = hot
	var m := MeshInstance3D.new()
	m.mesh = inner.mesh()
	m.material_override = hot
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(m)
	var halo := Scenery.glow_sprite(3.3)
	(halo.material_override as StandardMaterial3D).no_depth_test = false
	halo.modulate = Color(1.0, 0.66, 0.32, 0.30)
	halo.position = Vector3(0, -drop, 0.3)
	lamp.add_child(halo)
	room.halo = halo


func _bits() -> void:
	var kit := MeshKit.new()
	# onions and herbs on the beams
	for i in 9:
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(8.35 + 0.05 * sin(i * 2.4), 4.75 - i * 0.10, -1.0 + 0.06 * cos(i * 2.4))), Vector3(0.09, 0.08, 0.09), 4, 7, Color("b5835a") * (0.85 + 0.3 * MeshKit.rnd(i, 5)), 0.1, i)
	for k in 3:
		var x := 0.9 + k * 0.28
		for i in 9:
			var a := Vector3(x + (MeshKit.rnd(i, k, 1) - 0.5) * 0.22, 4.2 + 0.2 * MeshKit.rnd(i, k, 2), -1.2)
			kit.bar(Vector3(x, 4.93, -1.2), a, 0.014, 0.03, 4, Color("6f7f5e") * (0.8 + 0.4 * MeshKit.rnd(i, k, 3)))
	# curtains, drawn aside by somebody who wants to see who comes
	var w := FarmShell.WINDOW
	for side in 2:
		for i in 6:
			var x := (w.position.x - 0.2 + i * 0.085) if side == 0 else (w.end.x + 0.2 - i * 0.085)
			var top := w.end.y + 0.22
			kit.bar(Vector3(x, top, BACK + 0.16), Vector3(x + (0.03 if side == 0 else -0.03) * sin(i * 1.7), w.position.y - 0.18, BACK + 0.17 + 0.03 * (i % 2)), 0.05, 0.062, 5, Color("a8737a") if i % 2 else Color("bfa7a0"))
	kit.bar(Vector3(w.position.x - 0.32, w.end.y + 0.24, BACK + 0.16), Vector3(w.end.x + 0.32, w.end.y + 0.24, BACK + 0.16), 0.022, 0.022, 6, IRON)
	# on the sill: a plant that is doing well
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(12.25, w.position.y, BACK + 0.14)), [Vector2(0.08, 0), Vector2(0.12, 0.2), Vector2(0.13, 0.21)], 9, Color("9a6552"))
	for i in 8:
		var a := TAU * i / 8.0
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(12.25 + cos(a) * 0.12, w.position.y + 0.32 + 0.07 * (i % 3), BACK + 0.16 + sin(a) * 0.06)), Vector3(0.09, 0.06, 0.07), 3, 6, Color("6d8a62") * (0.8 + 0.4 * MeshKit.rnd(i, 9)), 0.2, i)
	# a picture of a ship, that nobody here has ever been on
	_block(kit, Vector3(7.55, 2.75, BACK), Vector3(8.75, 3.6, BACK + 0.06), Color("6b5138"))
	_block(kit, Vector3(7.63, 2.83, BACK + 0.05), Vector3(8.67, 3.52, BACK + 0.07), Color("7f97a0"))
	_block(kit, Vector3(7.63, 2.83, BACK + 0.06), Vector3(8.67, 3.02, BACK + 0.08), Color("4f6a74"))
	kit.quad(Vector3(7.95, 3.06, BACK + 0.085), Vector3(8.35, 3.06, BACK + 0.085), Vector3(8.28, 2.98, BACK + 0.085), Vector3(8.02, 2.98, BACK + 0.085), Vector3.BACK, Color("4a3a34"))
	kit.tri(Vector3(8.13, 3.09, BACK + 0.085), Vector3(8.34, 3.11, BACK + 0.085), Vector3(8.13, 3.42, BACK + 0.085), Vector3.BACK, Color("dcd6c4"))
	kit.tri(Vector3(8.10, 3.09, BACK + 0.085), Vector3(7.95, 3.11, BACK + 0.085), Vector3(8.10, 3.34, BACK + 0.085), Vector3.BACK, Color("cdc6b2"))
	_door()
	# the mat, and a broom in the corner
	_block(kit, Vector3(0.35, 0.0, BACK + 0.25), Vector3(1.75, 0.035, BACK + 1.05), Color("6b6350"), 0.03, 3)
	kit.bar(Vector3(13.72, 0.35, BACK + 0.35), Vector3(13.84, 2.5, BACK + 0.12), 0.022, 0.022, 5, OAK)
	for i in 9:
		kit.bar(Vector3(13.72, 0.42, BACK + 0.35), Vector3(13.55 + i * 0.04, 0.02, BACK + 0.36 + 0.05 * (i % 3)), 0.03, 0.022, 4, Color("a08c5c"))
	room.add(kit, "plain", self)


func _door() -> void:
	var d := FarmShell.DOOR
	var hinge := Vector3(d.position.x, 0, BACK)
	door = _node(hinge)
	var kit := MeshKit.new()
	for i in 5:
		var x := d.position.x + i * d.size.x / 5.0
		_block(kit, Vector3(x + 0.012, 0.02, BACK - 0.12), Vector3(x + d.size.x / 5.0 - 0.012, d.end.y - 0.02, BACK - 0.03), Color("5e6f64") * (0.9 + 0.2 * MeshKit.rnd(i, 70)))
	for y: float in [0.6, 2.7]:
		_block(kit, Vector3(d.position.x + 0.05, y, BACK - 0.03), Vector3(d.end.x - 0.05, y + 0.17, BACK + 0.01), Color("536258"))
		_block(kit, Vector3(d.position.x - 0.02, y + 0.05, BACK), Vector3(d.position.x + 0.7, y + 0.12, BACK + 0.025), IRON)
	kit.bar(Vector3(d.end.x - 0.2, 1.72, BACK), Vector3(d.end.x - 0.2, 1.72, BACK + 0.10), 0.02, 0.02, 5, IRON)
	kit.bar(Vector3(d.end.x - 0.36, 1.72, BACK + 0.10), Vector3(d.end.x - 0.17, 1.72, BACK + 0.10), 0.024, 0.024, 6, IRON * Color(1.6, 1.6, 1.6))
	room.add(kit, "plain", door).position = -hinge


# --- What there should not be ------------------------------------------------------------------------------------

func _clues() -> void:
	# the fourth cup, on the dresser, with the milk still in it
	var at := _node(DRESSER + Vector3(0.10, 1.52, 0.24))
	at.scale = Vector3.ONE * 1.35
	var kit := MeshKit.new()
	cup(kit, Transform3D.IDENTITY)
	kit.bar(Vector3(0, 0.10, 0), Vector3(0, 0.105, 0), 0.075, 0.075, 10, Color("fbf8ee"))
	room.add(kit, "plain", at)
	clues[&"cup"] = at
	# a mitten, dropped where it was drying
	at = _node(Vector3(3.95, 0.0, -2.75))
	at.rotation.y = 0.5
	kit = MeshKit.new()
	var red := Color("b5646f")
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), Vector3(0.17, 0.06, 0.12), 4, 9, red, 0.12, 1)
	kit.ball(Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.05, 0.05, 0.13)), Vector3(0.09, 0.045, 0.05), 4, 7, red, 0.12, 2)
	_block(kit, Vector3(-0.27, 0.0, -0.085), Vector3(-0.13, 0.10, 0.085), Color("e6d9cc"), 0.02, 2)
	room.add(kit, "plain", at)
	clues[&"mitten"] = at
	# sawdust, from under the boards that come up
	at = _node(Vector3(5.45, 0.0, -1.0))
	kit = MeshKit.new()
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(0.36, 0.10, 0.24), 4, 11, Color("dcc491"), 0.35, 5)
	for i in 60:
		var a := TAU * MeshKit.rnd(i, 1, 80)
		var r := 0.3 + 0.55 * MeshKit.rnd(i, 2, 80)
		_block(kit, Vector3(cos(a) * r - 0.02, 0.0, sin(a) * r * 0.7 - 0.02), Vector3(cos(a) * r + 0.02, 0.02, sin(a) * r * 0.7 + 0.015), Color("dcc491"))
	room.add(kit, "plain", at)
	clues[&"sawdust"] = at
	# a second blanket, over the back of a chair in a house where nobody sleeps in the kitchen
	at = _node(Vector3.ZERO, chairs[1])
	kit = MeshKit.new()
	blanket_over(kit)
	room.add(kit, "plain", at)
	clues[&"blanket"] = at


static func blanket_over(kit: MeshKit) -> void:
	var tones: Array[Color] = [Color("a86f78"), Color("d9cdb8"), Color("6f8496"), Color("d9cdb8")]
	for side: float in [-1.0, 1.0]: # one half down the back, a longer one over the seat
		for row in 7:
			var y1 := 2.03 - row * (0.16 if side < 0.0 else 0.17)
			var y0 := y1 - 0.18
			for i in 6:
				var z0 := -0.40 + i * 0.14
				var x := -0.385 + side * (0.05 + 0.012 * row + 0.018 * sin(i * 2.1 + row))
				_block(kit, Vector3(x - 0.02, y0 - 0.03 * MeshKit.rnd(i, 7) * float(row == 6), z0), Vector3(x + 0.02, y1, z0 + 0.142), tones[row % 4] * (0.93 + 0.07 * float(i % 2)))
	_block(kit, Vector3(-0.46, 1.99, -0.40), Vector3(-0.31, 2.05, 0.44), tones[0])
	for row in 7: # the edge that hangs to our side
		_block(kit, Vector3(-0.47 - 0.012 * row, 1.85 - row * 0.165, -0.435), Vector3(-0.30 + 0.012 * row, 2.03 - row * 0.165, -0.405), tones[row % 4])


func breathe(dt: float, still: float) -> void:
	_time += dt * (1.0 - still)
	var k := 0.5 + 0.5 * sin(_time * 7.3) * sin(_time * 4.1 + 1.0)
	var low := 1.0 - 0.8 * room.day # by the morning it has burnt down
	fire.light_energy = (1.3 + 0.5 * k) * low
	_coals.albedo_color = Color(1.35 + 0.3 * k, 0.46 + 0.12 * k, 0.13) * low
	for i in _steam.size():
		var p := fposmod(_time * 0.33 + i / float(_steam.size()), 1.0)
		_steam[i].position = Vector3(0.42 + 0.12 * sin(p * 5.0 + i) * p, 0.36 + p * 1.5, 0.02 * i)
		_steam[i].scale = Vector3.ONE * (0.25 + p * 1.2)
		_steam[i].transparency = 1.0 - sin(p * PI) * (0.35 + 0.65 * room.kettle_boils)
