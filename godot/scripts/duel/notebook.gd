class_name Notebook
extends Control
## The searcher's notebook: the grid of one place, with what was learned from the book and what the player thinks. A click
## on a tile goes through the player's own marks. It knows only the book.

signal pointed(tile: Variant) ## A Vector2i under the mouse, or null.
signal marked

enum { NOTHING, HIDER, WOOD }

const PAPER := Color("d3dce0")
const LINE := DuelPaper.LINE
const OWN := Color("20507e") ## Blue pencil, for what the player only thinks.
const CHALK_RED := Color("a3283f")
const OCHRE := Color("7c4d17")
const PALE := Color("1f6a8f")
const STRAW := Color("806419")
const INK := DuelPaper.INK
const GONE := Color("8fa0a9")

var book: SearchBook
var place := ""
var guesses: Dictionary = {} ## Place to {Vector2i: HIDER or WOOD}. Belongs to one searcher.
var lit: Array[Vector2i] = []: ## The tiles the hovered action would go over.
	set(v):
		if v != lit:
			lit = v
			queue_redraw()
var under: Variant = null ## The tile under the mouse.
var room := Vector2(420, 300) ## The most it may take.

var _step := 24.0
var _fresh_since: Dictionary[Vector2i, float] = {} ## New clues, 0 to 1.
var _from := Vector2.ZERO
var _size := Vector2i(9, 12)


func _init() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_exited.connect(func() -> void: _point(null))


func show_place(book_: SearchBook, place_: String, guesses_: Dictionary) -> void:
	book = book_
	place = place_
	guesses = guesses_
	fit()


## What was learned just now jumps up from the page.
func freshen(clues: Array) -> void:
	_fresh_since.clear()
	for c: Dictionary in clues:
		_fresh_since[Vector2i(c.at[0], c.at[1])] = 0.0
	set_process(true)


func _process(dt: float) -> void:
	for t: Vector2i in _fresh_since:
		_fresh_since[t] = minf(1.0, _fresh_since[t] + dt / 1.1)
	if not _fresh_since.values().any(func(v: float) -> bool: return v < 1.0):
		_fresh_since.clear()
		set_process(false)
	queue_redraw()


func fit() -> void:
	_size = Vector2i(BarrelPlace.W, BarrelPlace.H) if place == "barrel" else Vector2i(HaystackPlace.W, HaystackPlace.H)
	_step = floorf(minf(room.x / _size.x, room.y / _size.y))
	custom_minimum_size = Vector2(room.x, _step * _size.y)
	_from = Vector2(floorf((room.x - _step * _size.x) / 2), 0)
	queue_redraw()


func tile_at(p: Vector2) -> Variant:
	var t := Vector2i(((p - _from) / _step).floor())
	return t if has_tile(t) else null


## Is this tile a part of the place, as anybody can see from outside?
func has_tile(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= _size.x or t.y >= _size.y:
		return false
	if place == "barrel":
		return not ((t.x == 0 or t.x == _size.x - 1) and (t.y == 0 or t.y == _size.y - 1))
	return t.y >= 1 and t.y < _size.y - 1 and in_stack(t)


static func in_stack(t: Vector2i) -> bool:
	var s := _whole_stack()
	return s.stack[s.idx(Vector3i(t.x, t.y, 0))] == 1


static var _whole: HaystackState

static func _whole_stack() -> HaystackState: # everybody knows what an untouched stack looks like
	if _whole == null:
		_whole = HaystackPlace.new().new_game() as HaystackState
	return _whole


func rect_of(t: Vector2i) -> Rect2:
	return Rect2(_from + Vector2(t) * _step, Vector2.ONE * _step)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_point(tile_at((e as InputEventMouseMotion).position))
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		var b := e as InputEventMouseButton
		var t: Variant = tile_at(b.position)
		if t == null or not b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		if not guesses.has(place):
			guesses[place] = {}
		var mine: Dictionary = guesses[place]
		var next := (int(mine.get(t, NOTHING)) + 1) % 3 if b.button_index == MOUSE_BUTTON_LEFT else NOTHING
		if next == NOTHING:
			mine.erase(t)
		else:
			mine[t] = next
		marked.emit()
		queue_redraw()
		accept_event()


func _point(t: Variant) -> void:
	if t != under:
		under = t
		pointed.emit(t)
		queue_redraw()


## What the notebook says about a tile.
func words(t: Vector2i) -> String:
	var where := "Row %d, column %d" % [t.y + (1 if place == "barrel" else 0), t.x + (1 if place == "barrel" else 0)]
	var is_: String = book.known[place].get(t, "")
	var text: String = DuelWords.IS.get(is_, "")
	if text == "":
		text = _seen(t)
	var guess: int = guesses.get(place, {}).get(t, NOTHING)
	return "%s: %s%s" % [where, text if text else "you do not know", ["", ". You think: the hider", ". You think: wood"][guess]]


func _seen(t: Vector2i) -> String:
	var o: Dictionary = book.outsides[place]
	var at := [t.x, t.y]
	if place == "barrel":
		if o.hoses.has(at):
			return "a hose, in plain sight"
		if o.walls.has(at):
			return "a wall, in plain sight"
		if o.open.has(at):
			return "air, in plain sight"
		for s: Array in o.surface:
			if s[0] == t.x and s[1] == t.y:
				return "the surface of the wine"
		return ""
	if o.boards.has(at):
		return "a bare board"
	if o.open.has(at) or t.x <= o.carts[0] * DuelHaystack.CART_COLUMNS or t.x > HaystackPlace.W - 2 - o.carts[1] * DuelHaystack.CART_COLUMNS:
		return "gone"
	for h: Array in o.hay:
		if h[0] == t.x and h[1] == t.y:
			return ["looks untouched", "looks a little disturbed", "looks disturbed"][h[2]]
	return ""


# --- Drawing -----------------------------------------------------------------------------------------------------

func _draw() -> void:
	if book == null:
		return
	var o: Dictionary = book.outsides[place]
	for y in _size.y:
		for x in _size.x:
			var t := Vector2i(x, y)
			if has_tile(t):
				var r := rect_of(t)
				draw_rect(r, PAPER)
				draw_rect(r, LINE, false, 1.0)
	if place == "barrel":
		_barrel(o)
	else:
		_stack(o)
	for t in lit:
		if has_tile(t):
			draw_rect(rect_of(t).grow(-0.5), Color(INK, 0.2))
	var known: Dictionary = book.known[place]
	for t: Vector2i in known:
		var pop := _fresh_since.get(t, 1.0) as float
		draw_sign(self, rect_of(t).get_center(), known[t], _step * (1.0 + 1.1 * (1.0 - pop) * (1.0 - pop)))
	for t: Vector2i in _fresh_since: # a ring around what is new
		if known.has(t) and _fresh_since[t] < 1.0:
			DuelPaper.ring(self, rect_of(t).get_center(), _step * 0.72, Color(DuelPaper.RED, 1.0 - _fresh_since[t]), 2.0, minf(1.0, _fresh_since[t] * 2.5))
	var mine: Dictionary = guesses.get(place, {})
	for t: Vector2i in mine:
		_guess(t, mine[t], known.has(t))
	if book.found and not book.history.is_empty() and book.history[-1].reply.film.has("at") and book.here == place:
		var at: Array = book.history[-1].reply.film.at
		draw_sign(self, rect_of(Vector2i(at[0], at[1])).get_center(), "you", _step)
	if under != null:
		draw_rect(rect_of(under).grow(0.5), INK, false, 2.0)


func _barrel(o: Dictionary) -> void:
	for t: Array in o.open:
		draw_rect(rect_of(Vector2i(t[0], t[1])).grow(-1), Color(PALE, 0.2))
	for t: Array in o.surface:
		var r := rect_of(Vector2i(t[0], t[1])).grow(-1)
		var tall: float = r.size.y * t[2] / DuelBarrel.STEPS
		draw_rect(Rect2(r.position.x, r.end.y - tall, r.size.x, tall), Color(CHALK_RED, 0.5))
	for t: Array in o.walls:
		draw_sign(self, rect_of(Vector2i(t[0], t[1])).get_center(), "wood", _step)
	for t: Array in o.hoses:
		draw_sign(self, rect_of(Vector2i(t[0], t[1])).get_center(), "hose", _step)
	# the lid, with the hatch open in it, and the staves
	var top := _from.y + 1.0
	for x in _size.x:
		if not BarrelPlace.HATCH.has(x):
			draw_line(Vector2(_from.x + x * _step, top), Vector2(_from.x + (x + 1) * _step, top), INK, 3.0)


func _stack(o: Dictionary) -> void:
	for h: Array in o.hay:
		if h[2]:
			draw_rect(rect_of(Vector2i(h[0], h[1])).grow(-1), Color(STRAW, 0.2 if h[2] == 1 else 0.55))
	for y in range(1, _size.y - 1):
		for x in _size.x:
			var t := Vector2i(x, y)
			if has_tile(t) and _seen(t) == "gone":
				draw_rect(rect_of(t), GONE)
	for t: Array in o.boards:
		draw_sign(self, rect_of(Vector2i(t[0], t[1])).get_center(), "wood", _step)
	for t: Array in o.holes: # a tick where he stabbed before
		var r := rect_of(Vector2i(t[0], t[1]))
		var c := r.get_center()
		var way := Vector2.DOWN if t[1] == 0 else Vector2.RIGHT if t[0] == 0 else Vector2.LEFT
		draw_line(c - way * _step * 0.2, c + way * _step * 0.25, INK, 2.0, true)
		draw_line(c + way * _step * 0.25, c + (way.orthogonal() - way) * _step * 0.18, INK, 2.0, true)
		draw_line(c + way * _step * 0.25, c + (-way.orthogonal() - way) * _step * 0.18, INK, 2.0, true)
	for k in 2: # the hay that lies at the foot
		for i: int in o.heap[k]:
			var foot := rect_of(Vector2i(0 if k == 0 else _size.x - 1, _size.y - 2))
			draw_circle(Vector2(foot.position.x + _step * (0.2 + 0.2 * i), foot.end.y - 3 - (i % 2) * 4), 3.4, STRAW, true, -1, true)
	var ground := _from.y + (_size.y - 1) * _step
	draw_line(Vector2(_from.x, ground + 1), Vector2(_from.x + _size.x * _step, ground + 1), DuelPaper.FAINT, 2.0)


func _guess(t: Vector2i, what: int, small: bool) -> void:
	var r := rect_of(t)
	var c := r.get_center()
	var s := _step * (0.6 if small else 1.0)
	if small: # beside what is known
		c += Vector2.ONE * _step * 0.2
	draw_rect(r.grow(-2), Color(OWN, 0.8), false, 1.5)
	if what == HIDER:
		draw_circle(c - Vector2(0, s * 0.12), s * 0.15, OWN, true, -1, true)
		draw_arc(c + Vector2(0, s * 0.36), s * 0.26, PI * 1.08, PI * 1.92, 12, OWN, maxf(2.0, s * 0.13), true)
	else:
		for k: float in [-0.13, 0.13]:
			draw_line(c + Vector2(-0.27, k) * s, c + Vector2(0.27, k) * s, OWN, maxf(2.0, s * 0.12), true)


## The same signs as OutsideChalk puts on the place itself.
static func draw_sign(on: CanvasItem, mid: Vector2, what: String, step: float) -> void:
	match what:
		"wine":
			var drop := PackedVector2Array()
			for i in 18:
				var a := TAU * i / 18.0
				var r := 0.2 * (1.0 + 0.95 * pow(maxf(0.0, cos(a)), 7.0))
				drop.append(mid + (Vector2(sin(a), -cos(a)) * r + Vector2(0, 0.08)) * step)
			on.draw_colored_polygon(drop, CHALK_RED)
		"wood":
			for k: float in [-0.15, 0.15]:
				on.draw_rect(Rect2(mid + Vector2(-0.3, k - 0.11) * step, Vector2(0.6, 0.22) * step), OCHRE, false, maxf(1.4, step * 0.06))
		"dry", "hollow":
			on.draw_arc(mid, 0.23 * step, 0, TAU, 20, PALE, maxf(1.6, step * 0.08), true)
		"clear": # the rod went by
			on.draw_line(mid - Vector2(0, 0.42) * step, mid + Vector2(0, 0.42) * step, Color(INK, 0.6), maxf(1.4, step * 0.06), true)
		"loose":
			for i in 3:
				var w := Vector2.from_angle(0.5 + i * PI / 3.0) * 0.24 * step
				on.draw_line(mid - w, mid + w, STRAW, maxf(1.4, step * 0.06), true)
		"soft": # something in this line gave way
			var p := PackedVector2Array()
			for i in 9:
				p.append(mid + Vector2((i / 8.0 - 0.5) * 0.6, sin(i / 8.0 * TAU) * 0.13) * step)
			on.draw_polyline(p, STRAW, maxf(1.5, step * 0.07), true)
		"hose":
			var p := PackedVector2Array()
			for i in 13:
				p.append(mid + Vector2((i / 12.0 - 0.5) * 0.62, sin(i / 12.0 * TAU * 1.5) * 0.11) * step)
			on.draw_polyline(p, STRAW, maxf(1.6, step * 0.08), true)
		"hay":
			on.draw_circle(mid, maxf(1.6, 0.075 * step), INK, true, -1, true)
		"you":
			on.draw_circle(mid, 0.4 * step, GameTheme.LANTERN, true, -1, true)
			for x: float in [-0.12, 0.12]:
				on.draw_circle(mid + Vector2(x, -0.04) * step, 0.055 * step, GameTheme.INK, true, -1, true)
