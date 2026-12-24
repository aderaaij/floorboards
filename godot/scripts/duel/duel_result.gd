class_name DuelResult
extends Control
## After the reveal: who won, how it stands between the two, both hideouts on paper with the way of the searcher through them,
## and a few awards. It is all public by now.

signal landed(what: int) ## A sheet falls on the table: 0 and 1 the maps, 2 and on the awards.

const WAIT := 0.55 ## Until the first sheet.
const EVERY := 0.5

var title := ""
var note := ""
var people: Array[DuelWho] = []
var stories: Array[DuelStory] = []
var awards: Array[Dictionary] = []
var wins: Array[int] = [0, 0]
var draws := 0
var _time := 0.0
var _fell := 0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func open(at_once: bool) -> void:
	_time = 99.0 if at_once else 0.0
	_fell = 99 if at_once else 0
	visible = true
	var words := PackedStringArray([title, note])
	for a in awards:
		words.append("%s: %s. %s" % [a.title, a.who.title, a.proof])
	accessibility_name = " ".join(words)
	queue_redraw()


func close() -> void:
	visible = false
	stories = []
	awards = []


func _process(dt: float) -> void:
	if not visible or _time > 12.0:
		return
	_time += dt
	while _fell < stories.size() + awards.size() and _time > WAIT + _fell * EVERY + 0.18:
		landed.emit(_fell)
		_fell += 1
	queue_redraw()


## 0 while a sheet is not there, 1 when it lies still.
func _down(n: int) -> float:
	return clampf((_time - WAIT - n * EVERY) / 0.22, 0.0, 1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(DuelCover.DARK, 0.84))
	var k := clampf(size.y / 796.0, 0.62, 1.5)
	var edge := 40.0 * k
	var room := size.x - edge * 2
	# who won
	var big := int(92 * k)
	while big > 30 and GameTheme.SIGN.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > room * 0.56:
		big -= 2
	draw_string(GameTheme.SIGN, Vector2(edge, 104 * k), title, HORIZONTAL_ALIGNMENT_LEFT, -1, big, GameTheme.MOON)
	if note != "":
		draw_string(GameTheme.TEXT, Vector2(edge + 3, 134 * k), note, HORIZONTAL_ALIGNMENT_LEFT, room * 0.6, int(clampf(18 * k, 14, 24)), GameTheme.MOON_DIM)
	_score(Rect2(size.x - edge - 330 * maxf(k, 0.8), 58 * maxf(k, 0.86), 330 * maxf(k, 0.8), 84 * k), k)
	var top := 154.0 * k
	var tall := size.y - top - 10 * k
	var notes := 148.0 * k if not awards.is_empty() else 0.0
	var map_tall := tall - notes - (14.0 * k if notes > 0.0 else 0.0)
	for i in stories.size():
		var w := (room - 20 * k) / 2
		_map(Rect2(edge + i * (w + 20 * k), top, w, map_tall), stories[i], i, k)
	for i in awards.size():
		var w := (room - 20 * k * (awards.size() - 1)) / awards.size()
		w = minf(w, 460 * k)
		var from := edge + (room - w * awards.size() - 20 * k * (awards.size() - 1)) / 2
		_award(Rect2(from + i * (w + 20 * k), top + map_tall + 14 * k + (i % 2) * 5 * k, w, notes - 8 * k), awards[i], stories.size() + i, k)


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


func _map(r: Rect2, s: DuelStory, n: int, k: float) -> void:
	var down := _down(n)
	if down <= 0.0:
		return
	r.position.y -= (1.0 - down) * 40.0
	DuelPaper.sheet(self, r, n + 3)
	var letters := int(clampf(21 * k, 15, 30))
	draw_string(GameTheme.SIGN, r.position + Vector2(16 * k, 12 * k + letters), "%s in %s" % [s.owner.title, DuelWords.THE[s.hideout()]], HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.6, letters, DuelPaper.INK)
	var small := int(clampf(15 * k, 13, 21))
	var right := "%s to build" % DuelWords.minutes(s.built_in())
	draw_string(GameTheme.TEXT_STRONG, r.position + Vector2(r.size.x * 0.6, 12 * k + letters), right, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x * 0.4 - 16 * k, small, DuelPaper.FAINT)
	var foot := small * 1.35
	var says := "%s: %s." % [s.searcher.title, "found %s with %s left" % [s.owner.object(), DuelWords.minutes(s.left)]] if s.found else "%s: nobody found. %s" % [s.searcher.title, s.closest()]
	var rows := DuelPaper.lines(says, r.size.x - 32 * k, small)
	for i in rows.size():
		DuelPaper.hand(self, rows[i], Vector2(r.position.x + 16 * k, r.end.y - 12 * k - (rows.size() - 1 - i) * foot), small, DuelPaper.RED if s.found else DuelPaper.INK, 9999, n + i)
	var top := 20 * k + letters
	HideoutMap.draw(self, Rect2(r.position + Vector2(12 * k, top), Vector2(r.size.x - 24 * k, r.size.y - top - rows.size() * foot - 14 * k)), s, clampf((_time - WAIT - n * EVERY - 0.3) / 1.4, 0.0, 1.0))


func _award(r: Rect2, a: Dictionary, n: int, k: float) -> void:
	var down := _down(n)
	if down <= 0.0:
		return
	r.position.y -= (1.0 - down) * 30.0
	DuelPaper.sheet(self, r, n * 5, DuelPaper.SHEET.lightened(0.06))
	var letters := int(clampf(24 * k, 16, 34))
	var small := int(clampf(16 * k, 13, 22))
	DuelFaces.head(self, r.position + Vector2(30 * k, 36 * k), 17 * k, a.who.index)
	draw_string(GameTheme.SIGN, r.position + Vector2(56 * k, 31 * k), a.title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 64 * k, letters, DuelPaper.RED)
	draw_string(GameTheme.TEXT_STRONG, r.position + Vector2(56 * k, 50 * k), "goes to %s" % a.who.object(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 64 * k, small - 1, DuelPaper.FAINT)
	var rows := DuelPaper.lines(a.proof, r.size.x - 34 * k, small)
	for i in rows.size():
		DuelPaper.hand(self, rows[i], r.position + Vector2(17 * k, 78 * k + i * small * 1.36), small, DuelPaper.INK, 9999, n + i)
