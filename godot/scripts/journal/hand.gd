class_name Hand
extends RefCounted
## The hider's handwriting: every letter as the few strokes a pencil makes, so that a page can be written and not only shown.
## Heights: small letters 5, tall ones 9, tails to -3. A stroke is a row of points that is drawn as one smooth line.

const EM := 9.0
const LETTERS: Dictionary[String, String] = {
	"a": "4.2,4.2 2.6,5 0.8,3.6 0.5,1.6 1.6,0.1 3.2,0.9 4.2,3 4.3,4.9|4.3,4.9 4.1,2 4.6,0.3 5.3,0.4",
	"b": "0.8,9 0.6,4 0.6,0.3|0.6,2.6 1.8,4.6 3.6,4.6 4.4,2.6 3.4,0.4 1.8,0 0.6,0.8",
	"c": "4.2,4.1 2.8,5 1,3.9 0.5,2 1.4,0.3 2.9,0 4.3,0.9",
	"d": "4.1,4 2.6,4.9 0.9,3.6 0.5,1.6 1.6,0.1 3.2,0.9 4.2,3|4.5,9.2 4.2,4 4.3,0.6 5,0.3",
	"e": "0.7,2.4 2.6,2.7 4,3.6 3.4,4.9 1.9,4.8 0.6,3.2 0.7,1 2.2,0 4.3,0.9",
	"f": "3.9,8.4 2.9,9.2 1.9,8 1.7,4 1.5,0|0.3,4.8 3.3,5",
	"g": "4.2,4.1 2.6,5 0.9,3.7 0.6,1.9 1.7,0.5 3.2,1.1 4.2,3.2|4.4,4.9 4.3,1 4,-2 2.6,-3.4 0.8,-2.6",
	"h": "0.9,9.1 0.7,4.5 0.6,0|0.7,2.6 1.9,4.5 3.2,4.8 4,3.4 4,1 4.6,0.1",
	"i": "0.9,4.8 0.8,1.6 1.1,0.2 1.9,0.3|1,6.8 1.2,7.1",
	"j": "1.9,4.8 1.8,0 1.4,-2.6 0,-3|2,6.8 2.2,7.1",
	"k": "0.9,9 0.7,4 0.6,0|3.8,4.7 2,3 0.8,2.2|1.5,2.7 2.8,1.2 4.3,0",
	"l": "1,9.1 0.8,4 0.9,0.8 1.8,0.1",
	"m": "0.6,4.8 0.6,0|0.6,2.9 1.8,4.7 2.9,4.2 3,0.1|3,2.8 4.3,4.7 5.5,4.1 5.6,1 6.3,0.1",
	"n": "0.6,4.8 0.6,0|0.6,2.7 1.9,4.6 3.3,4.6 3.9,3 3.9,0.9 4.6,0.1",
	"o": "2.6,4.9 0.9,3.9 0.5,1.9 1.7,0.1 3.5,0.6 4.3,2.7 3.6,4.6 2.4,4.9",
	"p": "0.8,4.7 0.7,0 0.5,-3.4|0.7,2.9 2,4.8 3.8,4.3 4.2,2.3 3,0.2 1.5,0.2 0.7,1",
	"q": "4.2,4.1 2.6,5 0.9,3.7 0.6,1.7 1.7,0.2 3.2,0.9 4.2,3|4.4,4.8 4.2,0 4.2,-3.3 5,-2.6",
	"r": "0.7,4.8 0.6,0|0.6,2.6 1.6,4.4 2.6,4.9 3.5,4.5",
	"s": "3.6,4.3 2.4,5 1,4.3 1.3,3 3,2.2 3.6,1.1 2.4,0 0.5,0.6",
	"t": "1.7,7.8 1.5,3 1.7,0.6 2.7,0 3.5,0.6|0.2,4.9 3.2,5.1",
	"u": "0.7,4.8 0.6,1.8 1.5,0.1 3,0.6 4,2.8|4.1,4.8 4,1.4 4.4,0.2 5.1,0.3",
	"v": "0.4,4.8 1.9,0|1.9,0 3.8,4.9",
	"w": "0.4,4.8 1.6,0|1.6,0 2.9,3.8|2.9,3.8 4,0|4,0 5.4,4.9",
	"x": "0.5,4.7 2.2,2.4 4,0|3.9,4.8 2,2.2 0.3,0",
	"y": "0.6,4.8 0.9,2 2.1,1.1 3.6,2.4|4.2,4.8 3.6,0.6 2.4,-2.8 0.6,-3.2",
	"z": "0.6,4.6 3.8,4.7|3.8,4.7 0.5,0.2|0.5,0.2 4.1,0.2",
	"A": "0.2,0 1.8,4.6 3.2,8.7|3.2,8.7 4.6,4 5.7,0|1.4,3.1 4.9,3.3",
	"B": "0.9,8.5 0.8,0|0.9,8.4 3.4,8.5 4.3,6.6 3,4.8 1,4.6|1,4.6 3.8,4.4 4.8,2.3 3.4,0.2 0.8,0",
	"C": "5,7.3 3.4,8.7 1.3,7 0.6,4 1.5,1 3.5,0 5.3,1.3",
	"D": "0.9,8.5 0.8,0|0.3,8.5 3.4,8.2 5.4,5.6 5,2.4 2.8,0.2 0.4,0",
	"E": "4.5,8.4 0.9,8.3|0.9,8.3 0.8,0.1|0.9,4.5 3.8,4.7|0.8,0.1 4.7,0.2",
	"F": "4.5,8.4 0.9,8.3|0.9,8.3 0.8,0|0.9,4.4 3.7,4.6",
	"G": "5,7.3 3.4,8.7 1.3,7 0.6,4 1.5,1 3.4,0 5,1.2 5.2,3.7|3.4,3.8 5.8,3.8",
	"H": "0.8,8.6 0.7,0|5,8.6 4.9,0|0.7,4.4 5,4.6",
	"I": "0.9,8.6 0.8,0",
	"J": "3.4,8.5 3.4,2 2.4,0.1 0.9,0.2 0.2,1.6",
	"K": "0.9,8.6 0.7,0|4.8,8.5 2.4,5.4 0.8,3.9|1.9,4.8 3.4,2.2 5.2,0",
	"L": "0.9,8.6 0.7,0.2|0.7,0.2 4.4,0.2",
	"M": "0.6,0 1.1,8.5|1.1,8.5 3.4,2.6|3.4,2.6 5.7,8.5|5.7,8.5 6.2,0",
	"N": "0.7,0 0.9,8.5|0.9,8.5 4.8,0.2|4.8,0.2 4.9,8.6",
	"O": "3.2,8.6 1,7 0.5,3.8 1.8,0.4 4,0.2 5.8,2.9 5.4,6.8 3.2,8.6",
	"P": "0.9,8.5 0.7,0|0.5,8.2 3,8.7 4.6,7 3.6,4.6 0.9,4",
	"Q": "3.2,8.6 1,7 0.5,3.8 1.8,0.4 4,0.2 5.8,2.9 5.4,6.8 3.2,8.6|3.6,2 6,-0.4",
	"R": "0.9,8.5 0.7,0|0.5,8.2 3,8.7 4.6,7 3.6,4.6 0.9,4|2.3,4.3 3.6,2 5.2,0",
	"S": "4.5,7.5 3,8.7 1,7.6 1.5,5.4 3.8,4 4.5,2 2.8,0 0.4,1",
	"T": "0.1,8.3 5.4,8.5|2.8,8.4 2.6,0",
	"U": "0.8,8.5 0.7,2.6 2,0.1 4,0.4 5,3 5,8.6",
	"V": "0.3,8.5 2.8,0|2.8,0 5.4,8.6",
	"W": "0.3,8.5 1.9,0|1.9,0 3.7,6.4|3.7,6.4 5.4,0|5.4,0 7.4,8.6",
	"X": "0.5,8.4 5,0|4.9,8.6 0.3,0",
	"Y": "0.5,8.5 2.8,4.5|5.2,8.6 2.8,4.5 1.6,0",
	"Z": "0.5,8.3 4.9,8.4|4.9,8.4 0.4,0.2|0.4,0.2 5.1,0.3",
	"0": "2.4,7.4 0.7,5.6 0.6,2 2,0 3.8,1.6 4,5.4 2.4,7.4",
	"1": "0.6,5.8 2,7.5|2,7.5 1.9,0",
	"2": "0.7,6 2.2,7.5 3.8,6.2 3,3.6 0.5,0.2|0.5,0.2 4.2,0.3",
	"3": "0.6,6.8 2.4,7.5 3.6,6 2.2,4.2|2.2,4.2 4,2.6 3,0.2 0.5,0.5",
	"4": "3,7.5 0.4,2.6|0.4,2.6 4.4,2.7|3.2,4.6 3,0",
	"5": "3.8,7.3 1.1,7.2|1.1,7.2 0.8,4.3|0.8,4.3 3,4.5 4,2.4 2.6,0.1 0.4,0.6",
	"6": "3.4,7.5 1.2,4.8 0.6,2 2,0 3.8,1.2 3.4,3.4 1.6,3.6 0.7,2.2",
	"7": "0.4,7.2 4,7.3|4,7.3 2.4,3.6 1.6,0",
	"8": "2.3,4.2 0.8,5.8 2.2,7.5 3.6,6.1 2.3,4.2 0.6,2 2.2,0 4,1.8 2.3,4.2",
	"9": "3.8,6.2 2.2,7.5 0.6,5.8 1.6,3.8 3.4,4.4 3.9,6.4 3.6,3 3,0",
	".": "0.6,0 0.8,0.3", ",": "0.9,0.4 0.7,-0.6 0.2,-1.4", "'": "0.6,8.8 0.4,7", "-": "0.5,3 2.6,3.1",
	"?": "0.4,7 1.8,8.6 3.5,7.4 2.8,5.2 1.7,4 1.6,2.4|1.5,0.1 1.7,0.3", ":": "0.6,0 0.8,0.3|0.7,3.8 0.9,4.1",
}
const SPACE := 3.1
const APART := 0.95 ## Between two letters.
const SLANT := 0.13

static var _strokes: Dictionary[String, Array] = {}
static var _wide: Dictionary[String, float] = {}


static func has(letter: String) -> bool:
	return letter == " " or LETTERS.has(letter)


## The strokes of a text: {strokes: Array[PackedVector2Array], size: Vector2}. Every letter comes out a little different,
## but the same text always the same.
static func lay(text: String, tall: float, wide: float, line_gap: float = 1.75) -> Dictionary:
	var k := tall / EM
	var strokes: Array[PackedVector2Array] = []
	var pen := Vector2(0, tall)
	var most := 0.0
	var n := 0
	for word in text.split(" "):
		var w := word_width(word) * k
		if pen.x > 0.0 and pen.x + w > wide:
			pen = Vector2(MeshKit.rnd(n, 3, 3) * tall * 0.12, pen.y + tall * line_gap)
		for letter in word:
			n += 1
			if not LETTERS.has(letter):
				continue
			var grow := k * (0.95 + 0.1 * MeshKit.rnd(n, 1, 7))
			var lift := (MeshKit.rnd(n, 2, 7) - 0.5) * 0.6 * k + sin(pen.x / tall * 0.35 + pen.y) * 0.35 * k
			var lean := SLANT + (MeshKit.rnd(n, 4, 7) - 0.5) * 0.07
			for s: PackedVector2Array in _smooth(letter):
				var line := PackedVector2Array()
				for p in s:
					line.append(pen + Vector2((p.x + p.y * lean) * grow, -p.y * grow + lift))
				strokes.append(line)
			pen.x += (_wide[letter] + APART) * k
		most = maxf(most, pen.x)
		pen.x += SPACE * k
	return {"strokes": strokes, "size": Vector2(most, pen.y + tall * 0.45)}


## Writes one line on something, from its baseline. shown: how many letters are there already. A letter the hand never learned
## is printed. Returns where the pen is.
static func write(on: CanvasItem, text: String, at: Vector2, tall: float, ink: Color, shown: int = 9999, seed_: int = 0, turn: float = 0.0) -> Vector2:
	var k := tall / EM
	var base := Transform2D(turn, at)
	var x := 0.0
	for i in mini(text.length(), shown):
		var letter := text[i]
		var lift := (MeshKit.rnd(i, seed_, 5) - 0.5) * 0.6 * k + sin(i * 0.55 + seed_) * 0.3 * k
		if LETTERS.has(letter):
			var lean := SLANT + (MeshKit.rnd(i, seed_, 3) - 0.5) * 0.07
			for s: PackedVector2Array in _smooth(letter):
				var line := PackedVector2Array()
				for p in s:
					line.append(base * Vector2(x + (p.x + p.y * lean) * k, lift - p.y * k))
				on.draw_polyline(line, ink, maxf(1.2, tall * 0.105), true)
		elif letter != " ":
			on.draw_set_transform_matrix(base * Transform2D(Vector2(1, 0), Vector2(-SLANT, 1), Vector2(x, lift)))
			on.draw_char(GameTheme.TEXT_STRONG, Vector2.ZERO, letter, int(tall * 1.2), ink)
			on.draw_set_transform(Vector2.ZERO)
		x += width(letter) * k
	return base * Vector2(x, 0)


## How far a letter moves the pen, in the measure of LETTERS.
static func width(letter: String) -> float:
	if letter == " ":
		return SPACE
	if LETTERS.has(letter):
		_smooth(letter)
		return _wide[letter] + APART
	return GameTheme.TEXT_STRONG.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * 0.012 * EM


static func word_width(word: String) -> float:
	var w := 0.0
	for letter in word:
		if LETTERS.has(letter):
			_smooth(letter)
			w += _wide[letter] + APART
	return w


static func _smooth(letter: String) -> Array:
	if _strokes.has(letter):
		return _strokes[letter]
	var out := []
	var wide := 0.0
	for part in LETTERS[letter].split("|"):
		var points := PackedVector2Array()
		for p in part.split(" "):
			var xy := p.split_floats(",")
			points.append(Vector2(xy[0], xy[1]))
			wide = maxf(wide, xy[0])
		var line := PackedVector2Array()
		for i in points.size() - 1:
			var a := points[maxi(0, i - 1)]
			var d := points[mini(points.size() - 1, i + 2)]
			var steps := 1 if points.size() == 2 else 5
			for t in steps:
				line.append(points[i].cubic_interpolate(points[i + 1], a, d, float(t) / steps))
		line.append(points[-1])
		out.append(line)
	_strokes[letter] = out
	_wide[letter] = wide
	return out
