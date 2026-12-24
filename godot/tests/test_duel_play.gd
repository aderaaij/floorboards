extends "res://tests/test_case.gd"
## The duel opens, and a whole match can be played with the mouse. play_duel.gd plays, this one reads what it says.


func run() -> bool:
	var output := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--fixed-fps", "30",
		"--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/play_duel.gd", "--", "--fresh"], output, true)
	var text := "".join(output)
	var said := false
	for line in text.split("\n"):
		if line.begins_with("PLAYED"):
			said = true
			passed += line.get_slice(" ", 1).to_int()
		elif line.begins_with("FAILED") or line.contains("SCRIPT ERROR"):
			ok(false, line)
	if not ok(said and code == 0, "the match was played to the end (exit code %d)" % code):
		note(text.right(1500))
	return true
