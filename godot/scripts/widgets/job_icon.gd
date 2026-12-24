class_name JobIcon
extends RefCounted
## The jobs, drawn. The same objects as in the world, seen from the front.

const WOOD := Color("a39a88")
const WOOD_DARK := Color("5d574f")
const STONE_LIGHT := Color("93a5b0")
const STONE_DARK := Color("3c4853")
const PIPE := Color("a9c0c5")
const PIPE_DARK := Color("50646c")


## Draws in a square of 36 with its corner at "at".
static func draw(on: CanvasItem, job: int, at: Vector2, faded: float, spoil: int) -> void:
	on.draw_set_transform(at + Vector2(18, 18))
	var f := func(c: Color) -> Color: return Color(c, c.a * faded)
	match job:
		Place.Job.DIG:
			on.draw_set_transform(at + Vector2(18, 18), 0.62)
			on.draw_line(Vector2(0, -14), Vector2(0, 3), f.call(WOOD), 3.0, true)
			on.draw_line(Vector2(-4, -15), Vector2(4, -15), f.call(WOOD), 3.0, true)
			on.draw_colored_polygon([Vector2(-6, 2), Vector2(6, 2), Vector2(6, 10), Vector2(3.6, 15), Vector2(0, 18), Vector2(-3.6, 15), Vector2(-6, 10)], f.call(STONE_LIGHT))
			on.draw_line(Vector2(0, 4), Vector2(0, 12), f.call(STONE_DARK), 1.2, true)
		Place.Job.BOARDS:
			for i in 4:
				on.draw_rect(Rect2(-14.4 + i * 7.4, -15 + (i % 2), 6.6, 29 - (i * 7) % 3), f.call(WOOD * (0.84 + 0.16 * MeshKit.rnd(i, 4))))
			for y: float in [-9.0, 5.0]:
				on.draw_rect(Rect2(-15, y, 30, 3.4), f.call(WOOD_DARK))
				for i in 4:
					on.draw_circle(Vector2(-11 + i * 7.4, y + 1.7), 0.8, f.call(STONE_LIGHT), true, -1, true)
		Place.Job.CLAY:
			var b := StyleBoxFlat.new()
			b.bg_color = f.call(Works.CLAY)
			b.set_corner_radius_all(7)
			on.draw_style_box(b, Rect2(-15, -15, 30, 30))
			for i in 5:
				var c := Vector2(-7.5 + (i % 2) * 13, -9 + (i / 2) * 9)
				on.draw_arc(c, 3.0, 0.25, 2.5, 8, f.call(Works.CLAY_LIGHT), 1.6, true)
				on.draw_arc(c, 3.0, 3.5, 5.7, 8, f.call(Color("543f3f")), 1.6, true)
		Place.Job.PIPE:
			var line: PackedVector2Array = [Vector2(-15, -6), Vector2(3, -6), Vector2(3, 14)]
			on.draw_polyline(line, f.call(PIPE_DARK), 13.0, true)
			on.draw_polyline(line, f.call(PIPE), 9.5, true)
			on.draw_polyline(line, f.call(Color("1b2830")), 3.4, true)
			on.draw_rect(Rect2(-15, -14, 4.5, 16), f.call(PIPE_DARK))
			on.draw_rect(Rect2(-5, 10, 16, 4.5), f.call(PIPE_DARK))
		Place.Job.REMOVE:
			on.draw_set_transform(at + Vector2(18, 18), -0.75)
			var bar: PackedVector2Array = [Vector2(2.5, 17), Vector2(0, 14), Vector2(0, -8), Vector2(1, -12), Vector2(3.4, -14.2), Vector2(7, -14)]
			on.draw_polyline(bar, f.call(STONE_LIGHT), 3.6, true)
		Place.Job.MOVE:
			on.draw_colored_polygon([Vector2(-11, 16), Vector2(-11, 5), Vector2(-7, -1), Vector2(0, -3), Vector2(5, 0), Vector2(6, 16)], f.call(HiderFigure.COAT))
			on.draw_polyline([Vector2(-2, 13), Vector2(8, 5), Vector2(11, 15)], f.call(HiderFigure.COAT_DARK), 5.0, true)
			on.draw_line(Vector2(-5, 3), Vector2(7, 6), f.call(HiderFigure.COAT), 4.0, true)
			on.draw_circle(Vector2(-1, -8), 8.2, f.call(HiderFigure.HAIR.lightened(0.12)), true, -1, true)
			on.draw_circle(Vector2(0.5, -6.6), 6.6, f.call(HiderFigure.FACE), true, -1, true)
			on.draw_circle(Vector2(0, -7), 1.1, f.call(HiderFigure.HAIR), true, -1, true)
			on.draw_circle(Vector2(4.4, -7), 1.1, f.call(HiderFigure.HAIR), true, -1, true)
		Place.Job.SCATTER:
			var n := clampi(spoil, 4, 14)
			var h := 6.0 + n * 0.85
			var pts: PackedVector2Array = []
			for i in 21:
				var x := -16.0 + i * 1.6
				pts.append(Vector2(x, 14 - h * pow(maxf(0.0, cos(x / 16.0 * PI / 2)), 1.35)))
			pts.append(Vector2(16, 14.5))
			pts.append(Vector2(-16, 14.5))
			on.draw_colored_polygon(pts, f.call(Color("6a616c")))
			for i in 9:
				var x := -11.0 + i * 2.7
				on.draw_circle(Vector2(x, 13 - (h - 3) * MeshKit.rnd(i, 3) * cos(x / 16.0 * PI / 2)), 0.9 + MeshKit.rnd(i, 5), f.call(Color("46404b") if i % 3 else Color("8b8690")), true, -1, true)
		Place.Job.WALL:
			for i in 3:
				on.draw_rect(Rect2(-15 + (i % 2), -15 + i * 10, 29, 9.2), f.call(Color("8a6a4c") * (0.84 + 0.16 * MeshKit.rnd(i, 9))))
			for i in 2: # pitch, squeezed out between the planks
				on.draw_line(Vector2(-14, -5.4 + i * 10), Vector2(14, -5.4 + i * 10), f.call(Color("1c1a1d")), 2.4, true)
				on.draw_circle(Vector2(-6 + i * 11, -3.8 + i * 10), 2.0, f.call(Color("1c1a1d")), true, -1, true)
			for x: float in [-11.0, 11.0]:
				for i in 3:
					on.draw_circle(Vector2(x, -10.5 + i * 10), 0.9, f.call(STONE_LIGHT), true, -1, true)
		Place.Job.BAIL:
			on.draw_arc(Vector2(0, -5), 11.0, PI, TAU, 16, f.call(STONE_LIGHT), 1.8, true)
			on.draw_colored_polygon([Vector2(-12, -5), Vector2(12, -5), Vector2(8.5, 15), Vector2(-8.5, 15)], f.call(Color("8a6a4c")))
			on.draw_colored_polygon([Vector2(-10.6, -4), Vector2(10.6, -4), Vector2(9.9, 0), Vector2(-9.9, 0)], f.call(Wine.ICON))
			for y: float in [2.0, 9.0]:
				on.draw_line(Vector2(-11 + y * 0.16, y), Vector2(11 - y * 0.16, y), f.call(STONE_DARK), 2.2, true)
		Place.Job.HOSE:
			var bend: PackedVector2Array = []
			for i in 25:
				var t := i / 24.0
				bend.append(Vector2(lerpf(-12, 12, t), sin(t * TAU) * 9.0))
			bend.insert(0, Vector2(-12, -13))
			bend.append(Vector2(12, 13))
			on.draw_polyline(bend, f.call(Color("2f2a22")), 7.0, true)
			on.draw_polyline(bend, f.call(Color("b59b6a")), 4.4, true)
			on.draw_rect(Rect2(-15.5, -15.5, 7, 4.5), f.call(Color("d8bd7c")))
			on.draw_rect(Rect2(8.5, 11, 7, 4.5), f.call(Color("d8bd7c")))
		Place.Job.PULL: # a hole, and the wisp that came out of it
			_hay(on, Rect2(-16, -15, 32, 30), f, HAY_DARK, 0.16, 26, 3)
			on.draw_circle(Vector2(-5, 1), 8.6, f.call(Color("15171d")), true, -1, true)
			_wisp(on, Vector2(8, -2), f, 7)
			on.draw_line(Vector2(-3, 1), Vector2(3, 0), f.call(Color("f0f6f8")), 2.0, true)
			on.draw_colored_polygon([Vector2(6, -0.5), Vector2(1.5, -3.8), Vector2(1.5, 3.4)], f.call(Color("f0f6f8")))
		Place.Job.STUFF: # the same wisp, on its way back
			_hay(on, Rect2(-16, -15, 32, 30), f, HAY_DARK, 0.16, 26, 3)
			on.draw_circle(Vector2(5, 1), 9.6, f.call(Color("15171d")), true, -1, true)
			_wisp(on, Vector2(4, 1), f, 11)
			on.draw_line(Vector2(-15, 1), Vector2(-9, 1), f.call(Color("f0f6f8")), 2.0, true)
			on.draw_colored_polygon([Vector2(-4.5, 1), Vector2(-9, -2.7), Vector2(-9, 4.7)], f.call(Color("f0f6f8")))
		Place.Job.BOARD: # one board, and the hay it holds up
			_hay(on, Rect2(-15, -15, 30, 14), f, HAY, 0.5, 22, 5)
			on.draw_rect(Rect2(-16, 0, 32, 6.5), f.call(WOOD))
			on.draw_line(Vector2(-15, 4.4), Vector2(14, 4.4), f.call(WOOD_DARK), 1.2, true)
			for x: float in [-13.0, 8.0]:
				on.draw_rect(Rect2(x, 6.5, 5, 9), f.call(WOOD_DARK))
			for x: float in [-10.5, 10.5]:
				on.draw_circle(Vector2(x, 2.4), 0.9, f.call(STONE_LIGHT), true, -1, true)
		Place.Job.COMB: # a rake, and the straw behind it lying straight
			for i in 6:
				on.draw_line(Vector2(-15, -2 + i * 3.2), Vector2(2, 1 + i * 2.7), f.call(HAY_DARK.lerp(HAY, MeshKit.rnd(i, 8))), 1.7, true)
			for i in 7:
				var c := Vector2(11 + (i % 3) * 2.0, -2 + i * 2.6)
				var a := MeshKit.rnd(i, 12) * TAU
				on.draw_line(c - Vector2(cos(a), sin(a)) * 4.2, c + Vector2(cos(a), sin(a)) * 4.2, f.call(HAY), 1.7, true)
			on.draw_line(Vector2(5, 7), Vector2(-9, -16), f.call(WOOD), 2.8, true)
			on.draw_line(Vector2(1.5, 13.5), Vector2(9, -0.5), f.call(WOOD_DARK), 3.0, true)
			for i in 5:
				var at_ := Vector2(1.5, 13.5).lerp(Vector2(9, -0.5), i / 4.0)
				on.draw_line(at_, at_ + Vector2(-4.2, -2.2), f.call(STONE_LIGHT), 1.6, true)
		Place.Job.STONE:
			on.draw_colored_polygon([Vector2(-15, 9), Vector2(-13, -4), Vector2(-5, -13), Vector2(7, -12), Vector2(15, -2), Vector2(14, 10), Vector2(4, 15), Vector2(-9, 15)], f.call(STONE_DARK))
			on.draw_colored_polygon([Vector2(-13, -4), Vector2(-5, -13), Vector2(7, -12), Vector2(3, -1), Vector2(-6, 2)], f.call(STONE_LIGHT))
			on.draw_colored_polygon([Vector2(7, -12), Vector2(15, -2), Vector2(14, 10), Vector2(3, -1)], f.call(STONE_LIGHT.lerp(STONE_DARK, 0.5)))
		Place.Job.STRAW: # A bale, tied up twice.
			_hay(on, Rect2(-16, -11, 32, 24), f, HAY, 0.3, 30, 9)
			for x: float in [-7.0, 7.0]:
				on.draw_line(Vector2(x, -12), Vector2(x, 14), f.call(HAY_DARK * 0.6), 2.2, true)
		Place.Job.BRACE: # Planks, and the two that hold them.
			for i in 3:
				on.draw_rect(Rect2(-16, -14 + i * 10, 32, 8.8), f.call(WOOD * (0.8 + 0.2 * MeshKit.rnd(i, 6))))
			for x: float in [-12.0, 6.0]:
				on.draw_rect(Rect2(x, -16, 6, 33), f.call(WOOD_DARK))
				for i in 3:
					on.draw_circle(Vector2(x + 3, -9.6 + i * 10), 1.3, f.call(STONE_LIGHT), true, -1, true)
	on.draw_set_transform(Vector2.ZERO)


const HAY := Color("d3bf83")
const HAY_DARK := Color("7d7355")


## Straw in a box, more or less in line.
static func _hay(on: CanvasItem, box: Rect2, f: Callable, colour: Color, wild: float, count: int, seed_: int) -> void:
	on.draw_rect(box, f.call(colour * 0.55))
	for i in count:
		var a := (MeshKit.rnd(i, seed_) - 0.5) * PI * wild
		var half := Vector2(cos(a), sin(a)) * (4.0 + 3.0 * MeshKit.rnd(i, seed_, 1))
		var at := box.position + Vector2(MeshKit.rnd(i, seed_, 2), (i + 0.5) / count) * box.size
		var from := (at - half).clamp(box.position, box.end)
		on.draw_line(from, (at + half).clamp(box.position, box.end), f.call(colour * (0.75 + 0.5 * MeshKit.rnd(i, seed_, 3))), 1.6, true)


## A handful of loose hay.
static func _wisp(on: CanvasItem, at: Vector2, f: Callable, count: int) -> void:
	for i in count:
		var a := MeshKit.rnd(i, 21) * TAU
		var c := at + Vector2(MeshKit.rnd(i, 22) - 0.5, MeshKit.rnd(i, 23) - 0.5) * 8.0
		var half := Vector2(cos(a), sin(a)) * (4.5 + 2.0 * MeshKit.rnd(i, 24))
		on.draw_line(c - half, c + half, f.call(HAY * (0.8 + 0.3 * MeshKit.rnd(i, 25))), 1.9, true)
