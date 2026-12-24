class_name CellarProps
extends RefCounted
## What lies about in the cellar, and says who works there. Wood goes into one mesh, all the rest into another.

const GLASS: Array[Color] = [Color("527d6c"), Color("3b5c60"), Color("637a55")]
const LINEN := Color("a9a89c")
const MEAT := Color("8a4a40")


static func bottle(kit: MeshKit, at: Vector3, kind: int, turn: Basis) -> void:
	kit.lathe(Transform3D(turn, at), [Vector2(0.15, 0.0), Vector2(0.16, 0.62), Vector2(0.06, 0.82), Vector2(0.055, 1.08), Vector2(0.075, 1.09), Vector2(0.075, 1.16)], 9, GLASS[kind % 3], 1.0, 0.25)
	kit.bar(at + turn * Vector3(0, 1.12, 0), at + turn * Vector3(0, 1.22, 0), 0.05, 0.055, 6, Color("8f7a5e"))


static func crate(wood: MeshKit, kit: MeshKit, at: Vector3) -> void:
	for y in 3:
		for s: Array in [[Vector3(0, 0.1 + y * 0.42, 0.85), Vector3(2.0, 0.36 + y * 0.42, 0.95)], [Vector3(0, 0.1 + y * 0.42, -0.95), Vector3(2.0, 0.36 + y * 0.42, -0.85)]]:
			BarrelBody.beam(wood, at + s[0], at + s[1], 0, 0.5, MeshKit.rnd(y, 6))
		BarrelBody.beam(wood, at + Vector3(-0.05, 0.1 + y * 0.42, -0.95), at + Vector3(0.05, 0.36 + y * 0.42, 0.95), 2, 0.5, 0.3)
		BarrelBody.beam(wood, at + Vector3(1.95, 0.1 + y * 0.42, -0.95), at + Vector3(2.05, 0.36 + y * 0.42, 0.95), 2, 0.5, 0.6)
	BarrelBody.beam(wood, at + Vector3(0, 0.05, -0.9), at + Vector3(2, 0.12, 0.9), 0, 0.5, 0.2)
	for i in 12:
		bottle(kit, at + Vector3(0.3 + (i % 4) * 0.46, 0.14, -0.55 + floorf(i / 4.0) * 0.52), i, Basis.IDENTITY)


## The bucket for bailing.
static func pail(kit: MeshKit, at: Vector3) -> void:
	var t := Transform3D(Basis.IDENTITY, at)
	kit.lathe(t, [Vector2(0.36, 0.0), Vector2(0.46, 0.8)], 12, Color("7d6a57"), 1.0, 0.3)
	kit.lathe(t, [Vector2(0.405, 0.25), Vector2(0.415, 0.34)], 12, BarrelBody.IRON)
	kit.lathe(t, [Vector2(0.455, 0.62), Vector2(0.465, 0.71)], 12, BarrelBody.IRON)
	kit.lathe(t, [Vector2(0.001, 0.55), Vector2(0.42, 0.55)], 12, Color("5c1828"))
	for k in 8: # the handle, hanging down on one side
		var a := PI * k / 8.0
		var b := PI * (k + 1) / 8.0
		kit.bar(at + Vector3(cos(a) * 0.46, 0.74 - sin(a) * 0.12, sin(a) * 0.5), at + Vector3(cos(b) * 0.46, 0.74 - sin(b) * 0.12, sin(b) * 0.5), 0.02, 0.02, 4, BarrelBody.IRON)


## Somebody was having supper, and thought it better to be elsewhere: bread, a sausage with a bite gone, a cup, and a
## candle that was pinched out a moment ago. The smoke of it is in CellarLife.
static func table(wood: MeshKit, kit: MeshKit, at: Vector3) -> void:
	var tall := 1.3
	for i in 3:
		BarrelBody.beam(wood, at + Vector3(-1.35, tall - 0.12, -0.72 + i * 0.49), at + Vector3(1.35, tall, -0.25 + i * 0.49), 0, 0.5, 0.2 + 0.25 * i)
	for x: float in [-1.15, 1.0]:
		for z: float in [-0.6, 0.48]:
			BarrelBody.beam(wood, at + Vector3(x, 0, z), at + Vector3(x + 0.15, tall - 0.1, z + 0.14), 1, 0.5, 0.3)
	# the chair, pushed back in a hurry and fallen over
	var fallen := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -PI / 2), at + Vector3(2.55, 0.42, 0.35))
	BarrelBody.beam(wood, Vector3(-0.42, 0.62, -0.4), Vector3(0.42, 0.72, 0.4), 0, 0.5, 0.6, fallen)
	for x: float in [-0.4, 0.3]:
		BarrelBody.beam(wood, Vector3(x, 0, -0.38), Vector3(x + 0.1, 1.65, -0.28), 1, 0.5, 0.4, fallen)
		BarrelBody.beam(wood, Vector3(x, 0, 0.28), Vector3(x + 0.1, 0.66, 0.38), 1, 0.5, 0.4, fallen)
	for y: float in [1.05, 1.4]:
		BarrelBody.beam(wood, Vector3(-0.4, y, -0.37), Vector3(0.4, y + 0.18, -0.3), 0, 0.5, 0.7, fallen)
	var top := at + Vector3(0, tall, 0)
	kit.lathe(Transform3D(Basis.IDENTITY, top + CANDLE), [Vector2(0.24, 0.0), Vector2(0.27, 0.05), Vector2(0.09, 0.06)], 10, Color("7e8790"))
	kit.lathe(Transform3D(Basis.IDENTITY, top + CANDLE), [Vector2(0.09, 0.05), Vector2(0.075, 0.33), Vector2(0.001, 0.30)], 8, Color("cfc9b4"), 1.0, 0.12)
	kit.bar(top + CANDLE + Vector3(0, 0.3, 0), top + CANDLE + Vector3(0.02, 0.41, 0), 0.012, 0.012, 4, Color("16161a"))
	kit.lathe(Transform3D(Basis.IDENTITY, top + Vector3(0.05, 0, 0.1)), [Vector2(0.38, 0.03), Vector2(0.3, 0.0)], 12, Color("8d98a0"))
	kit.ball(Transform3D(Basis(Vector3.UP, 0.4), top + Vector3(-0.02, 0.14, 0.05)), Vector3(0.27, 0.14, 0.17), 5, 8, Color("8f6f4b"), 0.1, 4)
	sausage(kit, top + Vector3(0.62, 0.09, 0.3), 0.3, 5)
	kit.lathe(Transform3D(Basis.IDENTITY, top + Vector3(-0.45, 0, 0.36)), [Vector2(0.1, 0.0), Vector2(0.13, 0.26), Vector2(0.11, 0.26), Vector2(0.09, 0.2), Vector2(0.001, 0.19)], 9, Color("97a3ac"))
	bottle(kit, top + Vector3(-0.95, 0, -0.35), 1, Basis.IDENTITY)


const CANDLE := Vector3(0.85, 0, -0.3) ## On the table top.


static func sausage(kit: MeshKit, at: Vector3, r: float, parts: int) -> void:
	for k in parts:
		var a := PI * 0.9 * k / parts
		var b := PI * 0.9 * (k + 1) / parts
		kit.bar(at + Vector3(cos(a) * r, 0, sin(a) * r * 0.6), at + Vector3(cos(b) * r, 0, sin(b) * r * 0.6), 0.075, 0.075, 7, MEAT)


## Bottles under the steps, with their feet to the room.
static func rack(wood: MeshKit, kit: MeshKit, at: Vector3) -> void:
	var cell := 0.62
	var deep := 0.75
	for x in 7:
		BarrelBody.beam(wood, at + Vector3(x * cell - 0.04, 0.1, 0), at + Vector3(x * cell + 0.04, 0.1 + cell * _rows(x), deep), 1, 0.5, MeshKit.rnd(x, 51))
	for y in 8:
		var x0 := 0
		while x0 < 6 and mini(_rows(x0), _rows(x0 + 1)) < y:
			x0 += 1
		if x0 < 6:
			BarrelBody.beam(wood, at + Vector3(x0 * cell - 0.08, 0.1 + y * cell - 0.04, 0), at + Vector3(6 * cell + 0.08, 0.1 + y * cell + 0.04, deep + 0.02), 0, 0.5, MeshKit.rnd(y, 52))
	for x in 6:
		for y in mini(_rows(x), _rows(x + 1)):
			if MeshKit.rnd(x, y, 53) < 0.24:
				continue
			var mid := at + Vector3((x + 0.5) * cell, 0.1 + y * cell + 0.22, 0.1)
			var c := GLASS[int(MeshKit.rnd(x, y, 54) * 3.0)]
			kit.bar(mid, mid + Vector3(0, 0, deep - 0.18), 0.17, 0.17, 10, c)
			kit.lathe(Transform3D(Basis(Vector3.RIGHT, PI / 2), mid + Vector3(0, 0, deep - 0.17)), [Vector2(0.17, 0.0), Vector2(0.10, 0.0)], 10, c * 1.5)


static func _rows(x: int) -> int:
	return mini(3 + x, 7)


## A rail with hooks: a string of sausages, a ham, a funnel.
static func larder(kit: MeshKit, at: Vector3) -> void:
	kit.bar(at + Vector3(-0.2, 0, 0.35), at + Vector3(3.0, 0, 0.35), 0.045, 0.045, 6, BarrelBody.IRON)
	for x: float in [0.0, 2.8]:
		kit.bar(at + Vector3(x, 0, 0), at + Vector3(x, 0, 0.35), 0.045, 0.045, 5, BarrelBody.IRON)
	var last := Vector3.ZERO
	for k in 13: # hung up in two loops
		var t := k / 12.0
		var p := at + Vector3(0.15 + t * 1.15, -absf(sin(t * TAU)) * 1.15 - 0.05, 0.36)
		if k:
			var mid := (p + last) * 0.5
			kit.ball(Transform3D(Basis(Vector3.BACK, atan2(p.y - last.y, p.x - last.x)), mid), Vector3(last.distance_to(p) * 0.52, 0.09, 0.09), 5, 7, MEAT * (0.85 + 0.25 * MeshKit.rnd(k, 8)), 0.04, k)
		last = p
	var ham := at + Vector3(1.75, 0, 0.38)
	kit.bar(ham, ham + Vector3(0, -0.4, 0), 0.015, 0.015, 4, Color("8d8168"))
	kit.lathe(Transform3D(Basis(Vector3.BACK, 0.1), ham), [Vector2(0.03, -1.55), Vector2(0.24, -1.42), Vector2(0.3, -1.15), Vector2(0.2, -0.78), Vector2(0.07, -0.55), Vector2(0.09, -0.4)], 9, Color("9a6152"), 0.7, 0.14)
	var tin := at + Vector3(2.45, -0.12, 0.36)
	kit.lathe(Transform3D(Basis.IDENTITY, tin), [Vector2(0.035, -0.85), Vector2(0.05, -0.5), Vector2(0.3, -0.12), Vector2(0.31, -0.05)], 11, Color("8793a0"), 1.0, 0.12)
	kit.bar(tin + Vector3(0, -0.05, 0), tin + Vector3(0, 0.12, 0), 0.02, 0.02, 4, BarrelBody.IRON)


## Whoever hangs this up at night is wide, and spills.
static func apron(kit: MeshKit, at: Vector3) -> void:
	kit.bar(at + Vector3(0, 0.12, -0.12), at + Vector3(0, 0.08, 0.14), 0.03, 0.03, 5, BarrelBody.IRON)
	for s: float in [-1.0, 1.0]:
		kit.bar(at + Vector3(0, 0.1, 0.08), at + Vector3(s * 0.26, -0.45, 0.07), 0.018, 0.018, 4, LINEN)
	var cols := 9
	var rows := 8
	var p := func(i: int, j: int) -> Vector3:
		var t := float(j) / rows
		var wide := lerpf(0.27, 0.72, smoothstep(0.18, 0.45, t)) + 0.05 * t
		var u := (float(i) / cols - 0.5) * 2.0
		return at + Vector3(u * wide, -0.45 - t * 2.3 + 0.05 * u * u, 0.07 + 0.075 * sin(u * 7.0) * t + 0.03)
	for j in rows:
		for i in cols:
			var stain := MeshKit.rnd(i, j, 5) > 0.8 and j > 2
			kit.quad(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), Vector3.BACK, Color("8a5f64") if stain else LINEN * (0.88 + 0.12 * MeshKit.rnd(i, j)))


## Who drank how much, in chalk. The one with the cap leads by a good deal. The cat has had one.
static func tally(at: Vector3) -> MeshKit:
	var c := OutsideChalk.new(func(p: Vector2, _l: float) -> Vector3: return at + Vector3(p.x, -p.y, 0), 0.0)
	var white := Color(1, 1, 1, 0.9)
	var wide := 0.07
	# a cap
	c.path([Vector2(0.0, 0.45), Vector2(-0.02, 0.2), Vector2(0.2, 0.02), Vector2(0.5, 0.02), Vector2(0.72, 0.2), Vector2(0.7, 0.45), Vector2(0.0, 0.45)], wide, white)
	c.line(Vector2(0.7, 0.45), Vector2(0.98, 0.55), wide, white)
	# a woman with her hair up
	c.ring(Vector2(0.36, 1.45), 0.24, wide, white)
	c.ring(Vector2(0.36, 1.1), 0.11, wide, white)
	# a cat
	c.path([Vector2(0.1, 2.15), Vector2(0.12, 1.82), Vector2(0.28, 2.0), Vector2(0.46, 2.0), Vector2(0.62, 1.82), Vector2(0.64, 2.15), Vector2(0.52, 2.42), Vector2(0.22, 2.42), Vector2(0.1, 2.15)], wide, white)
	for row: Array in [[0.0, 23], [1.3, 7], [2.0, 1]]:
		for k: int in row[1]:
			var group := floori(k / 5.0)
			var x := 1.35 + group * 0.62
			var y: float = row[0]
			if group > 3: # the wall is not wide enough for him
				x = 1.35 + (group - 4) * 0.62
				y += 0.55
			var lean := (MeshKit.rnd(k, row[1]) - 0.5) * 0.07
			if k % 5 == 4:
				c.line(Vector2(x - 0.08, y + 0.4), Vector2(x + 0.42, y + 0.06), wide * 0.9, white)
			else:
				c.line(Vector2(x + (k % 5) * 0.11 + lean, y), Vector2(x + (k % 5) * 0.11, y + 0.44), wide * 0.9, white)
	return c.kit


## A cobweb in a corner: along its two edges from there.
static func web(corner: Vector3, along: Vector3, down: Vector3) -> MeshInstance3D:
	var kit := MeshKit.new()
	var n := along.cross(down).normalized()
	var belly := n * 0.12
	kit.verts.append_array([corner, corner + along, corner + along * 0.62 + down * 0.62 + belly, corner, corner + along * 0.62 + down * 0.62 + belly, corner + down])
	kit.uvs.append_array([Vector2.ZERO, Vector2(1, 0), Vector2(0.62, 0.62), Vector2.ZERO, Vector2(0.62, 0.62), Vector2(0, 1)])
	for i in 6:
		kit.normals.append(n)
		kit.colors.append(Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/web.gdshader")
	mat.set_shader_parameter("seed", corner.x)
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
