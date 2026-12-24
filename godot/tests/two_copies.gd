extends SceneTree
## One copy of the game among others, with what it had read when it started, that saves its own state again and again as the
## game does. Started by test_two_copies.gd: ... --script res://tests/two_copies.gd -- --save=user://test-copies-x.cfg --role=quits

const OLD := 12
const NEW := 4

var role := ""
var lock := CopyLock.new()


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			role = a.trim_prefix("--role=")
	if not Progress.path.begins_with("user://test-copies"):
		quit(9)
		return
	quit(_first() if role in ["quits", "crashes", "late"] else _second())


## Saves, waits for the other one to have started, and closes or falls over.
func _first() -> int:
	lock.take()
	_save(OLD)
	_say("ready")
	if not lock.state == CopyLock.FIRST:
		return 2
	if role == "crashes":
		OS.kill(OS.get_process_id())
	if not _wait("read"):
		return 3
	_save(NEW)
	if role == "late":
		OS.kill(OS.get_process_id())
	lock.leave()
	return 0


## Reads, and plays on for longer than any sign lasts. The exit code says how it ended: 10 plus the state of the lock.
func _second() -> int:
	if not _wait("ready"):
		return 4
	if role == "after": # the first one is really gone, not falling
		OS.delay_msec(300)
	lock.take()
	var mine := _minutes()
	if mine != OLD or lock.state != CopyLock.UNSURE:
		return 5
	_say("read")
	var until := Time.get_ticks_msec() + 14000
	while Time.get_ticks_msec() < until:
		OS.delay_msec(500)
		lock.mind()
		_save(mine)
		Settings.put("window", Rect2i(1, 2, 700, 500))
	if role == "after":
		_save(NEW)
	elif not lock.gone:
		return 6
	lock.leave()
	return 10 + lock.state


func _save(minutes: int) -> void:
	Progress.save_part("copies", {"minutes": minutes})


func _minutes() -> int:
	return Progress.read_parts(["copies"]).get("copies", {}).get("minutes", 0)


func _file(what: String) -> String:
	return "%s-%s" % [Progress.path.get_basename(), what]


func _say(what: String) -> void:
	FileAccess.open(_file(what), FileAccess.WRITE).store_string(what)


func _wait(what: String) -> bool:
	for i in 300:
		if FileAccess.file_exists(_file(what)):
			return true
		OS.delay_msec(50)
	return false
