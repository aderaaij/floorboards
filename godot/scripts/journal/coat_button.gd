class_name CoatButton
extends Control
## A button off a soldier's coat. Every search costs him one. Three kinds: for the morning, for minutes left over, for the dare.
## CoatButton.draw_on can be used by anything that draws.

enum { MORNING, MINUTES, DARE }

const TIN := Color("aebcc4")
const SHADE := Color("6f808b")
const HOLE := Color("1a2430")
const THREAD := Color("e3e7e1")

var kind := MORNING
var earned := false
var chalk := GameTheme.MOON_FAINT ## The colour of the outline of one that is not there yet.
var _pop := 1.0


func _init(kind_: int = MORNING, wide: float = 34.0) -> void:
	kind = kind_
	custom_minimum_size = Vector2(wide, wide)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


## Drops it on the paper after a moment.
func drop(after: float) -> void:
	if Settings.get_value("calm"):
		return
	_pop = 0.0
	var t := create_tween()
	t.tween_interval(after)
	t.tween_method(func(v: float) -> void: _pop = v; queue_redraw(), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.46
	if earned and _pop < 1.0:
		draw_on(self, size / 2, r, kind, false, chalk)
	if not earned or _pop > 0.02:
		draw_on(self, size / 2, r * (lerpf(1.7, 1.0, _pop) if earned else 1.0), kind, earned, chalk)


static func draw_on(ci: CanvasItem, at: Vector2, r: float, kind_: int, earned_: bool, chalk_: Color = GameTheme.MOON_FAINT) -> void:
	if not earned_: # a dashed ring of chalk
		for k in 9:
			ci.draw_arc(at, r * 0.88, TAU * k / 9.0, TAU * (k + 0.62) / 9.0, 5, chalk_, maxf(1.2, r * 0.09), true)
		return
	ci.draw_circle(at + Vector2(r * 0.07, r * 0.13), r, Color(0, 0, 0, 0.28), true, -1.0, true)
	ci.draw_circle(at, r, SHADE, true, -1.0, true)
	ci.draw_circle(at - Vector2(r, r) * 0.045, r * 0.94, TIN, true, -1.0, true)
	if kind_ == MINUTES: # notched round the rim, like a clock
		for k in 12:
			var d := Vector2.from_angle(TAU * k / 12.0)
			ci.draw_line(at + d * r * 0.8, at + d * r * 0.93, SHADE, maxf(1.0, r * 0.08), true)
	else:
		ci.draw_arc(at, r * 0.76, PI * 0.9, PI * 1.75, 20, Color(1, 1, 1, 0.55), maxf(1.0, r * 0.07), true)
		ci.draw_arc(at, r * 0.74, -PI * 0.1, PI * 0.75, 20, Color(SHADE, 0.8), maxf(1.0, r * 0.07), true)
	var holes: Array[Vector2] = [Vector2(-0.22, -0.22), Vector2(0.22, 0.22), Vector2(0.22, -0.22), Vector2(-0.22, 0.22)]
	if kind_ == MORNING:
		holes = [Vector2(-0.22, 0), Vector2(0.22, 0)]
	for h in holes:
		ci.draw_circle(at + h * r, r * 0.12, HOLE, true, -1.0, true)
	if kind_ == DARE: # torn off with the thread still in it
		ci.draw_line(at + holes[0] * r, at + holes[1] * r, THREAD, maxf(1.2, r * 0.11), true)
		ci.draw_line(at + holes[2] * r, at + holes[3] * r, THREAD, maxf(1.2, r * 0.11), true)
		ci.draw_polyline([at + holes[3] * r, at + Vector2(-0.6, 0.62) * r, at + Vector2(-0.72, 1.16) * r], THREAD, maxf(1.2, r * 0.09), true)
