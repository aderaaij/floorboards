class_name HideoutMap
extends RefCounted
## A hideout laid open on paper, with the way of whoever searched it. For the result, when there is nothing left to hide.

const WINE := Color("8f2c40")
const HAY := Color("c0ac70")
const LOOSE := Color("dccb93")
const DARK := Color("26323f")
const WOOD := Color("6e4a26")


static func grid(id: String) -> Vector2:
	return Vector2(BarrelPlace.W, BarrelPlace.H) if id == "barrel" else Vector2(HaystackPlace.W, HaystackPlace.H - 1)


static func _step(r: Rect2, g: Vector2) -> float:
	return minf(r.size.x / (g.x + 2.4), r.size.y / (g.y + 1.0))


## Draws the place where the hider hid.
static func place(on: CanvasItem, r: Rect2, s: DuelStory) -> void:
	var id := s.hideout()
	var g := grid(id)
	var step := _step(r, g)
	var from := r.get_center() - g * step * 0.5
	if id == "barrel":
		_barrel(on, s.yards[0].places[id] as BarrelState, from, step)
	else:
		_stack(on, s.yards[0].places[id] as HaystackState, from, step)


## Over it, the hider and the searcher's way. shown: 0 to 1, how much of the way is there already.
static func way(on: CanvasItem, r: Rect2, s: DuelStory, shown := 1.0) -> void:
	var id := s.hideout()
	var g := grid(id)
	var step := _step(r, g)
	var from := r.get_center() - g * step * 0.5
	var half := Vector2(0.5, 0.5)
	var mine: Array[int] = []
	for k in s.history.size():
		if s.history[k].action.place == id and not s.path(k).is_empty():
			mine.append(k)
	for i in mine.size():
		var k := mine[i]
		var part := clampf(shown * mine.size() - i, 0.0, 1.0)
		if part <= 0.0:
			continue
		var p := s.path(k)
		var last: bool = s.history[k].reply.found
		var hot := last or k == s.nearest
		var ink := DuelPaper.RED if hot else Color("ffffff")
		if p.line:
			var a: Vector2 = from + p.from * step
			var b: Vector2 = from + (p.from as Vector2).lerp(p.to, part) * step
			on.draw_line(a, b, Color(DARK, 0.75), maxf(5.0, step * 0.3), true)
			on.draw_line(a, b, ink, maxf(2.4, step * 0.15), true)
			var side: Vector2 = (p.along as Vector2).orthogonal() * step * 0.24
			on.draw_colored_polygon([b + p.along * step * 0.34, b - side, b + side], ink)
		else:
			for t: Vector2i in p.went:
				on.draw_rect(Rect2(from + Vector2(t) * step, Vector2.ONE * step).grow(-1.0), Color(ink, 0.3 * part), false, 1.4)
	for q: Vector2i in DuelStory.seats(s.yards[0]).slice(0, 1):
		var tiles := DuelStory.seats(s.yards[0])
		var mid := Vector2.ZERO
		for t in tiles:
			mid += (Vector2(t) + half) / tiles.size()
		DuelFaces.head(on, from + mid * step, step * 0.78, s.owner.index)
		if s.found and shown >= 1.0:
			DuelPaper.ring(on, from + mid * step, step * 1.45, DuelPaper.RED, 3.0)
	if not s.found and s.nearest >= 0 and shown >= 1.0 and not s.links[s.nearest].is_empty():
		var link := s.links[s.nearest]
		DuelPaper.ring(on, from + (Vector2(link[0]) + half) * step, step * 0.8, DuelPaper.RED, 2.4)


static func _barrel(on: CanvasItem, b: BarrelState, from: Vector2, step: float) -> void:
	var w := b.width * step
	var h := b.height * step
	for side: float in [0.0, 1.0]: # the staves bulge
		var p := PackedVector2Array()
		for i in 13:
			var t := i / 6.0 - 1.0
			var out := (0.75 - 0.55 * t * t) * step
			p.append(from + Vector2(-out if side == 0.0 else w + out, (t + 1.0) * h * 0.5))
		on.draw_polyline(p, WOOD, step * 0.3, true)
	on.draw_line(from + Vector2(0, h + step * 0.12), from + Vector2(w, h + step * 0.12), WOOD, step * 0.3, true)
	for x in b.width:
		if not b.hatch.has(x):
			on.draw_line(from + Vector2(x * step, -step * 0.1), from + Vector2((x + 1) * step, -step * 0.1), WOOD, step * 0.28)
	for i in b.grid.size():
		var t := b.pos(i)
		var r := Rect2(from + Vector2(t.x, t.y) * step, Vector2.ONE * (step + 0.4))
		if b.grid[i] == BarrelState.Tile.STAVE:
			continue
		on.draw_rect(r, DARK)
		if b.grid[i] == BarrelState.Tile.WALL:
			on.draw_rect(r.grow(-1.0), Color("b28a56"))
			for k in 3:
				on.draw_line(r.position + Vector2(1, step * (0.25 + k * 0.27)), r.position + Vector2(step - 1, step * (0.25 + k * 0.27)), WOOD, 1.2)
		else:
			var full := b.wine[i]
			if full > 0.02:
				on.draw_rect(Rect2(r.position.x, r.end.y - r.size.y * full, r.size.x, r.size.y * full), WINE)
	for line in b.hose_lines():
		var p := PackedVector2Array()
		for i in line:
			var t := b.pos(i)
			p.append(from + (Vector2(t.x, t.y) + Vector2(0.5, 0.5)) * step)
		if p.size() > 1:
			on.draw_polyline(p, Color("d6bb7a"), step * 0.24, true)


static func _stack(on: CanvasItem, h: HaystackState, from: Vector2, step: float) -> void:
	for i in h.grid.size():
		var t := h.pos(i)
		var what := h.grid[i]
		if what == HaystackState.Tile.GROUND or (what == HaystackState.Tile.OPEN and not h.stack[i]):
			continue
		var r := Rect2(from + Vector2(t.x, t.y) * step, Vector2.ONE * (step + 0.4))
		match what:
			HaystackState.Tile.OPEN:
				on.draw_rect(r, DARK)
			HaystackState.Tile.BOARD:
				on.draw_rect(r, DARK)
				on.draw_rect(r.grow(-1.0), Color("b28a56"))
				for k in 2:
					on.draw_line(r.position + Vector2(1, step * (0.35 + k * 0.3)), r.position + Vector2(step - 1, step * (0.35 + k * 0.3)), WOOD, 1.2)
			_:
				var loose := h.loose[i] == 1
				on.draw_rect(r, LOOSE if loose else HAY)
				for k in 4:
					var c := r.position + Vector2(MeshKit.rnd(i, k, 1), MeshKit.rnd(i, k, 2)) * step
					var a := MeshKit.rnd(i, k, 3) * TAU if loose else (MeshKit.rnd(i, k, 3) - 0.5) * 0.4
					var d := Vector2.from_angle(a) * step * 0.24
					on.draw_line((c - d).clamp(r.position, r.end), (c + d).clamp(r.position, r.end), Color("8d7634", 0.8 if loose else 0.55), 1.1, true)
	var ground := from.y + (h.height - 1) * step
	on.draw_line(Vector2(from.x - step, ground + 1.5), Vector2(from.x + (h.width + 1) * step, ground + 1.5), DuelPaper.INK, 2.4, true)
