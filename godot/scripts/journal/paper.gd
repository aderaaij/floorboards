class_name Paper
extends PanelContainer
## A sheet from the hider's notebook, with a torn edge at the top.

const SHEET := Color("d6dad3")
const INK := Color("2b3038")
const FAINT := Color("69727a")

var ruled := 0.0 ## Lines at this distance, from line_from down.
var line_from := 0.0


func _init(pad: Vector4 = Vector4(22, 20, 22, 18)) -> void:
	add_theme_stylebox_override("panel", GameTheme._box(Color.TRANSPARENT, 0, pad))
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var edge := PackedVector2Array()
	var n := int(size.x / 9.0)
	for i in n + 1:
		edge.append(Vector2(size.x * i / n, 5.0 * MeshKit.rnd(i, 5, 2)))
	edge.append(Vector2(size.x - 1.5, size.y * 0.6))
	edge.append(size)
	edge.append(Vector2(size.x * 0.4, size.y - 1.5))
	edge.append(Vector2(1, size.y))
	var under := PackedVector2Array()
	for p in edge:
		under.append(p + Vector2(4, 6))
	draw_colored_polygon(under, Color(0, 0, 0, 0.3))
	draw_colored_polygon(edge, SHEET)
	if ruled > 0.0:
		var y := line_from
		while y < size.y - 12:
			draw_line(Vector2(16, y), Vector2(size.x - 16, y), Color(0.42, 0.52, 0.6, 0.22), 1.0)
			y += ruled
