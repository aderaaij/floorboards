class_name LayerPicker
extends Control
## The block seen from the side corner, slice by slice. The lit slice is the one being worked on.

signal picked(layer: int)

const SLAB := Vector2(78, 14)
const STEP := Vector2(9, -17.5)

var layer := 2:
	set(v):
		layer = v
		queue_redraw()
var depth := 5
var well_layer := 2:
	set(v):
		well_layer = v
		queue_redraw()
var you := 2:
	set(v):
		you = v
		queue_redraw()
var _over := -1


func _init() -> void:
	custom_minimum_size = Vector2(SLAB.x + STEP.x * 4 + 12, 4 * -STEP.y + SLAB.y + 6)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func() -> void:
		_over = -1
		queue_redraw())


func _corner(z: int) -> Vector2:
	return Vector2(2, size.y - SLAB.y - 3) + STEP * z


func _shape(z: int) -> PackedVector2Array:
	var o := _corner(z)
	return [o + Vector2(9, 0), o + Vector2(SLAB.x + 9, 0), o + Vector2(SLAB.x, SLAB.y), o + Vector2(0, SLAB.y)]


func _at(p: Vector2) -> int:
	for z in depth:
		var o := _corner(z)
		if p.y >= o.y - 2 and p.y <= o.y + SLAB.y + 2 and p.x >= o.x - 4 and p.x <= size.x:
			return z
	return -1


func _get_tooltip(_p: Vector2) -> String:
	return "The five layers, the nearest at the bottom" if _over < 0 else "Layer %d" % (_over + 1)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var z := _at((e as InputEventMouseMotion).position)
		if z != _over:
			_over = z
			queue_redraw()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var z := _at((e as InputEventMouseButton).position)
		if z >= 0:
			picked.emit(z)
			accept_event()


func _draw() -> void:
	for z in range(depth - 1, -1, -1):
		var p := _shape(z)
		var on := z == layer
		var front := z < layer or layer < 0
		if on:
			draw_colored_polygon(p, GameTheme.MOON)
		else:
			draw_colored_polygon(p, Color(GameTheme.NIGHT, 0.55) if not front else Color(GameTheme.NIGHT, 0.2))
			p.append(p[0])
			draw_polyline(p, Color(GameTheme.MOON if z == _over else GameTheme.MOON_FAINT, 0.5 if front and z != _over else 1.0), 1.4, true)
		var mid := _corner(z) + Vector2(4.5 + SLAB.x / 2, SLAB.y / 2)
		var ink := GameTheme.INK if on else GameTheme.MOON_DIM
		if z == well_layer: # the well: a small ring
			draw_arc(mid, 3.6, 0, TAU, 14, ink, 1.6, true)
		if z == you:
			draw_circle(mid + Vector2(17, 0), 3.6, Color("4c7488") if on else HiderFigure.COAT, true, -1, true)
		draw_string(GameTheme.SIGN, _corner(z) + Vector2(12, 12), str(z + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
