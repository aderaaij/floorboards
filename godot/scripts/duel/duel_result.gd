class_name DuelResult
extends Control
## After the reveal: who won, how it stands between the two, both hideouts on paper with the way of the searcher through them,
## and a few awards. It is all public by now.

signal landed(what: int) ## A sheet falls on the table: 0 and 1 the maps, 2 and on the awards.

const WAIT := 0.55 ## Until the first sheet.
const EVERY := 0.5
const GROW := 1.4 ## Until the searcher's way is on its map.

var title := ""
var note := ""
var people: Array[DuelWho] = []
var stories: Array[DuelStory] = []
var awards: Array[Dictionary] = []
var wins: Array[int] = [0, 0]
var draws := 0
var _time := 0.0
var _fell := 0
var _sheets: Array[DuelCover.Layer] = [] ## The maps, then the awards. They are drawn once, and only moved when they fall.
var _rests: Array[float] = [] ## Where each lies in the end.
var _ways: Array[DuelCover.Layer] = [] ## The searcher's way over a map, which grows.


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	resized.connect(_lay_out)


func open(at_once: bool) -> void:
	_time = 99.0 if at_once else 0.0
	_fell = 99 if at_once else 0
	visible = true
	var words := PackedStringArray([title, note])
	for a in awards:
		words.append("%s: %s. %s" % [a.title, a.who.title, a.proof])
	accessibility_name = " ".join(words)
	_lay_out()
	set_process(true)


func close() -> void:
	visible = false
	stories = []
	awards = []
	_lay_out()
	set_process(false)


func _process(dt: float) -> void:
	_time += dt
	while _fell < _sheets.size() and _time > WAIT + _fell * EVERY + 0.18:
		landed.emit(_fell)
		_fell += 1
	_place()
	for i in _ways.size():
		if _way(i) > 0.0 and _way(i) - dt / GROW < 1.0: # once more when it is there
			_ways[i].queue_redraw()
	if _time > WAIT + _sheets.size() * EVERY + 0.3 + GROW + 0.5: # everything lies still
		set_process(false)


## How much of the searcher's way is on map i.
func _way(i: int) -> float:
	return maxf(0.0, (_time - WAIT - i * EVERY - 0.3) / GROW)


func _place() -> void:
	for n in _sheets.size():
		var down := clampf((_time - WAIT - n * EVERY) / 0.22, 0.0, 1.0)
		_sheets[n].visible = down > 0.0
		_sheets[n].position.y = _rests[n] - (1.0 - down) * 40.0


func _scale() -> float:
	return clampf(size.y / 796.0, 0.62, 1.5)


func _lay_out() -> void:
	for s in _sheets:
		remove_child(s)
		s.queue_free()
	_sheets.clear()
	_rests.clear()
	_ways.clear()
	queue_redraw()
	if not visible:
		return
	var k := _scale()
	var edge := 40.0 * k
	var room := size.x - edge * 2
	var top := 154.0 * k
	var tall := size.y - top - 10 * k
	var notes := 148.0 * k if not awards.is_empty() else 0.0
	var map_tall := tall - notes - (14.0 * k if notes > 0.0 else 0.0)
	for i in stories.size():
		var w := (room - 20 * k) / 2
		var r := Rect2(0, 0, w, map_tall)
		var s := stories[i]
		var sheet := _sheet(Rect2(edge + i * (w + 20 * k), top, w, map_tall), func(on: Control) -> void: _map(on, r, s, i, k))
		var way := DuelCover.Layer.new(func(on: Control) -> void: HideoutMap.way(on, _map_room(r, s, k), s, minf(1.0, _way(i))))
		sheet.add_child(way)
		_ways.append(way)
	for i in awards.size():
		var w := (room - 20 * k * (awards.size() - 1)) / awards.size()
		w = minf(w, 460 * k)
		var from := edge + (room - w * awards.size() - 20 * k * (awards.size() - 1)) / 2
		var r := Rect2(0, 0, w, notes - 8 * k)
		var a := awards[i]
		var n := stories.size() + i
		_sheet(Rect2(Vector2(from + i * (w + 20 * k), top + map_tall + 14 * k + (i % 2) * 5 * k), r.size), func(on: Control) -> void: _award(on, r, a, n, k))
	_place()


func _sheet(r: Rect2, paint: Callable) -> DuelCover.Layer:
	var l := DuelCover.Layer.new(paint)
	add_child(l)
	l.position = r.position
	l.size = r.size
	_sheets.append(l)
	_rests.append(r.position.y)
	return l


func _draw() -> void:
	var dark := Color(DuelCover.DARK, 0.86) # behind the words; the yard is there below them
	var thin := Color(DuelCover.DARK, 0.36)
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.42), Vector2(0, size.y * 0.42)], [dark, dark, thin, thin])
	draw_rect(Rect2(0, size.y * 0.42, size.x, size.y * 0.58), thin)
	var k := _scale()
	var edge := 40.0 * k
	var room := size.x - edge * 2
	var big := int(92 * k)
	while big > 30 and GameTheme.SIGN.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > room * 0.56:
		big -= 2
	draw_string(GameTheme.SIGN, Vector2(edge, 104 * k), title, HORIZONTAL_ALIGNMENT_LEFT, -1, big, GameTheme.MOON)
	if note != "":
		draw_string(GameTheme.TEXT, Vector2(edge + 3, 134 * k), note, HORIZONTAL_ALIGNMENT_LEFT, room * 0.6, int(clampf(18 * k, 14, 24)), GameTheme.MOON)
	_score(Rect2(size.x - edge - 330 * maxf(k, 0.8), 58 * maxf(k, 0.86), 330 * maxf(k, 0.8), 84 * k), k)


func _score(r: Rect2, k: float) -> void:
	if people.size() < 2:
		return
	var h := 38.0 * maxf(k, 0.8)
	for i in 2:
		var y := r.position.y + i * h
		var name_: String = people[i].title
		DuelFaces.head(self, Vector2(r.position.x + h * 0.4, y + h * 0.5), h * 0.33, i)
		var letters := int(h * 0.58)
		draw_string(GameTheme.SIGN, Vector2(r.position.x + h * 0.95, y + h * 0.7), name_, HORIZONTAL_ALIGNMENT_LEFT, 150 * maxf(k, 0.8), letters, GameTheme.MOON)
		var from := r.position.x + h * 0.95 + 158 * maxf(k, 0.8)
		if wins[i] > 0 and wins[i] <= 10:
			DuelPaper.tally(self, wins[i], Vector2(from, y + h * 0.2), h * 0.56, GameTheme.MOON)
		else:
			draw_string(GameTheme.SIGN, Vector2(from, y + h * 0.7), str(wins[i]) if wins[i] else "–", HORIZONTAL_ALIGNMENT_LEFT, -1, letters, GameTheme.MOON if wins[i] else GameTheme.MOON_FAINT)


func _foot(r: Rect2, s: DuelStory, k: float) -> PackedStringArray:
	var says := "%s: %s." % [s.searcher.title, "found %s with %s left" % [s.owner.object(), DuelWords.minutes(s.left)]] if s.found else "%s: nobody found. %s" % [s.searcher.title, s.closest()]
	return DuelPaper.lines(says, r.size.x - 32 * k, _small(k))


static func _small(k: float) -> int:
	return int(clampf(15 * k, 13, 21))


## Where on its sheet the hideout is drawn.
func _map_room(r: Rect2, s: DuelStory, k: float) -> Rect2:
	var top := 20 * k + int(clampf(21 * k, 15, 30))
	return Rect2(Vector2(12 * k, top), Vector2(r.size.x - 24 * k, r.size.y - top - _foot(r, s, k).size() * _small(k) * 1.35 - 14 * k))


func _map(on: Control, r: Rect2, s: DuelStory, n: int, k: float) -> void:
	DuelPaper.sheet(on, r, n + 3)
	var letters := int(clampf(21 * k, 15, 30))
	var small := _small(k)
	on.draw_string(GameTheme.SIGN, Vector2(16 * k, 12 * k + letters), "%s in %s" % [s.owner.title, DuelWords.THE[s.hideout()]], HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.6, letters, DuelPaper.INK)
	on.draw_string(GameTheme.TEXT_STRONG, Vector2(r.size.x * 0.6, 12 * k + letters), "%s to build" % DuelWords.minutes(s.built_in()), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x * 0.4 - 16 * k, small, DuelPaper.FAINT)
	var rows := _foot(r, s, k)
	for i in rows.size():
		DuelPaper.hand(on, rows[i], Vector2(16 * k, r.size.y - 12 * k - (rows.size() - 1 - i) * small * 1.35), small, DuelPaper.RED if s.found else DuelPaper.INK, 9999, n + i)
	HideoutMap.place(on, _map_room(r, s, k), s)


func _award(on: Control, r: Rect2, a: Dictionary, n: int, k: float) -> void:
	DuelPaper.sheet(on, r, n * 5, DuelPaper.SHEET.lightened(0.06))
	var letters := int(clampf(24 * k, 16, 34))
	var small := int(clampf(16 * k, 13, 22))
	DuelFaces.head(on, Vector2(30 * k, 36 * k), 17 * k, a.who.index)
	on.draw_string(GameTheme.SIGN, Vector2(56 * k, 31 * k), a.title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 64 * k, letters, DuelPaper.RED)
	on.draw_string(GameTheme.TEXT_STRONG, Vector2(56 * k, 50 * k), "goes to %s" % a.who.object(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 64 * k, small - 1, DuelPaper.FAINT)
	var rows := DuelPaper.lines(a.proof, r.size.x - 34 * k, small)
	for i in rows.size():
		DuelPaper.hand(on, rows[i], Vector2(17 * k, 78 * k + i * small * 1.36), small, DuelPaper.INK, 9999, n + i)
