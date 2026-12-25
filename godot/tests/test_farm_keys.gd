extends "res://tests/test_case.gd"
## The farmhouse can be played from the first card to the morning after without a mouse. play_farm_keys.gd does it, in a process of
## its own.


func run() -> bool:
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--script", "res://tests/play_farm_keys.gd", "--", "--fresh"], out, true)
	var text: String = out[0] if out.size() > 0 else ""
	var said := false
	for line in text.split("\n"):
		if line.begins_with("PLAYED"):
			said = true
			passed += line.get_slice(" ", 1).to_int()
		elif line.begins_with("FAILED") or line.contains("SCRIPT ERROR"):
			ok(false, line)
		elif line.begins_with("ended") or line.begins_with("they lie"):
			note(line)
	ok(said, "it was played to the end")
	if not said:
		note(text.right(1500))
	return true
