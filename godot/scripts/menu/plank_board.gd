class_name PlankBoard
extends Control
## Boards nailed across the picture, for whatever is written in chalk: pause and settings. Their ends stick out unevenly.

const TALL := 92.0
const WOOD: Array[Color] = [Color("272b34"), Color("2b2f38"), Color("242832"), Color("2d3039")]

var ragged := 34.0 ## How far apart the ends on the right may lie.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP


func _draw() -> void:
	var rows := ceili(size.y / TALL)
	var tall := size.y / maxf(1.0, rows)
	draw_rect(Rect2(0, 0, size.x - ragged - 10.0, size.y), Color("10141b")) # nothing shines through
	for i in rows:
		var end := size.x - ragged * MeshKit.rnd(i, 21)
		plank(self, Rect2(-4, i * tall + 1.5, end + 4, tall - 3.0), i)


## One board: its face, a moonlit upper edge, the grain, and a nail or two at the end.
static func plank(on: CanvasItem, r: Rect2, seed_: int) -> void:
	var tone := WOOD[seed_ % WOOD.size()]
	var bite := 5.0 * MeshKit.rnd(seed_, 31)
	var skew := 7.0 * (MeshKit.rnd(seed_, 32) - 0.5)
	on.draw_colored_polygon([r.position, Vector2(r.end.x + skew, r.position.y), Vector2(r.end.x + skew * 0.3 - bite, r.position.y + r.size.y * 0.45),
		Vector2(r.end.x - skew, r.end.y), Vector2(r.position.x, r.end.y)], tone)
	on.draw_line(r.position, Vector2(r.end.x + skew, r.position.y), Color(GameTheme.MOON, 0.13), 1.5)
	on.draw_line(Vector2(r.position.x, r.end.y - 1), Vector2(r.end.x - skew, r.end.y - 1), Color(0.03, 0.04, 0.06, 0.55), 3.0)
	for g in 5:
		var y := r.position.y + r.size.y * (0.12 + 0.17 * g + 0.08 * MeshKit.rnd(seed_, g, 3))
		var line := PackedVector2Array()
		var from := r.position.x + r.size.x * 0.5 * MeshKit.rnd(seed_, g, 4) * float(g % 2)
		var to := r.end.x - 8.0 - r.size.x * 0.4 * MeshKit.rnd(seed_, g, 5) * float((g + 1) % 2)
		for k in 25:
			var x := lerpf(from, to, k / 24.0)
			line.append(Vector2(x, y + sin(x * 0.006 + seed_ * 2.0 + g) * 4.0))
		on.draw_polyline(line, Color(0.04, 0.05, 0.07, 0.34) if g % 2 else Color(GameTheme.MOON, 0.035), 1.4, true)
	if MeshKit.rnd(seed_, 41) > 0.45: # a knot
		var at := r.position + Vector2(r.size.x * (0.15 + 0.7 * MeshKit.rnd(seed_, 42)), r.size.y * 0.55)
		for k in 3:
			on.draw_set_transform(at, 0.0, Vector2(1.9, 1.0))
			on.draw_arc(Vector2.ZERO, 4.0 + k * 3.5, 0, TAU, 20, Color(0.04, 0.05, 0.07, 0.32 - k * 0.08), 1.5, true)
		on.draw_set_transform(Vector2.ZERO)
	for y: float in [0.24, 0.74]:
		var nail := Vector2(r.end.x - 20.0 - 6.0 * MeshKit.rnd(seed_, 7), r.position.y + r.size.y * y)
		on.draw_circle(nail + Vector2(0.6, 1.2), 3.0, Color(0.03, 0.04, 0.06, 0.8), true, -1, true)
		on.draw_circle(nail, 2.3, Color("66747f"), true, -1, true)
