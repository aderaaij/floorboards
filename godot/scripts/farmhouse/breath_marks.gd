class_name BreathMarks
extends Control
## What cannot be seen in the dark under the floor: over each of the three a ring that closes as their cough comes, and under
## everything the one breath that they all hold.

var visit: Visit
var where: Callable ## The number of somebody below, to a place on the screen.
var him: Callable ## Where he is on the screen.
var low := INF ## Nothing is drawn further down than this: there are the answers.
var ring := 0.0 ## Of the answer that is waited for, or 0.
var ring_at := Vector2.ZERO


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if visit == null:
		return
	for i in visit.folk.size():
		var f := visit.folk[i]
		var out: Vector2 = where.call(i)
		# Whoever is outside the picture keeps the ring, at the edge, with a point that shows the way.
		var at := out.clamp(Vector2(46 + Touch.margins.x, 90), Vector2(size.x - 46 - Touch.margins.z, minf(low - 30.0, size.y - 90)))
		var coming: bool = f.state == &"coughing"
		var quiet: bool = not visit.hears(i) # under a noise, or far away in a blanket: nobody hears it
		coming = coming and not quiet
		var ink := GameTheme.MOON if coming else GameTheme.MOON_DIM
		if quiet:
			ink = Color(ink, 0.4)
		draw_arc(at, 17.0, 0, TAU, 32, Color(GameTheme.NIGHT, 0.75), 7.0, true)
		draw_arc(at, 17.0, -PI / 2, -PI / 2 + TAU * float(f.cough), 32, ink, 5.0 if coming else 3.0, true)
		if at.distance_to(out) > 40.0:
			var way := (out - at).normalized()
			draw_colored_polygon(PackedVector2Array([at + way * 36.0, at + way * 25.0 + way.orthogonal() * 7.0, at + way * 25.0 - way.orthogonal() * 7.0]), ink)
		if coming:
			var push := (float(f.cough) - Visit.COMING) / (1.0 - Visit.COMING)
			draw_arc(at, 23.0 + 10.0 * (1.0 - push), 0, TAU, 32, Color(GameTheme.MOON, push), 2.0, true)
	var mid := Vector2(size.x / 2, size.y - (34 if not Touch.compact else 11) - Touch.margins.w)
	var long := 360.0
	var low := visit.hold < Visit.SHORT # and only then: from here on letting go is heard
	draw_rect(Rect2(mid.x - long / 2 - 2, mid.y - 6, long + 4, 12), Color(GameTheme.NIGHT, 0.8))
	draw_rect(Rect2(mid.x - long / 2 * visit.hold, mid.y - 4, long * visit.hold, 8), Color("d58b8b") if low else GameTheme.MOON if visit.holding else GameTheme.MOON_FAINT)
	for side: float in [-1.0, 1.0]: # the line for it
		var x := mid.x + side * long / 2 * Visit.SHORT
		draw_line(Vector2(x, mid.y - 11), Vector2(x, mid.y + 11), Color(GameTheme.NIGHT, 0.9), 5.0)
		draw_line(Vector2(x, mid.y - 10), Vector2(x, mid.y + 10), Color("d58b8b") if low else GameTheme.MOON, 2.0)
	if ring > 0.0:
		draw_arc(ring_at, 20.0, 0, TAU, 40, Color(GameTheme.NIGHT, 0.7), 8.0, true)
		draw_arc(ring_at, 20.0, -PI / 2, -PI / 2 + TAU * ring, 40, GameTheme.MOON, 5.0, true)
