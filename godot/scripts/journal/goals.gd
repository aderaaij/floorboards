class_name Goals
extends VBoxContainer
## The three buttons of a night, with what each is for. Small on the card before the night, and on the slip of paper after it.

## best: what Journal.best says. par: what Par.of says; without one there is only the first button. fresh: which are new,
## as {survived, quick, dare}. left: the minutes left over just now, or -1.
func fill(best: Dictionary, par: Dictionary, on_paper: bool, fresh: Dictionary = {}, left: int = -1) -> void:
	add_theme_constant_override("separation", 5 if on_paper else 7)
	mouse_filter = MOUSE_FILTER_IGNORE
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var had: bool = best.get("survived", false)
	var rows := [[CoatButton.MORNING, had, "Hidden till morning", "survived"]]
	if not par.is_empty():
		var goal := "Leave %d minutes over" % par.leave if par.leave > 1 else "Leave a minute over"
		if left >= 0:
			goal += ". You left %d" % left
		elif had:
			goal += ". Your best: %d" % best.get("left", 0)
		rows.append([CoatButton.MINUTES, best.get("quick", false), goal, "quick"])
		rows.append([CoatButton.DARE, best.get("dare", false), par.words, "dare"])
	var wait := 0.25
	for r: Array in rows:
		var row := HBoxContainer.new()
		row.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 11)
		add_child(row)
		var b := CoatButton.new(r[0], 30.0 if on_paper else 26.0)
		b.earned = r[1]
		b.chalk = Paper.FAINT if on_paper else GameTheme.MOON_FAINT
		row.add_child(b)
		if fresh.get(r[3], false):
			b.drop(wait)
			wait += 0.4
		var l := Label.new()
		l.text = r[2]
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		l.add_theme_font_size_override("font_size", 15 if on_paper else 16)
		l.add_theme_constant_override("line_spacing", -1)
		if on_paper:
			l.add_theme_font_override("font", GameTheme.TEXT_STRONG)
		l.add_theme_color_override("font_color", (Paper.INK if r[1] else Paper.FAINT) if on_paper else (GameTheme.MOON if r[1] else GameTheme.MOON_DIM))
		row.add_child(l)
