class_name Touch
extends RefCounted
## The one switch for phones and tablets. Everything that differs there asks Touch.on, or Touch.compact when it is about the
## little room on a phone. On a computer both are false, and nothing in this folder is ever made.
##
## On a Mac it can be tried with "-- --touch", or "-- --touch=ipad" and the other names in SHAPES: a mouse is a finger then.
## An app exported with the feature "touch" begins like that by itself.

## What the window is made like when it is tried on a computer: points, and what notch and home bar take from each side
## (left, top, right, bottom). Landscape.
const SHAPES: Dictionary[String, Array] = {
	"iphone": [Vector2(874, 402), Vector4(62, 0, 62, 20)], # 16 Pro, 17 and 18 Pro
	"max": [Vector2(956, 440), Vector4(62, 0, 62, 20)],
	"small": [Vector2(812, 375), Vector4(50, 0, 50, 21)], # 12 and 13 mini
	"se": [Vector2(667, 375), Vector4.ZERO],
	"duo": [Vector2(951, 669), Vector4(0, 0, 0, 20)], # opened; as reported, not measured
	"duo-closed": [Vector2(678, 466), Vector4(0, 0, 0, 20)],
	"ipad": [Vector2(1210, 834), Vector4(0, 24, 0, 20)],
	"ipad13": [Vector2(1376, 1032), Vector4(0, 24, 0, 20)],
	"mini": [Vector2(1133, 744), Vector4(0, 24, 0, 20)],
}
const FINGER := 44.0 ## Points. Nothing that is to be touched may be smaller, by Apple's guidelines.
const LEAST := Vector2(1309, 800) ## The least room in which the interface of the computer fits, in its own units.
const LEAST_PHONE := Vector2(760, 400) ## And that of the phone.


class Bus extends RefCounted:
	signal changed ## Another size, or another safe area.


static var bus := Bus.new()
static var _shape := "iphone" ## Must stand before the next line, which may change it.
static var on := _asked()
static var compact := false ## The phone's own layout. Decided when a scene begins, see settle().
static var point := 1.0 ## How many points one unit of the interface is.
static var margins := Vector4.ZERO ## Left, top, right, bottom, in units: here only the picture goes.

static var _safe := Rect2i()


static func _asked() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--touch="):
			_shape = a.trim_prefix("--touch=") if SHAPES.has(a.trim_prefix("--touch=")) else "iphone"
			return true
		if a == "--touch":
			return true
	return is_device() or OS.has_feature("touch")


## Really a phone or a tablet, and not a window that plays one.
static func is_device() -> bool:
	return OS.has_feature("mobile")


## For tests: as if it had been started like that. "" is a computer again.
static func pretend(shape: String) -> void:
	on = shape != ""
	_shape = shape if on else "iphone"
	if not on:
		compact = false
		point = 1.0
		margins = Vector4.ZERO


static func shape() -> Vector2:
	return SHAPES[_shape][0]


## Called by a scene before it makes its interface: which of the two layouts it gets, for as long as it lasts.
static func settle(w: Window) -> void:
	if on:
		compact = is_phone(_points(w))
		fit(w)


## The window became one for the other layout: an iPad has windows of any size.
static func outgrown(w: Window) -> bool:
	return on and is_phone(_points(w)) != compact


static func is_phone(points: Vector2) -> bool:
	return points.x < 1100.0 or points.y < 700.0


## Points in one unit of the interface. Never more than one, so that the words are as large as they were drawn or smaller, and
## as many as it takes for everything to fit.
static func per_unit(points: Vector2, phone: bool) -> float:
	var room := LEAST_PHONE if phone else LEAST
	return minf(minf(0.92 if phone else 1.0, points.x / room.x), points.y / room.y)


static func _points(w: Window) -> Vector2:
	var px := Vector2(w.size)
	return lying(px / (maxf(1.0, DisplayServer.screen_get_scale()) if is_device() else maxf(1.0, minf(px.x, px.y)) / shape().y))


## A phone may begin upright, and is turned before anybody sees it. It counts as lying down from the start: what is made in that
## moment would keep the wrong size. A tablet can have a window that is higher than wide.
static func lying(points: Vector2) -> Vector2:
	return Vector2(points.y, points.x) if points.y > points.x and points.x < 600.0 else points


static func fit(w: Window) -> void:
	if not on:
		return
	var points := _points(w)
	point = per_unit(points, compact)
	w.content_scale_factor = 1.0
	w.content_scale_size = Vector2i((points / point).round())
	var by := Vector2(w.size) / (points / point)
	if (points.x > points.y) != (w.size.x > w.size.y): # still upright: the margins come with the turn
		margins = Vector4.ZERO
	elif is_device():
		_safe = DisplayServer.get_display_safe_area()
		margins = _inside(_safe, w.size, by)
	else:
		margins = SHAPES[_shape][1] / point
	bus.changed.emit()


## The safe area can come later than the size, and it changes when the phone is turned round or unfolded.
static func look_again(w: Window) -> void:
	if on and is_device() and DisplayServer.get_display_safe_area() != _safe:
		fit(w)


static func _inside(safe: Rect2i, size: Vector2i, by: Vector2) -> Vector4:
	return Vector4(maxf(0.0, safe.position.x) / by.x, maxf(0.0, safe.position.y) / by.y,
		maxf(0.0, size.x - safe.end.x) / by.x, maxf(0.0, size.y - safe.end.y) / by.y)


## The least a control may measure, in units.
static func finger() -> float:
	return ceilf(FINGER / point)


## The margins, and never less than this.
static func inset(least: float) -> Vector4:
	return Vector4(maxf(margins.x, least), maxf(margins.y, least), maxf(margins.z, least), maxf(margins.w, least))


## How much of the bottom belongs to the buttons there.
static func dock() -> float:
	return Hud.DOCK if not on else finger() + 6.0 + inset(8.0).w if compact else Hud.DOCK + margins.w


## Everything that can be pressed is made large enough for a finger, by whoever made it. And there are no tooltips: they would
## come up under the finger.
static func roomy(n: Node) -> void:
	var b := n as BaseButton
	if b == null or b is AnswerCard:
		return
	if not b.has_meta("roomy") or b.custom_minimum_size != b.get_meta("roomy"): # as whoever made it wants it
		b.set_meta("wanted", b.custom_minimum_size)
	b.custom_minimum_size = (b.get_meta("wanted") as Vector2).max(Vector2(finger(), finger()))
	b.set_meta("roomy", b.custom_minimum_size)
	b.size = b.size.max(b.custom_minimum_size)
	b.tooltip_text = ""


## A finger can become another number of units, when the window gets another shape.
static func roomy_again(n: Node) -> void:
	roomy(n)
	for c in n.get_children(true):
		roomy_again(c)


## Whether the screen may go dark by itself. Not while something is shown that nobody touches.
static func keep_awake(yes: bool) -> void:
	if on and is_device() and DisplayServer.screen_is_kept_on() != yes:
		DisplayServer.screen_set_keep_on(yes)


## The same words for somebody without a mouse.
static func words(text: String) -> String:
	if not on or text == "":
		return text
	for w: Array in [["Point here", "Tap here"], ["Point at what he will do", "Tap a line of what he will do"], ["Point at what they will do", "Tap a line of what they will do"],
			["Point at a line", "Tap a line"], ["Click", "Tap"], ["Q and E step through them.", "Nearer and Further in step through them."],
			["Press space or click to hurry", "Tap to hurry"], ["\n" + HayCrawl.TIP, ""], ["Hold {key}", "Keep a finger on the picture"], ["Hold Space", "Keep a finger on the picture"]]:
		text = text.replace(w[0], w[1])
	return text
