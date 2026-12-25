class_name MeshKit
extends RefCounted
## Collects flat-shaded triangles with a colour each, and turns them into one mesh.

static var drawn := true ## Everything is drawn like a film, with ink and flat colours: rounder, and no facets. false: as it was up to 0.7.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var _round := false ## Something in here is meant to be round.


## A repeatable random number from 0 to 1.
static func rnd(a: int, b: int = 0, c: int = 0) -> float:
	var n := (a + 71) * 374761393 ^ (b + 13) * 668265263 ^ (c + 5) * 1274126177
	n = ((n ^ ((n & 0xffffffff) >> 13)) * 1274126177) & 0xffffffff
	return float((n ^ (n >> 16)) & 0xffffff) / 16777216.0


static func at(tile: Vector3i) -> Vector3:
	return Vector3(tile.x + 0.5, 6.5 - tile.y, -tile.z - 0.5)


## The corners may come in any order: "out" says which side is the outside.
func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(out) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	verts.append_array([a, b, c])
	normals.append_array([n, n, n])
	colors.append_array([color, color, color])
	uvs.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color) -> void:
	tri(a, b, c, out, color)
	tri(a, c, d, out, color)


## A box, optionally with its corners knocked about, for stones and planks.
func box(t: Transform3D, size: Vector3, color: Color, rough: float = 0.0, seed_: int = 0) -> void:
	var p: Array[Vector3] = []
	for i in 8:
		var v := Vector3(-0.5 if i & 1 == 0 else 0.5, -0.5 if i & 2 == 0 else 0.5, -0.5 if i & 4 == 0 else 0.5) * size
		if rough > 0.0:
			v += Vector3(rnd(seed_, i, 1) - 0.5, rnd(seed_, i, 2) - 0.5, rnd(seed_, i, 3) - 0.5) * rough
		p.append(t * v)
	var mid := t.origin
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var a := p[f[0]]
		var c := p[f[2]]
		quad(a, p[f[1]], c, p[f[3]], (a + c) * 0.5 - mid, color)


## A round bar from a to b. The ends are closed.
func bar(a: Vector3, b: Vector3, r0: float, r1: float, sides: int, color: Color) -> void:
	if drawn and sides > 4:
		sides *= 2
		_round = true
	var dir := (b - a).normalized()
	var u := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := dir.cross(u)
	for i in sides:
		var p := TAU * i / sides
		var q := TAU * (i + 1) / sides
		var e0 := u * cos(p) + v * sin(p)
		var e1 := u * cos(q) + v * sin(q)
		quad(a + e0 * r0, a + e1 * r0, b + e1 * r1, b + e0 * r1, e0 + e1, color)
		tri(a, a + e0 * r0, a + e1 * r0, -dir, color)
		tri(b, b + e0 * r1, b + e1 * r1, dir, color)


## A shape turned around the y axis. The profile is a list of (radius, height).
func lathe(t: Transform3D, profile: PackedVector2Array, sides: int, color: Color, squash: float = 1.0, vary: float = 0.0) -> void:
	if drawn:
		sides *= 2
		vary = 0.0
		_round = true
	for k in profile.size() - 1:
		var lo := profile[k]
		var hi := profile[k + 1]
		for i in sides:
			var p := TAU * i / sides
			var q := TAU * (i + 1) / sides
			var e0 := Vector3(cos(p), 0, sin(p) * squash)
			var e1 := Vector3(cos(q), 0, sin(q) * squash)
			var side := e0 + e1
			var slope := Vector3(0, (lo.x - hi.x) * 2.0, 0) + side * absf(hi.y - lo.y)
			if hi.y < lo.y:
				slope.y = -slope.y
			var c := color * (1.0 - vary * rnd(i, k, 7))
			quad(t * (e0 * lo.x + Vector3(0, lo.y, 0)), t * (e1 * lo.x + Vector3(0, lo.y, 0)),
				t * (e1 * hi.x + Vector3(0, hi.y, 0)), t * (e0 * hi.x + Vector3(0, hi.y, 0)), t.basis * slope, c)


## A faceted ball, lumpy when rough is above 0.
func ball(t: Transform3D, radius: Vector3, rings: int, sides: int, color: Color, rough: float = 0.0, seed_: int = 0) -> void:
	var speckle := rough
	if drawn:
		speckle = 0.0
		_round = true
		if sides < 20:
			sides *= 2
			rings *= 2
			rough *= 0.5
	var p: Array[Vector3] = []
	for k in rings + 1:
		var a := PI * k / rings
		for i in sides:
			var b := TAU * (i + (0.5 if k % 2 else 0.0)) / sides
			var r := 1.0 + rough * (rnd(seed_, i, k) - 0.5) if k > 0 and k < rings else 1.0
			p.append(t * (Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * radius * r))
	var mid := t.origin
	for k in rings:
		for i in sides:
			var a := p[k * sides + i]
			var b := p[k * sides + (i + 1) % sides]
			var c := p[(k + 1) * sides + (i + 1) % sides]
			var d := p[(k + 1) * sides + i]
			var tone := color * (1.0 - speckle * 0.35 * rnd(seed_ + 9, i, k))
			if k > 0:
				tri(a, b, c, (a + b + c) / 3.0 - mid, tone)
			if k < rings - 1:
				tri(a, c, d, (a + c + d) / 3.0 - mid, tone)


func is_empty() -> bool:
	return verts.is_empty()


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if verts.is_empty():
		return m
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = soften(verts, normals) if _round else normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Corners that meet at less than 50 degrees share their normal, so that light goes round them without a step.
static func soften(v: PackedVector3Array, n: PackedVector3Array) -> PackedVector3Array:
	var at: Dictionary[Vector3i, PackedInt32Array] = {}
	for i in v.size():
		var key := Vector3i((v[i] * 5000.0).round())
		var all: PackedInt32Array = at.get(key, PackedInt32Array())
		all.append(i)
		at[key] = all
	var out := PackedVector3Array()
	out.resize(n.size())
	for key in at:
		var all := at[key]
		for i in all:
			var sum := Vector3.ZERO
			for j in all:
				if n[i].dot(n[j]) > 0.64:
					sum += n[j]
			out[i] = sum.normalized() if sum.length_squared() > 0.000001 else n[i]
	return out
