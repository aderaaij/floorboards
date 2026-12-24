class_name PaperSheet
extends MarginContainer
## A sheet of paper that was folded twice and carried in a pocket. Whatever is on it, is written in ink.

const FACE := Color("c2cdd0")
const INK := Color("1b2430")
const FAINT := Color("4a5964")

var face := FACE


func _init(pad: Vector4 = Vector4(34, 26, 34, 28)) -> void:
	mouse_filter = MOUSE_FILTER_STOP
	add_theme_constant_override("margin_left", int(pad.x))
	add_theme_constant_override("margin_top", int(pad.y))
	add_theme_constant_override("margin_right", int(pad.z))
	add_theme_constant_override("margin_bottom", int(pad.w))


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), face, 3)


static func paint(on: CanvasItem, r: Rect2, face_: Color, seed_: int, ear: float = 26.0) -> void:
	var edge := PackedVector2Array()
	var corner: Array[Vector2] = [r.position, Vector2(r.end.x - ear, r.position.y), Vector2(r.end.x, r.position.y + ear), r.end, Vector2(r.position.x, r.end.y)]
	for i in corner.size():
		var a := corner[i]
		var b := corner[(i + 1) % corner.size()]
		var steps := maxi(1, int(a.distance_to(b) / 46.0))
		var side := (b - a).normalized().orthogonal()
		for k in steps:
			edge.append(a.lerp(b, float(k) / steps) + side * (MeshKit.rnd(seed_, i, k) * 2.4 - 1.2))
	var shade := PackedVector2Array()
	for p in edge:
		shade.append(p + Vector2(4, 7))
	on.draw_colored_polygon(shade, Color(0.02, 0.03, 0.05, 0.38))
	on.draw_colored_polygon(edge, face_)
	# the folds: a dark side and a light side
	var mid := r.position + r.size * Vector2(0.5, 0.52)
	for f: Array in [[Vector2(mid.x, r.position.y + 2), Vector2(mid.x + 2, r.end.y - 2), Vector2(1.5, 0)], [Vector2(r.position.x + 2, mid.y), Vector2(r.end.x - 2, mid.y - 2), Vector2(0, 1.5)]]:
		if r.size.y < 260.0 and f[2].y > 0.0:
			continue
		on.draw_line(f[0], f[1], Color(0.1, 0.16, 0.2, 0.09), 2.0, true)
		on.draw_line(f[0] + f[2], f[1] + f[2], Color(1, 1, 1, 0.16), 1.2, true)
	if ear > 1.0:
		on.draw_colored_polygon([corner[1], corner[2], corner[1] + Vector2(-1.0, ear * 0.94)], face_.darkened(0.2))
	for i in 5: # it has been in a wet pocket
		var at := r.position + Vector2(r.size.x * MeshKit.rnd(seed_, i, 51), r.size.y * MeshKit.rnd(seed_, i, 52))
		on.draw_circle(at, 1.0 + 1.6 * MeshKit.rnd(seed_, i, 53), Color(0.15, 0.2, 0.25, 0.16), true, -1, true)
