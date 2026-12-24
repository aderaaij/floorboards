extends SceneTree
# args: place count seed. Writes res://../out/<place>_<seed>.jsonl
var rng := RandomNumberGenerator.new()
var last: GameState
var expert := false
const J := Place.Job
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[2])
	expert = a.size() > 4
	var f := FileAccess.open(a[3], FileAccess.WRITE)
	if a[0] == "check": check_real(int(a[1])); f.close(); quit(0); return
	if a[0] == "tests": from_tests(f); f.close(); quit(0); return
	var want := int(a[1])
	var seen := {}
	var made := 0
	var tries := 0
	while made < want and tries < want * 60:
		tries += 1
		var r: Dictionary = {}
		match a[0]:
			"haystack": r = hay_one(seen)
			"barrel": r = barrel_one(seen)
			"well": r = well_one(seen)
		if r.is_empty():
			continue
		made += 1
		f.store_line(JSON.stringify(r))
	f.close()
	print(a[0], " made ", made, " of tries ", tries)
	quit(0)

func ri(a: int, b: int) -> int: return rng.randi_range(a, b)
func chance(p: float) -> bool: return rng.randf() < p

# ---------------------------------------------------------------- haystack
var hay := HaystackPlace.new()
func try_job(pl: Place, s: GameState, job: int, x: int, y: int, z: int = 0) -> GameState:
	var n := pl.apply(s, job, Vector3i(x, y, z))
	return n if n != null else s

func hay_path() -> Array:
	var side: int = ri(0, 2)
	var p: Vector2i
	var d: Vector2i
	if side == 2:
		var x := ri(3, 13)
		var y := 1
		while hay.SHAPE[y - 1][0] > x or hay.SHAPE[y - 1][1] < x: y += 1
		p = Vector2i(x, y); d = Vector2i(0, 1)
	else:
		var y := ri(2, 9)
		p = Vector2i(hay.SHAPE[y - 1][side], y); d = Vector2i(1 if side == 0 else -1, 0)
	var out := [p]
	var n := ri(6, 11) if expert else ri(3, 9)
	while out.size() < n:
		if chance(0.25) and out.size() >= 2:
			d = Vector2i(0, [-1, 1][ri(0, 1)]) if d.y == 0 else Vector2i([-1, 1][ri(0, 1)], 0)
		var q: Vector2i = out[-1] + d
		if q.y < 1 or q.y > 9 or q.x < hay.SHAPE[q.y - 1][0] or q.x > hay.SHAPE[q.y - 1][1] or out.has(q): break
		out.append(q)
	return out

func hay_one(seen: Dictionary) -> Dictionary:
	var s: HaystackState = hay.fresh_night(2)
	s.minutes_total = 40.0; s.minutes_left = 40.0
	var decoy_first := ri(0, 3) if chance(0.3 if expert else 0.6) else 0
	for k in decoy_first: s = hay_decoy(s)
	var path := hay_path()
	if path.size() < (6 if expert else 3): return {}
	for k in path.size():
		if k >= 2: s = try_job(hay, s, J.STUFF, path[k - 2].x, path[k - 2].y)
		var n := hay.apply(s, J.PULL, Vector3i(path[k].x, path[k].y, 0))
		if n == null: return {}
		s = n
	var m := hay.apply(s, J.MOVE, Vector3i(path[-1].x, path[-1].y, 0))
	if m == null: return {}
	s = m
	if s.outside: return {}
	var boards := 0
	if chance(0.6 if expert else 0.35):
		# a board on one or more sides of the seat: pull a tile beside it, put a board there
		for t in ri(1, 3):
			var q: Vector3i = s.seat[ri(0, 1)] + [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,-1,0)][ri(0, 2)]
			if s.seat.has(q) or not s.inside(q): continue
			var b := s
			if b.tile(q) == HaystackState.Tile.HAY: b = try_job(hay, b, J.PULL, q.x, q.y)
			var c := hay.apply(b, J.BOARD, q)
			if c != null: s = c; boards += 1
	if chance(0.75 if expert else 0.5): s = try_job(hay, s, J.COMB, path[0].x, path[0].y)
	var late := ri(0, 3) if chance(0.5) else 0
	for k in late: s = hay_decoy(s)
	while s.carried > 0 and chance(0.6):
		var x := ri(1, 15); var y := ri(1, 9)
		s = try_job(hay, s, J.STUFF, x, y)
		if chance(0.03): break
	var up: bool = path[0].y < 9 and path[1].y > path[0].y
	return hay_record(s, seen, {"entry": "above" if up else "side", "boards": boards, "sameline": int(path[0].x == path[-1].x or path[0].y == path[-1].y)}, int(40 - s.minutes_left))

func hay_record(s: HaystackState, seen: Dictionary, feat: Dictionary, cost: int) -> Dictionary:
	last = s
	if s.outside: return {}
	for side in HaystackSenses.SIDES:
		for n in HaystackSenses.lines(s, side):
			if HaystackSenses.face(s, side, n).seen: return {}
	var key := str(s.grid.hex_encode(), s.loose.hex_encode(), s.combed.hex_encode(), s.seat, s.carried)
	if seen.has(key): return {}
	seen[key] = 1
	var view := PackedInt32Array()
	var marked := 0
	for i in s.marks.size():
		var mk := s.marks[i]
		view.append(0 if mk == 0 else 1 if mk <= 130 else 2)
		if mk > 0: marked += 1
	var out := PackedInt32Array()
	# states: left carts 0..2, right carts 0..2 (3 columns each)
	for gl in 3:
		for gr in 3:
			var t: HaystackState = s.copy()
			var caught := false
			for g in gl: caught = hay_cart(t, "left") or caught
			for g in gr: caught = hay_cart(t, "right") or caught
			for side in HaystackSenses.SIDES:
				for n in HaystackSenses.lines(t, side):
					out.append(-1 if caught else hay_stab(t, side, n))
			for side in HaystackSenses.SIDES:
				for n in HaystackSenses.lines(t, side):
					out.append(-1 if caught else hay_dig(t, side, n))
			var sm := HaystackSenses.scent(t)
			out.append((0 if minf(sm.left, sm.right) > 13.0 else 1 if minf(sm.left, sm.right) > 8.0 else 2) * 2 + (0 if sm.left <= sm.right else 1))
			for side: String in ["left", "right"]:
				var u: HaystackState = t.copy()
				var c := hay_cart(u, side)
				var bare := 0
				if not c:
					for y in range(1, 10):
						var f := HaystackSenses.face(u, side, y)
						if f.at != null and (u.tile(f.at) == HaystackState.Tile.BOARD or u.loose[u.idx(f.at)] == 1): bare += 1
				out.append(-1 if c else bare)
	feat["marked"] = marked
	return {"cost": cost, "air": 999, "view": view, "seat": [s.seat[0].x, s.seat[0].y, 0], "seat2": [s.seat[1].x, s.seat[1].y, 0],
		"feat": feat, "out": out}

func hay_decoy(s: HaystackState) -> HaystackState:
	var side: String = HaystackSenses.SIDES[ri(0, 2)]
	var f := HaystackSenses.face(s, side, ri(1, 15) if side == "above" else ri(1, 9))
	if f.at == null: return s
	var at: Vector3i = f.at
	if s.tile(at) != HaystackState.Tile.HAY: return s
	var n := hay.apply(s, J.PULL, at)
	if n == null: return s
	var b := n
	if chance(0.25):
		var inner: Vector3i = at + HaystackSenses.DIRS[side]
		var p2 := hay.apply(n, J.PULL, inner)
		if p2 != null: b = try_job(hay, p2, J.BOARD, inner.x, inner.y)
	return try_job(hay, b, J.STUFF, at.x, at.y)

func hay_cart(t: HaystackState, side: String) -> bool:
	var x := HaystackSenses.nose(t, side).x
	var d: int = HaystackSenses.DIRS[side].x
	var hit := false
	for k in 3:
		x += d
		if x < 1 or x > 15: continue
		for y in t.height - 1:
			var i := y * t.width + x
			if t.seat.has(Vector3i(x, y, 0)): hit = true
			t.grid[i] = HaystackState.Tile.OPEN; t.loose[i] = 0; t.stack[i] = 0; t.combed[i] = 0
	if hit: return true
	if not HaystackPlace.sag(t): return true
	for sd in HaystackSenses.SIDES:
		for n in HaystackSenses.lines(t, sd):
			if HaystackSenses.face(t, sd, n).seen: return true
	return false

func hay_stab(t: HaystackState, side: String, n: int) -> int:
	var f := HaystackSenses.face(t, side, n)
	if f.at == null: return -2
	var r := HaystackSenses.thrust(t, f.at, HaystackSenses.DIRS[side], 6)
	return -1 if r.hit else 100 + int(r.length) if r.board else int(r.length)

# opens a line 8 tiles deep whatever is in it
func hay_dig(t: HaystackState, side: String, n: int) -> int:
	var f := HaystackSenses.face(t, side, n)
	if f.at == null: return -2
	var p: Vector3i = f.at
	var soft := 0
	for k in 8:
		if not t.inside(p) or t.tile(p) == HaystackState.Tile.GROUND: break
		if t.seat.has(p): return -1
		if t.stack[t.idx(p)] and (t.tile(p) != HaystackState.Tile.HAY or t.loose[t.idx(p)] == 1): soft += 1
		p += HaystackSenses.DIRS[side]
	return soft

# ---------------------------------------------------------------- barrel
var bar := BarrelPlace.new()
const N4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
func room_tiles(s: BarrelState, x0: int, y0: int, w: int, h: int) -> Array:
	var out := []
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			var p := Vector3i(x, y, 0)
			if not s.inside(p): return []
			if y == 0 and s.hatch.has(x): return []
			if s.tile(p) == BarrelState.Tile.OPEN: out.append(Vector2i(x, y))
			elif s.tile(p) == BarrelState.Tile.WALL: return []
	return out

func box(s: BarrelState, tiles: Array, skip: float = 0.0) -> BarrelState:
	for t: Vector2i in tiles:
		for d in N4:
			var q := t + d
			if tiles.has(q): continue
			var p := Vector3i(q.x, q.y, 0)
			if not s.inside(p) or s.tile(p) != BarrelState.Tile.OPEN: continue
			if skip > 0.0 and chance(skip): continue
			var n := bar.apply(s, J.WALL, p)
			if n == null: return null
			s = n
	for k in 8:
		var wet := Vector2i(-1, -1)
		for t: Vector2i in tiles:
			if s.is_wet(Vector3i(t.x, t.y, 0)): wet = t
		if wet.x < 0: break
		var n := bar.apply(s, J.BAIL, Vector3i(wet.x, wet.y, 0))
		if n == null: return null
		s = n
	return s

func barrel_one(seen: Dictionary) -> Dictionary:
	var s: BarrelState = bar.fresh_night(3)
	s.minutes_total = 60.0; s.minutes_left = 60.0
	var w := ri(2, 4); var h := ri(2, 5)
	var x0 := ri(0, 9 - w); var y0 := ri(0, 12 - h)
	if chance(0.5): x0 = [0, 9 - w][ri(0, 1)]
	if chance(0.35): y0 = 12 - h
	var tiles := room_tiles(s, x0, y0, w, h)
	if tiles.size() < 4: return {}
	# rooms need not be rectangles: sometimes a corner tile stays wine
	if chance(0.35) and tiles.size() > 5: tiles.remove_at([0, w - 1][ri(0, 1)])
	s = box(s, tiles)
	if s == null: return {}
	var placed := false
	for k in 12:
		var t: Vector2i = tiles[ri(0, tiles.size() - 1)]
		var n := bar.apply(s, J.MOVE, Vector3i(t.x, t.y, 0))
		if n != null: s = n; placed = true; break
	if not placed or s.at_hatch(): return {}
	var hose := 0
	if chance(0.45):
		var x: int = tiles[ri(0, tiles.size() - 1)].x
		if x in [1, 2, 6, 7]:
			var top := 99
			for t: Vector2i in tiles: if t.x == x: top = mini(top, t.y)
			for y in range(0, top + 1): s = try_job(bar, s, J.HOSE, x, y); 
			hose = 1
	var decoys := 0
	if chance(0.6):
		for k in ri(1, 3):
			if chance(0.6): # a loose wall, mostly where the rod comes
				s = try_job(bar, s, J.WALL, ri(3, 5) if chance(0.7) else ri(0, 8), ri(3, 10)); decoys += 1
			else: # a small empty cell against the staves
				var l := chance(0.5)
				var cell := room_tiles(s, 0 if l else 7, ri(2, 10), 2 if chance(0.5) else 1, 1)
				if not cell.is_empty():
					if not l and cell.size() == 1: cell = [Vector2i(8, cell[0].y)]
					var free := true
					for t: Vector2i in cell:
						if s.seat.has(Vector3i(t.x, t.y, 0)) or s.tile(Vector3i(t.x, t.y, 0)) != BarrelState.Tile.OPEN: free = false
					if free:
						var n := box(s, cell)
						if n != null: s = n; decoys += 1
	if chance(0.2): s = try_job(bar, s, J.BAIL, 4, 1)
	return barrel_record(s, seen, {"tiles": tiles.size(), "hose": hose, "decoys": decoys}, int(60 - s.minutes_left))

func barrel_record(s: BarrelState, seen: Dictionary, feat: Dictionary, cost: int) -> Dictionary:
	last = s
	if s.at_hatch(): return {}
	var key := str(s.grid.hex_encode(), s.hoses.hex_encode(), s.seat, s.wine)
	if seen.has(key): return {}
	seen[key] = 1
	var v := bar_view(s)
	if v.is_empty(): return {}
	var air := bar.air_info(s)
	var out := PackedInt32Array()
	var t := s.copy() as BarrelState
	var caught := false
	for g in 6:
		for x in range(3, 6): # rod
			if caught: out.append(-1); continue
			var y := 0
			while y < 11 and t.tile(Vector3i(x, y, 0)) == BarrelState.Tile.OPEN and not t.seat.has(Vector3i(x, y, 0)): y += 1
			out.append(-1 if t.seat.has(Vector3i(x, y, 0)) else y)
		for x: int in [0, 8]: # knock: hollow or dull
			for y in 12:
				if caught: out.append(-1); continue
				var p := Vector3i(x, y, 0)
				out.append(-2 if t.tile(p) == BarrelState.Tile.STAVE else 1 if t.tile(p) == BarrelState.Tile.OPEN and not t.is_wet(p) else 0)
		for x: int in [0, 8]: # prise a stave, three tiles in
			for y in 12:
				if caught: out.append(-1); continue
				var hit := false; var solid := 0
				for k in 3:
					var p := Vector3i(k if x == 0 else 8 - k, y, 0)
					if t.seat.has(p): hit = true
					if t.tile(p) == BarrelState.Tile.WALL: solid += 1
				out.append(-1 if hit else solid)
		for x in range(3, 6): # chop down through one column
			var hit := caught
			for y in 12: if t.seat.has(Vector3i(x, y, 0)): hit = true
			out.append(-1 if hit else 0)
		# pour ten tiles
		if caught: out.append(-1); continue
		var got := bar_pour(t)
		var nv := bar_view(t)
		if nv.is_empty(): caught = true; out.append(-1)
		else: out.append((got * 100 + nv[0]) * 10 + mini(nv[1], 9))
	feat["col"] = s.seat[0].x; feat["row"] = s.seat[0].y
	return {"cost": cost, "air": 999 if air.vented else air.minutes, "view": v, "seat": [s.seat[0].x, s.seat[0].y, 0], "seat2": [s.seat[0].x + 1, s.seat[0].y - 1, 0],
		"feat": feat, "out": out}

func bar_view(s: BarrelState) -> PackedInt32Array: # empty: the player is in sight
	var sn := BarrelSenses.seen_from_hatch(s)
	var hoses := 0
	for i in sn:
		if s.seat.has(s.pos(i)): return PackedInt32Array()
		if s.hoses[i] and s.units(i) <= BarrelState.DAMP: hoses = 1
	var level := 0
	var y := 0
	while y < 12 and s.tile(Vector3i(4, y, 0)) == BarrelState.Tile.OPEN and not s.is_wet(Vector3i(4, y, 0)): y += 1
	level = y * 4 + (roundi((1.0 - s.wine[y * 9 + 4]) * 4.0) if y < 12 else 0)
	return PackedInt32Array([level, mini(BarrelSenses.bare_walls(s, sn).size(), 5), hoses])

func bar_pour(t: BarrelState) -> int:
	var src := BarrelSearch.new(t, [] as Array[Dictionary])._tap_source()
	if src.is_empty(): return 0
	var wine := BarrelWine.new(t)
	var n := wine.node(t.idx(src[-1]))
	if n < 0: return 0
	var got := 0
	for k in 10:
		got += wine.draw(n, BarrelState.UNIT)
		wine.settle()
	t.wine = wine.to_tiles()
	return roundi(got / float(BarrelState.UNIT))

# ---------------------------------------------------------------- well
const DIR5: Array[Vector3i] = [Vector3i(-1,0,0), Vector3i(1,0,0), Vector3i(0,0,-1), Vector3i(0,0,1), Vector3i(0,1,0)]
func wapply(s: GameState, job: int, p: Vector3i) -> GameState:
	return Sim.apply(s, job as Sim.Job, p)

func well_one(seen: Dictionary) -> Dictionary:
	var s := Sim.new_game()
	s.night = 5
	s.minutes_total = 70.0; s.minutes_left = 70.0
	var dir := ri(0, 4)
	var row := ri(10, 11)
	var p := Vector3i(20, row if dir < 4 else 11, 2)
	var tun: Array[Vector3i] = []
	var d := DIR5[dir]
	var n := ri(2, 9)
	for k in n * 4:
		if tun.size() >= n: break
		if tun.size() >= 1 and chance(0.45): d = DIR5[ri(0, 4)] if chance(0.85) else Vector3i(0, -1, 0)
		var q := p + d
		if tun.has(q) or (q.x == 20 and q.z == 2 and dir < 4) or q.y <= 8: continue
		if s.inside(q) and s.tile(q) == Sim.Tile.STONE and chance(0.8): continue
		var t := wapply(s, J.DIG, q)
		if t == null: continue
		s = t; tun.append(q)
		if not (chance(0.35) and tun.size() > 2): p = q # sometimes widen instead of going on
	if tun.size() < 2: return {}
	var goal: Vector3i = tun[-1] if chance(0.6) else tun[ri(1, tun.size() - 1)]
	var m := wapply(s, J.MOVE, goal)
	if m == null: return {}
	s = m
	var covers := 0
	if chance(0.8):
		for k in ri(1, 2):
			var c := wapply(s, J.CLAY if chance(0.7) else J.BOARDS, tun[ri(0, mini(2, tun.size() - 1))])
			if c != null: s = c; covers += 1
	var vent := 0
	if chance(0.4):
		var tg: Vector2i = Yard.BUSHES[ri(0, 1)] if chance(0.85) else Vector2i(ri(12, 28), ri(0, 4))
		var v := pipe_to(s, tg)
		if v != null: s = v; vent = 1
	var decoys := 0
	if chance(0.5):
		for k in ri(1, 2):
			var dd := ri(0, 3)
			var q := Vector3i(20, ri(10, 11), 2) + DIR5[dd]
			var t := wapply(s, J.DIG, q)
			if t == null: continue
			decoys += 1; s = t
			if chance(0.6):
				var c := wapply(s, J.CLAY if chance(0.6) else J.BOARDS, q)
				if c != null: s = c
	if chance(0.3) and s.spoil > 0:
		var c := wapply(s, J.SCATTER, Vector3i.ZERO)
		if c != null: s = c
	return well_record(s, seen, {"dir": dir, "covers": covers, "vent": vent, "decoys": decoys, "tun": tun.size()}, int(70 - s.minutes_left))

func well_record(s: GameState, seen: Dictionary, feat: Dictionary, cost: int) -> Dictionary:
	last = s
	var bottom := Senses.shaft_bottom(s.grid, s.well)
	for y in range(7, bottom + 1):
		var line: Array[Vector3i] = []
		if Senses.sight_line(s.grid, s.depth, Vector3i(20, y, 2), s.player, line): return {}
	var key := str(s.grid.hex_encode().md5_text(), s.player, s.spoil)
	if seen.has(key): return {}
	seen[key] = 1
	var view := PackedInt32Array()
	for k in 5: view.append(mouth(s, k, bottom))
	view.append(bottom)
	view.append(mini(s.spoil / 2, 6))
	var bare := Vector3i(-1, 0, 0)
	for z in 5:
		for x in 40:
			if s.tile(Vector3i(x, 7, z)) == Sim.Tile.PIPE and not s.bushes.has(Vector2i(x, z)) and bare.x < 0: bare = Vector3i(x, 7, z)
	view.append(bare.x)
	var out := PackedInt32Array()
	for k in 5: # push on, 6 levels each
		var dist := walk(s, k, bottom)
		for l in range(1, 7):
			var far := 0; var n_in := 0
			for i: int in dist:
				if dist[i] <= 4 * l: n_in += 1
				else: far = maxi(far, 1)
			var pi := s.idx(s.player)
			out.append(-1 if dist.has(pi) and dist[pi] <= 4 * l else -2 if n_in == 0 and far == 0 else n_in * 2 + far)
	for x in range(10, 35): # rod from the lawn, 9 deep
		for z in 5:
			var tok := 0
			for y in range(7, 16):
				var q := Vector3i(x, y, z)
				if x == 20 and z == 2: break
				if q == s.player: tok = -1; break
				var t := s.tile(q)
				if t == Sim.Tile.STONE: break
				if t == Sim.Tile.OPEN: tok = y; break
				if t == Sim.Tile.PIPE: tok = 100 + y; break
			out.append(tok)
	for b in Yard.BUSHES: out.append(int(s.tile(Vector3i(b.x, 7, b.y)) == Sim.Tile.PIPE))
	var mouths: Array[Vector3i] = []
	for b in Yard.BUSHES: mouths.append(Vector3i(b.x, 7, b.y))
	mouths.append(bare)
	for q in mouths: # smoke down a pipe
		if q.x < 0: out.append(-2); continue
		if s.tile(q) != Sim.Tile.PIPE: out.append(0); continue
		var sp := Senses.space_at(s, s.idx(q))
		out.append(-1 if sp.open.has(s.idx(s.player)) else 1)
	var field := SmokeField.new(s, Vector3i(20, bottom, 2), 1)
	field.burn(250)
	out.append(-1 if field.peak >= SmokeField.COUGH else smoking(s, field))
	if field.peak < SmokeField.COUGH: field.burn(350)
	out.append(-1 if field.peak >= SmokeField.COUGH else smoking(s, field))
	var air := Sim.air_info(s)
	return {"cost": cost, "air": 999 if air.vented else air.minutes, "view": view, "seat": [s.player.x, s.player.y, s.player.z], "seat2": [s.player.x, s.player.y, s.player.z],
		"feat": feat, "out": out}

func smoking(s: GameState, field: SmokeField) -> int:
	var lv := field.levels(); var n := 0
	for z in 5:
		for x in 40:
			var q := Vector3i(x, 7, z)
			if s.tile(q) == Sim.Tile.PIPE and lv[s.idx(q)] > 0.05: n = x
	return n

func mouth(s: GameState, k: int, bottom: int) -> int:
	var best := 0
	for y in (range(9, bottom + 1) if k < 4 else [bottom]):
		var q: Vector3i = Vector3i(20, y, 2) + DIR5[k]
		var steps := 0
		while s.inside(q) and s.tile(q) == Sim.Tile.OPEN and steps < 6:
			q += DIR5[k]; steps += 1
		var t := s.tile(q) if s.inside(q) else Sim.Tile.STONE
		var c := 4 if t == Sim.Tile.BOARDS else (5 if steps > 0 else 6) if t == Sim.Tile.CLAY else mini(steps, 3)
		best = maxi(best, c)
	return best

func walk(s: GameState, k: int, bottom: int) -> Dictionary:
	var dist := {}
	var buckets: Array[Array] = []
	for i in 80: buckets.append([])
	for y in (range(7, bottom + 1) if k < 4 else [bottom]):
		var q := Vector3i(20, y, 2) + DIR5[k]
		push(s, q, 0, dist, buckets)
	for c in 60:
		var at := 0
		while at < buckets[c].size():
			var q: Vector3i = buckets[c][at]; at += 1
			if dist[s.idx(q)] < c: continue
			for d in Senses.NEIGHBOURS:
				var r := q + d
				if r.x == 20 and r.z == 2 and r.y <= bottom: continue
				push(s, r, c, dist, buckets)
	return dist

func push(s: GameState, q: Vector3i, c: int, dist: Dictionary, buckets: Array[Array]) -> void:
	if not s.inside(q) or q.y < 7: return
	var t := s.tile(q)
	var w := 1 if t == Sim.Tile.OPEN else 4 if t == Sim.Tile.BOARDS or t == Sim.Tile.CLAY else -1
	if w < 0: return
	var i := s.idx(q)
	if dist.has(i) and dist[i] <= c + w: return
	dist[i] = c + w
	if c + w < 80: buckets[c + w].append(q)

func pipe_to(s: GameState, target: Vector2i) -> GameState:
	var goal := Vector3i(target.x, 7, target.y)
	var best := {}
	var prev := {}
	var buckets: Array[Array] = []
	for i in 90: buckets.append([])
	best[s.player] = 0; buckets[0].append(s.player)
	for c in 60:
		for q: Vector3i in buckets[c]:
			if best[q] < c: continue
			if q == goal:
				var path := []
				while s.tile(q) != Sim.Tile.OPEN: path.append(q); q = prev[q]
				path.reverse()
				for r: Vector3i in path:
					s = wapply(s, J.PIPE, r)
					if s == null: return null
				return s
			for d in Senses.NEIGHBOURS:
				var r: Vector3i = q + d
				if not s.inside(r) or r.y < 7 or (r.y == 7 and r != goal): continue
				var t := s.tile(r)
				var w := 3 if t == Sim.Tile.DIRT else 6 if t == Sim.Tile.STONE else 0 if t == Sim.Tile.OPEN and not (r.x == 20 and r.z == 2) else -1
				if w < 0 or (best.has(r) and best[r] <= c + w): continue
				best[r] = c + w; prev[r] = q
				if w == 0: buckets[c].append(r)
				else: buckets[c + w].append(r)
	return null

# ---------------------------------------------------------------- against the real search, and the hideouts of the tests
func from_tests(f: FileAccess) -> void:
	var h: RefCounted = load("res://tests/haystacks.gd").new()
	for nm in ["straight_down","foot_bend","combed_side","further_down","beside_foot","low","deep_bend","decoys","boarded","middle","more_decoys","low_right","bend_right","no_change"]:
		var r := hay_record(h.get(nm), {}, {"name": nm}, 0)
		if not r.is_empty(): r["place"] = "haystack"; f.store_line(JSON.stringify(r))
		else: print("not usable ", nm)
	var b: RefCounted = load("res://tests/barrels.gd").new()
	for nm in ["corner","tap_corner","false_floor","under_lid","air_hose","wider","tap_hose","tall","two_rooms","tall_at_tap"]:
		var r := barrel_record(b.get(nm), {}, {"name": nm}, 0)
		if not r.is_empty(): r["place"] = "barrel"; f.store_line(JSON.stringify(r))
		else: print("not usable ", nm)
	var w: RefCounted = load("res://tests/hideouts.gd").new()
	for nm in ["one_board","back_corner","up_bend","false_floor","two_boards","clay_room","crack_dip","vent","big_room","deep_dip","swap_for_clay"]:
		var r := well_record(w.get(nm), {}, {"name": nm}, 0)
		if not r.is_empty(): r["place"] = "well"; f.store_line(JSON.stringify(r))
		else: print("not usable ", nm)

func check_real(n: int) -> void:
	var bad := [0, 0, 0]; var did := [0, 0, 0]; var found := [0, 0, 0]
	while did[0] < n:
		last = null
		if hay_one({}).is_empty(): continue
		var s: HaystackState = last
		s.night = 2; s.visit = 0
		did[0] += 1
		var want := false
		var t: HaystackState = s
		for a in hay.stabs_for(t, 1):
			var side: String = HaystackSenses.DIRS.find_key(a.dir)
			var k := hay_stab(t, side, a.from.x if side == "above" else a.from.y)
			if k == -1 or k >= 100: want = true; break
		var real := hay.run_search(s).found
		# a bare board is also found by the look
		for sd in HaystackSenses.SIDES:
			for m in HaystackSenses.lines(s, sd):
				var fc := HaystackSenses.face(s, sd, m)
				if fc.at != null and s.tile(fc.at) == HaystackState.Tile.BOARD: want = true
		found[0] += int(real)
		if real != want: bad[0] += 1
	while did[1] < n:
		last = null
		var r := barrel_one({})
		if r.is_empty(): continue
		var s: BarrelState = last
		s.night = 3; s.visit = 0
		var res := bar.run_search(s)
		if res.kind == "air": continue
		did[1] += 1
		# pour 40, look level 6, poke 3..5
		var out: PackedInt32Array = r.out
		var want := false
		for g in 4:
			var p := out[g * 55 + 54]
			if p == -1 or p / 1000 < 10: want = true
		if not want:
			var t := s.copy() as BarrelState
			for g in 4: bar_pour(t)
			var v := bar_view(t)
			if v.is_empty() or v[1] > 0 or v[2] > 0: want = true
			for x in range(3, 6):
				var y := 0
				while y < 12 and t.tile(Vector3i(x, y, 0)) == BarrelState.Tile.OPEN and not t.is_wet(Vector3i(x, y, 0)): y += 1
				if y > 6: want = true
			for k in 3: if out[4 * 55 + k] != 11: want = true
		found[1] += int(res.found)
		if res.found != want: bad[1] += 1
	while did[2] < n:
		last = null
		var r := well_one({})
		if r.is_empty(): continue
		var s: GameState = last
		s.night = 3; s.visit = 0; s.spoil = 0
		var res := Sim.run_search(s)
		if res.kind == "air": continue
		did[2] += 1
		var want: bool = r.out[r.out.size() - 2] == -1 or r.view[7] >= 0
		found[2] += int(res.found)
		if res.found != want: bad[2] += 1
	print("checked ", did, " found by the real search ", found, " different answer ", bad)
