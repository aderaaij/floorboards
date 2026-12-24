class_name DuelNight
extends RefCounted
## A night in the country, drawn, for behind the card between two players. It knows nothing: not the yard, not the places, not
## the match. It covers the whole window, and it is the same every time.


## turned: the moon and the farm on the other side, for the player whose words stand on the right.
static func draw(on: CanvasItem, size: Vector2, ground: float, turned: bool) -> void:
	var w := size.x
	var h := size.y
	on.draw_rect(Rect2(Vector2.ZERO, size), DuelCover.DARK) # nothing shines through
	var x := func(part: float) -> float: return w * (1.0 - part if turned else part)
	var top := Color("0c1420")
	var low := Color("22384a")
	const BANDS := 10
	for i in BANDS:
		var a := float(i) / BANDS
		var b := float(i + 1) / BANDS
		var ca := top.lerp(low, a * a)
		var cb := top.lerp(low, b * b)
		on.draw_polygon([Vector2(0, a * ground), Vector2(w, a * ground), Vector2(w, b * ground), Vector2(0, b * ground)], [ca, ca, cb, cb])
	for i in 90:
		var p := Vector2(MeshKit.rnd(i, 1) * w, pow(MeshKit.rnd(i, 2), 1.4) * ground * 0.74)
		on.draw_circle(p, 0.7 + MeshKit.rnd(i, 3) * 0.9, Color(GameTheme.MOON, 0.16 + 0.4 * MeshKit.rnd(i, 4)), true, -1, true)
	var moon := Vector2(x.call(0.79), h * 0.17)
	for i in 14:
		on.draw_circle(moon, h * (0.27 - i * 0.0165), Color(GameTheme.MOON, 0.0085), true, -1, true)
	on.draw_circle(moon, h * 0.041, Color("c3d0d6"), true, -1, true)
	on.draw_circle(moon + Vector2(h * 0.012, -h * 0.008), h * 0.007, Color("a9b9c2"), true, -1, true)
	on.draw_circle(moon + Vector2(-h * 0.013, h * 0.011), h * 0.01, Color("aebdc5"), true, -1, true)
	for r in 3: # hills
		var line := PackedVector2Array([Vector2(0, ground + 2)])
		for i in 41:
			var t := i / 40.0
			line.append(Vector2(t * w, ground - h * (0.17 - r * 0.052) - h * (sin(t * 7.0 + r * 2.1) * 0.024 + sin(t * 15.0 + r * 4.0) * 0.009)))
		line.append(Vector2(w, ground + 2))
		on.draw_colored_polygon(line, [Color("1d2f3f"), Color("18273a").lerp(Color("14212e"), 0.5), Color("121d29")][r])
	# a farm far away, with everybody in bed
	var dark := Color("0f1822")
	var u := h * 0.03
	for b: Array in [[0.60, 3.2, 1.5, 1.4], [0.655, 2.0, 2.2, 1.2], [0.71, 4.0, 1.7, 1.7]]:
		var at := Vector2(x.call(b[0]), ground - h * 0.055)
		var half: float = b[1] * u * 0.5
		var wall: float = b[2] * u
		var roof: float = b[3] * u
		on.draw_colored_polygon([at + Vector2(-half, u), at + Vector2(-half, -wall), at + Vector2(-half * 0.72, -wall - roof), at + Vector2(half * 0.72, -wall - roof), at + Vector2(half, -wall), at + Vector2(half, u)], dark)
		on.draw_line(at + Vector2(-half * 0.72, -wall - roof), at + Vector2(half * 0.72, -wall - roof), Color(GameTheme.MOON, 0.2), 1.4, true)
	for i in 9: # poplars along the road
		var at := Vector2(x.call(0.84 + i * 0.021), ground - h * 0.03)
		var tall := h * (0.075 + 0.03 * MeshKit.rnd(i, 7))
		on.draw_colored_polygon([at + Vector2(-tall * 0.1, 4), at + Vector2(-tall * 0.13, -tall * 0.5), at + Vector2(0, -tall), at + Vector2(tall * 0.13, -tall * 0.5), at + Vector2(tall * 0.1, 4)], dark)
	# the meadow
	on.draw_polygon([Vector2(0, ground), Vector2(w, ground), Vector2(w, h), Vector2(0, h)], [Color("15222a"), Color("15222a"), Color("0b1118"), Color("0b1118")])
	for i in 150:
		var deep := MeshKit.rnd(i, 11)
		var at := Vector2(MeshKit.rnd(i, 12) * w, lerpf(ground + 2, h, deep * deep))
		var tall := h * lerpf(0.008, 0.03, deep)
		for k in 3:
			on.draw_line(at + Vector2(k * 3.0 - 3.0, 0), at + Vector2((k - 1) * 6.0, -tall * (0.7 + 0.3 * MeshKit.rnd(i, k))), Color("29404a", 0.75 - deep * 0.3), 1.4, true)
	# quiet behind the words
	for i in 24:
		var a := i / 24.0
		var b := (i + 1) / 24.0
		var f := func(t: float) -> Color: return Color(DuelCover.DARK, 0.62 * (1.0 - smoothstep(0.3, 0.62, 1.0 - t if turned else t)))
		DuelCover.draw_part(on, Rect2(a * w, 0, (b - a) * w, h), f.call(a), f.call(b))
