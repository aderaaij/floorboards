extends "res://tests/test_case.gd"
## The game can be played with fingers only, on a phone and on a tablet. play_touch.gd does it, each in a process of its own.


func run() -> bool:
	for shape in ["iphone", "small", "se", "ipad"]:
		_play(shape)
	return true


func _play(shape: String) -> void:
	var file := own_file("touch-" + shape)
	throw_away(file)
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--script", "res://tests/play_touch.gd", "--", "--save=" + file, "--touch=" + shape], out, true)
	var text: String = out[0] if out.size() > 0 else ""
	var said := false
	for line in text.split("\n"):
		if line.begins_with("PLAYED"):
			said = true
			passed += line.get_slice(" ", 1).to_int()
			note("%s: %s" % [shape, line])
		elif line.begins_with("FAILED") or line.contains("SCRIPT ERROR"):
			ok(false, "%s: %s" % [shape, line])
	ok(said, shape + ": it was played to the end")
	if not said:
		note(text.right(1500))
	throw_away(file)
