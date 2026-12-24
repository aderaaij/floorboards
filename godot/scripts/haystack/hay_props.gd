class_name HayProps
extends RefCounted
## What is carried about round the stack: hayfork, ladder, cart, and hay in heaps.

const WOOD := Color("a08d70")
const DARK := Color("65594b")
const IRON := Color("aebbc4")
const TINE := 1.15 ## How long the points of the fork are.
const SHAFT := -1.55


static func matte() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/matte.gdshader")
	m.set_shader_parameter("mask_mode", 0)
	return m


static func hay(sheen := 0.12) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/mound.gdshader")
	m.set_shader_parameter("loose_tex", preload("res://assets/textures/hay_loose.png"))
	m.set_shader_parameter("sheen", sheen)
	return m


static func instance(kit: MeshKit, mat: Material, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	parent.add_child(m)
	return m


## The shaft of a fork, one tile of it: it is drawn as long as it has to be.
static func shaft() -> MeshKit:
	var kit := MeshKit.new()
	kit.bar(Vector3.ZERO, Vector3(0, -1, 0), 0.05, 0.056, 7, WOOD)
	return kit


## Two tines. The points are at the origin, and the shaft goes on down the y axis, from SHAFT.
static func fork() -> MeshKit:
	var kit := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var last := Vector3(side * 0.15, 0, 0)
		for k in range(1, 7):
			var t := k / 6.0
			var at := Vector3(side * (0.17 if t < 0.75 else lerpf(0.17, 0.02, (t - 0.75) * 4.0)), -TINE * t, -sin(t * PI) * 0.05)
			kit.bar(last, at, 0.012 + 0.022 * (t - 0.166), 0.012 + 0.022 * t, 6, IRON)
			last = at
	kit.bar(Vector3(0, -TINE + 0.06, 0), Vector3(0, -TINE - 0.42, 0), 0.055, 0.06, 7, IRON * 0.62)
	return kit


static func ladder(from: Vector3, to: Vector3) -> MeshKit:
	var kit := MeshKit.new()
	var way := to - from
	var side := Vector3(0, 0, 0.42)
	for s: float in [-1.0, 1.0]:
		kit.bar(from + side * s, to + side * s, 0.07, 0.06, 6, DARK * 1.25)
	var steps := maxi(2, roundi(way.length() / 0.6))
	for i in steps:
		var at := from + way * ((i + 0.6) / steps)
		kit.bar(at - side, at + side, 0.042, 0.042, 5, WOOD)
	return kit


## A lumpy heap on y 0, with stalks sticking out of it.
static func mound(half: Vector3, seed_: int, stalks := 60) -> MeshKit:
	var kit := MeshKit.new()
	var rings := 6
	var sides := 16
	var p: Array[Vector3] = []
	for k in rings + 1:
		var a := PI * 0.5 * k / rings
		for i in sides:
			var b := TAU * (i + (0.5 if k % 2 else 0.0)) / sides
			var r := 1.0 + 0.2 * (MeshKit.rnd(seed_, i, k) - 0.5)
			p.append(Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * half * r)
	for k in rings:
		for i in sides:
			var q: Array[Vector3] = [p[k * sides + i], p[k * sides + (i + 1) % sides], p[(k + 1) * sides + (i + 1) % sides], p[(k + 1) * sides + i]]
			var out := (q[0] + q[2]) / half / half
			if k > 0:
				kit.tri(q[0], q[1], q[2], out, Color(0, 0.5, 0))
			kit.tri(q[0], q[2], q[3], out, Color(0, 0.5, 0))
	for i in kit.verts.size(): # soft, not hewn
		kit.normals[i] = kit.normals[i].lerp((kit.verts[i] / half / half).normalized(), 0.75).normalized()
	for i in stalks:
		var a := acos(MeshKit.rnd(i, seed_, 1))
		var b := MeshKit.rnd(i, seed_, 2) * TAU
		var way := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
		var at := way * half * 0.98
		var lean := (way * 0.5 + Vector3(MeshKit.rnd(i, seed_, 3) - 0.5, MeshKit.rnd(i, seed_, 4) - 0.4, MeshKit.rnd(i, seed_, 5) - 0.5) * 1.5).normalized()
		var tip := at + lean * (0.22 + 0.3 * MeshKit.rnd(i, seed_, 6))
		var wide := lean.cross(Vector3.BACK).normalized() * 0.018
		kit.tri(at - wide, at + wide, tip, way, Color(1, MeshKit.rnd(i, seed_, 7), 0))
	return kit


## A handcart with high wheels. Its bed is 3.6 long and its load is a child called "Load", empty at scale 0.
static func cart() -> Node3D:
	var cart_ := Node3D.new()
	var kit := MeshKit.new()
	for i in 6: # the bed
		kit.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.32, -0.75 + i * 0.3)), Vector3(3.7, 0.09, 0.28), WOOD * (0.7 + 0.3 * MeshKit.rnd(i, 3)), 0.02, i)
	for z: float in [-0.9, 0.9]:
		kit.box(Transform3D(Basis.IDENTITY, Vector3(0.3, 1.2, z * 0.8)), Vector3(5.6, 0.14, 0.12), DARK, 0.02, 4)
		for k in 6: # sides that lean out
			var x := -1.7 + k * 0.68
			kit.bar(Vector3(x, 1.3, z), Vector3(x * 1.06, 2.35, z * 1.35), 0.045, 0.04, 6, DARK * 1.1)
		for h: float in [0.5, 1.0]:
			kit.bar(Vector3(-1.85, 1.3 + 1.05 * h, z * (1.0 + 0.35 * h)), Vector3(1.85, 1.3 + 1.05 * h, z * (1.0 + 0.35 * h)), 0.05, 0.05, 6, WOOD)
	for x: float in [-1.85, 1.85]: # and ladders at both ends
		for z: float in [-0.7, 0.0, 0.7]:
			kit.bar(Vector3(x, 1.3, z), Vector3(x * 1.13, 2.2, z * 1.3), 0.045, 0.04, 6, DARK)
	for z: float in [-1.28, 1.28]: # wheels
		var hub := Vector3(0, 1.02, z)
		for i in 16:
			var a := TAU * i / 16
			var b := TAU * (i + 1) / 16
			kit.bar(hub + Vector3(cos(a), sin(a), 0) * 0.96, hub + Vector3(cos(b), sin(b), 0) * 0.96, 0.075, 0.075, 6, DARK * 0.9)
			if i % 2 == 0:
				kit.bar(hub, hub + Vector3(cos(a), sin(a), 0) * 0.94, 0.05, 0.035, 5, WOOD * 0.85)
		kit.bar(hub - Vector3(0, 0, 0.16), hub + Vector3(0, 0, 0.16), 0.15, 0.15, 8, DARK)
	kit.bar(Vector3(0, 1.02, -1.3), Vector3(0, 1.02, 1.3), 0.07, 0.07, 6, DARK)
	kit.bar(Vector3(2.9, 0.0, 0), Vector3(2.75, 1.15, 0), 0.06, 0.06, 6, DARK) # the prop under the shafts
	instance(kit, matte(), cart_)
	var load_ := instance(mound(Vector3(1.95, 1.75, 1.2), 5, 170), hay(), cart_)
	load_.name = "Load"
	load_.position.y = 1.36
	return cart_
