class_name BarrelBody
extends Node3D
## The barrel itself: an upright cask as tall as a house, its front sawn off flat. Its shape is a set of functions, so that
## the wine and the walls inside can follow it.

const MID := 4.5 ## The middle of the grid.
const TOP := 7.0
const FLOOR := -5.0
const LID := 0.42 ## How thick the lid and the bottom are.
const CHIME := 0.62 ## How far the staves stand out past them.
const CUT := 1.6 ## How far in front of the middle it is sawn.
const SQUASH := 0.42 ## Depth against width. A round one would be too deep to look into.
const STAVES := 30
const HOOPS: Array[float] = [0.95, 0.62, 0.3, -0.3, -0.62, -0.95]
const IRON := Color("39424c")
const MARK := 5.5 ## How high the wine stands on an ordinary day.

var inner: ShaderMaterial ## Everything the lantern only reaches by the rules.
var outer: ShaderMaterial
var iron: ShaderMaterial


## Half the width of the opening at this height.
static func half(y: float) -> float:
	var t := absf(y - (TOP + FLOOR) * 0.5) / ((TOP - FLOOR) * 0.5)
	return 5.1 - 1.15 * t * t * t


static func radius(y: float) -> float:
	var h := half(y)
	return sqrt(h * h + CUT * CUT / (SQUASH * SQUASH))


## Where the inside ends at the back.
static func back(x: float, y: float) -> float:
	var r := radius(y)
	var a := clampf((x - MID) / r, -1.0, 1.0)
	return -CUT - SQUASH * r * sqrt(1.0 - a * a)


## Where it begins at the front: the cut, or the staves beside it.
static func front(x: float, y: float) -> float:
	if absf(x - MID) <= half(y):
		return 0.0
	var r := radius(y)
	var a := clampf((x - MID) / r, -1.0, 1.0)
	return -CUT + SQUASH * r * sqrt(1.0 - a * a)


static func material(grain := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wood.gdshader")
	if grain:
		m.set_shader_parameter("grain_tex", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	return m


static func iron_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/iron.gdshader")
	m.set_shader_parameter("grain_tex", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	return m


func _ready() -> void:
	inner = material()
	inner.set_shader_parameter("soaked", MARK)
	outer = material()
	outer.set_shader_parameter("polish", 1.0)
	iron = iron_material()
	_add(_staves(false), inner)
	_add(_staves(true), outer)
	_add(_sawn(), outer)
	_add(_ends(), outer)
	_add(_hoops(), iron)
	_add(_hatch(), outer)
	_add(_stand(), outer)


func _add(kit: MeshKit, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	add_child(m)


## A point on the shell. s runs from the right edge of the cut round the back to the left one.
static func _shell(s: float, y: float, thick: float) -> Vector3:
	var r := radius(y) + thick
	var b := SQUASH * r
	var from := asin(clampf(CUT / b, -1.0, 1.0))
	var a := from - s * (PI + 2.0 * from)
	return Vector3(MID + r * cos(a), y, -CUT + b * sin(a))


## A quad with the plank's own coordinates: a and b on one side, d and c on the other.
static func plank(kit: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, kind: float, shade: float, u: Vector2, v: Vector2) -> void:
	var first := kit.verts.size()
	kit.quad(a, b, c, d, out, Color(kind, shade, 0.0))
	# tri() may have swapped corners, so the coordinates go by place
	for i in range(first, kit.verts.size()):
		var p := kit.verts[i]
		kit.uvs[i] = Vector2(u.x, v.x) if p == a else Vector2(u.y, v.x) if p == b else Vector2(u.y, v.y) if p == c else Vector2(u.x, v.y)


## A box that runs along one axis (0 x, 1 y, 2 z), with coordinates to match.
static func beam(kit: MeshKit, low: Vector3, high: Vector3, axis: int, kind: float, shade: float, turn := Transform3D.IDENTITY) -> void:
	var size := high - low
	for f in 3:
		for side in 2:
			var n := Vector3.ZERO
			n[f] = 1.0 if side else -1.0
			var along := axis if axis != f else (f + 1) % 3
			var over := 3 - f - along
			var o := low
			if side:
				o[f] = high[f]
			var u := Vector3.ZERO
			u[over] = size[over]
			var v := Vector3.ZERO
			v[along] = size[along]
			plank(kit, turn * o, turn * (o + u), turn * (o + u + v), turn * (o + v), turn.basis * n, kind, shade, Vector2(0, 1), Vector2(o[along], o[along] + size[along]))


func _staves(outside: bool) -> MeshKit:
	var kit := MeshKit.new()
	var rows := 16
	var low := FLOOR - LID - CHIME
	var high := TOP + LID + CHIME * 0.75
	for i in STAVES:
		var shade := MeshKit.rnd(i, 3 if outside else 8)
		var s0 := float(i) / STAVES
		var s1 := float(i + 1) / STAVES
		for k in rows:
			var y0 := lerpf(low, high, float(k) / rows)
			var y1 := lerpf(low, high, float(k + 1) / rows)
			var t := 0.52 if outside else 0.0
			var a := _shell(s0, y0, t)
			var c := _shell(s1, y1, t)
			var out := (a + c) * 0.5 - Vector3(MID, (y0 + y1) * 0.5, -CUT)
			plank(kit, a, _shell(s1, y0, t), c, _shell(s0, y1, t), out if outside else -out, 0.0 if outside else 0.25, shade, Vector2(0, 1), Vector2(y0, y1))
		if outside: # the top of the rim
			var a := _shell(s0, high, 0.0)
			var c := _shell(s1, high, 0.52)
			plank(kit, a, _shell(s1, high, 0.0), c, _shell(s0, high, 0.52), Vector3.UP, 0.5, shade * 0.6, Vector2(0, 1), Vector2(0, 0.5))
	return kit


## The two staves that were sawn through, and the corners where the lid and the bottom sit.
func _sawn() -> MeshKit:
	var kit := MeshKit.new()
	var rows := 24
	var low := FLOOR - LID - CHIME
	var high := TOP + LID + CHIME * 0.75
	for side: float in [-1.0, 1.0]:
		for k in rows:
			var y0 := lerpf(low, high, float(k) / rows)
			var y1 := lerpf(low, high, float(k + 1) / rows)
			var p := PackedVector3Array()
			for y: float in [y0, y1]:
				p.append(Vector3(MID + side * half(y), y, 0.03))
				p.append(Vector3(_shell(0.0 if side > 0.0 else 1.0, y, 0.52).x, y, 0.03))
			plank(kit, p[0], p[1], p[3], p[2], Vector3.BACK, 0.5, 0.45 + 0.2 * side, Vector2(0, 1), Vector2(y0, y1))
		for row: int in [0, 11]: # blocks in the four corners
			var y := TOP - row
			var x := MID + side * 4.0
			for n in 2:
				var a := Vector3(x - 0.5, y - 1.0 + n * 0.5, back(x, y - 0.5) - 0.2)
				var b := Vector3(x + 0.5, y - 0.52 + n * 0.5, 0.0)
				beam(kit, a, b - Vector3(0, 0, 0.08), 0, 0.0, 0.1)
				beam(kit, Vector3(a.x, a.y, -0.08), b, 0, 0.5, MeshKit.rnd(row, n, int(side) + 4) * 0.5)
	return kit


## The lid, open over the hatch, and the bottom.
func _ends() -> MeshKit:
	var kit := MeshKit.new()
	for y0: float in [TOP, FLOOR - LID]:
		var y := y0 + (0.0 if y0 > 0.0 else LID)
		var reach := radius(y) + 0.1
		var wide := 0.75
		for i in range(-9, 9):
			var x0 := MID + i * wide
			var x1 := x0 + wide - 0.02
			if x1 < MID - reach or x0 > MID + reach:
				continue
			var middle := clampf((x0 + x1) * 0.5, MID - reach + 0.3, MID + reach - 0.3)
			var z0 := back(middle, y) - 0.15
			var z1 := front(middle, y)
			if y0 > 0.0 and i >= -2 and i < 2:
				z1 = HATCH_BACK
			beam(kit, Vector3(maxf(x0, MID - reach), y0, z0), Vector3(minf(x1, MID + reach), y0 + LID, z1), 2, 0.5, MeshKit.rnd(i, 7, int(y0)) * 0.8)
	return kit


const HATCH_BACK := -2.5


func _hatch() -> MeshKit:
	var kit := MeshKit.new()
	var y := TOP + LID
	# a raised edge round the opening, and the door folded back over the lid
	beam(kit, Vector3(2.72, y - 0.05, HATCH_BACK - 0.05), Vector3(3.0, y + 0.2, -0.02), 2, 0.5, 0.35)
	beam(kit, Vector3(6.0, y - 0.05, HATCH_BACK - 0.05), Vector3(6.28, y + 0.2, -0.02), 2, 0.5, 0.2)
	beam(kit, Vector3(2.72, y - 0.05, HATCH_BACK - 0.33), Vector3(6.28, y + 0.2, HATCH_BACK - 0.05), 0, 0.5, 0.5)
	var turn := Transform3D(Basis(Vector3.BACK, -0.1) * Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(2.66, y + 0.16, 3.0))
	for i in 5:
		beam(kit, Vector3(2.98 + i * 0.61, 0, -0.1), Vector3(3.57 + i * 0.61, 2.5 - 0.05 * MeshKit.rnd(i, 2), 0.08), 1, 0.75, MeshKit.rnd(i, 21), turn)
	for h: float in [0.5, 1.8]:
		beam(kit, Vector3(3.1, h, 0.08), Vector3(5.9, h + 0.24, 0.17), 0, 0.5, 0.1, turn)
	return kit


## A round of iron at each height, and its two sawn ends.
func _hoops() -> MeshKit:
	var kit := MeshKit.new()
	for h in HOOPS:
		var y := 1.0 + h * 6.2
		var tall := 0.46 if absf(h) > 0.5 else 0.4
		for i in STAVES * 2:
			var s0 := float(i) / (STAVES * 2)
			var s1 := float(i + 1) / (STAVES * 2)
			var tone := IRON * (0.85 + 0.3 * MeshKit.rnd(i, int(h * 10.0)))
			var a := _shell(s0, y - tall / 2, 0.6)
			var c := _shell(s1, y + tall / 2, 0.6)
			var out := (a + c) * 0.5 - Vector3(MID, y, -CUT)
			kit.quad(a, _shell(s1, y - tall / 2, 0.6), c, _shell(s0, y + tall / 2, 0.6), out, tone)
			for e: float in [-0.5, 0.5]:
				var p := y + tall * e
				kit.quad(_shell(s0, p, 0.5), _shell(s1, p, 0.5), _shell(s1, p, 0.6), _shell(s0, p, 0.6), Vector3(0, e, 0), tone * 1.2)
			if i % 6 == 3:
				kit.ball(Transform3D(Basis.IDENTITY, _shell(s0, y, 0.61)), Vector3.ONE * 0.075, 4, 6, IRON * 1.4)
		for side in 2:
			var x := _shell(side, y, 0.5).x
			var w := 0.16 * (1.0 if side == 0 else -1.0)
			kit.box(Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, y, 0.01)), Vector3(absf(w), tall, 0.12), IRON * 1.7)
	return kit


## Two beams that keep it off the damp floor.
func _stand() -> MeshKit:
	var kit := MeshKit.new()
	var y := FLOOR - LID - CHIME
	for x: float in [1.2, 6.8]:
		beam(kit, Vector3(x, y - 0.55, -4.6), Vector3(x + 1.0, y + 0.02, 0.35), 2, 0.0, MeshKit.rnd(int(x), 5))
	return kit
