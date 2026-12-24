extends SceneTree
# Whole yards for ../yard.ts. Runs inside a copy of the game (it needs rules/duel):
#   Godot --headless --path <copy> --script res://yards.gd -- <count> <seed> <out.jsonl> [minutes]
# One line per yard: where the hider is, how both places look, and what every action would answer in every state of the place.
# Two things are left out: a dig loosens hay for later stabs, and the repeats a player is not allowed.
var rng := RandomNumberGenerator.new()
const J := Place.Job
const N4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
var total := 44.0
var db := DuelBarrel.new()
var dh := DuelHaystack.new()
var feat := {}

func ri(a: int, b: int) -> int: return rng.randi_range(a, b)
func chance(p: float) -> bool: return rng.randf() < p
func v3(x: int, y: int) -> Vector3i: return Vector3i(x, y, 0)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[1])
	if a.size() > 3: total = float(a[3])
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	var made := 0; var tries := 0
	var none := {"barrel": table_barrel(Duel.new_yard().places.barrel, false), "haystack": table_hay(Duel.new_yard().places.haystack, false)}
	f.store_line(JSON.stringify({"untouched": none}))
	while made < int(a[0]) and tries < int(a[0]) * 200:
		tries += 1
		feat = {"bait": "none", "in": 0}
		var y := build()
		if y == null or not Duel.hidden(y).ok: continue
		made += 1
		feat.jobs = y.jobs.filter(func(j: PackedInt32Array) -> bool: return j[0] != J.MOVE).size()
		var air: Dictionary = Duel.place(y.here).rules().air_info(y.place())
		var seat: Vector3i = y.place().player
		f.store_line(JSON.stringify({"where": y.here, "cost": total - y.minutes_left, "air": 999 if air.vented else air.minutes, "seat": [seat.x, seat.y],
			"feat": feat, "barrel": table_barrel(y.places.barrel, y.here == "barrel"), "haystack": table_hay(y.places.haystack, y.here == "haystack")}))
	f.close()
	print("made ", made, " of ", tries)
	quit(0)

func build() -> YardState:
	var y := Duel.new_yard()
	y.minutes_left = total; y.minutes_total = total
	for id in Duel.PLACES: y.places[id].minutes_left = total; y.places[id].minutes_total = total
	var where: String = Duel.PLACES[ri(0, 1)]
	var other: String = "haystack" if where == "barrel" else "barrel"
	if chance(0.65):
		if y.here != other: y = Duel.walk(y, other)
		var keep := total - ri(3, 22)
		feat.bait = ["scrap", "hollow", "whole"][ri(0, 2)]
		var before := y.minutes_left
		for k in 6:
			if y.minutes_left <= keep: break
			var n := bait_hay(y, feat.bait) if other == "haystack" else bait_barrel(y, feat.bait)
			if n != null: y = n
			if feat.bait == "whole" and n != null: break
		if y.jobs.size() <= 1 or y.minutes_left == before: return null
		if y.minutes_left < total - 24: return null
		feat.baitcost = before - y.minutes_left
	if y.here != where: y = Duel.walk(y, where)
	if y == null: return null
	y = hide_hay(y) if where == "haystack" else hide_barrel(y)
	return y

func att(y: YardState, job: int, x: int, yy: int) -> YardState:
	var n := Duel.apply(y, job, v3(x, yy))
	return n if n != null else y

# ---------------------------------------------------------------- haystack
func hay_path(least: int, most: int) -> Array:
	var side: int = ri(0, 2)
	var p: Vector2i; var d: Vector2i
	if side == 2:
		var x := ri(3, 13); var y := 1
		while HaystackPlace.SHAPE[y - 1][0] > x or HaystackPlace.SHAPE[y - 1][1] < x: y += 1
		p = Vector2i(x, y); d = Vector2i(0, 1)
	else:
		var y := ri(2, 9)
		p = Vector2i(HaystackPlace.SHAPE[y - 1][side], y); d = Vector2i(1 if side == 0 else -1, 0)
	var out := [p]
	var n := ri(least, most)
	while out.size() < n:
		if chance(0.25) and out.size() >= 2: d = Vector2i(0, [-1, 1][ri(0, 1)]) if d.y == 0 else Vector2i([-1, 1][ri(0, 1)], 0)
		var q: Vector2i = out[-1] + d
		if q.y < 1 or q.y > 9 or q.x < HaystackPlace.SHAPE[q.y - 1][0] or q.x > HaystackPlace.SHAPE[q.y - 1][1] or out.has(q): break
		out.append(q)
	return out

func tunnel(y: YardState, path: Array, comb: float) -> YardState:
	for k in path.size():
		if k >= 2: y = att(y, J.STUFF, path[k - 2].x, path[k - 2].y)
		y = Duel.apply(y, J.PULL, v3(path[k].x, path[k].y))
		if y == null: return null
	y = Duel.apply(y, J.MOVE, v3(path[-1].x, path[-1].y))
	if y == null or (y.place() as HaystackState).outside: return null
	if chance(comb): y = att(y, J.COMB, path[0].x, path[0].y)
	return y

func hide_hay(y: YardState) -> YardState:
	for k in (ri(1, 3) if chance(0.35) else 0): y = scrap_hay(y); feat.in += 1
	var path := hay_path(3, 11)
	if path.size() < 3: return null
	y = tunnel(y, path, 0.65)
	if y == null: return null
	if chance(0.35):
		for t in ri(1, 2):
			var s: HaystackState = y.place()
			var q: Vector3i = s.seat[ri(0, 1)] + [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, -1, 0)][ri(0, 2)]
			if s.seat.has(q) or not s.inside(q): continue
			var b := y
			if s.tile(q) == HaystackState.Tile.HAY: b = att(b, J.PULL, q.x, q.y)
			var c := Duel.apply(b, J.BOARD, q)
			if c != null: y = c; feat.board = true
	for k in (ri(1, 4) if chance(0.5) else 0): y = scrap_hay(y); feat.in += 1
	for k in 30:
		if (y.place() as HaystackState).carried == 0 or chance(0.05): break
		y = att(y, J.STUFF, ri(1, 15), ri(1, 9))
	return y

func scrap_hay(y: YardState) -> YardState:
	var side: String = HaystackSenses.SIDES[ri(0, 2)]
	var f := HaystackSenses.face(y.place(), side, ri(1, 15) if side == "above" else ri(1, 9))
	if f.at == null: return y
	var at: Vector3i = f.at
	var n := Duel.apply(y, J.PULL, at)
	if n == null: return y
	if chance(0.3):
		var inner: Vector3i = at + HaystackSenses.DIRS[side]
		var p2 := Duel.apply(n, J.PULL, inner)
		if p2 != null: n = att(p2, J.BOARD, inner.x, inner.y) if chance(0.5) else p2
	return att(n, J.STUFF, at.x, at.y)

func bait_hay(y: YardState, kind: String) -> YardState:
	if kind == "scrap": return scrap_hay(y)
	var path := hay_path(2, 4) if kind == "hollow" else hay_path(4, 9)
	if path.size() < 2: return null
	return tunnel(y, path, 0.3)

# ---------------------------------------------------------------- barrel
func room_tiles(s: BarrelState, x0: int, y0: int, w: int, h: int) -> Array:
	var out := []
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			var p := v3(x, y)
			if not s.inside(p) or (y == 0 and s.hatch.has(x)) or s.tile(p) == BarrelState.Tile.WALL: return []
			if s.tile(p) == BarrelState.Tile.OPEN: out.append(Vector2i(x, y))
	return out

func box(y: YardState, tiles: Array) -> YardState:
	for t: Vector2i in tiles:
		for d in N4:
			var q := t + d
			var s: BarrelState = y.place()
			if tiles.has(q) or not s.inside(v3(q.x, q.y)) or s.tile(v3(q.x, q.y)) != BarrelState.Tile.OPEN: continue
			y = Duel.apply(y, J.WALL, v3(q.x, q.y))
			if y == null: return null
	for k in 8:
		var wet := Vector2i(-1, -1)
		for t: Vector2i in tiles:
			if (y.place() as BarrelState).is_wet(v3(t.x, t.y)): wet = t
		if wet.x < 0: break
		y = Duel.apply(y, J.BAIL, v3(wet.x, wet.y))
		if y == null: return null
	return y

func room(y: YardState, big: bool) -> Array: # [yard, tiles]
	var w := ri(2, 4 if big else 2); var h := ri(2, 5 if big else 3)
	var x0 := ri(0, 9 - w); var y0 := ri(0, 12 - h)
	if chance(0.5): x0 = [0, 9 - w][ri(0, 1)]
	if chance(0.35): y0 = 12 - h
	var tiles := room_tiles(y.place(), x0, y0, w, h)
	if tiles.size() < 4: return []
	if chance(0.35) and tiles.size() > 5: tiles.remove_at([0, w - 1][ri(0, 1)])
	y = box(y, tiles)
	return [] if y == null else [y, tiles]

func hide_barrel(y: YardState) -> YardState:
	for k in (1 if chance(0.25) else 0): y = scrap_barrel(y); feat.in += 1
	var r := room(y, true)
	if r.is_empty(): return null
	y = r[0]
	var tiles: Array = r[1]
	var placed := false
	for k in 12:
		var t: Vector2i = tiles[ri(0, tiles.size() - 1)]
		var n := Duel.apply(y, J.MOVE, v3(t.x, t.y))
		if n != null: y = n; placed = true; break
	if not placed or (y.place() as BarrelState).at_hatch(): return null
	if chance(0.5):
		var x: int = tiles[ri(0, tiles.size() - 1)].x
		if x in [1, 2, 6, 7]:
			var top := 99
			for t: Vector2i in tiles: if t.x == x: top = mini(top, t.y)
			for yy in range(0, top + 1): y = att(y, J.HOSE, x, yy)
			feat.hose = true
	for k in (ri(1, 3) if chance(0.6) else 0): y = scrap_barrel(y); feat.in += 1
	if chance(0.2): y = att(y, J.BAIL, 4, 1)
	return y

func scrap_barrel(y: YardState) -> YardState:
	if chance(0.55): return att(y, J.WALL, ri(3, 5) if chance(0.7) else ri(0, 8), ri(3, 10))
	return cell(y)

func cell(y: YardState) -> YardState:
	var l := chance(0.5)
	var c := room_tiles(y.place(), 0 if l else 7, ri(2, 10), 2 if chance(0.5) else 1, 1)
	if c.is_empty(): return y
	if not l and c.size() == 1: c = [Vector2i(8, c[0].y)]
	for t: Vector2i in c:
		if (y.place() as BarrelState).seat.has(v3(t.x, t.y)) or (y.place() as BarrelState).tile(v3(t.x, t.y)) != BarrelState.Tile.OPEN: return y
	var n := box(y, c)
	return n if n != null else y

func bait_barrel(y: YardState, kind: String) -> YardState:
	if kind == "scrap":
		return att(y, J.WALL, ri(3, 5) if chance(0.7) else ri(0, 8), ri(1, 10)) if chance(0.7) else att(y, J.BAIL, 4, 1)
	if kind == "hollow": return cell(y)
	var r := room(y, false)
	return null if r.is_empty() else r[0]

# ---------------------------------------------------------------- what every action would answer. -1 found, -2 not possible
func table_barrel(b: BarrelState, occ: bool) -> Dictionary:
	var out := PackedInt32Array()
	var t: BarrelState = b
	var caught := false
	for g in 6:
		for m: String in ["rod", "knock", "prise", "chop"]:
			for at: Array in db.aims(m):
				out.append(-1 if caught else tok(db.perform(t, occ, m, at), m))
		if caught: out.append(-1); continue
		var r := db.perform(t, occ, "pour", null)
		t = r.state; caught = r.found
		var v := view_barrel(t)
		out.append(-1 if caught else (int(r.film.got) * 60 + v[0]) * 20 + v[1] * 2 + v[2])
	return {"view": view_barrel(b), "out": out}

func view_barrel(b: BarrelState) -> PackedInt32Array:
	var o := db.outside(b, false)
	var s: Array = o.surface[0] if o.surface else [0, 12, 0]
	return PackedInt32Array([s[1] * 4 + 4 - s[2], mini(o.walls.size(), 5), int(not o.hoses.is_empty())])

func tok(r: Dictionary, m: String) -> int:
	if r.found: return -1
	var dry := 0; var wood := 0; var soft := 0
	for c: Dictionary in r.clues: dry += int(c.is == "dry"); wood += int(c.is == "wood")
	match m:
		"rod": return r.film.depth
		"knock": return ["wine", "dry", "wood"].find(r.film.is)
		"prise": return wood * 4 + dry
		"chop": return wood * 16 + dry
		"stab": return ["hay", "wood", "out"].find(r.film.end) * 1000 + r.film.length * 20 + r.film.soft
		"dog": return r.film.level * 2 + int(r.film.side == "right")
		"dig": return r.film.wood * 20 + r.film.soft
	return -2

func table_hay(h: HaystackState, occ: bool) -> Dictionary:
	var out := PackedInt32Array()
	for gl in 3:
		for gr in 3:
			var t := h; var caught := false
			for g in gl + gr:
				if caught: break
				var r := dh.perform(t, occ, "cart", "left" if g < gl else "right")
				t = r.state; caught = r.found
			var o := dh.outside(t, occ)
			for m: String in ["stab", "dig"]:
				for at: Array in dh.aims(m):
					out.append(-1 if caught else -2 if dh.aim_problem(o, m, at) != "" else tok(dh.perform(t, occ, m, at), m))
			out.append(-1 if caught else tok(dh.perform(t, occ, "dog", null), "dog"))
			for side: String in ["left", "right"]:
				if caught: out.append(-1); continue
				if (gl if side == "left" else gr) == 2: out.append(-2); continue
				var r := dh.perform(t, occ, "cart", side)
				if r.found: out.append(-1); continue
				var clear := 0
				var w := dh.outside(r.state, false)
				for k: Array in w.hay: clear += int(k[2] == 2)
				out.append((mini(r.film.wood, 9) * 60 + mini(r.film.soft, 59)) * 10 + mini(clear + w.boards.size(), 9))
	var view := PackedInt32Array(); view.resize(170)
	var o := dh.outside(h, false)
	for k: Array in o.hay: view[k[1] * 17 + k[0]] = k[2]
	for k: Array in o.open: view[k[1] * 17 + k[0]] = 3
	for k: Array in o.boards: view[k[1] * 17 + k[0]] = 4
	view[0] = o.heap[0]; view[16] = o.heap[1]
	return {"view": view, "out": out}
