extends "res://tests/test_case.gd"
## Five signs before five places, at every size.


func run() -> bool:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--script", "res://tests/play_front.gd", "--", "--fresh"], out, true)
	var text: String = out[0] if out.size() > 0 else ""
	ok(code == 0 and text.count("SEEN 5") == 4 and not text.contains("WRONG") and not text.contains("SCRIPT ERROR"), "the signs of the places: " + text.right(1200))
	return true
