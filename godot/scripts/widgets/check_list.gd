class_name CheckList
extends VBoxContainer
## What he is going to do, in order. While building it is the plan to work against; during the search it keeps his place.
## With more than one patrol in a night all of them are there from the start, and the next one is lit.

signal pointed(check: Dictionary) ## The check under the mouse or the keyboard, or an empty one.
signal chosen(index: int) ## A check of the patrol that is here was clicked.

const WIDE := 330.0

const ORDER: Array[String] = ["First", "Second", "Third", "Fourth"]
const WAITING := 0.65 ## How bright a patrol is that is not the next one.

var they := false ## More than one comes: "What they will do".
var _list: Array = []
var _now := 0 ## The patrol that is next, or here.
var _rows: Array[CheckRow] = [] ## Of the patrol that is next.
var _all: Array[Control] = []
var _title: Label


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)
	custom_minimum_size.x = room()


static func room() -> float:
	return 292.0 if Touch.compact else WIDE


func _ready() -> void:
	resized.connect(queue_redraw)
	_title = _heading("What he will do", 0)


func _heading(text: String, above: int) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", PaperSheet.FAINT)
	l.add_theme_font_override("font", GameTheme.TEXT_STRONG)
	l.text = text
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = 10
	inset.content_margin_top = above
	inset.content_margin_bottom = 3
	l.add_theme_stylebox_override("normal", inset)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## patrols: night_info of each. now: the one that comes next.
func show_patrols(patrols: Array[Dictionary], now: int) -> void:
	var list := [now]
	for p in patrols:
		list.append(p.get("checks", []))
	if list == _list:
		return
	_list = list.duplicate(true)
	_now = now
	for c in _all:
		remove_child(c)
		c.queue_free()
	_all.clear()
	_rows.clear()
	pinned = null
	_only = self
	_title.visible = not Touch.compact and patrols.size() == 1 and not (list[1] as Array).is_empty()
	for v in patrols.size():
		var from := _all.size()
		if patrols.size() > 1:
			var head := _heading(_who(patrols[v], v), 0 if v == 0 else 8)
			head.add_theme_color_override("font_color", PaperSheet.INK)
			_all.append(head)
		_add_rows(list[v + 1], v, Timetable.minutes(patrols[v]))
		if v != now:
			for c in _all.slice(from):
				c.modulate.a = WAITING
	reset_size.call_deferred()


static func _who(p: Dictionary, v: int) -> String:
	var text := "%s patrol" % ORDER[mini(v, ORDER.size() - 1)]
	if v > 0:
		text += ", %d minutes later" % p.minutes
	return text + (". Stays %d min" % p.stay if p.has("stay") else "")


func _add_rows(list: Array, v: int, takes: PackedInt32Array) -> void:
	for i in list.size():
		var c: Dictionary = list[i]
		var r := CheckRow.new(i + 1, c.text)
		r.paper = true
		r.minutes = takes[i] if i < takes.size() else 0
		if Touch.on: # nothing hovers there: a tap holds the line up against the hideout, and another one lets it go
			r.set_meta("check", c)
			r.mouse_filter = MOUSE_FILTER_PASS # so that the list can be pushed up under the finger
			r.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
			r.pressed.connect(func() -> void: pin(null if pinned == r else r))
		for s: Signal in [r.mouse_entered, r.focus_entered] if not Touch.on else []:
			s.connect(func() -> void: pointed.emit(c))
		for s: Signal in [r.mouse_exited, r.focus_exited] if not Touch.on else []:
			s.connect(func() -> void: pointed.emit({}))
		add_child(r)
		_all.append(r)
		if v == _now:
			_rows.append(r)
			r.pressed.connect(func() -> void: chosen.emit(i))
		elif v < _now:
			r.how = CheckRow.PASSED


## takes: how long each of the coming checks lasts, or empty where that does not matter. ends: the one at which the air is gone.
func show_times(takes: PackedInt32Array, ends: int) -> void:
	for i in _rows.size():
		_rows[i].minutes = takes[i] if i < takes.size() else 0
		_rows[i].breathless = i == ends


## running: the check he is at, or -1. begun: the last one he started. failed: the one that gave the player away, or -1.
func follow(running: int, begun: int, failed: int, phase: String) -> void:
	_title.text = "What %s will do" if phase in ["build", "brief", "arriving"] else "What %s do" if phase == "search" and they else "What %s does" if phase == "search" else "What %s did"
	_title.text = _title.text % ("they" if they else "he")
	for i in _rows.size():
		var how := CheckRow.TO_COME
		if i == failed:
			how = CheckRow.FAILED
		elif i == running:
			how = CheckRow.RUNNING
		elif phase == "survived" or i < failed or (failed < 0 and i <= begun):
			how = CheckRow.PASSED
		elif phase == "found" and failed >= 0:
			how = CheckRow.NEVER
		_rows[i].how = how


# --- For fingers ---------------------------------------------------------------------------------------------------

var pinned: CheckRow ## The line that was tapped.
var _only: Variant = self ## All of it (the list itself), one row, or nothing.
var _titled := true


func pin(row: CheckRow) -> void:
	if row == pinned:
		return
	if is_instance_valid(pinned):
		pinned.held = false
	pinned = row
	if row:
		row.held = true
	pointed.emit(row.get_meta("check") if row else {})


## The row he is at, or null.
func running() -> CheckRow:
	for r in _rows:
		if r.how == CheckRow.RUNNING:
			return r
	return null


## The line that gave the player away, or null.
func failed() -> CheckRow:
	for r in _rows:
		if r.how == CheckRow.FAILED:
			return r
	return null


func heading() -> String:
	return _title.text


func count() -> int:
	return _rows.size()


func is_empty_now() -> bool:
	return _rows.is_empty() or _only == null


func is_blank() -> bool:
	return _rows.is_empty()


## what: this list for all of it, one of its rows, or null.
func show_only(what: Variant) -> void:
	if is_same(what, _only):
		return
	if is_same(_only, self):
		_titled = _title.visible
	_only = what
	for c in _all:
		c.visible = is_same(what, self) or is_same(what, c)
	_title.visible = is_same(what, self) and _titled and not Touch.compact # there the fold says it
	reset_size()
	queue_redraw()


func _draw() -> void:
	if not _rows.is_empty() and _only != null: # the order he was given; it keeps the words apart from whatever is behind them
		PaperSheet.paint(self, Rect2(Vector2(-6, -9), size + Vector2(10, 18)), PaperSheet.DIM, 8, PaperSheet.ORDER, 14.0)
