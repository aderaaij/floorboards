class_name PaperSheet
extends MarginContainer
## The one sheet of paper of the game, with its colours. An order was folded twice and carried in a pocket. A torn page comes
## out of the hider's notebook. A plain sheet has only its worn edges. Whatever is on it, is written in ink.

enum { ORDER, TORN, PLAIN }

const FACE := Color("c9d2d2")
const DIM := Color("a9b7bb") ## The same paper beside a dark game, where it should not ask for attention.
const INK := Color("1b2733")
const FAINT := Color("4c5b66")
const LINE := Color("93a6b0")
const RED := Color("97283c")

var kind := ORDER


func _init(pad: Vector4 = Vector4(34, 26, 34, 28), kind_: int = ORDER) -> void:
	kind = kind_
	mouse_filter = MOUSE_FILTER_STOP if kind == ORDER else MOUSE_FILTER_IGNORE
	add_theme_constant_override("margin_left", int(pad.x))
	add_theme_constant_override("margin_top", int(pad.y))
	add_theme_constant_override("margin_right", int(pad.z))
	add_theme_constant_override("margin_bottom", int(pad.w))


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), FACE, 3, kind)


## ear: how large the folded corner of an order is.
static func paint(on: CanvasItem, r: Rect2, face: Color, seed_: int, kind_: int = PLAIN, ear: float = 26.0) -> void:
	if kind_ != ORDER:
		ear = 0.0
	var edge := PackedVector2Array()
	var corner: Array[Vector2] = [r.position, Vector2(r.end.x - ear, r.position.y), Vector2(r.end.x, r.position.y + ear), r.end, Vector2(r.position.x, r.end.y)]
	if ear <= 0.0:
		corner.remove_at(2)
	for i in corner.size():
		var a := corner[i]
		var b := corner[(i + 1) % corner.size()]
		var torn := kind_ == TORN and i == 0
		var steps := maxi(1, int(a.distance_to(b) / (9.0 if torn else 46.0)))
		var side := (b - a).normalized().orthogonal()
		for k in steps:
			edge.append(a.lerp(b, float(k) / steps) + (Vector2(0, 5.0 * MeshKit.rnd(k, 5, 2)) if torn else side * (MeshKit.rnd(seed_, i, k) * 2.4 - 1.2)))
	var shade := PackedVector2Array()
	for p in edge:
		shade.append(p + Vector2(4, 7))
	on.draw_colored_polygon(shade, Color(0.02, 0.03, 0.05, 0.38))
	on.draw_colored_polygon(edge, face)
	if kind_ == ORDER: # the folds: a dark side and a light side
		var mid := r.position + r.size * Vector2(0.5, 0.52)
		for f: Array in [[Vector2(mid.x, r.position.y + 2), Vector2(mid.x + 2, r.end.y - 2), Vector2(1.5, 0)], [Vector2(r.position.x + 2, mid.y), Vector2(r.end.x - 2, mid.y - 2), Vector2(0, 1.5)]]:
			if r.size.y < 260.0 and f[2].y > 0.0:
				continue
			on.draw_line(f[0], f[1], Color(0.1, 0.16, 0.2, 0.09), 2.0, true)
			on.draw_line(f[0] + f[2], f[1] + f[2], Color(1, 1, 1, 0.16), 1.2, true)
		if ear > 1.0:
			on.draw_colored_polygon([corner[1], corner[2], corner[1] + Vector2(-1.0, ear * 0.94)], face.darkened(0.2))
	else:
		for k in 9: # the light falls from the left
			on.draw_rect(Rect2(r.end.x - 29 + k * 3, r.position.y + 6, 27 - k * 3, r.size.y - 9), Color(DIM, 0.07))
	for i in 5: # it has been in a wet pocket
		var at := r.position + Vector2(r.size.x * MeshKit.rnd(seed_, i, 51), r.size.y * MeshKit.rnd(seed_, i, 52))
		on.draw_circle(at, 1.0 + 1.6 * MeshKit.rnd(seed_, i, 53), Color(0.15, 0.2, 0.25, 0.16), true, -1, true)
