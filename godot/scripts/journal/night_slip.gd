class_name NightSlip
extends PaperSheet
## What lies on the table after a night survived: the buttons he lost, and the page the hider writes.

const WIDE := 372.0

var goals: Goals
var writing: Writing


func _init() -> void:
	super(Vector4(22, 20, 22, 18), TORN)


func _ready() -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 15)
	add_child(box)
	goals = Goals.new()
	goals.custom_minimum_size.x = WIDE - 44
	box.add_child(goals)
	writing = Writing.new()
	writing.wide = WIDE - 48
	writing.tall = 15.5
	writing.thick = 1.45
	box.add_child(writing)
	visible = false


## The text decides how long the sheet is, and only once it is laid out.
func _process(_dt: float) -> void:
	var tall := get_combined_minimum_size().y
	if visible and size.y != tall:
		size.y = tall
		queue_redraw()


func show_night(best: Dictionary, par: Dictionary, fresh: Dictionary, left: int, text: String, write_it: bool) -> void:
	goals.fill(best, par, fresh, left)
	writing.text = text
	visible = true
	reset_size()
	if write_it and not Settings.get_value("calm"):
		writing.write()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
