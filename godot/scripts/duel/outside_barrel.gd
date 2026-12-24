class_name OutsideBarrel
extends Node3D
## The barrel with its front on. Every column of the grid is one stave at the front, and a hoop runs after every third row.
## BarrelBody has the shape; this adds the front, a whole lid, and the holes he makes.

const THICK := 0.52 ## Of the staves.
const NARROW := 0.6 ## How much the staves follow the barrel where it gets narrower.
const ROWS := 12
const COLUMNS := 9
const LOW := BarrelBody.FLOOR - BarrelBody.LID - BarrelBody.CHIME
const HIGH := BarrelBody.TOP + BarrelBody.LID + BarrelBody.CHIME * 0.75
const HATCH := Vector2(3.0, 6.0) ## Its columns.
const HATCH_FRONT := -0.35

var wood: ShaderMaterial
var iron: ShaderMaterial
var _front: MeshInstance3D
var _behind: MeshInstance3D
var _open: Dictionary = {}
var _level := -1.0
var _pool: MeshInstance3D


## A place in the grid, on the outside of the staves. Lift is how far before them.
static func point(at: Vector2, lift := 0.0) -> Vector3:
	return on_shell(at, THICK + lift)


static func on_shell(at: Vector2, thick: float) -> Vector3:
	var y := BarrelBody.TOP - at.y
	var r := BarrelBody.radius(y) + thick
	var x := (at.x - BarrelBody.MID) * _narrow(y)
	return Vector3(BarrelBody.MID + x, y, -BarrelBody.CUT + BarrelBody.SQUASH * sqrt(maxf(0.0, r * r - x * x)))


static func _narrow(y: float) -> float:
	return lerpf(1.0, BarrelBody.radius(y) / BarrelBody.radius(1.0), NARROW)


## Where a ray meets the front, in the grid, or null. The answer may lie outside the grid, beside or above it.
static func hit(from: Vector3, way: Vector3) -> Variant:
	var t := (1.5 - from.z) / way.z
	var step := 0.05 / absf(way.z)
	for i in 80:
		var p := from + way * t
		var u := BarrelBody.MID + (p.x - BarrelBody.MID) / _narrow(p.y)
		var v := BarrelBody.TOP - p.y
		if p.y > LOW and p.y < HIGH and absf(p.x - BarrelBody.MID) < BarrelBody.radius(p.y) + THICK and point(Vector2(u, v)).z >= p.z:
			return Vector2(u, v)
		t += step
	return null


func _ready() -> void:
	wood = BarrelBody.material()
	wood.set_shader_parameter("lit_a", OutsideView.all_lit())
	wood.set_shader_parameter("lit_b", OutsideView.all_lit())
	iron = ShaderMaterial.new()
	iron.shader = preload("res://shaders/matte.gdshader")
	iron.set_shader_parameter("mask_mode", 0)
	iron.set_shader_parameter("rim", Color(0.55, 0.72, 0.9, 0.16))
	_add(_round(), wood)
	_add(_lid(), wood)
	_add(_hatch(), wood)
	_add(_hoops(), iron)
	_add(_stand(), wood)
	_front = _add(MeshKit.new(), wood)
	_behind = _add(MeshKit.new(), wood)
	_pool = _add(MeshKit.new(), HayProps.matte())
	show_open({})


func _add(kit: MeshKit, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = mat
	add_child(m)
	return m


## A point on the outline. t runs from the right edge of the grid round the back to the left edge.
static func _outline(t: float, y: float, thick: float) -> Vector3:
	var r := BarrelBody.radius(y) + thick
	var from := acos(clampf(4.5 * _narrow(y) / r, -1.0, 1.0))
	var a := from - t * (PI + 2.0 * from)
	return Vector3(BarrelBody.MID + r * cos(a), y, -BarrelBody.CUT + BarrelBody.SQUASH * r * sin(a))


## The sides and the back.
func _round() -> MeshKit:
	var kit := MeshKit.new()
	var staves := 26
	for i in staves:
		var shade := MeshKit.rnd(i, 3)
		for outside: bool in [true, false]:
			var t := THICK if outside else 0.0
			for k in 16:
				var y0 := lerpf(LOW, HIGH, k / 16.0)
				var y1 := lerpf(LOW, HIGH, (k + 1) / 16.0)
				var a := _outline(float(i) / staves, y0, t)
				var c := _outline(float(i + 1) / staves, y1, t)
				var out := (a + c) * 0.5 - Vector3(BarrelBody.MID, (y0 + y1) * 0.5, -BarrelBody.CUT)
				BarrelBody.plank(kit, a, _outline(float(i + 1) / staves, y0, t), c, _outline(float(i) / staves, y1, t), out if outside else -out,
					0.0 if outside else 0.25, shade, Vector2(0, 1), Vector2(y0, y1))
		var a := _outline(float(i) / staves, HIGH, 0.0)
		var c := _outline(float(i + 1) / staves, HIGH, THICK)
		BarrelBody.plank(kit, a, _outline(float(i + 1) / staves, HIGH, 0.0), c, _outline(float(i) / staves, HIGH, THICK), Vector3.UP, 0.5, shade * 0.6, Vector2(0, 1), Vector2(0, 0.5))
	return kit


static func shade(column: int) -> float:
	return fmod(0.2 + column * 0.37 + 0.2 * MeshKit.rnd(column, 91), 1.0) * 0.8


## What he opened, by tile: what lies behind it.
func show_open(open: Dictionary) -> void:
	_open = open
	var kit := MeshKit.new()
	var top := BarrelBody.TOP - HIGH
	var foot := BarrelBody.TOP - LOW
	for x in COLUMNS:
		var tone := shade(x)
		_piece(kit, x, top, 0.0, tone)
		_piece(kit, x, ROWS, foot, tone)
		var a := on_shell(Vector2(x, top), 0.0)
		BarrelBody.plank(kit, a, on_shell(Vector2(x + 1, top), 0.0), on_shell(Vector2(x + 1, top), THICK), on_shell(Vector2(x, top), THICK), Vector3.UP, 0.5, tone * 0.6, Vector2(0, 1), Vector2(0, 0.5))
		for y in ROWS:
			if not open.has(Vector2i(x, y)):
				_piece(kit, x, y, y + 1, tone)
	_front.mesh = kit.mesh()
	var back := MeshKit.new()
	for p: Vector2i in open:
		_hole(back, p, open[p])
	_behind.mesh = back.mesh()


func _piece(kit: MeshKit, x: float, from: float, to: float, tone: float) -> void:
	var parts := maxi(1, ceili((to - from) * 3.0))
	for k in parts:
		var v0 := lerpf(from, to, float(k) / parts)
		var v1 := lerpf(from, to, float(k + 1) / parts)
		for n in 2: # round across as well
			BarrelBody.plank(kit, point(Vector2(x + n * 0.5, v0)), point(Vector2(x + n * 0.5 + 0.5, v0)), point(Vector2(x + n * 0.5 + 0.5, v1)), point(Vector2(x + n * 0.5, v1)),
				Vector3.BACK, 0.0, tone, Vector2(n * 0.5, n * 0.5 + 0.5), Vector2(BarrelBody.TOP - v0, BarrelBody.TOP - v1))


static func _jut(p: Vector2i, d: Vector2i, k: int) -> float:
	if k == 0 or k == 5:
		return 0.03
	return (0.02 + 0.13 * MeshKit.rnd(p.x * 13 + k, p.y, d.x + d.y * 3)) * (1.4 if d.y != 0 else 0.45)


## The splintered edge of a hole, and what he sees in it. Where wine came out he nailed a new board over it.
func _hole(kit: MeshKit, p: Vector2i, what: String) -> void:
	var low := Vector2(p)
	if what == "wine":
		for k in 2:
			var a := low + Vector2(-0.05 + 0.03 * k, 0.03 + 0.48 * k)
			var b := a + Vector2(1.06 - 0.05 * k, 0.45)
			BarrelBody.plank(kit, point(a, 0.16), point(Vector2(a.x, b.y), 0.16), point(b, 0.16), point(Vector2(b.x, a.y), 0.16), Vector3.BACK, 0.5, 0.75 + 0.2 * MeshKit.rnd(p.x, p.y, k), Vector2(0, 1), Vector2(0, 1))
			for e: Array in [[a, Vector2(b.x, a.y), Vector3.UP], [Vector2(a.x, b.y), b, Vector3.DOWN]]:
				BarrelBody.plank(kit, point(e[0], 0.16), point(e[1], 0.16), point(e[1], 0.0), point(e[0], 0.0), e[2], 0.5, 0.4, Vector2(0, 1), Vector2(0, 0.1))
		return
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _open.has(p + d):
			continue
		var side := Vector2(d) * 0.5
		var along := Vector2(d.y, d.x) * 0.5
		var mid := low + Vector2(0.5, 0.5) + side
		for k in 5: # chips of different lengths still stand out from the edge
			var a := mid + along * (k / 2.5 - 1.0)
			var b := mid + along * ((k + 1) / 2.5 - 1.0)
			var ia := a - Vector2(d) * _jut(p, d, k)
			var ib := b - Vector2(d) * _jut(p, d, k + 1)
			BarrelBody.plank(kit, point(a), point(b), point(ib), point(ia), Vector3.BACK, 0.5, 0.7, Vector2(0.2, 0.8), Vector2(0, 0.3))
			BarrelBody.plank(kit, point(ia), point(ib), on_shell(ib, 0.0), on_shell(ia, 0.0), Vector3(-d.x, d.y, 0), 0.5, 0.35, Vector2(0.2, 0.8), Vector2(0, 0.5))
	var near := on_shell(low + Vector2(0.5, 0.5), -0.05).z
	var m := on_shell(low + Vector2(0.5, 0.5), 0.0)
	match what:
		"wood", "wall":
			for n in 2: # it follows the staves
				var x0 := low.x + n * 0.5
				BarrelBody.plank(kit, on_shell(Vector2(x0, low.y), 0.1), on_shell(Vector2(x0 + 0.5, low.y), 0.1), on_shell(Vector2(x0 + 0.5, low.y + 1.0), 0.1), on_shell(Vector2(x0, low.y + 1.0), 0.1),
					Vector3.BACK, 1.0, 0.5, Vector2(0, 1), Vector2(0, 1))
				for k in 3:
					var y0 := low.y + k / 3.0 + 0.025
					var y1 := y0 + 0.285
					BarrelBody.plank(kit, on_shell(Vector2(x0, y0), 0.16), on_shell(Vector2(x0, y1), 0.16), on_shell(Vector2(x0 + 0.5, y1), 0.16), on_shell(Vector2(x0 + 0.5, y0), 0.16),
						Vector3.BACK, 0.75, 0.55 + 0.4 * MeshKit.rnd(p.x * 3 + p.y, k, 17), Vector2(0, 1), Vector2(x0, x0 + 0.5))
			for k in 3:
				for x: float in [0.14, 0.86]:
					var nail := on_shell(low + Vector2(x, k / 3.0 + 0.17), 0.18)
					kit.box(Transform3D(Basis.IDENTITY, nail), Vector3(0.07, 0.07, 0.02), Color(1.0, 0.5, 0))
		_: # a dry place, going back into the dark
			var far := BarrelBody.back(m.x, m.y)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _open.get(p + d, "wood") in ["wood", "wall"]:
					var n := Vector3(d.x, -d.y, 0)
					var u := Vector3(n.y, n.x, 0).abs() * 0.52
					var o := Vector3(m.x, m.y, 0) + n * 0.5
					BarrelBody.plank(kit, o - u + Vector3(0, 0, near), o + u + Vector3(0, 0, near), o + u + Vector3(0, 0, far), o - u + Vector3(0, 0, far), -n, 0.25, 0.4, Vector2(0, 1), Vector2(0, near - far))
			BarrelBody.plank(kit, Vector3(m.x - 0.5, m.y - 0.5, far), Vector3(m.x + 0.5, m.y - 0.5, far), Vector3(m.x + 0.5, m.y + 0.5, far), Vector3(m.x - 0.5, m.y + 0.5, far), Vector3.BACK, 0.25, 0.3, Vector2(0, 1), Vector2(m.y - 0.5, m.y + 0.5))


func opened() -> Dictionary:
	return _open


func level() -> float:
	return _level


## The wine as it stands under the hatch, in rows from the top.
func show_level(row: float) -> void:
	if row == _level:
		return
	_level = row
	var kit := MeshKit.new()
	var y := BarrelBody.TOP - row
	for i in 26:
		var a := _outline(i / 26.0, y, -0.02)
		var b := _outline((i + 1) / 26.0, y, -0.02)
		kit.tri(Vector3(BarrelBody.MID, y, -BarrelBody.CUT), a, b, Vector3.UP, Wine.ICON * 0.8)
	kit.tri(Vector3(BarrelBody.MID, y, -BarrelBody.CUT), _outline(0.0, y, 0.0), _outline(1.0, y, 0.0), Vector3.UP, Wine.ICON * 0.8)
	_pool.mesh = kit.mesh()


func _lid() -> MeshKit:
	var kit := MeshKit.new()
	var y := BarrelBody.TOP
	var r := BarrelBody.radius(y) + 0.1
	for i in range(-9, 9):
		var x0 := maxf(BarrelBody.MID + i * 0.75, BarrelBody.MID - r)
		var x1 := minf(BarrelBody.MID + (i + 1) * 0.75 - 0.02, BarrelBody.MID + r)
		if x1 - x0 < 0.1:
			continue
		var middle := minf(maxf(absf(x0 - BarrelBody.MID), absf(x1 - BarrelBody.MID)), r)
		var deep := BarrelBody.SQUASH * sqrt(r * r - middle * middle)
		var back := -BarrelBody.CUT - deep
		var front := -BarrelBody.CUT + deep
		var tone := MeshKit.rnd(i, 7, 7) * 0.8
		if i >= -2 and i < 2: # round the hatch
			BarrelBody.beam(kit, Vector3(x0, y, back), Vector3(x1, y + BarrelBody.LID, BarrelBody.HATCH_BACK), 2, 0.5, tone)
			BarrelBody.beam(kit, Vector3(x0, y, HATCH_FRONT), Vector3(x1, y + BarrelBody.LID, front), 2, 0.5, tone)
		else:
			BarrelBody.beam(kit, Vector3(x0, y, back), Vector3(x1, y + BarrelBody.LID, front), 2, 0.5, tone)
	return kit


func _hatch() -> MeshKit:
	var kit := MeshKit.new()
	var y := BarrelBody.TOP + BarrelBody.LID
	var b := BarrelBody.HATCH_BACK
	BarrelBody.beam(kit, Vector3(2.72, y - 0.05, b - 0.05), Vector3(3.0, y + 0.2, HATCH_FRONT + 0.2), 2, 0.5, 0.35)
	BarrelBody.beam(kit, Vector3(6.0, y - 0.05, b - 0.05), Vector3(6.28, y + 0.2, HATCH_FRONT + 0.2), 2, 0.5, 0.2)
	BarrelBody.beam(kit, Vector3(2.72, y - 0.05, b - 0.33), Vector3(6.28, y + 0.2, b - 0.05), 0, 0.5, 0.5)
	BarrelBody.beam(kit, Vector3(2.72, y - 0.05, HATCH_FRONT), Vector3(6.28, y + 0.2, HATCH_FRONT + 0.28), 0, 0.5, 0.6)
	# the door, thrown back to the left, props itself up beside the opening
	var turn := Transform3D(Basis(Vector3.BACK, 0.85), Vector3(2.75, y + 0.2, b))
	for i in 4:
		BarrelBody.beam(kit, Vector3(-0.09, 0, i * 0.54), Vector3(0.09, 2.3 - 0.06 * MeshKit.rnd(i, 2), i * 0.54 + 0.52), 1, 0.75, MeshKit.rnd(i, 21), turn)
	for h: float in [0.4, 1.6]:
		BarrelBody.beam(kit, Vector3(0.09, h, 0.1), Vector3(0.18, h + 0.24, 2.05), 2, 0.5, 0.1, turn)
	return kit


## A round of iron after every third row, so that the rows can be counted.
func _hoops() -> MeshKit:
	var kit := MeshKit.new()
	for row: float in [0.0, 3.0, 6.0, 9.0, 12.0]:
		var y := BarrelBody.TOP - row
		var tall := 0.3
		var line: Array[Vector3] = []
		var tops: Array[Vector3] = []
		for e: float in [-0.5, 0.5]:
			var into := line if e < 0.0 else tops
			for i in 19:
				into.append(on_shell(Vector2(i * 0.5, row - e * tall), THICK + 0.08))
			for i in range(1, 52):
				into.append(_outline(i / 52.0, y + e * tall, THICK + 0.08))
		for i in line.size():
			# the grid runs left to right and the back right to left, so the two meet at both ends
			var j := (i + 1) % line.size()
			var out := (line[i] + line[j]) * 0.5 - Vector3(BarrelBody.MID, y, -BarrelBody.CUT)
			var tone := BarrelBody.IRON * (0.85 + 0.3 * MeshKit.rnd(i, int(row)))
			kit.quad(line[i], line[j], tops[j], tops[i], out, tone)
			var inward := Vector3(BarrelBody.MID, 0, -BarrelBody.CUT)
			for edge: Array in [[line, -1.0], [tops, 1.0]]:
				var p: Vector3 = edge[0][i]
				var q: Vector3 = edge[0][j]
				var pull := (inward - p) * Vector3(1, 0, 1)
				var pull2 := (inward - q) * Vector3(1, 0, 1)
				kit.quad(p, q, q + pull2.normalized() * 0.12, p + pull.normalized() * 0.12, Vector3(0, edge[1], 0), tone * 1.25)
			if i % 4 == 1:
				kit.ball(Transform3D(Basis.IDENTITY, (line[i] + tops[i]) * 0.5), Vector3.ONE * 0.065, 4, 6, BarrelBody.IRON * 1.4)
	return kit


func _stand() -> MeshKit:
	var kit := MeshKit.new()
	for x: float in [1.2, 6.8]:
		BarrelBody.beam(kit, Vector3(x, LOW - 0.55, -4.6), Vector3(x + 1.0, LOW + 0.02, 1.0), 2, 0.0, MeshKit.rnd(int(x), 5))
	return kit
