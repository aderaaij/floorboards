class_name OutsideChalk
extends RefCounted
## Draws on the outside of a place in the book's grid: x runs from 0 at the left edge of column 0, y from 0 at the top of
## row 0. The surface says where that is in the picture, so a line follows the staves and the hay.

const WHITE := Color(0.93, 0.95, 0.96)
const RED := Color("e8566a")
const OCHRE := Color("e3b26a")
const PALE := Color("a8dcf2")
const STRAW := Color("efdc9c")
const GREEN := Color("b4e6b8")

var kit := MeshKit.new()
var surface: Callable ## (at: Vector2, lift: float) -> Vector3
var lift := 0.05
var fade := 1.0 ## Of everything drawn from here on.


func _init(surface_: Callable, lift_ := 0.05) -> void:
	surface = surface_
	lift = lift_


static func material(shader: Shader, order := 1) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = order
	return m


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, colour: Color) -> void:
	kit.quad(surface.call(a, lift), surface.call(b, lift), surface.call(c, lift), surface.call(d, lift), Vector3.BACK, Color(colour, colour.a * fade))


func tri(a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	kit.tri(surface.call(a, lift), surface.call(b, lift), surface.call(c, lift), Vector3.BACK, Color(colour, colour.a * fade))


func line(a: Vector2, b: Vector2, wide: float, colour: Color) -> void:
	var way := b - a
	var parts := maxi(1, ceili(way.length() / 0.25))
	var w := way.orthogonal().normalized() * wide * 0.5
	for i in parts:
		var p := a + way * (float(i) / parts)
		var q := a + way * (float(i + 1) / parts)
		quad(p - w, q - w, q + w, p + w, colour)


func dashes(a: Vector2, b: Vector2, wide: float, colour: Color, long := 0.22, gap := 0.16) -> void:
	var all := a.distance_to(b)
	var way := (b - a).normalized()
	var d := gap * 0.5
	while d < all:
		line(a + way * d, a + way * minf(d + long, all), wide, colour)
		d += long + gap


func path(points: PackedVector2Array, wide: float, colour: Color) -> void:
	for i in range(1, points.size()):
		line(points[i - 1], points[i], wide, colour)


func box(low: Vector2, high: Vector2, colour: Color) -> void:
	var nx := maxi(1, ceili((high.x - low.x) / 0.34))
	var ny := maxi(1, ceili((high.y - low.y) / 0.34))
	for i in nx:
		for j in ny:
			var a := low + Vector2((high.x - low.x) * i / nx, (high.y - low.y) * j / ny)
			var b := low + Vector2((high.x - low.x) * (i + 1) / nx, (high.y - low.y) * (j + 1) / ny)
			quad(a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), colour)


func frame(low: Vector2, high: Vector2, wide: float, colour: Color) -> void:
	var w := wide * 0.5
	line(Vector2(low.x - w, low.y), Vector2(high.x + w, low.y), wide, colour)
	line(Vector2(low.x - w, high.y), Vector2(high.x + w, high.y), wide, colour)
	line(Vector2(low.x, low.y), Vector2(low.x, high.y), wide, colour)
	line(Vector2(high.x, low.y), Vector2(high.x, high.y), wide, colour)


func ring(mid: Vector2, r: float, wide: float, colour: Color) -> void:
	for i in 22:
		var p := Vector2.from_angle(TAU * i / 22.0)
		var q := Vector2.from_angle(TAU * (i + 1) / 22.0)
		quad(mid + p * (r - wide * 0.5), mid + q * (r - wide * 0.5), mid + q * (r + wide * 0.5), mid + p * (r + wide * 0.5), colour)


func disc(mid: Vector2, r: float, colour: Color) -> void:
	for i in 14:
		var p := Vector2.from_angle(TAU * i / 14.0) * r
		var q := Vector2.from_angle(TAU * (i + 1) / 14.0) * r
		tri(mid, mid + p, mid + q, colour)


func arrow(tip: Vector2, way: Vector2, size: float, colour: Color) -> void:
	var side := way.orthogonal() * size * 0.62
	tri(tip, tip - way * size + side, tip - way * size - side, colour)


## The sign for one thing that was learned. Every sign has its own shape, not only its own colour.
func sign_(mid: Vector2, what: String, size := 1.0) -> void:
	match what:
		"wine": # a drop
			var last := PackedVector2Array()
			for i in 19:
				var a := TAU * i / 18.0
				var r := 0.2 * (1.0 + 0.95 * pow(maxf(0.0, cos(a)), 7.0))
				last.append(mid + Vector2(sin(a), -cos(a)) * r * size + Vector2(0, 0.08) * size)
			for i in 18:
				tri(mid + Vector2(0, 0.08) * size, last[i], last[i + 1], RED)
		"wood": # two planks and their nails
			for k: float in [-0.13, 0.13]:
				var m := mid + Vector2(0, k) * size
				frame(m - Vector2(0.27, 0.095) * size, m + Vector2(0.27, 0.095) * size, 0.05 * size, OCHRE)
				for x: float in [-0.17, 0.17]:
					disc(m + Vector2(x, 0) * size, 0.03 * size, OCHRE)
		"hollow", "dry": # a hole: nothing in it
			ring(mid, 0.23 * size, 0.075 * size, PALE)
		"hose": # it winds
			var p := PackedVector2Array()
			for i in 13:
				p.append(mid + Vector2((i / 12.0 - 0.5) * 0.62, sin(i / 12.0 * TAU * 1.5) * 0.11) * size)
			path(p, 0.075 * size, STRAW)
		"clear": # the rod went by
			line(mid - Vector2(0, 0.16) * size, mid + Vector2(0, 0.16) * size, 0.055 * size, WHITE)
		"floor": # all the way down
			line(mid - Vector2(0.3, 0) * size, mid + Vector2(0.3, 0) * size, 0.08 * size, WHITE)
			line(mid - Vector2(0, 0.3) * size, mid, 0.055 * size, WHITE)
		"soft": # some of it is a hole
			for i in 6:
				var a := TAU * i / 6.0
				var p := PackedVector2Array()
				for k in 4:
					p.append(mid + Vector2.from_angle(a + k * 0.2) * 0.22 * size)
				path(p, 0.07 * size, PALE)
		"sheaf": # good hay, bound up
			for k in 5:
				var a := (k - 2) * 0.2
				line(mid + Vector2(sin(a) * 0.12, 0.27) * size, mid + Vector2(sin(a) * 0.55, -0.27) * size, 0.055 * size, STRAW)
			line(mid + Vector2(-0.16, 0.06) * size, mid + Vector2(0.16, 0.06) * size, 0.07 * size, OCHRE)
		"loose": # stalks every way
			for i in 3:
				var w := Vector2.from_angle(0.5 + i * PI / 3.0) * 0.24 * size
				line(mid - w, mid + w, 0.055 * size, STRAW)
		"scent": # a whiff
			for k: float in [-0.14, 0.0, 0.14]:
				var p := PackedVector2Array()
				for i in 9:
					p.append(mid + Vector2(k + sin(i / 8.0 * TAU) * 0.05, 0.22 - i / 8.0 * 0.44) * size)
				path(p, 0.05 * size, GREEN)
		"no_scent": # no scent
			line(mid - Vector2(0.18, 0) * size, mid + Vector2(0.18, 0) * size, 0.06 * size, WHITE)
		"you": # somebody
			ring(mid, 0.27 * size, 0.07 * size, WHITE)
			for x: float in [-0.09, 0.09]:
				disc(mid + Vector2(x, -0.03) * size, 0.045 * size, WHITE)
		"hay": # nothing but what belongs there
			disc(mid, 0.065 * size, WHITE)
		_:
			disc(mid, 0.1 * size, WHITE)
