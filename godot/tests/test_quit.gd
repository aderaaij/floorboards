extends "res://tests/test_case.gd"
## Quitting ends the program, also while one scene makes room for another.


func run() -> bool:
	for at: String in ["shutters", "window", "opening", "duel_back"]:
		var out: Array = []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
			"--script", "res://tests/play_quit.gd", "--", "--fresh", "--at=" + at], out, true)
		var text: String = out[0] if out.size() > 0 else ""
		ok(code == 0 and text.contains("ASKED") and not text.contains("SCRIPT ERROR"), "quits at '%s': %s" % [at, text.right(600)])
	return true
