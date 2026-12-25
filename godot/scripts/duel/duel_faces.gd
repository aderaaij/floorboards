class_name DuelFaces
extends RefCounted
## The two players, drawn. One has wild hair and a blue coat, the other a knitted hat and a coat the colour of wine, wherever
## they turn up: on the card between the turns, in the lobby and beside the score.

const COATS: Array[Color] = [HiderFigure.COAT, Color("b98791")]
const DARKS: Array[Color] = [HiderFigure.COAT_DARK, Color("73505d")]
const HAIRS: Array[Color] = [Color("3a4d66"), Color("8c4b5b")]
const SKIN := HiderFigure.FACE

# Everything is drawn in units of the figure, and turned into pixels here: a scaled canvas would blur the soft edges.
static var _o := Vector2.ZERO
static var _s := 1.0


## at: the middle of the seat. s: one unit; a sitting player is three and a half high. pose: "hide", "blind" (hands before the
## eyes), "lantern", "laugh", "shape" (only an outline). light 0 to 1. peek: how far a finger moves aside, 0 to 1.
static func draw(on: CanvasItem, at: Vector2, s: float, who: int, pose: String, t: float, light := 1.0, peek := 0.0, look := 0.0) -> void:
	_o = at
	_s = s
	var lit := func(c: Color, tone := 1.0) -> Color:
		return Color(Color("121b27").lerp(Color(c.r * tone, c.g * tone, c.b * tone), light), 1.0)
	if pose == "shape":
		_shape(on, t)
		return
	var breath := sin(t * 1.9 + who) * 0.025
	var coat := COATS[who]
	var dark := DARKS[who]
	var line: Color = lit.call(LINE)
	var hull: PackedVector2Array = [Vector2(-1.15, 0), Vector2(-1.24, -0.62), Vector2(-0.98, -1.25 - breath), Vector2(-0.4, -1.58 - breath), Vector2(0.4, -1.58 - breath),
		Vector2(0.98, -1.25 - breath), Vector2(1.24, -0.62), Vector2(1.15, 0)]
	_shaded(on, _round(hull), lit.call(coat), lit.call(coat, 0.72), line)
	var head := Vector2(0, -2.2 - breath * 1.6)
	if pose == "laugh":
		head += Vector2(0, absf(sin(t * 9.0)) * -0.07)
	# the knees, drawn up
	for x: float in [-1.0, 1.0]:
		_shaded(on, _round([Vector2(x * 0.98, 0.05), Vector2(x * 0.88, -0.75), Vector2(x * 0.5, -1.02), Vector2(x * 0.12, -0.75), Vector2(x * 0.06, 0.05)]), lit.call(dark, 1.05), lit.call(dark, 0.78), line)
		_shaded(on, _round([Vector2(x * 1.04, 0.14), Vector2(x * 0.96, -0.12), Vector2(x * 0.55, -0.2), Vector2(x * 0.12, -0.12), Vector2(x * 0.04, 0.14)]), lit.call(HAIRS[0], 0.8), lit.call(HAIRS[0], 0.6), line)
	# the head
	var face := PackedVector2Array()
	for i in 40:
		face.append(head + Vector2.from_angle(TAU * i / 40.0) * Vector2(0.8, 0.84))
	_shaded(on, face, lit.call(SKIN), lit.call(SKIN, 0.80), line)
	for x: float in [-0.5, 0.5]:
		_disc(on, head + Vector2(x, 0.3), 0.12, Color(lit.call(Color("e6b8b2")), 0.75)) # cold cheeks
	if who == 0:
		var hair: PackedVector2Array = [Vector2(-0.88, 0.12), Vector2(-0.98, -0.42), Vector2(-0.7, -0.62), Vector2(-0.72, -0.98), Vector2(-0.25, -0.86), Vector2(0.05, -1.16),
			Vector2(0.3, -0.88), Vector2(0.72, -0.94), Vector2(0.72, -0.58), Vector2(0.98, -0.36), Vector2(0.86, 0.12), Vector2(0.6, -0.3), Vector2(0.18, -0.36), Vector2(-0.2, -0.24), Vector2(-0.62, -0.32)]
		_shaded(on, _moved(hair, head), lit.call(HAIRS[0], 1.12), lit.call(HAIRS[0], 0.78), line)
	else:
		var hat := HAIRS[1]
		_disc(on, head + Vector2(0, -1.3), 0.21 + PEN, line)
		_disc(on, head + Vector2(0, -1.3), 0.21, lit.call(hat, 1.4))
		_shaded(on, _round(_moved([Vector2(-0.9, -0.25), Vector2(-0.8, -0.86), Vector2(-0.35, -1.2), Vector2(0.35, -1.2), Vector2(0.8, -0.86), Vector2(0.9, -0.25)], head)), lit.call(hat, 1.1), lit.call(hat, 0.78), line)
		_shaded(on, _round(_moved([Vector2(-0.98, -0.2), Vector2(-0.96, -0.48), Vector2(0.0, -0.56), Vector2(0.96, -0.48), Vector2(0.98, -0.2), Vector2(0.0, -0.26)], head)), lit.call(hat, 1.4), lit.call(hat, 1.05), line)
		for i in 7: # knitted
			var x := -0.72 + i * 0.24
			_bar(on, head + Vector2(x, -0.27), head + Vector2(x, -0.45), line, 0.03)
	# the eyes
	var ink: Color = lit.call(Color("131b24"))
	var blink := fmod(t + who * 1.7, 4.1) < 0.13
	for x: float in [-0.31, 0.31]:
		var e := head + Vector2(x + look * 0.12, 0.08)
		if pose == "laugh":
			_arc(on, e + Vector2(0, 0.08), 0.13, PI * 1.05, PI * 1.95, 8, ink, 0.075)
		elif blink:
			_bar(on, e - Vector2(0.11, 0), e + Vector2(0.11, 0), ink, 0.06)
		else:
			_disc(on, e, 0.115, ink)
			_disc(on, e + Vector2(-0.035, -0.045), 0.032, lit.call(Color.WHITE))
	if pose == "laugh":
		_poly(on, _moved([Vector2(-0.24, 0.32), Vector2(0.24, 0.32), Vector2(0.14, 0.54), Vector2(-0.14, 0.54)], head), lit.call(Color("4a2630")))
	elif pose == "lantern":
		_arc(on, head + Vector2(0.02, 0.3), 0.18, 0.35, 2.4, 8, ink, 0.05)
	# the arms
	match pose:
		"blind":
			for x: float in [-1.0, 1.0]:
				var hand := head + Vector2(x * 0.3, 0.1)
				if x > 0.0:
					hand += Vector2(0.2, 0.34) * peek
				_arm(on, [Vector2(x * 0.9, -1.2), Vector2(x * 1.3, -1.45), hand + Vector2(x * 0.3, 0.3)], lit.call(coat, 0.95), lit.call(coat, 0.7))
				for f in 4: # fingers, side by side
					var from := hand + Vector2(x * 0.22, 0.24 - f * 0.05)
					_bar(on, from, hand + Vector2(-x * 0.2, -0.2 + f * 0.135), lit.call(SKIN, 0.98 - f * 0.05), 0.15)
		"lantern":
			_arm(on, [Vector2(-0.9, -1.2), Vector2(-1.1, -0.6), Vector2(-0.28, -0.72)], lit.call(coat, 0.95), lit.call(coat, 0.7))
			_disc(on, Vector2(-0.2, -0.72), 0.215, line)
			_disc(on, Vector2(-0.2, -0.72), 0.17, lit.call(SKIN))
			var hold := Vector2(1.62, -1.95 + sin(t * 1.3) * 0.03)
			_arm(on, [Vector2(0.9, -1.2), Vector2(1.38, -1.12), hold], lit.call(coat, 1.0), lit.call(coat, 0.7))
			_disc(on, hold, 0.215, line)
			_disc(on, hold, 0.17, lit.call(SKIN))
			lantern(on, hold + Vector2(sin(t * 1.7) * 0.06, 0.12), t)
		_:
			for x: float in [-1.0, 1.0]:
				_arm(on, [Vector2(x * 0.92, -1.2), Vector2(x * 1.16, -0.62), Vector2(x * 0.16, -0.62)], lit.call(coat, 0.95), lit.call(coat, 0.7))
				_disc(on, Vector2(x * 0.14, -0.62), 0.17, lit.call(SKIN, 0.96))


const LINE := Color("1d1719") ## Of the ink.
const PEN := 0.03 ## How thick it is drawn, to each side.


## A shape through these points without a corner in it.
static func _round(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		for k in 6:
			out.append(p[i].cubic_interpolate(p[(i + 1) % n], p[(i + n - 1) % n], p[(i + 2) % n], k / 6.0))
	return out


## Light from the upper right with an edge to it, and ink round the whole.
static func _shaded(on: CanvasItem, points: PackedVector2Array, light: Color, shade: Color, line: Color) -> void:
	_poly(on, points, shade)
	for part in Geometry2D.intersect_polygons(points, _moved(points, Vector2(0.24, -0.08))):
		if part.size() > 2 and not Geometry2D.triangulate_polygon(part).is_empty():
			_poly(on, part, light)
	var ring := points.duplicate()
	ring.append(points[0])
	ring.append(points[1])
	_bars(on, ring, line, PEN * 2.0)


static func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(p + by)
	return out


static func _arm(on: CanvasItem, line: PackedVector2Array, colour: Color, edge: Color) -> void:
	edge = edge.lerp(LINE, 0.75)
	_bars(on, line, edge, 0.45)
	_disc(on, line[1], 0.225, edge)
	_bars(on, line, colour, 0.36)
	_disc(on, line[1], 0.18, colour)


## The light around a lantern, without an edge. It belongs behind whoever is there: draw it before the figures. at: the flame,
## in pixels, and r how far it reaches.
static func glow(on: CanvasItem, at: Vector2, r: float, strong := 1.0) -> void:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 0.55, 0.8, 1.0])
		var c := GameTheme.LANTERN
		g.colors = PackedColorArray([Color(c, 0.62), Color(c, 0.4), Color(c, 0.2), Color(c, 0.07), Color(c, 0.015), Color(c, 0.0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.width = 512
		_soft.height = 512
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	on.draw_texture_rect(_soft, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, strong))


## Where the flame is in the hand of somebody with the pose "lantern".
const FLAME := Vector2(1.65, -1.2)
static var _soft: GradientTexture2D


## Hangs from "at", in the units of the figure.
static func lantern(on: CanvasItem, at: Vector2, t: float) -> void:
	var flame := 1.0 + 0.06 * sin(t * 11.0) + 0.04 * sin(t * 17.3)
	var mid := at + Vector2(0, 0.62)
	_arc(on, at + Vector2(0, 0.2), 0.2, PI, TAU, 10, Color("4a5663"), 0.06)
	_poly(on, [at + Vector2(-0.3, 0.34), at + Vector2(0, 0.14), at + Vector2(0.3, 0.34)], Color("4a5663"))
	_rect(on, Rect2(at + Vector2(-0.24, 0.34), Vector2(0.48, 0.56)), Color("ffd28a"))
	_disc(on, mid + Vector2(0, 0.02), 0.13 * flame, Color("fff3d2"))
	for x: float in [-0.24, 0.0, 0.24]:
		_bar(on, at + Vector2(x, 0.34), at + Vector2(x, 0.9), Color("4a5663"), 0.05)
	_rect(on, Rect2(at + Vector2(-0.31, 0.88), Vector2(0.62, 0.13)), Color("4a5663"))


## Somebody is expected here.
static func _shape(on: CanvasItem, t: float) -> void:
	var p := PackedVector2Array()
	for c: Vector2 in [Vector2(-1.1, 0), Vector2(-1.2, -0.62), Vector2(-0.95, -1.25), Vector2(-0.5, -1.55), Vector2(-0.8, -2.0), Vector2(-0.75, -2.6), Vector2(-0.35, -2.98),
			Vector2(0.35, -2.98), Vector2(0.75, -2.6), Vector2(0.8, -2.0), Vector2(0.5, -1.55), Vector2(0.95, -1.25), Vector2(1.2, -0.62), Vector2(1.1, 0), Vector2(-1.1, 0)]:
		p.append(c)
	var glow := 0.35 + 0.18 * sin(t * 2.2)
	var run := fmod(t * 0.35, 0.36)
	for i in p.size() - 1:
		var long := p[i].distance_to(p[i + 1])
		var d := run - 0.36
		while d < long:
			var a := p[i].move_toward(p[i + 1], maxf(0.0, d))
			var b := p[i].move_toward(p[i + 1], clampf(d + 0.2, 0.0, long))
			if d + 0.2 > 0.0:
				_bar(on, a, b, Color(GameTheme.MOON, glow), 0.06)
			d += 0.36


## Only the head, for beside a name. at: its middle, r: its radius.
static func head(on: CanvasItem, at: Vector2, r: float, who: int) -> void:
	_o = at
	_s = r
	_disc(on, Vector2.ZERO, 0.91, LINE)
	_disc(on, Vector2.ZERO, 0.84, SKIN)
	if who == 0:
		_poly(on, [Vector2(-0.88, 0.12), Vector2(-0.98, -0.42), Vector2(-0.7, -0.62), Vector2(-0.72, -0.98), Vector2(-0.25, -0.86), Vector2(0.05, -1.16), Vector2(0.3, -0.88),
			Vector2(0.72, -0.94), Vector2(0.72, -0.58), Vector2(0.98, -0.36), Vector2(0.86, 0.12), Vector2(0.6, -0.3), Vector2(0.18, -0.36), Vector2(-0.2, -0.24), Vector2(-0.62, -0.32)], HAIRS[0])
	else:
		_poly(on, [Vector2(-0.92, -0.18), Vector2(-0.78, -0.86), Vector2(-0.35, -1.18), Vector2(0.35, -1.18), Vector2(0.78, -0.86), Vector2(0.92, -0.18)], HAIRS[1])
		_bar(on, Vector2(-0.9, -0.3), Vector2(0.9, -0.3), HAIRS[1].lightened(0.25), 0.28)
		_disc(on, Vector2(0, -1.28), 0.2, HAIRS[1].lightened(0.3))
	for x: float in [-0.31, 0.31]:
		_disc(on, Vector2(x, 0.1), 0.12, Color("131b24"))


static func lamp(on: CanvasItem, at: Vector2, s: float, t: float) -> void:
	_o = at
	_s = s
	lantern(on, Vector2.ZERO, t)


static func _px(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(_o + p * _s)
	return out


static func _poly(on: CanvasItem, points: PackedVector2Array, colour: Color) -> void:
	var p := _px(points)
	on.draw_colored_polygon(p, colour)
	p.append(p[0])
	on.draw_polyline(p, colour, 1.0, true)


static func _disc(on: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	on.draw_circle(_o + at * _s, r * _s, colour, true, -1, true)


static func _bar(on: CanvasItem, a: Vector2, b: Vector2, colour: Color, wide: float) -> void:
	on.draw_line(_o + a * _s, _o + b * _s, colour, wide * _s, true)


static func _bars(on: CanvasItem, points: PackedVector2Array, colour: Color, wide: float) -> void:
	on.draw_polyline(_px(points), colour, wide * _s, true)


static func _arc(on: CanvasItem, mid: Vector2, r: float, from: float, to: float, parts: int, colour: Color, wide: float) -> void:
	on.draw_arc(_o + mid * _s, r * _s, from, to, parts * 2, colour, wide * _s, true)


static func _rect(on: CanvasItem, r: Rect2, colour: Color) -> void:
	on.draw_rect(Rect2(_o + r.position * _s, r.size * _s), colour)
