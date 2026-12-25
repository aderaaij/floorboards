class_name LicencesSheet
extends Control
## Whose work is in the game, and the licences that have to travel with it. A computer has them in text files beside the game;
## an app on a phone has no such place, so there they are read here.

const TEXT := 15

var done: WordButton
var words: VBoxContainer

var _scroll: ScrollContainer
var _box: VBoxContainer


func _init() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var board := PlankBoard.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	add_child(_box)
	_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Touch.bus.changed.connect(_fit)
	_fit()
	var head := HBoxContainer.new()
	_box.add_child(head)
	var title := Label.new()
	title.theme_type_variation = "Sign"
	title.text = "Licences"
	title.add_theme_font_size_override("font_size", 36)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	done = WordButton.new("Done", 30)
	done.size_flags_vertical = SIZE_SHRINK_CENTER
	done.pressed.connect(hide)
	head.add_child(done)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	words = VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 18)
	_scroll.add_child(words)


func _fit() -> void:
	var room := Touch.inset(30.0)
	_box.offset_left = room.x + 14
	_box.offset_top = room.y
	_box.offset_right = -room.z - 14
	_box.offset_bottom = -room.w


func open() -> void:
	if words.get_child_count() == 0: # long, so only for who asks
		for part in parts():
			var l := Label.new()
			l.text = part
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = MOUSE_FILTER_PASS
			l.add_theme_font_size_override("font_size", TEXT)
			words.add_child(l)
	_scroll.scroll_vertical = 0
	move_to_front()
	show()


## Everything there is to read, in pieces.
static func parts() -> Array[String]:
	var out: Array[String] = [plain(FileAccess.get_file_as_string("res://CREDITS.md"))]
	out.append("Barlow and Barlow Condensed\n\n" + FileAccess.get_file_as_string("res://assets/fonts/OFL.txt").strip_edges())
	out.append("Floorboards is made with Godot Engine.\n\n" + Engine.get_license_text().strip_edges())
	var by := "Parts of Godot Engine are by others:"
	for c: Dictionary in Engine.get_copyright_info():
		by += "\n\n" + str(c.name)
		for p: Dictionary in c.parts:
			for line: String in p.copyright:
				by += "\n© " + line
			by += "\nLicence: " + str(p.license)
	out.append(by)
	var texts := Engine.get_license_info()
	for name_: String in texts:
		out.append(name_ + "\n\n" + str(texts[name_]).strip_edges())
	return out


## The credits are written with tables, for the web. Here every row becomes a few lines.
static func plain(marked: String) -> String:
	var out: PackedStringArray = []
	var top := false
	for line in marked.split("\n"):
		if not line.begins_with("|"):
			top = false
			out.append(line.lstrip("# ").replace("`", ""))
			continue
		var cells := line.trim_prefix("|").trim_suffix("|").split("|")
		if not top or cells[0].strip_edges().begins_with("---"):
			top = true # the names of the columns, and the line under them
			continue
		out.append("%s, by %s\n%s\n%s\n" % [cells[0].strip_edges(), cells[1].strip_edges(), cells[3].strip_edges(), cells[2].strip_edges()])
	return "\n".join(out).strip_edges()
