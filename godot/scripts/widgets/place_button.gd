class_name PlaceButton
extends Button
## One place to choose: a small cutaway of it, its name, and how far the player got.

const PICTURE := Rect2(0, 0, 380, 250)

var place: Dictionary


func _init(place_: Dictionary = {}) -> void:
	place = place_
	theme_type_variation = "JobButton"
	custom_minimum_size = Vector2(PICTURE.size.x, 346)
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	accessibility_name = "%s. %s" % [place_.get("title", ""), words()]


func words() -> String:
	if place.get("done", false):
		return "Never found, all %d nights" % place.nights
	if not place.get("begun", false):
		return "%d nights, not begun" % place.get("nights", 0)
	return "Night %d of %d" % [place.night, place.nights]


func _draw() -> void:
	var lit := is_hovered() or has_focus()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(GameTheme.MOON, 0.1 if lit else 0.045)
	frame.set_corner_radius_all(4)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	if place.id == "barrel":
		_barrel()
	elif place.id == "haystack":
		_haystack()
	else:
		_well()
	if not lit:
		draw_rect(PICTURE, Color(GameTheme.NIGHT, 0.28))
	draw_string(GameTheme.SIGN, Vector2(20, 292), place.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, GameTheme.MOON)
	draw_string(GameTheme.TEXT, Vector2(20, 322), words(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GameTheme.MOON_DIM)
	for i in int(place.nights): # the nights, survived or still to come
		var c := Vector2(size.x - 24 - (int(place.nights) - 1 - i) * 18, 316)
		if place.done or (place.begun and i < int(place.night) - 1):
			draw_circle(c, 5.0, GameTheme.MOON, true, -1, true)
		else:
			draw_arc(c, 4.4, 0, TAU, 20, GameTheme.MOON if place.begun and i == int(place.night) - 1 else GameTheme.MOON_FAINT, 1.5, true)


func _person(at: Vector2, s: float) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * s)
	draw_colored_polygon([Vector2(-11, 16), Vector2(-11, 5), Vector2(-7, -1), Vector2(0, -3), Vector2(5, 0), Vector2(6, 16)], HiderFigure.COAT)
	draw_polyline([Vector2(-2, 13), Vector2(8, 5), Vector2(11, 15)], HiderFigure.COAT_DARK, 5.0, true)
	draw_circle(Vector2(-1, -8), 8.2, HiderFigure.HAIR.lightened(0.12), true, -1, true)
	draw_circle(Vector2(0.5, -6.6), 6.6, HiderFigure.FACE, true, -1, true)
	draw_circle(Vector2(0, -7), 1.1, HiderFigure.HAIR, true, -1, true)
	draw_circle(Vector2(4.4, -7), 1.1, HiderFigure.HAIR, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _lamp(at: Vector2) -> void:
	for i in 6:
		draw_circle(at, 34.0 - i * 5.5, Color(GameTheme.LANTERN, 0.045 + i * 0.012), true, -1, true)
	draw_circle(at, 3.6, Color("ffe9bd"), true, -1, true)


func _well() -> void:
	draw_rect(PICTURE, Color("1b2a39"))
	var hills: PackedVector2Array = [Vector2(0, 66)]
	for i in 20:
		hills.append(Vector2(i * 20, 52 + sin(i * 0.7) * 8 + sin(i * 0.31) * 7))
	hills.append_array([Vector2(380, 90), Vector2(0, 90)])
	draw_colored_polygon(hills, Color("22333f"))
	_lamp(Vector2(302, 60))
	draw_rect(Rect2(0, 78, 380, 172), Color("4a4450"))
	draw_rect(Rect2(0, 164, 380, 86), Color("3b3846"))
	draw_rect(Rect2(0, 74, 380, 9), Color("3b5a56"))
	var stone := func(at: Vector2, s: Vector2) -> void:
		draw_rect(Rect2(at, s), Color("5c6f7d"))
		draw_colored_polygon([at, at + Vector2(s.x, 0), at + s * 0.55], Color("6e8290"))
	for y in 4:
		stone.call(Vector2(136, 84 + y * 26), Vector2(26, 25))
		if y < 3:
			stone.call(Vector2(194, 84 + y * 26), Vector2(26, 25))
	for x in 5:
		stone.call(Vector2(128 + x * 32, 214), Vector2(31, 27))
	draw_rect(Rect2(162, 78, 32, 120), Color("17181f"))
	draw_rect(Rect2(162, 164, 108, 34), Color("17181f"))
	draw_rect(Rect2(232, 164, 40, 50), Color("17181f"))
	draw_line(Vector2(178, 42), Vector2(178, 150), Color("b5a98e"), 1.5, true)
	draw_rect(Rect2(150, 62, 56, 16), Color("76858f"))
	for x: float in [153.0, 199.0]:
		draw_rect(Rect2(x, 32, 5, 32), Color("65594b"))
	draw_colored_polygon([Vector2(138, 36), Vector2(178, 14), Vector2(218, 36)], Color("a08d70"))
	_person(Vector2(252, 196), 1.05)


func _barrel() -> void:
	draw_rect(PICTURE, Color("1a222d"))
	for y in 9: # stone, faintly
		for x in 9:
			draw_rect(Rect2(x * 48 - (y % 2) * 24, y * 28, 46, 26), Color("263341").lerp(Color("1f2a36"), MeshKit.rnd(x, y)))
	draw_rect(Rect2(0, 232, 380, 18), Color("2f3c49"))
	_lamp(Vector2(330, 34))
	for i in 5:
		draw_line(Vector2(318 + i * 6, 22), Vector2(318 + i * 6, 46), Color("10161e"), 2.0, true)
	var mid := Vector2(180, 130)
	var shape := func(half: float, tall: float, bulge: float) -> PackedVector2Array:
		var p: PackedVector2Array = []
		for side: float in [1.0, -1.0]:
			for i in 17:
				var t := (i / 8.0 - 1.0) * side
				p.append(mid + Vector2(side * (half - bulge * t * t), t * tall))
		return p
	draw_colored_polygon(shape.call(112, 104, 24), Color("5b4a3e"))
	draw_colored_polygon(shape.call(98, 94, 20), Color("33232a"))
	var wine: PackedVector2Array = []
	for p: Vector2 in shape.call(98, 94, 20):
		wine.append(Vector2(p.x, maxf(p.y, 70)))
	draw_colored_polygon(wine, Color("6f1a2b"))
	draw_line(Vector2(97, 70), Vector2(263, 70), Color("e0989f"), 2.0, true)
	for t: float in [-0.72, -0.34, 0.34, 0.72]:
		var w := 113.0 - 24.0 * t * t
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(mid.x + side * (w - 7) - 9, mid.y + t * 104 - 6, 18, 12), Color("3f4a55"))
	draw_rect(Rect2(160, 22, 40, 16), Color("33232a")) # the hatch
	draw_rect(Rect2(92, 128, 76, 74), Color("8a6a4c"))
	draw_rect(Rect2(102, 138, 56, 54), Color("1d1a21"))
	draw_polyline([Vector2(150, 146), Vector2(150, 118), Vector2(238, 118), Vector2(238, 52), Vector2(214, 52)], Color("b59b6a"), 5.0, true)
	_person(Vector2(128, 174), 1.1)
	draw_rect(Rect2(288, 190, 26, 8), Color("c9a968"))
	draw_rect(Rect2(308, 190, 7, 15), Color("c9a968"))


func _haystack() -> void:
	draw_rect(PICTURE, Color("1b2a39"))
	var hills: PackedVector2Array = [Vector2(0, 84)]
	for i in 20:
		hills.append(Vector2(i * 20, 74 + sin(i * 0.6 + 1.0) * 7 + sin(i * 0.27) * 6))
	hills.append_array([Vector2(380, 110), Vector2(0, 110)])
	draw_colored_polygon(hills, Color("22333f"))
	draw_rect(Rect2(0, 100, 380, 150), Color("2b3a40"))
	draw_rect(Rect2(0, 212, 380, 38), Color("34413f"))
	# the barn
	draw_rect(Rect2(262, 96, 118, 120), Color("3a3a3f"))
	for i in 10:
		draw_line(Vector2(272 + i * 12, 96), Vector2(272 + i * 12, 212), Color("2a2c33"), 1.5, true)
	draw_colored_polygon([Vector2(248, 100), Vector2(286, 40), Vector2(380, 40), Vector2(380, 100)], Color("485560"))
	_lamp(Vector2(42, 92))
	# the stack: steps for shoulders, cut open
	var row := [[5, 9], [4, 10], [3, 11], [2, 12], [2, 12], [2, 12]]
	for y in row.size():
		for x in range(row[y][0], row[y][1] + 1):
			var at := Vector2(22 + x * 21, 86 + y * 21)
			var rim: bool = y == 0 or x == row[y][0] or x == row[y][1] or x < row[y - 1][0] or x > row[y - 1][1]
			draw_rect(Rect2(at, Vector2(21.5, 21.5)), Color("5b666c") if rim else Color("6b6046"))
	for i in 210: # straw in layers
		var y := i % 6
		var from: float = 24.0 + float(row[y][0]) * 21.0
		var to: float = 41.0 + float(row[y][1]) * 21.0
		var x := lerpf(from, to - 22.0, MeshKit.rnd(i, 3))
		var h := 88.0 + y * 21.0 + MeshKit.rnd(i, 4) * 17.0
		draw_line(Vector2(x, h), Vector2(x + 12.0 + 10.0 * MeshKit.rnd(i, 5), h + (MeshKit.rnd(i, 6) - 0.5) * 3.0), Color("a8976a", 0.35 + 0.4 * MeshKit.rnd(i, 7)), 1.4, true)
	draw_rect(Rect2(150, 150, 64, 42), Color("16171c")) # the hollow, and the loose hay that closes it
	for i in 60:
		var c := Vector2(68 + MeshKit.rnd(i, 11) * 80, 173 + MeshKit.rnd(i, 12) * 17)
		var a := MeshKit.rnd(i, 13) * TAU
		draw_line(c - Vector2(cos(a), sin(a)) * 7, c + Vector2(cos(a), sin(a)) * 7, Color("e0cb8c") * (0.72 + 0.3 * MeshKit.rnd(i, 14)), 1.6, true)
	_person(Vector2(186, 176), 1.05)
	# and a fork that is looking for it
	draw_line(Vector2(6, 118), Vector2(92, 139), Color("a08d70"), 3.4, true)
	for d: float in [-4.0, 4.0]:
		draw_polyline([Vector2(92, 139), Vector2(97, 140 + d), Vector2(132, 149 + d)], Color("aebbc4"), 2.0, true)
