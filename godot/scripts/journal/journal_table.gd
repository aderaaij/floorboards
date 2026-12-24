class_name JournalTable
extends Control
## Where the notebook lies: on a board across the hider's knees, with a stub of candle in the lid of a tin, and in another tin
## the buttons that were earned so far. The hider's own hand holds the page.

const WAX := Color("d8d3c2")
const FLAME := Color("fff1cf")
const TIN := Color("6d7f8b")
const COVER := Color("2a3b47")

var book := Rect2() ## Where the two pages are.
var buttons: Array[int] = [] ## Kinds of CoatButton.
var hand: Control ## Over the pages. JournalScreen puts it there.

var _flame := Control.new()
var _time := 0.0
var _glow: GradientTexture2D
var _dark: GradientTexture2D


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_glow = _round([Color(1.0, 0.93, 0.76, 0.3), Color(0.95, 0.87, 0.72, 0.1), Color(0.9, 0.85, 0.75, 0.0)], [0.0, 0.35, 1.0])
	_dark = _round([Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.42), Color(0.02, 0.03, 0.05, 0.94)], [0.0, 0.55, 1.0])
	_flame.mouse_filter = MOUSE_FILTER_IGNORE
	_flame.draw.connect(_draw_flame)
	add_child(_flame)
	hand = Control.new()
	hand.mouse_filter = MOUSE_FILTER_IGNORE
	hand.draw.connect(_draw_hand)


static func _round(colours: PackedColorArray, at: PackedFloat32Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = colours
	g.offsets = at
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


func lay(book_: Rect2) -> void:
	if book_ != book:
		book = book_
		for c: Control in [self, _flame, hand]:
			c.queue_redraw()


func _process(dt: float) -> void:
	if is_visible_in_tree() and not Settings.get_value("calm"):
		_time += dt
		_flame.queue_redraw()


func _candle() -> Vector2:
	return Vector2(minf(size.x - 62.0, book.end.x + 96.0), book.position.y + 96.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0f16"))
	var tall := 118.0
	for i in ceili(size.y / tall):
		PlankBoard.plank(self, Rect2(-20, i * tall + 1.5, size.x + 80, tall - 3.0), i + 5)
	var lit := _candle().lerp(size / 2, 0.55)
	var reach := Vector2(lit.x, maxf(lit.y, size.y - lit.y)) * 1.9 # past the far corners, so that no edge shows
	draw_texture_rect(_dark, Rect2(lit - reach / 2, reach).merge(Rect2(Vector2.ZERO, size)).grow(40), false)
	# the notebook's cover, and its back between the pages
	var c := book.grow_individual(9, 8, 9, 10)
	draw_rect(Rect2(c.position + Vector2(9, 13), c.size), Color(0.01, 0.015, 0.03, 0.55))
	draw_rect(c, COVER)
	draw_rect(Rect2(c.position, Vector2(c.size.x, 2)), COVER.lightened(0.22))
	draw_rect(Rect2(book.get_center().x - 7, c.position.y, 14, c.size.y), COVER.darkened(0.35))
	_tin(Vector2(maxf(62.0, book.position.x - 96.0), book.end.y - 92.0))
	var at := _candle()
	_dish(at + Vector2(0, 40), 42.0)
	var wax: Array[Vector2] = [at + Vector2(-17, 0), at + Vector2(-9, -5), at + Vector2(5, -4), at + Vector2(16, 2), at + Vector2(18, 36), at + Vector2(9, 42), at + Vector2(-10, 42), at + Vector2(-19, 37)]
	draw_colored_polygon(wax, WAX)
	draw_colored_polygon([wax[2], wax[3], wax[4], wax[5], at + Vector2(6, 20)], WAX.darkened(0.2))
	draw_colored_polygon([at + Vector2(-16, 1), at + Vector2(-9, -4), at + Vector2(5, -3), at + Vector2(15, 2), at + Vector2(4, 7), at + Vector2(-8, 6)], Color("f3e9cf"))
	draw_colored_polygon([at + Vector2(-17, 6), at + Vector2(-12, 7), at + Vector2(-13, 25), at + Vector2(-17, 28)], WAX.lightened(0.3)) # a run of wax
	draw_line(at + Vector2(0, 2), at + Vector2(1, -8), Color("26221f"), 2.4, true)


## The lid of a tin, seen a little from the side.
func _dish(at: Vector2, r: float) -> void:
	draw_set_transform(at + Vector2(6, 10), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, r * 1.06, Color(0.01, 0.015, 0.03, 0.5), true, -1, true)
	draw_set_transform(at + Vector2(0, 5), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, r, TIN.darkened(0.45), true, -1, true)
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, r, TIN, true, -1, true)
	draw_circle(Vector2.ZERO, r * 0.87, TIN.darkened(0.42), true, -1, true)
	draw_arc(Vector2.ZERO, r * 0.94, -PI * 0.6, PI * 0.1, 24, TIN.lightened(0.4), 2.4, true)
	draw_set_transform(Vector2.ZERO)


func _tin(at: Vector2) -> void:
	_dish(at, 54.0)
	for i in buttons.size(): # they pile up in the middle
		var a := i * 2.4
		var out := 38.0 * sqrt(fposmod(i * 0.381 + 0.05, 1.0)) * (1.0 - 0.25 * floorf(i / 14.0))
		CoatButton.draw_on(self, at + Vector2(cos(a) * out, sin(a) * out * 0.5 - 4.0 * floorf(i / 14.0)), 9.5, buttons[i], true)


func _draw_flame() -> void:
	var at := _candle() + Vector2(1, -7)
	var blow := sin(_time * 7.3) * 0.5 + sin(_time * 12.9 + 1.0) * 0.3 + sin(_time * 2.1) * 0.6
	var wide := size.x * (0.62 + 0.012 * blow)
	_flame.draw_texture_rect(_glow, Rect2(at - Vector2(wide, wide) / 2, Vector2(wide, wide)), false)
	var tip := at + Vector2(blow * 2.6, -27.0 - blow * 1.8)
	for f: Array in [[7.0, 1.0, Color(FLAME, 0.4)], [4.8, 0.8, FLAME], [2.4, 0.4, Color("ffffff")]]:
		var top := at.lerp(tip, f[1])
		_flame.draw_colored_polygon([top, at + Vector2(f[0], -7), at + Vector2(f[0] * 0.55, 0), at + Vector2(-f[0] * 0.55, 0), at + Vector2(-f[0], -7)], f[2])


## The light on the pages, and over them a sleeve from the corner with a cold hand that keeps the page flat.
func _draw_hand() -> void:
	var wash := size.x * 0.95
	hand.draw_texture_rect(_glow, Rect2(_candle() - Vector2(wash, wash) / 2, Vector2(wash, wash)), false, Color(1, 1, 1, 0.55))
	var at := Vector2(book.end.x - 6.0, book.end.y + 2.0)
	var p := func(list: Array[Vector2]) -> PackedVector2Array:
		var out := PackedVector2Array()
		for v in list:
			out.append(at + v)
		return out
	var skin := HiderFigure.FACE.darkened(0.12)
	hand.draw_colored_polygon(p.call([Vector2(6, 14), Vector2(60, -14), Vector2(420, 330), Vector2(300, 420)] as Array[Vector2]), Color(0.01, 0.015, 0.03, 0.4))
	# the arm: a light side and a dark side
	hand.draw_colored_polygon(p.call([Vector2(50, 40), Vector2(84, 14), Vector2(440, 330), Vector2(380, 380)] as Array[Vector2]), HiderFigure.COAT.darkened(0.25))
	hand.draw_colored_polygon(p.call([Vector2(26, 62), Vector2(50, 40), Vector2(380, 380), Vector2(300, 430)] as Array[Vector2]), HiderFigure.COAT_DARK)
	hand.draw_colored_polygon(p.call([Vector2(20, 60), Vector2(80, 6), Vector2(94, 20), Vector2(34, 76)] as Array[Vector2]), HiderFigure.COAT)
	var fingers: Array[Array] = [[Vector2(44, -8), Vector2(24, -52)], [Vector2(30, -8), Vector2(2, -54)], [Vector2(14, -4), Vector2(-18, -42)], [Vector2(4, 10), Vector2(-28, -20)]]
	for lift: float in [6.0, 0.0]: # their shadow on the page, and they
		for f in fingers:
			var a: Vector2 = f[0] + Vector2(lift * 0.6, lift)
			var b: Vector2 = f[1] + Vector2(lift * 0.6, lift)
			var side := (b - a).normalized().orthogonal() * 8.2
			var tip := (b - a).normalized() * 6.5
			var whole: Array[Vector2] = [a + side, b + side * 0.85, b + side * 0.45 + tip, b - side * 0.45 + tip, b - side * 0.85, a - side]
			hand.draw_colored_polygon(p.call(whole), Color(0.05, 0.08, 0.1, 0.25) if lift > 0.0 else skin.lightened(0.3))
			if lift == 0.0:
				hand.draw_colored_polygon(p.call([a, b + tip, b - side * 0.45 + tip, b - side * 0.85, a - side] as Array[Vector2]), skin.lightened(0.05))
	# the back of the hand lies over where the fingers begin
	hand.draw_colored_polygon(p.call([Vector2(26, 54), Vector2(74, 10), Vector2(46, -22), Vector2(14, -20), Vector2(-8, 8), Vector2(0, 34)] as Array[Vector2]), skin)
	hand.draw_colored_polygon(p.call([Vector2(26, 54), Vector2(0, 34), Vector2(-8, 8), Vector2(18, 16)] as Array[Vector2]), skin.darkened(0.16))
	hand.draw_colored_polygon(p.call([Vector2(68, 6), Vector2(56, -14), Vector2(48, -42), Vector2(58, -48), Vector2(70, -30), Vector2(82, 4)] as Array[Vector2]), skin.lightened(0.12)) # the thumb
