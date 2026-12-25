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
	_farmhouse()
	return true


## Every noise that the visit makes has a sound.
func _farmhouse() -> void:
	var find := RegEx.create_from_string('(?:_noise|heard[.]emit|_from_below)[(]&"([a-z_]+)"')
	var kinds := {}
	for m in find.search_all(FileAccess.get_file_as_string("res://rules/farmhouse/visit.gd")):
		kinds[m.get_string(1)] = true
	ok(kinds.size() > 10, "the visit makes %d kinds of noise" % kinds.size())
	for kind: String in kinds:
		ok(FarmSounds.knows(kind), "the farmhouse has a sound for " + kind)
