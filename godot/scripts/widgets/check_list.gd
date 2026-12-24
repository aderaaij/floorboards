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
	custom_minimum_size.x = WIDE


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
	_title.visible = patrols.size() == 1 and not (list[1] as Array).is_empty()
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
		for s: Signal in [r.mouse_entered, r.focus_entered]:
			s.connect(func() -> void: pointed.emit(c))
		for s: Signal in [r.mouse_exited, r.focus_exited]:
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


func _draw() -> void:
	if not _rows.is_empty(): # the order he was given; it keeps the words apart from whatever is behind them
		PaperSheet.paint(self, Rect2(Vector2(-6, -9), size + Vector2(10, 18)), PaperSheet.DIM, 8, PaperSheet.ORDER, 14.0)
