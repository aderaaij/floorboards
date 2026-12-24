extends "res://tests/test_case.gd"
## The sound never does what can crash the sound thread. sound_guard.gd plays, this one reads what it saw.


func run() -> bool:
	var output := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--fixed-fps", "60",
		"--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/sound_guard.gd", "--", "--fresh"], output, true)
	var text := "".join(output)
	var at := text.find("RESULT ")
	if not ok(code == 0 and at >= 0, "the sound plays through (exit code %d): %s" % [code, text.right(600)]):
		return true
	ok(not text.contains("ERROR"), "and without errors: " + text.right(600))
	var seen: Dictionary = JSON.parse_string(text.substr(at + 7).get_slice("\n", 0))
	ok(seen.started > 100, "it hears something: %d sounds" % seen.started)
	ok(seen.wrong.is_empty(), "no player changes while it plays: " + ", ".join(PackedStringArray(seen.wrong)))
	note("%d sounds in %d frames" % [seen.started, seen.frames])
	return true
