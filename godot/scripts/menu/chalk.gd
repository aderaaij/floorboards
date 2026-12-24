class_name Chalk
extends RefCounted
## Lines as a hand draws them on wood: they wobble, they skip, and they go over themselves once. Always the same line for
## the same seed, so nothing crawls when a control draws itself again.

const WHITE := Color("e6eef0")


## upto: how much of it is there already, 0 to 1, for a line that is being drawn.
static func line(on: CanvasItem, a: Vector2, b: Vector2, colour: Color, wide: float = 2.4, seed_: int = 0, upto: float = 1.0) -> void:
	var long := a.distance_to(b)
	if long < 1.0 or upto <= 0.0:
		return
	var steps := maxi(2, int(long / 9.0))
	var side := (b - a).orthogonal() / long
	for pass_ in 2:
		var from := a + side * _off(seed_, 0, pass_, long)
		for i in range(1, steps + 1):
			if float(i) / steps > upto + 0.001:
				break
			var to := a.lerp(b, float(i) / steps) + side * _off(seed_, i, pass_, long)
			var press := MeshKit.rnd(seed_, i, pass_ + 4)
			if pass_ == 0:
				on.draw_line(from, to, Color(colour, colour.a * (0.86 + 0.14 * press)), wide * (0.92 + 0.12 * press), true)
				on.draw_circle(to, wide * 0.45, colour, true, -1, true) # no notch where it bends
			elif press > 0.38:
				on.draw_line(from, to, Color(colour, colour.a * 0.45 * press), wide * 0.6, true)
			from = to


static func _off(seed_: int, i: int, pass_: int, long: float) -> float:
	var slow := sin(i * 0.55 + seed_ * 1.7) * minf(1.6, long * 0.008)
	return slow + (MeshKit.rnd(seed_, i, pass_) - 0.5) * 0.9 + pass_ * 1.7


## A ring drawn in one go, whose ends pass each other.
static func ring(on: CanvasItem, mid: Vector2, half: Vector2, colour: Color, wide: float = 2.4, seed_: int = 0, upto: float = 1.0) -> void:
	var steps := maxi(14, int((half.x + half.y) * 0.32))
	var start := -2.1 + MeshKit.rnd(seed_, 1) * 0.8
	var last := Vector2.ZERO
	for i in steps + 1:
		var t := float(i) / steps
		if t > upto + 0.001:
			break
		var turn := start + t * (TAU + 0.45)
		var out := 1.0 + (t - 0.5) * 0.09 + sin(turn * 2.0 + seed_) * 0.02
		var p := mid + Vector2(cos(turn), sin(turn)) * half * out
		if i:
			var press := MeshKit.rnd(seed_, i, 9)
			on.draw_line(last, p, Color(colour, colour.a * (0.8 + 0.2 * press)), wide * (0.85 + 0.25 * press), true)
			on.draw_circle(p, wide * 0.42, Color(colour, colour.a * 0.9), true, -1, true)
		last = p


static func tick(on: CanvasItem, mid: Vector2, size: float, colour: Color, wide: float = 3.0, seed_: int = 0, upto: float = 1.0) -> void:
	line(on, mid + Vector2(-0.5, 0.0) * size, mid + Vector2(-0.12, 0.42) * size, colour, wide, seed_, clampf(upto * 3.0, 0.0, 1.0))
	line(on, mid + Vector2(-0.12, 0.42) * size, mid + Vector2(0.62, -0.55) * size, colour, wide, seed_ + 1, clampf(upto * 1.5 - 0.5, 0.0, 1.0))
