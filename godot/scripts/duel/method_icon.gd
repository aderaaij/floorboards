class_name MethodIcon
extends RefCounted
## What the searcher works with, drawn in the manner of JobIcon.

const FUR := Color("8a6a4c")


## Draws in a square of 36 with its corner at "at".
static func draw(on: CanvasItem, method: String, at: Vector2, faded: float) -> void:
	var f := func(c: Color) -> Color: return Color(c, c.a * faded)
	var wood := JobIcon.WOOD
	var light := JobIcon.STONE_LIGHT
	var dark := JobIcon.STONE_DARK
	on.draw_set_transform(at + Vector2(18, 18))
	match method:
		"knock": # knuckles, and the sound of them
			on.draw_rect(Rect2(8, -16, 8, 32), f.call(FUR))
			on.draw_line(Vector2(12, -16), Vector2(12, 16), f.call(JobIcon.WOOD_DARK), 1.2, true)
			var fist := StyleBoxFlat.new()
			fist.bg_color = f.call(HiderFigure.FACE)
			fist.set_corner_radius_all(5)
			on.draw_style_box(fist, Rect2(-12, -7, 16, 15))
			on.draw_rect(Rect2(-17, -5, 6, 11), f.call(HiderFigure.COAT))
			for i in 3:
				on.draw_line(Vector2(-1, -3.4 + i * 3.9), Vector2(3.4, -3.4 + i * 3.9), f.call(HiderFigure.FACE.darkened(0.35)), 1.2, true)
			for k in 2:
				on.draw_arc(Vector2(5, 0), 12.0 + k * 4.0, -2.2, -1.5, 8, f.call(GameTheme.MOON), 1.6, true)
		"rod":
			on.draw_line(Vector2(7, -17), Vector2(-3, 7), f.call(wood), 3.6, true)
			on.draw_line(Vector2(-3, 7), Vector2(-6.5, 15.5), f.call(light), 4.4, true)
			on.draw_line(Vector2(-16, 9), Vector2(-8, 9), f.call(Wine.ICON), 2.4, true)
			on.draw_line(Vector2(1, 9), Vector2(16, 9), f.call(Wine.ICON), 2.4, true)
		"pour":
			on.draw_rect(Rect2(-16, -8, 17, 7), f.call(wood))
			on.draw_rect(Rect2(-3, -8, 6.5, 13), f.call(wood))
			on.draw_rect(Rect2(-10, -15, 3.4, 8), f.call(JobIcon.WOOD_DARK))
			on.draw_rect(Rect2(-13.5, -16.5, 10.4, 3.6), f.call(JobIcon.WOOD_DARK))
			on.draw_line(Vector2(0.2, 5), Vector2(0.2, 16), f.call(Wine.ICON), 4.2, true)
			on.draw_circle(Vector2(8, 13), 1.8, f.call(Wine.ICON), true, -1, true)
		"prise": # an iron behind a stave
			for x: float in [-15.0, -6.5]:
				on.draw_rect(Rect2(x, -16, 7.6, 32), f.call(FUR * (0.9 if x < -10.0 else 1.0)))
			on.draw_colored_polygon([Vector2(2.4, -16), Vector2(9.6, -14.6), Vector2(6.4, 16), Vector2(2.4, 16)], f.call(FUR * 1.1))
			on.draw_line(Vector2(0, -6), Vector2(15, 11), f.call(light), 3.4, true)
		"chop":
			on.draw_line(Vector2(-10, 16), Vector2(5, -13), f.call(wood), 3.6, true)
			on.draw_colored_polygon([Vector2(0, -12), Vector2(6, -15), Vector2(16, -8), Vector2(12, 2), Vector2(4, -4)], f.call(light))
			on.draw_line(Vector2(16, -8), Vector2(12, 2), f.call(Color("dfe9ee")), 1.6, true)
		"stab":
			on.draw_line(Vector2(16, -13), Vector2(1, 0.5), f.call(wood), 3.2, true)
			var back := Vector2(-0.4, -0.9)
			on.draw_line(Vector2(-3.6, -4.8), Vector2(5.0, 4.6), f.call(light), 2.4, true)
			for k in 3:
				var from := Vector2(-3.6, -4.8).lerp(Vector2(5.0, 4.6), k / 2.0) + back
				on.draw_line(from, from + Vector2(-11.5, 10.4), f.call(light), 1.9, true)
		"dog":
			on.draw_colored_polygon([Vector2(-9, -14), Vector2(-3, -9), Vector2(5, -9), Vector2(8, -2), Vector2(16, 2), Vector2(16, 6.5), Vector2(7, 9),
				Vector2(1, 15), Vector2(-11, 15), Vector2(-12, -2)], f.call(FUR))
			on.draw_colored_polygon([Vector2(-11, -14), Vector2(-4, -8), Vector2(-7, 5), Vector2(-14, 1)], f.call(JobIcon.WOOD_DARK))
			on.draw_circle(Vector2(15.4, 3.2), 2.1, f.call(HiderFigure.HAIR), true, -1, true)
			on.draw_circle(Vector2(4.4, -3.6), 1.3, f.call(HiderFigure.HAIR), true, -1, true)
		"dig":
			JobIcon.draw(on, Place.Job.DIG, at, faded, 0)
		"cart":
			on.draw_colored_polygon([Vector2(-12, -5), Vector2(-7, -13), Vector2(4, -15), Vector2(12, -5)], f.call(JobIcon.HAY))
			on.draw_rect(Rect2(-15, -5, 29, 9), f.call(FUR))
			on.draw_line(Vector2(14, 2), Vector2(18, 7), f.call(wood), 2.4, true)
			for x: float in [-3.0]:
				on.draw_circle(Vector2(x, 8), 7.6, f.call(JobIcon.WOOD_DARK), true, -1, true)
				on.draw_circle(Vector2(x, 8), 5.2, f.call(dark), true, -1, true)
				for k in 3:
					var v := Vector2.from_angle(k * PI / 3.0) * 6.0
					on.draw_line(Vector2(x, 8) - v, Vector2(x, 8) + v, f.call(wood), 1.5, true)
	on.draw_set_transform(Vector2.ZERO)
