extends "res://tests/test_case.gd"
## The game started twice, for real: two processes and one file. The second one never writes what it read before the first one
## saved, whether that closes or falls over. After a crash alone, the next copy keeps things again.


func run() -> bool:
	_clean()
	var pairs := {"quits": "beside", "late": "beside", "crashes": "after"}
	var pids := {}
	for first: String in pairs:
		pids[first] = [_start(first, first), _start(first, pairs[first])]
	for first: String in pairs:
		for pid: int in pids[first]:
			for i in 400:
				if not OS.is_process_running(pid):
					break
				OS.delay_msec(100)
			if not ok(not OS.is_process_running(pid), "%s: both come to an end" % first):
				OS.kill(pid)
		var code := OS.get_process_exit_code(pids[first][1])
		var kept := _look(first)
		if first == "crashes":
			ok(code == 10 + CopyLock.FIRST, "after a crash the next copy keeps things again (exit code %d)" % code)
			ok(kept.get_value("copies", "minutes", 0) == 4 and kept.has_section_key("settings", "window"), "and they are in the file")
		else:
			ok(code == 10 + CopyLock.SECOND, "%s: the second copy stays the second (exit code %d)" % [first, code])
			ok(kept.get_value("copies", "minutes", 0) == 4, "%s: what the first one saved last is still there" % first)
			ok(not kept.has_section_key("settings", "window"), "%s: and no setting of the second" % first)
	_clean()
	return true


func _start(file: String, role: String) -> int:
	return OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tests/two_copies.gd", "--", "--save=user://test-copies-%s.cfg" % file, "--role=" + role])


func _look(file: String) -> ConfigFile:
	var f := ConfigFile.new()
	f.load("user://test-copies-%s.cfg" % file)
	return f


func _clean() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test-copies"):
			DirAccess.remove_absolute("user://" + f)
