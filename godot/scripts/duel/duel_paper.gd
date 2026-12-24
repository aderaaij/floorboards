class_name DuelPaper
extends RefCounted
## Paper in the moonlight, and a hand that writes on it. Everything the two players keep for themselves is on paper: the
## notebook, the maps and the awards.

const SHEET := Color("c3ced2")
const SHADE := Color("a9b7bd")
const LINE := Color("93a6b0")
const INK := Color("1c2b3b")
const FAINT := Color("5d7180")
const RED := Color("97283c")


## A sheet with worn edges and a shadow under it.
static func sheet(on: CanvasItem, r: Rect2, seed_ := 0, colour := SHEET) -> void:
	on.draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.3))
	var edge := PackedVector2Array()
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var n := 0
	for c in 4:
		var a: Vector2 = corners[c]
		var b: Vector2 = corners[(c + 1) % 4]
		var parts := maxi(2, int(a.distance_to(b) / 46.0))
		for i in parts:
			n += 1
			edge.append(a.lerp(b, float(i) / parts) + Vector2(MeshKit.rnd(seed_, n, 1) - 0.5, MeshKit.rnd(seed_, n, 2) - 0.5) * 2.4)
	on.draw_colored_polygon(edge, colour)
	for k in 3: # the light falls from the left
		on.draw_rect(Rect2(r.end.x - 26 + k * 8, r.position.y + 3, 24 - k * 8, r.size.y - 6), Color(SHADE, 0.16))


## Breaks a text into lines that fit.
static func lines(text: String, wide: float, size: int, font: Font = GameTheme.TEXT_STRONG) -> PackedStringArray:
	var out := PackedStringArray()
	var row := ""
	for word in text.split(" ", false):
		var more := word if row == "" else row + " " + word
		if row != "" and font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 1.02 > wide:
			out.append(row)
			row = word
		else:
			row = more
	if row != "":
		out.append(row)
	return out


## Writes one line by hand: every letter a little off, all of them leaning. shown is how many letters are there already.
## Returns where the pen is. With turn it is written around "at", for a note that lies askew.
static func hand(on: CanvasItem, text: String, at: Vector2, size: int, colour := INK, shown := 9999, seed_ := 0, turn := 0.0) -> Vector2:
	var x := 0.0
	var base := Transform2D(turn, at)
	var font := GameTheme.TEXT_STRONG
	for i in mini(text.length(), shown):
		var a := (MeshKit.rnd(i, seed_, 3) - 0.5)
		var up := sin(i * 0.55 + seed_) * size * 0.035 + (MeshKit.rnd(i, seed_, 5) - 0.5) * size * 0.07
		var t := Transform2D(Vector2(1, a * 0.05), Vector2(-0.16 + a * 0.06, 1), Vector2(x, up))
		on.draw_set_transform_matrix(base * t)
		on.draw_char(font, Vector2.ZERO, text[i], size, Color(colour, colour.a * (0.84 + 0.16 * MeshKit.rnd(i, seed_, 8))))
		x += font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.985
	on.draw_set_transform(Vector2.ZERO)
	return base * Vector2(x, 0)


## A line as a pencil draws it: twice, and not quite the same.
static func stroke(on: CanvasItem, a: Vector2, b: Vector2, colour: Color, wide := 2.0, seed_ := 0) -> void:
	var side := (b - a).orthogonal().normalized()
	for k in 2:
		var p := PackedVector2Array()
		for i in 5:
			p.append(a.lerp(b, i / 4.0) + side * (MeshKit.rnd(i, seed_, k) - 0.5) * wide * 1.1)
		on.draw_polyline(p, Color(colour, colour.a * (1.0 if k == 0 else 0.4)), wide * (1.0 if k == 0 else 0.7), true)


## A ring somebody drew around something: it does not close properly.
static func ring(on: CanvasItem, mid: Vector2, r: float, colour: Color, wide := 2.0, part := 1.0, seed_ := 0) -> void:
	var p := PackedVector2Array()
	var steps := maxi(2, int(34 * part))
	for i in steps + 1:
		var a := -1.9 + (TAU + 0.55) * part * i / steps
		p.append(mid + Vector2.from_angle(a) * r * (1.0 + 0.05 * sin(i * 0.4 + seed_) + 0.0035 * i))
	on.draw_polyline(p, colour, wide, true)


## Tally marks, four and a stroke through them. Returns how wide they are.
static func tally(on: CanvasItem, count: int, at: Vector2, tall: float, colour: Color) -> float:
	var x := 0.0
	for i in count:
		if i % 5 == 4:
			stroke(on, at + Vector2(x - tall * 1.08, tall * 0.82), at + Vector2(x - tall * 0.02, tall * 0.2), colour, 2.4, i)
			x += tall * 0.34
		else:
			stroke(on, at + Vector2(x + 2, 0), at + Vector2(x + (MeshKit.rnd(i, 4) - 0.5) * 3, tall), colour, 2.4, i)
			x += tall * 0.27
	return x
