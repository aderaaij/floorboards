extends "res://tests/test_case.gd"
## The game itself, played from the first night to the fourth and back in a process of its own, and one that is killed for real
## while it saves.

const FILE := "user://test-play.cfg"


func run() -> bool:
	_clean()
	var out: Array = []
	OS.execute(OS.get_executable_path(), _args([]), out, true)
	var text: String = out[0] if out.size() > 0 else ""
	var said := false
	for line in text.split("\n"):
		if line.begins_with("PLAYED"):
			said = true
			passed += line.get_slice(" ", 1).to_int()
		elif line.begins_with("FAILED") or line.contains("SCRIPT ERROR"):
			ok(false, line)
	ok(said, "it was played to the end")
	if not said:
		note(text.right(1500))
	_clean()
	_killed()
	_clean()
	return true


func _args(more: Array[String]) -> PackedStringArray:
	return PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "--script", "res://tests/play_saves.gd", "--", "--no-title", "--save=" + FILE] + more)


func _clean() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test-play"):
			DirAccess.remove_absolute("user://" + f)


func _killed() -> void:
	var path := Progress.path
	var off := Progress.off
	Progress.path = FILE
	Progress.off = false
	var last := 0
	for i in 6:
		var pid := OS.create_process(OS.get_executable_path(), _args(["--hammer"]))
		OS.delay_msec(1300 + i * 137)
		OS.kill(pid)
		OS.delay_msec(150)
		Progress._unsaved = null
		Journal.reread()
		var n: int = Journal.best("well", 1).get("left", 0)
		ok(n >= last and Journal.entries().size() > 0 and Journal.entries()[-1].left == n, "killed at save %d: medal and page belong together" % n)
		last = n
	note("killed 6 times in %d saves" % last)
	ok(last > 0, "it did save")
	Progress.path = path
	Progress.off = off
	Journal.reread()
