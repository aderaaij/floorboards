class_name DuelPaper
extends RefCounted
## What the duel draws on paper. The sheet is PaperSheet and the handwriting Hand, as in the rest of the game. Everything the two players keep for themselves is on paper: the
## notebook, the maps and the awards.

const SHEET := PaperSheet.FACE
const LINE := PaperSheet.LINE
const INK := PaperSheet.INK
const FAINT := PaperSheet.FAINT
const RED := PaperSheet.RED
const TALL := 0.84 ## How tall a written capital is, for each point of the printed letters around it.


## A sheet with worn edges and a shadow under it.
static func sheet(on: CanvasItem, r: Rect2, seed_ := 0, colour := SHEET) -> void:
	PaperSheet.paint(on, r, colour, seed_)


## Breaks a text into lines that fit when they are written by hand.
static func lines(text: String, wide: float, size: int) -> PackedStringArray:
	var out := PackedStringArray()
	var row := ""
	for word in text.split(" ", false):
		var more := word if row == "" else row + " " + word
		if row != "" and hand_width(more, size) > wide:
			out.append(row)
			row = word
		else:
			row = more
	if row != "":
		out.append(row)
	return out


static func hand_width(text: String, size: int) -> float:
	var w := 0.0
	for letter in text:
		w += Hand.width(letter)
	return w * size * TALL / Hand.EM


## Writes one line by hand. shown is how many letters are there already. Returns where the pen is.
static func hand(on: CanvasItem, text: String, at: Vector2, size: int, colour := INK, shown := 9999, seed_ := 0, turn := 0.0) -> Vector2:
	return Hand.write(on, text, at, size * TALL, colour, shown, seed_, turn)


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
