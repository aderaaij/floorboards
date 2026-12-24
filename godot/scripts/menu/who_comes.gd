class_name WhoComes
extends Control
## Who is on the way, sketched in ink at the top of the order: so many caps, and what they bring.

const INK := Color("2a3542")

var men := 1
var things: Array[String] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(230, 74)


func show_checks(checks: Array, men_: int) -> void:
	men = men_
	things.clear()
	for c: Dictionary in checks:
		var t: String = {"climb": "rope", "smoke": "pot", "poke": "rod", "pour": "jug", "stab": "fork", "dog": "dog", "cart": "cart", "cut": "shears",
			"hill": "rope", "gate": "saw", "tail": "saw", "spear": "spear"}.get(c.get("kind", ""), "")
		if t and not t in things:
			things.append(t)
	queue_redraw()


func _draw() -> void:
	var x := 18.0
	for i in men:
		_man(Vector2(x, 70), 1.0 - 0.06 * (i % 2), i == 0, "spear" if i == men - 1 and "spear" in things else "rod" if i == 0 and "rod" in things else "fork" if i == 0 and "fork" in things else "")
		x += 40.0 if i == 0 else 30.0
	x += 8.0
	for t in things:
		match t:
			"dog":
				_dog(Vector2(x + 14, 70))
				x += 52.0
			"pot":
				draw_colored_polygon([Vector2(x, 52), Vector2(x + 18, 52), Vector2(x + 21, 60), Vector2(x + 17, 70), Vector2(x + 1, 70), Vector2(x - 3, 60)], INK)
				for k in 2:
					var smoke := PackedVector2Array()
					for i in 9:
						smoke.append(Vector2(x + 5 + k * 8 + sin(i * 0.9 + k) * 3.0, 49 - i * 4.0))
					draw_polyline(smoke, Color(INK, 0.7), 1.8, true)
				x += 34.0
			"rope":
				for k in 3:
					draw_arc(Vector2(x + 11, 58), 6.0 + k * 2.6, 0.2 * k, TAU - 0.3, 20, INK, 1.7, true)
				draw_line(Vector2(x + 21, 62), Vector2(x + 25, 70), INK, 1.7, true)
				x += 36.0
			"jug":
				draw_colored_polygon([Vector2(x + 3, 48), Vector2(x + 14, 48), Vector2(x + 13, 53), Vector2(x + 19, 61), Vector2(x + 16, 70), Vector2(x + 2, 70), Vector2(x - 1, 61), Vector2(x + 4, 53)], INK)
				draw_arc(Vector2(x + 18, 57), 5.0, -1.8, 1.4, 10, INK, 2.0, true)
				x += 34.0
			"cart":
				draw_line(Vector2(x, 52), Vector2(x + 46, 52), INK, 3.0, true)
				draw_colored_polygon([Vector2(x + 2, 50), Vector2(x + 10, 36), Vector2(x + 30, 33), Vector2(x + 42, 50)], Color(INK, 0.75))
				for w: float in [11.0, 35.0]:
					draw_arc(Vector2(x + w, 62), 8.0, 0, TAU, 18, INK, 2.2, true)
				x += 58.0
			"saw":
				draw_line(Vector2(x, 60), Vector2(x + 34, 60), INK, 5.0)
				for k in 7:
					draw_colored_polygon([Vector2(x + k * 5, 62), Vector2(x + k * 5 + 4, 62), Vector2(x + k * 5 + 2, 67)], INK)
				for e: float in [0.0, 34.0]:
					draw_line(Vector2(x + e, 50), Vector2(x + e, 63), INK, 3.0, true)
				x += 44.0
			"shears":
				draw_line(Vector2(x, 44), Vector2(x + 14, 70), INK, 2.4, true)
				draw_line(Vector2(x + 14, 44), Vector2(x, 70), INK, 2.4, true)
				x += 28.0


func _man(at: Vector2, s: float, lantern: bool, holds: String) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * s)
	draw_colored_polygon([Vector2(-7, -42), Vector2(7, -42), Vector2(10, -26), Vector2(12, -10), Vector2(-12, -10), Vector2(-9, -26)], INK)
	for x: float in [-5.0, 5.0]:
		draw_line(Vector2(x, -12), Vector2(x, 0), INK, 5.0, true)
	draw_circle(Vector2(0, -49), 6.2, INK, true, -1, true)
	draw_colored_polygon([Vector2(-8, -54), Vector2(-9, -61), Vector2(9, -61), Vector2(8, -54), Vector2(13, -52), Vector2(-7, -52)], INK)
	if lantern:
		draw_line(Vector2(6, -38), Vector2(17, -34), INK, 4.0, true)
		draw_line(Vector2(17, -34), Vector2(17, -28), INK, 1.4, true)
		draw_rect(Rect2(13.5, -28, 7, 9), INK, false, 1.6)
	if holds:
		draw_line(Vector2(-13, -64), Vector2(-9, 0), INK, 2.0, true)
		draw_line(Vector2(-7, -38), Vector2(-11, -30), INK, 4.0, true)
		if holds == "spear":
			draw_colored_polygon([Vector2(-16.2, -62), Vector2(-10, -62), Vector2(-13.6, -73)], INK)
		if holds == "fork":
			for d: float in [-3.5, 3.5]:
				draw_polyline([Vector2(-13, -62), Vector2(-13 + d, -64), Vector2(-13.5 + d, -72)], INK, 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _dog(at: Vector2) -> void:
	draw_colored_polygon([at + Vector2(-12, -20), at + Vector2(10, -21), at + Vector2(12, -12), at + Vector2(-13, -11)], INK)
	for x: float in [-11.0, -7.0, 7.0, 11.0]:
		draw_line(at + Vector2(x, -13), at + Vector2(x + 0.5, 0), INK, 2.6, true)
	draw_colored_polygon([at + Vector2(8, -21), at + Vector2(12, -29), at + Vector2(15, -32), at + Vector2(17, -28), at + Vector2(26, -24), at + Vector2(25, -20), at + Vector2(14, -18)], INK)
	draw_line(at + Vector2(-12, -18), at + Vector2(-20, -27), INK, 2.4, true)
