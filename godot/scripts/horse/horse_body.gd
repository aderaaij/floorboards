class_name HorseBody
extends Node3D
## The horse: a carved toy as tall as a house, on a board with four wheels, its near half sawn off flat at z 0. It comes in
## parts, because the head and the tail end do not last. In tiles as the rules have them; MeshKit.at says where those are.

const GROUND := -5.05 ## What the wheels stand on.
const REAR := 2.5 ## Where the wheels touch it.
const FRONT := 9.5
const WHEEL := 0.95
const DEEP := 1.8 ## From the cut to the back wall of the room inside.
const MID := Vector2(6.05, 1.0)
const HALF := Vector3(6.45, 2.8, 3.05)
const NECK: Array[Vector2] = [Vector2(6.9, 3.05), Vector2(13.0, 2.2), Vector2(12.65, 4.0), Vector2(7.4, 4.0)]
const HEAD: Array[Vector2] = [Vector2(7.4, 4.0), Vector2(12.65, 4.0), Vector2(12.85, 3.42), Vector2(14.35, 3.38), Vector2(15.0, 3.95), Vector2(15.1, 5.35),
	Vector2(14.55, 6.4), Vector2(13.35, 7.05), Vector2(12.65, 7.65), Vector2(9.5, 7.65), Vector2(8.75, 6.6), Vector2(8.0, 5.2)]
const LEG: Array[Vector2] = [Vector2(-1.25, -0.9), Vector2(1.3, -0.9), Vector2(1.0, -2.2), Vector2(0.78, -3.0), Vector2(1.08, -3.66), Vector2(-1.02, -3.66),
	Vector2(-0.8, -3.0), Vector2(-0.95, -2.2)]
const PAINT := Color("7d3a3c")
const MANE := Color("4d5663")
const ROPE := Color("a99b7c")
const IRON := Color("5a6570")

var inner: ShaderMaterial ## Only the lantern's rules light this.
var outer: ShaderMaterial
var paint: ShaderMaterial
var trunk: Node3D
var skull: Node3D
var rump: Node3D
var hatch: Node3D ## Turns round its hinge.
var wreath: Node3D
var cramps: Node3D ## What holds the head since it was nailed back on.
var trestle: Node3D ## Stands in for the hind legs.
var _wheels: Array[Node3D] = []


func _ready() -> void:
	inner = _wood()
	outer = _wood()
	paint = HayProps.matte()
	paint.set_shader_parameter("rim", Color(0.5, 0.66, 0.82, 0.2))
	trunk = _group()
	skull = _group()
	rump = _group()
	_trunk()
	_neck()
	_head()
	for part: Node3D in [rump, trunk]:
		_leg(part, 2.5 if part == rump else 9.5)
	_room()
	_tail()
	_hatch()
	_board()
	_extras()


static func _wood() -> ShaderMaterial:
	var m := BarrelBody.material()
	m.set_shader_parameter("outside", Color("77695a"))
	m.set_shader_parameter("inside", Color("7a6650"))
	m.set_shader_parameter("sawn", Color("b39b7a"))
	m.set_shader_parameter("built", Color("b08f66"))
	m.set_shader_parameter("lit_size", Vector3(HorsePlace.W, HorsePlace.H, 1))
	return m


func _group() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	return n


## How round the trunk is at x: 1 in the middle, 0 at both ends.
static func _round(x: float) -> float:
	return pow(maxf(0.0, 1.0 - pow(absf(x - MID.x) / HALF.x, 4.5)), 1.0 / 3.0)


## Half the length of the trunk at this height, on the cut.
static func _reach(y: float) -> float:
	var q := minf(1.0, absf(y - MID.y) / HALF.y)
	return HALF.x * pow(1.0 - q * q * q, 1.0 / 4.5)


# --- Sawn faces --------------------------------------------------------------------------------------------------

## The cut from low to high, in strips of plank: outline gives the ends at a height, holes the open columns.
static func _face(kit: MeshKit, low: float, high: float, outline: Callable, holes: Callable, from := -99.0, to := 99.0) -> void:
	const TALL := 0.25
	var n := roundi((high - low) / TALL)
	for k in n:
		var y0 := low + k * TALL
		var y1 := minf(high, y0 + TALL)
		var a: Vector2 = outline.call(y0 + 0.001)
		var b: Vector2 = outline.call(y1 - 0.001)
		var row := floori((y0 + 20.0) / 0.5)
		var half := fposmod(y0, 0.5) / 0.5
		var cuts: Array = holes.call((y0 + y1) * 0.5)
		var x := [maxf(a.x, from), maxf(b.x, from)]
		for h: Array in cuts + [[99.0, 99.0]]:
			var e := [minf(minf(a.y, to), h[0]), minf(minf(b.y, to), h[0])]
			if e[0] > x[0] or e[1] > x[1]:
				BarrelBody.plank(kit, Vector3(x[0], y0, 0.02), Vector3(x[0] if y1 == y0 else x[1], y1, 0.02), Vector3(maxf(e[1], x[1]), y1, 0.02), Vector3(maxf(e[0], x[0]), y0, 0.02),
					Vector3.BACK, 0.5, MeshKit.rnd(row, 31), Vector2(half, half + TALL / 0.5), Vector2(x[0], e[0]))
			x = [maxf(x[0], h[1]), maxf(x[1], h[1])]


## The ends of a polygon at a height.
static func _span(poly: Array[Vector2], y: float) -> Vector2:
	var out := Vector2(99, -99)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if (a.y <= y) != (b.y <= y):
			var x := lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
			out = Vector2(minf(out.x, x), maxf(out.y, x))
	return out


## The open columns of the room at a height, as [from, to].
static func _open(y: float) -> Array:
	var row := 6 - floori(y)
	if row < 0 or row >= HorsePlace.H:
		return []
	return HorsePlace.SHAPE[row].map(func(s: Array) -> Array: return [float(s[0]), s[1] + 1.0])


## A flat shape made solid towards the back, its far edge taken off. gone: the side that is left open.
static func _solid(kit: MeshKit, poly: Array[Vector2], from: float, to: float, seed_: int, gone := -1) -> void:
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	var rings := [[from, 1.0], [lerpf(from, to, 0.72), 1.0], [to, 0.8]]
	for k in 2:
		for i in poly.size():
			if i == gone:
				continue
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var parts := maxi(1, roundi(a.distance_to(b) / 0.55))
			for n in parts:
				var c: Array[Vector3] = []
				for q: Vector2 in [Vector2(n, 0), Vector2(n + 1, 0), Vector2(n + 1, 1), Vector2(n, 1)]:
					var ring: Array = rings[k + int(q.y)]
					var p := mid + (a.lerp(b, q.x / parts) - mid) * float(ring[1])
					c.append(Vector3(p.x, p.y, ring[0]))
				var out := (c[0] + c[2]) * 0.5 - Vector3(mid.x, mid.y, lerpf(from, to, 0.4))
				BarrelBody.plank(kit, c[0], c[1], c[2], c[3], out, 0.0, MeshKit.rnd(i * 5 + n, seed_), Vector2(0, 1), Vector2(rings[k][0], rings[k + 1][0]))


# --- The parts ---------------------------------------------------------------------------------------------------

func _trunk() -> void:
	const STAVES := 13
	var kits: Array[MeshKit] = [MeshKit.new(), MeshKit.new()]
	var xs := PackedFloat32Array()
	for i in 9:
		xs.append(MID.x - HALF.x * cos(PI * 0.5 * i / 9.0 * 0.62) + 0.0)
	var edge := xs[-1]
	while edge < 4.0 - 0.01:
		edge = minf(4.0, edge + 0.9)
		xs.append(edge)
	for x: float in [5.2, 6.4, 7.6, 8.8]:
		xs.append(x)
	for i in 9:
		xs.append(MID.x + HALF.x * cos(PI * 0.5 * (8 - i) / 9.0 * 0.62))
	for i in xs.size() - 1:
		var kit := kits[0] if xs[i + 1] <= 4.01 else kits[1]
		for k in STAVES:
			var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x := xs[i + int(q.x)]
				var a := PI * (0.5 - (k + q.y) / STAVES)
				var r := _round(x)
				p.append(Vector3(x, MID.y + HALF.y * r * sin(a), -HALF.z * r * cos(a)))
			var mid := (p[0] + p[2]) * 0.5
			if mid.x > 6.7 and mid.x < 12.3 and mid.y > 2.75 and mid.z > -2.3: # Open to the neck.
				continue
			BarrelBody.plank(kit, p[0], p[3], p[2], p[1], (p[0] + p[2]) * 0.5 - Vector3(MID.x, MID.y, -0.5), 0.0, MeshKit.rnd(k, 5), Vector2(0, 1), Vector2(xs[i], xs[i + 1]))
	var outline := func(y: float) -> Vector2:
		return Vector2(MID.x - _reach(y), maxf(MID.x + _reach(y), _span(NECK, y).y if y > 2.25 else 0.0))
	var holes := func(y: float) -> Array:
		if y > 3.0:
			return [[_span(NECK, y).x + 0.4, 99.0]] # The neck is there.
		if y > -1.0:
			return _open(y)
		return [[2.0, 3.0], [5.0, 7.0], [9.0, 10.0]]
	_face(kits[0], -1.75, 3.75, outline, holes, -99.0, 4.0)
	_face(kits[1], -1.75, 3.75, outline, holes, 4.0, 99.0)
	HayProps.instance(kits[0], outer, rump)
	HayProps.instance(kits[1], outer, trunk)


func _neck() -> void:
	var kit := MeshKit.new()
	_solid(kit, NECK, 0.0, -2.5, 3, 0)
	_face(kit, 3.0, 4.0, func(y: float) -> Vector2: return _span(NECK, y), _open)
	HayProps.instance(kit, outer, trunk)


func _head() -> void:
	var kit := MeshKit.new()
	_solid(kit, HEAD, 0.0, -2.35, 9)
	_face(kit, 3.5, 7.5, func(y: float) -> Vector2: return _span(HEAD, y), func(y: float) -> Array:
		return [[9.0, 99.0]] if y > 4.25 and y < 4.5 else _open(y) if y > 4.0 else [])
	# Two ears. One of them has given up.
	for e: Array in [[Vector3(10.2, 7.45, -0.9), 0.12, -0.15], [Vector3(12.0, 7.4, -0.9), -0.62, 0.2]]:
		var t := Transform3D(Basis(Vector3.BACK, e[1]) * Basis(Vector3.RIGHT, e[2]), e[0])
		var from := kit.verts.size()
		kit.lathe(t, [Vector2(0.3, 0.0), Vector2(0.52, 0.42), Vector2(0.4, 0.95), Vector2(0.02, 1.55)], 8, Color(0.0, 0.55, 0.0), 0.5)
		for i in range(from, kit.verts.size()):
			kit.uvs[i] = Vector2(0.5, kit.verts[i].y)
	HayProps.instance(kit, outer, skull)

	var art := MeshKit.new()
	art.box(Transform3D(Basis.IDENTITY, Vector3(14.5, 4.375, -0.35)), Vector3(1.0, 0.27, 0.3), Color("17161b")) # The mouth, and good teeth.
	for i in 4:
		art.box(Transform3D(Basis(Vector3.BACK, 0.05 * (i % 2)), Vector3(14.16 + i * 0.24, 4.43, -0.1)), Vector3(0.2, 0.17, 0.16), Color("d8d3c2") * (0.86 + 0.14 * MeshKit.rnd(i, 2)), 0.02, i)
	art.bar(Vector3(14.55, 5.42, 0.0), Vector3(14.55, 5.42, 0.05), 0.15, 0.15, 12, Color("241f22")) # A nostril.
	art.bar(Vector3(14.5, 5.36, 0.04), Vector3(14.5, 5.36, 0.07), 0.09, 0.09, 10, Color("4a3438"))
	var eye := Vector3(13.0, 6.38, 0.0)
	art.bar(eye, eye + Vector3(0, 0, 0.05), 0.47, 0.45, 22, Color("2c2a30"))
	art.ball(Transform3D(Basis.IDENTITY, eye), Vector3(0.4, 0.4, 0.17), 8, 18, Color("e6e4da"))
	art.ball(Transform3D(Basis.IDENTITY, eye + Vector3(0.13, 0.03, 0.09)), Vector3(0.2, 0.2, 0.11), 6, 14, Color("22262e"))
	art.ball(Transform3D(Basis.IDENTITY, eye + Vector3(0.19, 0.11, 0.185)), Vector3(0.05, 0.05, 0.03), 4, 8, Color("f4f6f4"))
	var lid := Transform3D(Basis(Vector3.BACK, -0.16), eye + Vector3(-0.02, 0.24, 0.1)) # Noble, and a little sleepy.
	art.box(lid, Vector3(0.95, 0.22, 0.24), Color("8d7a62"), 0.03, 8)
	for i in 3: # Lashes, because somebody took trouble over it.
		art.box(Transform3D(Basis(Vector3.BACK, -0.75 + i * 0.22), eye + Vector3(0.42 + i * 0.08, 0.3 - i * 0.07, 0.2)), Vector3(0.05, 0.24, 0.04), Color("2c2a30"))
	for i in 11: # The mane, cut in tufts.
		var t := i / 10.0
		var at := Vector2(9.3, 7.7).bezier_interpolate(Vector2(8.3, 6.7), Vector2(7.6, 5.2), Vector2(7.2, 4.25), t)
		art.box(Transform3D(Basis(Vector3.BACK, 0.95 - t * 0.35 + 0.16 * MeshKit.rnd(i, 3)), Vector3(at.x - 0.12, at.y, -0.85)), Vector3(0.95, 0.42, 1.0), MANE * (0.8 + 0.35 * MeshKit.rnd(i, 4)), 0.12, i)
	for i in 3: # A forelock that falls to the wrong side.
		art.box(Transform3D(Basis(Vector3.BACK, -0.5 - i * 0.2), Vector3(12.45 + i * 0.2, 7.5 - i * 0.12, -0.5)), Vector3(0.75, 0.24, 0.5), MANE * (0.9 + 0.12 * i), 0.08, i + 40)
	for y: float in [3.45, 5.0]: # Painted harness.
		var s := _span(HEAD, y + 0.3)
		art.box(Transform3D(Basis(Vector3.BACK, 0.0), Vector3(s.y - 0.35 if y > 4.0 else 13.6, y + (0.62 if y > 4.0 else 0.2), 0.035)), Vector3(0.62 if y > 4.0 else 1.5, 0.16, 0.05), PAINT)
	HayProps.instance(art, paint, skull)

	var more := MeshKit.new()
	for i in 1:
		more.box(Transform3D(Basis(Vector3.BACK, 0.75), Vector3(7.1 - i * 0.17, 3.95 - i * 0.36, -0.85)), Vector3(0.9, 0.42, 0.95), MANE * (0.8 + 0.3 * MeshKit.rnd(i, 14)), 0.12, i + 60)
	HayProps.instance(more, paint, trunk)


func _leg(part: Node3D, x: float) -> void:
	var kit := MeshKit.new()
	var here: Array[Vector2] = []
	var far: Array[Vector2] = []
	for p in LEG:
		here.append(p + Vector2(x, 0))
		far.append(p * Vector2(0.92, 1.0) + Vector2(x + 0.35, 0))
	_solid(kit, here, 0.0, -1.35, int(x))
	_solid(kit, far, -2.0, -3.2, int(x) + 4)
	_face(kit, -3.65, -0.9, func(y: float) -> Vector2: return _span(here, y), func(y: float) -> Array: return [[x - 0.5, x + 0.5]] if y > -2.0 else [])
	HayProps.instance(kit, outer, part)
	var hoof := MeshKit.new()
	hoof.box(Transform3D(Basis.IDENTITY, Vector3(x, -3.42, -0.62)), Vector3(2.05, 0.46, 1.38), Color("3a3a42"), 0.06, 3)
	hoof.box(Transform3D(Basis.IDENTITY, Vector3(x, -2.86, -0.62)), Vector3(1.75, 0.16, 1.36), PAINT)
	HayProps.instance(hoof, paint, part)


## The walls of the room, tile by tile, each with the part of the horse it belongs to.
func _room() -> void:
	var kits: Array[MeshKit] = [MeshKit.new(), MeshKit.new(), MeshKit.new()]
	for y in HorsePlace.H:
		for span: Array in HorsePlace.SHAPE[y]:
			for x in range(span[0], span[1] + 1):
				var kit := kits[1] if y < HorsePlace.NECK else kits[2] if x <= 3 else kits[0]
				var o := Vector3(x, 6 - y, 0)
				for k in 2: # The back.
					var a := o + Vector3(0, k * 0.5, -DEEP)
					BarrelBody.plank(kit, a, a + Vector3(0, 0.5, 0), a + Vector3(1, 0.5, 0), a + Vector3(1, 0, 0), Vector3.BACK, 0.25, MeshKit.rnd(y * 2 + k, 77), Vector2(0, 1), Vector2(x, x + 1))
				for d: Vector3i in [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
					var q := Vector3i(x, y, 0) + d
					var open := false
					for s: Array in HorsePlace.SHAPE[q.y] if q.y >= 0 and q.y < HorsePlace.H else []:
						open = open or (q.x >= s[0] and q.x <= s[1])
					if open or (q.y > HorsePlace.FLOOR and HorsePlace.HATCH.has(q.x)):
						continue
					if y == 2 and x == 13 and d.x == 1: # The mouth.
						BarrelBody.beam(kit, Vector3(14.0, 4.0, -DEEP), Vector3(14.06, 4.25, 0.0), 2, 0.25, 0.4)
						BarrelBody.beam(kit, Vector3(14.0, 4.5, -DEEP), Vector3(14.06, 5.0, 0.0), 2, 0.25, 0.6)
						continue
					var a := o + (Vector3(maxi(0, d.x), 0, 0) if d.x else Vector3(0, 1.0 if d.y < 0 else 0.0, 0))
					var along := Vector3(0, 1, 0) if d.x else Vector3(1, 0, 0)
					BarrelBody.plank(kit, a, a + Vector3(0, 0, -DEEP), a + along + Vector3(0, 0, -DEEP), a + along, Vector3(-d.x, d.y, 0), 0.25, MeshKit.rnd(x, y, d.x + 3), Vector2(0, 1), Vector2(x + y, x + y + 1))
	for i in 3:
		HayProps.instance(kits[i], inner, [trunk, skull, rump][i])


func _tail() -> void:
	var kit := MeshKit.new()
	for s in 5:
		var last := Vector3(0.25, 2.75, -0.7)
		for k in range(1, 10):
			var t := k / 9.0
			var at := Vector3(-0.35 - sin(t * 2.4) * (1.0 + s * 0.14) + 0.3 * t, 2.85 - t * t * 4.6 - t * 0.5, -0.7 + (s - 2) * 0.17 * (0.4 + t) + sin(t * 9.0 + s) * 0.05)
			kit.bar(last, at, 0.15 - t * 0.04, 0.14 - t * 0.05, 6, ROPE * (0.62 + 0.24 * MeshKit.rnd(s, k)))
			last = at
	kit.box(Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.72, 2.3, -0.7)), Vector3(0.7, 0.34, 0.75), PAINT, 0.04, 4)
	HayProps.instance(kit, paint, rump)


func _hatch() -> void:
	hatch = Node3D.new()
	hatch.position = Vector3(5.0, -1.0, 0)
	trunk.add_child(hatch)
	var kit := MeshKit.new()
	for i in 4:
		BarrelBody.beam(kit, Vector3(0.03 + i * 0.49, -0.7, -DEEP + 0.05), Vector3(0.5 + i * 0.49, 0.0, 0.0), 2, 0.75, MeshKit.rnd(i, 50))
	for i in 4:
		BarrelBody.beam(kit, Vector3(0.03 + i * 0.49, -0.7, 0.0), Vector3(0.5 + i * 0.49, 0.0, 0.03), 0, 0.5, MeshKit.rnd(i, 50) * 0.6)
	HayProps.instance(kit, outer, hatch)
	var iron := MeshKit.new()
	iron.box(Transform3D(Basis.IDENTITY, Vector3(0.45, -0.32, 0.05)), Vector3(0.9, 0.12, 0.04), IRON * 0.7)
	iron.bar(Vector3(0.02, -0.32, 0.0), Vector3(0.02, -0.32, 0.1), 0.12, 0.12, 8, IRON)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		iron.bar(Vector3(1.6 + cos(a) * 0.15, -0.34 + sin(a) * 0.15, 0.07), Vector3(1.6 + cos(b) * 0.15, -0.34 + sin(b) * 0.15, 0.07), 0.03, 0.03, 5, IRON)
	HayProps.instance(iron, paint, hatch)


func _board() -> void:
	var kit := MeshKit.new()
	for i in 6:
		BarrelBody.beam(kit, Vector3(-0.7, -4.0, -3.45 + i * 0.6), Vector3(12.9, -3.66, -2.87 + i * 0.6), 0, 0.0, MeshKit.rnd(i, 90))
	for x: float in [REAR, FRONT]:
		BarrelBody.beam(kit, Vector3(x - 0.3, -4.3, -3.6), Vector3(x + 0.3, -3.95, 0.25), 2, 0.5, 0.3)
	HayProps.instance(kit, outer, self)
	for x: float in [REAR, FRONT]:
		for z: float in [0.48, -3.85]:
			var w := Node3D.new()
			w.position = Vector3(x, GROUND + WHEEL, z)
			add_child(w)
			_wheels.append(w)
			var wheel := MeshKit.new()
			var side := Vector3(0, 0, 0.17)
			wheel.bar(-side, side, WHEEL, WHEEL, 22, Color("6e5c49"))
			wheel.bar(side, side * 1.18, WHEEL * 0.84, WHEEL * 0.84, 22, PAINT)
			wheel.bar(side * 1.18, side * 1.3, WHEEL * 0.7, WHEEL * 0.7, 22, Color("8f7a5f"))
			for i in 5:
				var a := TAU * i / 5.0
				wheel.bar(Vector3(cos(a), sin(a), 0) * 0.42 + side * 1.29, Vector3(cos(a), sin(a), 0) * 0.42 + side * 1.36, 0.13, 0.13, 10, Color("1e1d22"))
			wheel.bar(side, side * 2.0, 0.17, 0.13, 9, IRON)
			HayProps.instance(wheel, paint, w)


func _extras() -> void:
	wreath = Node3D.new()
	trunk.add_child(wreath)
	var kit := MeshKit.new()
	for i in 30: # Round the neck, for the general.
		var a := PI * i / 29.0
		var at := Vector3(lerpf(6.9, 12.95, i / 29.0), 3.25 - sin(a) * 0.9, 0.12 + 0.1 * MeshKit.rnd(i, 4))
		kit.box(Transform3D(Basis(Vector3.BACK, MeshKit.rnd(i, 2) * 3.0), at), Vector3(0.42, 0.2, 0.16), Color("5f7a62") * (0.7 + 0.5 * MeshKit.rnd(i, 3)), 0.06, i)
		if i % 5 == 2:
			kit.ball(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.02, 0.12)), Vector3.ONE * 0.14, 5, 7, Color("d9dde0"), 0.1, i)
	HayProps.instance(kit, paint, wreath)
	cramps = Node3D.new()
	skull.add_child(cramps)
	kit = MeshKit.new()
	for x: float in [7.85, 12.35]:
		kit.box(Transform3D(Basis(Vector3.BACK, 0.12 if x < 9.0 else -0.2), Vector3(x, 4.0, 0.06)), Vector3(0.13, 0.85, 0.05), IRON * 1.2)
		for y: float in [3.72, 4.28]:
			kit.ball(Transform3D(Basis.IDENTITY, Vector3(x, y, 0.09)), Vector3(0.07, 0.07, 0.04), 4, 6, IRON * 1.5)
	for i in 7:
		kit.box(Transform3D(Basis(Vector3.BACK, 0.4 * MeshKit.rnd(i, 7)), Vector3(8.4 + i * 0.6, 4.0, -DEEP + 0.03)), Vector3(0.05, 0.3, 0.03), IRON * 1.4)
	HayProps.instance(kit, paint, cramps)
	trestle = Node3D.new()
	add_child(trestle)
	kit = MeshKit.new()
	kit.lathe(Transform3D(Basis.IDENTITY, Vector3(4.9, -3.66, -1.0)), [Vector2(0.62, 0.0), Vector2(0.78, 0.6), Vector2(0.8, 1.0), Vector2(0.78, 1.4), Vector2(0.62, 1.98), Vector2(0.01, 1.98)], 14, Color("6e5c49"), 1.0, 0.2)
	for y: float in [0.45, 1.5]:
		kit.lathe(Transform3D(Basis.IDENTITY, Vector3(4.9, -3.66, -1.0)), [Vector2(0.8, y), Vector2(0.83, y + 0.16)], 14, IRON * 0.8)
	HayProps.instance(kit, paint, trestle)
	trestle.visible = false


func dress(night: int) -> void:
	wreath.visible = night == 4
	cramps.visible = night == 4


func roll(way: float) -> void:
	for w in _wheels:
		w.rotation.z = -way / WHEEL


## 0 shut, 1 hanging open.
func open_hatch(how: float) -> void:
	hatch.rotation.z = -how * 1.75
