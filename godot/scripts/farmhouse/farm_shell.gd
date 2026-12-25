class_name FarmShell
extends Node3D
## What never changes in the farmhouse: walls and ceiling, the roof over it, the hollow under the floor and the earth round
## that, and the wet night outside. Cut open along z = 0, like a doll's house. x counts boards, y is 0 on the floor.

const BACK := -5.2
const HIGH := 5.3 ## The ceiling.
const GROUND := -1.20 ## The bottom of the hollow.
const UNDER := -0.09
const HOLLOW := Vector2(2.0, 13.0)
const WIDE := 14.0
const WALL := 0.42

const DOOR := Rect2(0.28, 0.0, 1.5, 3.5)
const WINDOW := Rect2(11.75, 1.75, 1.85, 1.85)

const PLASTER := Color("c2ad8c")
const PANEL := Color("5d7974")
const PANEL_LIGHT := Color("6f8c85")
const TIMBER := Color("5e4836")
const TIMBER_LIGHT := Color("866a4c")
const CUT := Color("3a4250") ## Where the saw went through the house.
const SOIL := Color("4a4048")
const STONE := Color("6d7682")

var room: FarmRoom
var pane: ShaderMaterial
var beyond: ShaderMaterial
var wet: MultiMeshInstance3D ## The rain that is seen through the open door.


func build(room_: FarmRoom) -> void:
	room = room_
	_walls()
	_ceiling()
	_roof()
	_hollow()
	_earth()
	_night()


static func block(kit: MeshKit, low: Vector3, high: Vector3, c: Color, rough := 0.0, seed_ := 0) -> void:
	kit.box(Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low, c, rough, seed_)


func _shade(c: Color, a: int, b := 0, by := 0.16) -> Color:
	var k := 1.0 - by * 0.5 + by * MeshKit.rnd(a, b, 31)
	return Color(c.r * k, c.g * k, c.b * k)


# --- The kitchen -------------------------------------------------------------------------------------------------

func _walls() -> void:
	var plaster := MeshKit.new()
	var t := WALL
	# the back wall, round the door and the window
	block(plaster, Vector3(-t, 0, BACK - t), Vector3(DOOR.position.x, HIGH, BACK), PLASTER)
	block(plaster, Vector3(DOOR.position.x, DOOR.end.y, BACK - t), Vector3(DOOR.end.x, HIGH, BACK), PLASTER)
	block(plaster, Vector3(DOOR.end.x, 0, BACK - t), Vector3(WINDOW.position.x, HIGH, BACK), PLASTER)
	block(plaster, Vector3(WINDOW.position.x, 0, BACK - t), Vector3(WINDOW.end.x, WINDOW.position.y, BACK), PLASTER)
	block(plaster, Vector3(WINDOW.position.x, WINDOW.end.y, BACK - t), Vector3(WINDOW.end.x, HIGH, BACK), PLASTER)
	block(plaster, Vector3(WINDOW.end.x, 0, BACK - t), Vector3(WIDE + t, HIGH, BACK), PLASTER)
	block(plaster, Vector3(-t, 0, BACK), Vector3(0, HIGH, -0.04), PLASTER)
	block(plaster, Vector3(WIDE, 0, BACK), Vector3(WIDE + t, HIGH, -0.04), PLASTER)
	room.add(plaster, "plaster", self)
	# panels to the height of a chair's back, and a rail over them
	var wood := MeshKit.new()
	for i in 34:
		var x0 := i * WIDE / 34.0
		var x1 := x0 + WIDE / 34.0 - 0.03
		if x1 > DOOR.position.x - 0.1 and x0 < DOOR.end.x + 0.1:
			continue
		block(wood, Vector3(x0, 0.0, BACK), Vector3(x1, 1.42, BACK + 0.05), _shade(PANEL, i, 1))
	for i in 12:
		var z0 := BACK + i * 5.16 / 12.0
		for side: float in [0.0, WIDE - 0.05]:
			block(wood, Vector3(side, 0, z0 + 0.015), Vector3(side + 0.05, 1.42, z0 + 0.415), _shade(PANEL, i, 2 + int(side)))
	room.add(wood, "post", self)
	var rail := MeshKit.new()
	block(rail, Vector3(DOOR.end.x + 0.16, 1.42, BACK), Vector3(WIDE, 1.53, BACK + 0.10), PANEL_LIGHT)
	block(rail, Vector3(DOOR.end.x + 0.16, 0.0, BACK), Vector3(WIDE, 0.17, BACK + 0.09), PANEL * Color(0.8, 0.8, 0.8))
	# frames of the door and the window
	for r: Rect2 in [DOOR, WINDOW]:
		var sill := r == WINDOW
		block(rail, Vector3(r.position.x - 0.14, r.end.y, BACK - 0.05), Vector3(r.end.x + 0.14, r.end.y + 0.15, BACK + 0.09), TIMBER_LIGHT)
		if sill:
			block(rail, Vector3(r.position.x - 0.22, r.position.y - 0.10, BACK - 0.05), Vector3(r.end.x + 0.22, r.position.y, BACK + 0.30), TIMBER_LIGHT)
			block(rail, Vector3(r.position.x, r.position.y + r.size.y * 0.5 - 0.03, BACK - 0.14), Vector3(r.end.x, r.position.y + r.size.y * 0.5 + 0.03, BACK - 0.06), TIMBER_LIGHT)
	room.add(rail, "beam", self)
	var posts := MeshKit.new()
	for r: Rect2 in [DOOR, WINDOW]:
		block(posts, Vector3(r.position.x - 0.14, r.position.y, BACK - 0.05), Vector3(r.position.x, r.end.y, BACK + 0.08), TIMBER_LIGHT)
		block(posts, Vector3(r.end.x, r.position.y, BACK - 0.05), Vector3(r.end.x + 0.14, r.end.y, BACK + 0.08), TIMBER_LIGHT)
	block(posts, Vector3(WINDOW.get_center().x - 0.03, WINDOW.position.y, BACK - 0.14), Vector3(WINDOW.get_center().x + 0.03, WINDOW.end.y, BACK - 0.06), TIMBER_LIGHT)
	room.add(posts, "post", self)
	pane = ShaderMaterial.new()
	pane.shader = preload("res://shaders/farm_pane.gdshader")
	pane.set_shader_parameter("size", WINDOW.size)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = WINDOW.size
	glass.mesh = q
	glass.material_override = pane
	glass.position = Vector3(WINDOW.get_center().x, WINDOW.get_center().y, BACK - 0.15)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	# where the saw went through: the same dark edge all round the room
	var edge := MeshKit.new()
	block(edge, Vector3(-WALL, -0.02, -0.05), Vector3(0.0, HIGH + 0.3, 0.0), CUT)
	block(edge, Vector3(WIDE, -0.02, -0.05), Vector3(WIDE + WALL, HIGH + 0.3, 0.0), CUT)
	for i in 9:
		for side: float in [-WALL, WIDE]:
			block(edge, Vector3(side + 0.03, 0.05 + i * 0.6, -0.05), Vector3(side + WALL - 0.03, 0.05 + i * 0.6 + 0.54, 0.02), _shade(CUT * 1.25, i, int(side), 0.5), 0.05, i)
	room.add(edge, "plain", self)


func _ceiling() -> void:
	var kit := MeshKit.new()
	block(kit, Vector3(-WALL, HIGH, BACK - WALL), Vector3(WIDE + WALL, HIGH + 0.12, 0.0), TIMBER * Color(0.8, 0.8, 0.8))
	room.add(kit, "beam", self)
	var beams := MeshKit.new()
	for i in 6:
		var x := 0.9 + i * 2.44
		block(beams, Vector3(x - 0.17, HIGH - 0.34, BACK), Vector3(x + 0.17, HIGH, 0.01), _shade(TIMBER, i, 5), 0.03, i)
	room.add(beams, "board", self)


## Over the ceiling: rafters, thatch, and what a farm keeps there.
func _roof() -> void:
	var ridge := Vector2(7.0, 10.6)
	var eaves := 5.0
	var thatch := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(7.0 + side * 8.6, eaves - 0.35)
		var n := 11
		for i in n:
			var a := foot.lerp(ridge, float(i) / n)
			var b := foot.lerp(ridge, float(i + 1) / n + 0.03)
			var up := Vector2(-(b - a).y, (b - a).x).normalized() * (-side) * -1.0
			if up.y < 0.0:
				up = -up
			var c := _shade(Color("585a55"), i, int(side) + 3, 0.35)
			var z1 := 0.06 + 0.05 * MeshKit.rnd(i, 4)
			thatch.quad(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x + up.x * 0.42, b.y + up.y * 0.42, z1), Vector3(a.x + up.x * 0.52, a.y + up.y * 0.52, z1), Vector3.BACK, c)
			thatch.quad(Vector3(a.x + up.x * 0.52, a.y + up.y * 0.52, z1), Vector3(b.x + up.x * 0.42, b.y + up.y * 0.42, z1), Vector3(b.x + up.x * 0.42, b.y + up.y * 0.42, BACK - 0.8), Vector3(a.x + up.x * 0.52, a.y + up.y * 0.52, BACK - 0.8), Vector3(up.x, up.y, 0), c)
			thatch.quad(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, BACK - 0.8), Vector3(a.x, a.y, BACK - 0.8), Vector3(-up.x, -up.y, 0), c * Color(0.6, 0.6, 0.6))
	room.add(thatch, "earth", self)
	var wood := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		wood.bar(Vector3(7.0 + side * 7.9, HIGH + 0.1, -0.1), Vector3(7.0, ridge.y - 0.1, -0.1), 0.11, 0.11, 4, TIMBER)
	block(wood, Vector3(3.2, 7.6, -0.2), Vector3(10.8, 7.8, -0.02), TIMBER)
	for x: float in [3.6, 10.4]:
		block(wood, Vector3(x - 0.1, HIGH, -0.2), Vector3(x + 0.1, 7.7, -0.04), TIMBER)
	block(wood, Vector3(-WALL, HIGH + 0.02, -0.08), Vector3(WIDE + WALL, HIGH + 0.30, 0.03), TIMBER * Color(0.9, 0.9, 0.9))
	# a trunk, a cradle that is too small for anybody by now, and hay
	block(wood, Vector3(4.4, HIGH + 0.12, -1.6), Vector3(6.0, HIGH + 1.0, -0.6), Color("4e4a50"), 0.05, 3)
	block(wood, Vector3(8.0, HIGH + 0.3, -1.4), Vector3(9.3, HIGH + 0.8, -0.7), Color("5a4b44"), 0.04, 4)
	block(wood, Vector3(7.95, HIGH + 0.3, -1.4), Vector3(8.05, HIGH + 1.25, -0.7), Color("5a4b44"), 0.04, 5)
	for i in 5:
		wood.ball(Transform3D(Basis.IDENTITY, Vector3(11.0 + i * 0.5, HIGH + 0.25, -1.0 - 0.3 * (i % 2))), Vector3(0.55, 0.42 - 0.04 * i, 0.5), 4, 7, Color("5f5b48"), 0.5, i)
	room.add(wood, "plain", self)
	var back := MeshKit.new()
	back.tri(Vector3(-1.4, HIGH, BACK), Vector3(15.4, HIGH, BACK), Vector3(7.0, ridge.y, BACK), Vector3.BACK, Color("1d2530"))
	room.add(back, "plain", self)


# --- Under the floor ---------------------------------------------------------------------------------------------

func _hollow() -> void:
	var stones := MeshKit.new()
	# the foundation at the back: rough stones that somebody has been looking at for months
	var y := GROUND
	var row := 0
	while y < UNDER - 0.05:
		var tall := minf(0.36 + 0.08 * MeshKit.rnd(row, 9), UNDER - y)
		var x := HOLLOW.x - 0.4 * MeshKit.rnd(row, 3)
		var n := 0
		while x < HOLLOW.y:
			var w := 0.5 + 0.55 * MeshKit.rnd(row, n, 6)
			block(stones, Vector3(x + 0.02, y + 0.02, BACK - 0.4), Vector3(x + w - 0.02, y + tall - 0.02, BACK + 0.08 * MeshKit.rnd(n, row, 2)), _shade(STONE, n, row, 0.4), 0.07, n + row * 40)
			x += w
			n += 1
		y += tall
		row += 1
	for side in 2: # and at both ends
		var x := HOLLOW.x if side == 0 else HOLLOW.y
		var out := -1.0 if side == 0 else 1.0
		for k in 3:
			for i in 8:
				var z0 := BACK + i * 0.65 + 0.2 * (k % 2)
				stones.box(Transform3D(Basis.IDENTITY, Vector3(x + out * 0.2, GROUND + 0.18 + k * 0.36, minf(z0 + 0.32, -0.34))), Vector3(0.44, 0.34, 0.62), _shade(STONE, i, k + side * 9, 0.4), 0.06, i + k * 9)
	room.add(stones, "plaster", self)
	var ground := MeshKit.new()
	for i in 22:
		for k in 8:
			var a := Vector3(HOLLOW.x + i * 0.5, 0, BACK + k * 0.65)
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				p.append(a + Vector3(c.x * 0.5, GROUND + 0.10 * MeshKit.rnd(i + c.x, k + c.y, 8) - 0.05, c.y * 0.65))
			ground.quad(p[0], p[1], p[2], p[3], Vector3.UP, _shade(Color("6a5f62"), i, k, 0.22))
	room.add(ground, "earth", self)
	# earth behind all of it, or the morning would shine through the joints
	var behind := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(WIDE + 2.0 * WALL, 6.0)
	behind.mesh = q
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("0b0f19")
	behind.material_override = dark
	behind.position = Vector3(WIDE * 0.5, -3.12, BACK - WALL - 0.02)
	behind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(behind)
	var wood := MeshKit.new()
	for z: float in [-3.7]: # the joist, on short posts
		block(wood, Vector3(HOLLOW.x, UNDER - 0.24, z - 0.12), Vector3(HOLLOW.y, UNDER - 0.02, z + 0.12), Color("6b5a4c"), 0.03, 2)
	room.add(wood, "beam", self)
	var posts := MeshKit.new()
	for x: float in [2.35, 5.5, 9.3, 12.6]:
		block(posts, Vector3(x - 0.11, GROUND, -3.82), Vector3(x + 0.11, UNDER - 0.2, -3.6), Color("6b5a4c"), 0.03, int(x))
	room.add(posts, "post", self)
	_belongings()


## What three people have with them, for as long as it takes.
func _belongings() -> void:
	var kit := MeshKit.new()
	var g := GROUND
	# straw they lie on
	for i in 260:
		var x := 2.3 + 10.4 * MeshKit.rnd(i, 1, 40)
		var z := -0.4 - 2.9 * MeshKit.rnd(i, 2, 40)
		var turn := TAU * MeshKit.rnd(i, 3, 40)
		var d := Vector3(cos(turn), 0.12, sin(turn)) * (0.12 + 0.14 * MeshKit.rnd(i, 4, 40))
		kit.bar(Vector3(x, g + 0.05, z) - d, Vector3(x, g + 0.07, z) + d, 0.011, 0.008, 3, _shade(Color("a99c72"), i, 2, 0.4))
	# a jug and a tin cup
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(12.45, g, -2.4)), [Vector2(0.13, 0), Vector2(0.2, 0.16), Vector2(0.17, 0.34), Vector2(0.09, 0.44), Vector2(0.12, 0.52)], 10, Color("8c97a0"))
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(12.05, g, -1.9)), [Vector2(0.075, 0), Vector2(0.085, 0.17)], 9, Color("aab4ba"))
	# a small horse of wood
	var horse := Vector3(2.5, g + 0.04, -1.0)
	block(kit, horse + Vector3(-0.11, 0.12, -0.035), horse + Vector3(0.11, 0.21, 0.035), Color("a98f72"), 0.01, 1)
	for x: float in [-0.085, 0.085]:
		block(kit, horse + Vector3(x - 0.022, 0, -0.03), horse + Vector3(x + 0.022, 0.13, 0.03), Color("a98f72"))
	kit.box(Transform3D(Basis(Vector3.BACK, 0.7), horse + Vector3(0.13, 0.25, 0)), Vector3(0.06, 0.16, 0.05), Color("a98f72"))
	kit.box(Transform3D(Basis(Vector3.BACK, -0.3), horse + Vector3(0.185, 0.305, 0)), Vector3(0.12, 0.055, 0.045), Color("a98f72"))
	# two books, read more often than they were made for
	kit.box(Transform3D(Basis(Vector3.UP, 0.4), Vector3(4.65, g + 0.09, -3.2)), Vector3(0.34, 0.07, 0.25), Color("7a5a5e"))
	kit.box(Transform3D(Basis(Vector3.UP, -0.2), Vector3(4.63, g + 0.155, -3.2)), Vector3(0.3, 0.06, 0.22), Color("58707a"))
	room.add(kit, "plain", self)
	# the days, scratched into the stone in fives
	var marks := MeshKit.new()
	for i in 43:
		@warning_ignore("integer_division")
		var five := i / 5
		var at := Vector3(10.0 + (five % 5) * 0.52, -0.62 - (0.34 if five >= 5 else 0.0), BACK + 0.1)
		if i % 5 == 4:
			marks.bar(at + Vector3(-0.05, -0.10, 0), at + Vector3(0.31, 0.10, 0), 0.010, 0.010, 3, Color("b9c4cc"))
		else:
			marks.bar(at + Vector3((i % 5) * 0.085, -0.11, 0), at + Vector3((i % 5) * 0.085 + 0.012, 0.11, 0), 0.010, 0.010, 3, Color("b9c4cc"))
	room.add(marks, "plain", self)


# --- Round it ----------------------------------------------------------------------------------------------------

func _earth() -> void:
	var kit := MeshKit.new()
	# the cut through the ground, in layers that are not quite straight
	var layers: Array[Array] = [[-0.35, Color("2c2a2c")], [-0.95, Color("4b3f42")], [-1.95, Color("453d47")], [-3.1, Color("393846")], [-5.2, Color("2b2f3e")], [-14.0, Color("1c212e")]]
	for i in range(-40, 54):
		var x0 := float(i)
		var top0 := _grass_y(x0)
		var top1 := _grass_y(x0 + 1.0)
		for k in layers.size():
			var low := func(x: float, n: int) -> float: return layers[n][0] + 0.22 * sin(x * 0.7 + n * 2.0) + 0.1 * sin(x * 1.9 + n)
			var a0: float = low.call(x0, k)
			var a1: float = low.call(x0 + 1.0, k)
			if x0 >= HOLLOW.x and x0 < HOLLOW.y and a0 > GROUND:
				top0 = GROUND
				top1 = GROUND
				if a0 >= GROUND and a1 >= GROUND:
					continue
			if x0 >= HOLLOW.x and x0 < HOLLOW.y:
				top0 = minf(top0, GROUND)
				top1 = minf(top1, GROUND)
			kit.quad(Vector3(x0, a0, 0), Vector3(x0 + 1.0, a1, 0), Vector3(x0 + 1.0, top1, 0), Vector3(x0, top0, 0), Vector3.BACK, layers[k][1])
			top0 = a0
			top1 = a1
	room.add(kit, "earth", self)
	var bits := MeshKit.new()
	for i in 90: # stones in it
		var x := -14.0 + 42.0 * MeshKit.rnd(i, 1, 50)
		var y := -0.7 - 5.0 * MeshKit.rnd(i, 2, 50)
		if x > HOLLOW.x - 0.3 and x < HOLLOW.y + 0.3 and y > GROUND - 0.25:
			continue
		var r := 0.05 + 0.16 * pow(MeshKit.rnd(i, 3, 50), 2.0)
		bits.ball(Transform3D(Basis(Vector3.BACK, i), Vector3(x, y, 0.0)), Vector3(r * 1.4, r, 0.05), 4, 7, _shade(Color("5a6270"), i, 5, 0.4), 0.4, i)
	for side in 2: # the footing under the outer walls
		for k in 3:
			var x := -WALL - 0.14 if side == 0 else WIDE - 0.08
			block(bits, Vector3(x, -0.02 - (k + 1) * 0.36, -0.3), Vector3(x + WALL + 0.22, -0.05 - k * 0.36, 0.04), _shade(STONE * Color(0.62, 0.62, 0.66), k, side, 0.4), 0.06, k + side * 5)
	for i in 16: # roots of the grass
		var x := -9.0 + i * 0.6 if i < 13 else 15.2 + (i - 13) * 0.9
		var p := Vector3(x, _grass_y(x) - 0.05, 0.01)
		for k in 4:
			var q := p + Vector3((MeshKit.rnd(i, k, 3) - 0.5) * 0.25, -0.12 - 0.12 * MeshKit.rnd(i, k, 4), 0)
			bits.bar(p, q, 0.02 - k * 0.004, 0.016 - k * 0.004, 4, Color("57494a"))
			p = q
	room.add(bits, "plain", self)
	# the yard: wet, dark and empty
	var yard := MeshKit.new()
	for i in range(-22, 32):
		for k in 13:
			var x0 := i * 1.6
			var z0 := -k * 1.6
			if x0 > -1.0 and x0 < WIDE - 1.0 and k < 3:
				continue
			yard.quad(Vector3(x0, _grass_y(x0), z0), Vector3(x0 + 1.6, _grass_y(x0 + 1.6), z0), Vector3(x0 + 1.6, _grass_y(x0 + 1.6) + 0.02 * k, z0 - 1.6), Vector3(x0, _grass_y(x0) + 0.02 * k, z0 - 1.6), Vector3.UP, _shade(Color("39464a"), i, k, 0.3))
	for i in 420:
		var x := -16.0 + 15.2 * MeshKit.rnd(i, 1, 60) if i % 2 else 15.0 + 15.0 * MeshKit.rnd(i, 1, 60)
		var z := -0.05 - 7.0 * pow(MeshKit.rnd(i, 2, 60), 2.0)
		var h := 0.16 + 0.2 * MeshKit.rnd(i, 3, 60)
		var y := _grass_y(x)
		yard.tri(Vector3(x - 0.04, y, z), Vector3(x + 0.04, y, z), Vector3(x + (MeshKit.rnd(i, 4, 60) - 0.4) * 0.2, y + h, z), Vector3.BACK, _shade(Color("46585a"), i, 4, 0.5))
	for i in 9: # the fence
		var x := -13.0 + i * 1.35 if i < 9 else 0.0
		yard.box(Transform3D(Basis(Vector3.BACK, (MeshKit.rnd(i, 7) - 0.5) * 0.14), Vector3(x, 0.35, -4.6)), Vector3(0.13, 1.3, 0.13), Color("39404a"))
	for y: float in [0.45, 0.8]:
		yard.bar(Vector3(-13.4, y, -4.5), Vector3(-1.8, y + 0.05, -4.5), 0.04, 0.04, 4, Color("39404a"))
	room.add(yard, "plain", self)


static func _grass_y(x: float) -> float:
	return -0.22 + 0.05 * sin(x * 0.9) - 0.02 * maxf(0.0, absf(x - 7.0) - 8.0) * 0.5


func _night() -> void:
	beyond = ShaderMaterial.new()
	beyond.shader = pane.shader
	beyond.set_shader_parameter("glass", 0.0)
	beyond.set_shader_parameter("size", Vector2(120, 44))
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(120, 44)
	sky.mesh = q
	sky.material_override = beyond
	sky.position = Vector3(7, 9.2, -24)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	for side in 3: # rain on both sides of the house, never in it, and a little behind the door
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var streak := QuadMesh.new()
		streak.size = Vector2(0.018, 0.75)
		mm.mesh = streak
		mm.instance_count = 170 if side < 2 else 60
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 1, side), MeshKit.rnd(i, 2, side), MeshKit.rnd(i, 3, side), MeshKit.rnd(i, 4, side)))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/drops.gdshader")
		m.set_shader_parameter("low", Vector3([-15.0, 15.4, -1.2][side], -0.3, -7.0 if side < 2 else -10.5))
		m.set_shader_parameter("size", Vector3(13.6, 14.0, 7.0) if side < 2 else Vector3(5.0, 7.0, 4.5))
		m.set_shader_parameter("speed", Vector3(-1.2, -17.0, 0))
		m.set_shader_parameter("colour", Color(0.55, 0.68, 0.82, 0.16 if side < 2 else 0.34))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = m
		inst.custom_aabb = AABB(Vector3(-16, -1, -8), Vector3(48, 18, 9))
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if side == 2:
			inst.visible = false
			wet = inst
		Graphics.thin(inst)
		add_child(inst)
