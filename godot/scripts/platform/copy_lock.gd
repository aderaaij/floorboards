class_name CopyLock
extends RefCounted
## Two copies of the game would write over each other's progress. The first one to start keeps things; one that starts beside it
## plays along and keeps nothing until it is started again, because what it has read is old as soon as the first one saves.
##
## The sign is a small file beside the progress, touched by the first copy every few seconds and taken away when it closes. After
## a crash it is still there. A copy that finds such a sign waits, and may keep things after all when nobody touched the sign and
## the progress is to the byte what it was: then there was only the crash, and nothing it has read is old.

enum { FIRST, UNSURE, SECOND }

const EVERY := 4.0 ## Seconds between two calls of mind().
const OLD := EVERY * 2.5 ## Not touched for so long: nobody is there.

var state := FIRST
var gone := false ## For a second copy: the first one has closed, so starting again helps.

var _sign := ""
var _seen := 0
var _sum := ""


## At the start, before anything is saved.
func take() -> void:
	_sign = Progress.path.get_basename() + ".open"
	if FileAccess.file_exists(_sign) and _age() < OLD:
		state = UNSURE
		Progress.read_only = true
		_seen = FileAccess.get_modified_time(_sign)
		_sum = _progress()
	else:
		_touch()


func mind() -> void:
	match state:
		FIRST:
			_touch()
		UNSURE:
			if not FileAccess.file_exists(_sign) or FileAccess.get_modified_time(_sign) != _seen or _progress() != _sum:
				state = SECOND
			elif _age() > OLD:
				state = FIRST
				_touch()
				Progress.may_write()
	gone = state == SECOND and (not FileAccess.file_exists(_sign) or _age() > OLD)


## When the game closes. The sign of another copy stays.
func leave() -> void:
	if state == FIRST:
		DirAccess.remove_absolute(_sign)


func _age() -> float:
	return Time.get_unix_time_from_system() - FileAccess.get_modified_time(_sign)


func _progress() -> String:
	return FileAccess.get_md5(Progress.path) if FileAccess.file_exists(Progress.path) else ""


func _touch() -> void:
	var f := FileAccess.open(_sign, FileAccess.WRITE)
	if f:
		f.store_string("open")
