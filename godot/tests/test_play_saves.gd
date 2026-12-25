extends "res://tests/test_case.gd"
## The game itself, played from the first night to the fourth and back in a process of its own, and one that is killed for real
## while it saves.

static var FILE := own_file("play")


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
	throw_away(FILE)


## Killed at moments that a seed chooses. It is told, and "-- --seed=n" after the tests chooses the same ones again. Meanwhile
## somebody else on this computer runs the same test: that once took the file away from under this one.
func _killed() -> void:
	var path := Progress.path
	var off := Progress.off
	Progress.path = FILE
	Progress.off = false
	var dice := RandomNumberGenerator.new()
	dice.seed = randi()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			dice.seed = a.trim_prefix("--seed=").to_int()
	note("killed with --seed=%d" % dice.seed)
	var beside := _start(["--hammer", "--beside"])
	var last := 0
	for i in 6:
		last = _kill_after(dice.randi_range(0, 700), last)
	var steps: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	for i in 5:
		last = _kill_at(steps.pop_at(dice.randi() % steps.size()), last)
	ok(OS.is_process_running(beside), "the other run went on all the time")
	OS.kill(beside)
	throw_away(FILE.replace(str(OS.get_process_id()), str(beside)))
	Progress.path = path
	Progress.off = off
	Journal.reread()


func _start(more: Array[String]) -> int:
	return OS.create_process(OS.get_executable_path(), _args(more))


## At any moment from the first save on. What it had finished is there, or already the one it was at.
func _kill_after(msec: int, last: int) -> int:
	DirAccess.remove_absolute(FILE.get_basename() + "-done")
	var pid := _start(["--hammer"])
	for i in 600:
		if _done() > 0:
			break
		OS.delay_msec(20)
	OS.delay_msec(msec)
	OS.kill(pid)
	var done := _done()
	var n := _look("killed after %d ms" % msec)
	ok(done > last and n in [done, done + 1], "killed after %d ms, with %d saves before and %d finished: %d is there" % [msec, last, done, n])
	return n


## Right before one change on the disk. A save has three: the new file is written, the old one becomes the backup, the new one
## takes its name. Before the third the new one counts already.
func _kill_at(step: int, last: int) -> int:
	Progress.change(func(_f: ConfigFile) -> void: pass) # one more save, so that nothing is left over from the last time
	var pid := _start(["--hammer", "--die=%d" % step])
	for i in 600:
		if not OS.is_process_running(pid):
			break
		OS.delay_msec(20)
	@warning_ignore("integer_division")
	var due := last + step / 3
	var n := _look("killed at step %d" % step)
	ok(n == due, "killed at step %d with %d saves before: %d should be there, and it is %d" % [step, last, due, n])
	return n


func _done() -> int:
	var f := FileAccess.open(FILE.get_basename() + "-done", FileAccess.READ)
	return f.get_32() if f and f.get_length() >= 4 else 0


func _look(when: String) -> int:
	Progress._unsaved = null
	Journal.reread()
	var n: int = Journal.best("well", 1).get("left", 0)
	var pages := Journal.entries()
	ok(not pages.is_empty() and pages[-1].left == n, "%s: medal and page belong together, %d and %s" % [when, n, pages[-1].left if pages else "none"])
	return n
