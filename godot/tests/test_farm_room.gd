extends "res://tests/test_case.gd"
## The kitchen shows the state it is given, all of it, and a line that is pointed at says no more than the state does.


func run() -> bool:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--script", "res://tests/play_farm_room.gd", "--", "--fresh"], out, true)
	var text: String = out[0] if out.size() > 0 else ""
	ok(code == 0 and text.contains("CHECKED") and not text.contains("WRONG") and not text.contains("SCRIPT ERROR"), "the kitchen: " + text.right(1600))
	return true
