extends "res://tests/test_case.gd"
## The game can be played from the title to the result of a duel without a mouse. play_keys.gd does it, in a process of its own.

static var FILE := own_file("keys")


func run() -> bool:
	_clean()
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--script", "res://tests/play_keys.gd", "--", "--save=" + FILE], out, true)
	var text: String = out[0] if out.size() > 0 else ""
	var said := false
	for line in text.split("\n"):
		if line.begins_with("PLAYED"):
			said = true
			passed += line.get_slice(" ", 1).to_int()
			note(line)
		elif line.begins_with("FAILED") or line.contains("SCRIPT ERROR"):
			ok(false, line)
	ok(said, "it was played to the end")
	if not said:
		note(text.right(1500))
	_clean()
	return true


func _clean() -> void:
	throw_away(FILE)
