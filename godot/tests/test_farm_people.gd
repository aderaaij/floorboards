extends "res://tests/test_case.gd"
## The officer, the farmer and the three below can do whatever the rules say, and their faces are seen. Bodies need a tree to stand in,
## so it is played in a copy of its own.


func run() -> bool:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--script", "res://tests/play_farm_people.gd", "--", "--fresh"], out, true)
	var text: String = out[0] if out.size() > 0 else ""
	ok(code == 0 and text.contains("CHECKED") and not text.contains("WRONG") and not text.contains("SCRIPT ERROR"), "the people: " + text.right(2400))
	return true
