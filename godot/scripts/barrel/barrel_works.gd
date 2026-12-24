class_name BarrelWorks
extends RefCounted
## What the player builds in the barrel: walls of planks and pitch, and hoses.

const HOSE := Color("c9ad78")
const HOSE_DARK := Color("84683f")
const BRASS := Color("e0c078")
const AIR := Color("dcecf4")
const WINE := Color("c22a45")
const DEAD := Color("4a4f57")
const Z := 0.17 ## Hoses run over the cut, where they can be seen all the way.

enum End { WINE, AIR, TAP, SHUT }


static func walls(s: BarrelState) -> ArrayMesh:
	var kit := MeshKit.new()
	for i in s.grid.size():
		if s.grid[i] != BarrelState.Tile.WALL:
			continue
		var p := s.pos(i)
		var mid := MeshKit.at(p)
		var low := mid - Vector3(0.5, 0.5, 0)
		var z := minf(BarrelBody.back(mid.x - 0.5, mid.y), BarrelBody.back(mid.x + 0.5, mid.y))
		# pitch behind and between the planks
		BarrelBody.beam(kit, Vector3(low.x, low.y, z), Vector3(low.x + 1.0, low.y + 1.0, -0.02), 0, 1.0, 0.5)
		for k in 3:
			var tone := MeshKit.rnd(p.x * 3 + p.y, k, 17)
			var y := low.y + 0.02 + k * 0.327
			var sag := (MeshKit.rnd(p.x, p.y, k) - 0.5) * 0.03
			var depth := 3
			for d in depth: # planks side by side to the back, so that the top shows boards
				var z1 := 0.05 - d * 0.42 + sag * 0.5 if k == 2 else 0.05 + sag * 0.5
				var z0 := (z1 - 0.39 if d < depth - 1 else z) if k == 2 else z
				if k < 2 and d > 0:
					break
				BarrelBody.beam(kit, Vector3(low.x + 0.012, y, z0), Vector3(low.x + 0.988, y + 0.292 + sag * 0.3, z1), 0, 0.75, fmod(tone + d * 0.37, 1.0))
		for side: float in [0.13, 0.87]: # nails
			for k in 3:
				var at := Vector3(low.x + side, low.y + 0.17 + k * 0.327, 0.075)
				kit.box(Transform3D(Basis.IDENTITY, at), Vector3(0.05, 0.05, 0.02), Color(1.0, 0.5, 0))
		# at the staves a wall goes on to where they are
		if p.x == 0 or p.x == s.width - 1:
			var out := -1.0 if p.x == 0 else 1.0
			var x := mid.x + out * 0.5
			var far := BarrelBody.MID + out * (BarrelBody.radius(mid.y) - 0.6)
			var z1 := minf(-0.12, BarrelBody.front(far, mid.y) - 0.1)
			BarrelBody.beam(kit, Vector3(minf(x, far), low.y + 0.02, z * 0.85), Vector3(maxf(x, far), low.y + 0.98, z1), 0, 0.75, 0.3)
	return kit.mesh()


## What a hose finds at one of its ends.
static func end_of(s: BarrelState, i: int) -> End:
	if i == s.idx(s.tap):
		return End.TAP
	if s.grid[i] != BarrelState.Tile.OPEN:
		return End.SHUT
	return End.WINE if s.is_wet(s.pos(i)) else End.AIR


static func hoses(s: BarrelState) -> ArrayMesh:
	var kit := MeshKit.new()
	for line in s.hose_lines():
		_hose(kit, s, line)
	return kit.mesh()


## How far the end of a hose hangs below the middle of its tile. The rules only ask whether there is wine in the tile, so an end
## in a little wine hangs down into it, and never stands out above the surface.
static func droop(s: BarrelState, i: int) -> float:
	return clampf(0.5 - (s.wine[i] - 0.22), 0.0, 0.7) if end_of(s, i) == End.WINE else 0.0


static func _hose(kit: MeshKit, s: BarrelState, line: PackedInt32Array) -> void:
	var points := PackedVector3Array()
	for i in line:
		points.append(MeshKit.at(s.pos(i)) * Vector3(1, 1, 0) + Vector3(0, 0, Z))
	points[0].y -= droop(s, line[0])
	if line.size() > 1:
		points[-1].y -= droop(s, line[-1])
	if points.size() == 1: # a coil that goes nowhere yet
		points = [points[0] + Vector3(-0.3, 0, 0), points[0] + Vector3(0.3, 0, 0)]
	# round the corners
	var way := PackedVector3Array([points[0]])
	for k in range(1, points.size() - 1):
		var a := points[k].lerp(points[k - 1], 0.42)
		var c := points[k].lerp(points[k + 1], 0.42)
		for t in 6:
			var u := t / 5.0
			way.append(a.lerp(points[k], u).lerp(points[k].lerp(c, u), u))
	way.append(points[-1])
	var run := 0.0
	for k in way.size() - 1:
		var from := way[k]
		var to := way[k + 1]
		var parts := maxi(1, roundi(from.distance_to(to) / 0.12))
		for n in parts:
			var a := from.lerp(to, float(n) / parts)
			var b := from.lerp(to, float(n + 1) / parts)
			var ring := int(run / 0.12) % 4 == 0
			run += a.distance_to(b)
			kit.bar(a, b + (b - a) * 0.12, 0.13 if ring else 0.115, 0.13 if ring else 0.115, 9, HOSE_DARK if ring else HOSE)
	# a brass collar where it goes through a wall
	for k in range(1, line.size()):
		if (s.grid[line[k]] == BarrelState.Tile.WALL) != (s.grid[line[k - 1]] == BarrelState.Tile.WALL):
			var a := points[k - 1].lerp(points[k], 0.5)
			var d := (points[k] - points[k - 1]).normalized() * 0.06
			kit.bar(a - d, a + d, 0.21, 0.21, 12, BRASS * 0.8)
	for e in 2:
		var tip := points[0] if e == 0 else points[-1]
		var before := points[1] if e == 0 else points[-2]
		_end(kit, tip, (tip - before).normalized(), end_of(s, line[0] if e == 0 else line[-1]))


## A brass mouth, and in it what it touches: red for wine, pale and open for air, dark when it leads nowhere.
static func _end(kit: MeshKit, at: Vector3, out: Vector3, what: End) -> void:
	kit.bar(at - out * 0.16, at + out * 0.1, 0.15, 0.15, 12, BRASS)
	kit.bar(at + out * 0.1, at + out * 0.2, 0.2, 0.2, 12, BRASS)
	var tip := at + out * 0.2
	var c: Color = {End.WINE: WINE, End.AIR: AIR, End.TAP: BRASS, End.SHUT: DEAD}[what]
	if what == End.TAP:
		return
	# a round badge that faces the player: a drop, a ring or a bar
	var face := at + Vector3(0, 0, 0.2)
	kit.bar(face - Vector3(0, 0, 0.02), face + Vector3(0, 0, 0.02), 0.25, 0.25, 22, Color("151b24"))
	var front := face + Vector3(0, 0, 0.03)
	match what:
		End.WINE:
			for k in 14:
				var p := _drop(k / 14.0)
				var q := _drop((k + 1) / 14.0)
				kit.tri(front, front + p, front + q, Vector3.BACK, c)
		End.AIR:
			for k in 16:
				var p := Vector3(cos(TAU * k / 16), sin(TAU * k / 16), 0)
				var q := Vector3(cos(TAU * (k + 1) / 16), sin(TAU * (k + 1) / 16), 0)
				kit.quad(front + p * 0.1, front + q * 0.1, front + q * 0.17, front + p * 0.17, Vector3.BACK, c)
		End.SHUT:
			kit.box(Transform3D(Basis(Vector3.BACK, 0.7), front), Vector3(0.27, 0.05, 0.01), Color("9db0bb"))
	kit.bar(tip, tip + out * 0.01, 0.13, 0.13, 10, Color("121a20"))


static func _drop(t: float) -> Vector3:
	var a := t * TAU
	var r := 0.125 * (1.0 + 0.55 * pow(maxf(0.0, cos(a)), 6.0))
	return Vector3(sin(a) * r * 0.92, cos(a) * r - 0.02, 0)
