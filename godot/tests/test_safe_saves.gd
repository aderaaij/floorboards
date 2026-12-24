extends "res://tests/hideouts.gd"
## The one file everything is in: cut short at any length, stopped between any two steps, or full of nonsense. What was earned
## has to be there afterwards, and what cannot be read is never written over. In files of its own.

const FILE := "user://test-safe.cfg"

var _steps := 0
var _stop_at := 99


func run() -> bool:
	var path := Progress.path
	var off := Progress.off
	Progress.path = FILE
	Progress.off = false
	_together()
	_cut()
	_cut_without_backup()
	_killed()
	_older()
	_nonsense()
	_settings()
	_clean()
	Progress.path = path
	Progress.off = off
	_again()
	return true


func _files() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test-safe"):
			out.append("user://" + f)
	return out


func _clean() -> void:
	Progress.step = Callable()
	for f in _files():
		DirAccess.remove_absolute(f)
	_again()


## As if the program was closed and started.
func _again() -> void:
	Progress._unsaved = null
	Progress._batch = null
	NightBook._from = "-"
	Journal.reread()
	Settings._read = false
	Settings._values = {}
	Settings._late = {}


func _put(where: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(where, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _count() -> bool:
	_steps += 1
	return _steps <= _stop_at


## The end of a night the way the game keeps it. n is in every part of it, so that a mixture shows.
func _night(n: int) -> void:
	Progress.together(func() -> void:
		var s: GameState = vent.copy()
		s.spoil = n
		Progress.save("well", {"well": {"now": s, "start": s, "evening": s, "phase": "build"}}, {"music": 0.5})
		Journal.put("medals", "well_1", {"survived": true, "quick": true, "dare": false, "left": n})
		Journal.add({"place": "well", "night": 1, "text": "Page %d" % n, "left": n, "medals": {}})
		NightBook.begin("well", s))


## Which n is in the file, 0 for none, -1 for a mixture.
func _which() -> int:
	_again()
	var was: Dictionary = Progress.read().places
	var n: int = was.well.now.spoil if was.has("well") else 0
	var page := NightBook.open("well", vent.night)
	var same: bool = int(Journal.best("well", 1).get("left", 0)) == n and (Journal.entries()[-1].left if Journal.entries().size() > 0 else 0) == n \
		and (n == 0 or (page.has("evening") and page.evening.spoil == n))
	return n if same else -1


func _together() -> void:
	_clean()
	_night(1)
	_steps = 0
	Progress.step = _count
	_night(2)
	ok(_steps == 3, "the end of a night is one write: %d steps" % _steps)
	Progress.step = Callable()
	ok(_which() == 2 and FileAccess.file_exists(FILE + ".bak") and not FileAccess.file_exists(FILE + ".tmp"), "and the one before is beside it")


func _cut() -> void:
	_clean()
	_night(1)
	_night(2)
	var whole := FileAccess.get_file_as_bytes(FILE)
	var good := 0
	var lengths: Array[int] = []
	for i in 90:
		lengths.append(i)
	for i in range(1, 100):
		@warning_ignore("integer_division")
		lengths.append(whole.size() * i / 100)
	lengths.append(whole.size() - 1)
	for n in lengths:
		_put(FILE, whole.slice(0, n))
		good += int(_which() == 1)
	ok(good == lengths.size(), "cut at %d lengths, the backup held %d times" % [lengths.size(), good])
	for n: int in [0, 1, 40, whole.size() / 3, whole.size() * 6 / 10, whole.size() - 1]:
		_clean()
		_night(1)
		_night(2)
		_put(FILE, whole.slice(0, n))
		_again()
		Settings.put("music", 0.25)
		ok(_which() == 1 and Settings.get_value("music") == 0.25, "cut to %d: a change goes on from the backup" % n)
		ok(FileAccess.get_file_as_bytes("user://test-safe-damaged.cfg") == whole.slice(0, n), "and the damaged file is kept")
		_night(3)
		ok(_which() == 3, "and the game goes on")
	# one byte is another
	var odd := whole.duplicate()
	@warning_ignore("integer_division")
	odd[odd.size() / 2] = 65 if odd[odd.size() / 2] != 65 else 66
	_put(FILE, odd)
	ok(_which() in [1, 2], "one wrong byte is noticed")


## Cut and nothing whole beside it: also the files from before there was a backup.
func _cut_without_backup() -> void:
	for sealed: bool in [true, false]:
		_clean()
		_night(1)
		var bytes := FileAccess.get_file_as_bytes(FILE)
		if not sealed:
			bytes = bytes.slice(bytes.find(10) + 1)
			_put(FILE, bytes)
			ok(_which() == 1, "a file without a sum is read as ever")
		for part: int in [0, 1, 30, 60, 95]:
			_clean()
			@warning_ignore("integer_division")
			var left := bytes.slice(0, bytes.size() * part / 100)
			_put(FILE, left)
			_which()
			_night(4)
			ok(_which() == 4, "%d percent, sum %s: it can be played" % [part, sealed])
			ok(FileAccess.get_file_as_bytes("user://test-safe-damaged.cfg") == left, "and what was there is kept")


## Stopped before each step of a write in turn, from every kind of beginning.
func _killed() -> void:
	for how: String in ["nothing", "one", "two", "damaged"]:
		for stop in 5:
			_clean()
			var was := 0
			if how != "nothing":
				_night(1)
				was = 1
			if how in ["two", "damaged"]:
				_night(2)
				was = 2
			if how == "damaged":
				_put(FILE, FileAccess.get_file_as_bytes(FILE).slice(0, 700))
				was = 1
				_again()
			_steps = 0
			_stop_at = stop
			Progress.step = _count
			_night(3)
			Progress.step = Callable()
			var now := _which()
			ok(now in [was, 3], "%s, stopped before step %d: %d" % [how, stop + 1, now])
			ok(stop < 3 or now == 3, "%s: and three steps are all of it" % how)
			_night(5)
			ok(_which() == 5, "%s, %d: it goes on from there" % [how, stop])
	_stop_at = 99
	# Stopped while the new file is being written.
	_clean()
	_night(1)
	_night(2)
	_put(FILE + ".tmp", FileAccess.get_file_as_bytes(FILE).slice(0, 900))
	ok(_which() == 2, "half a new file does not count")
	# Nothing can be written: nothing is forgotten while the game runs, and it is written as soon as that is possible.
	Progress.step = func() -> bool: return false
	_night(6)
	Progress.step = Callable()
	Settings.put("effects", 0.35)
	ok(_which() == 6, "what could not be written comes along with the next change")


func _older() -> void:
	for v: int in [1, 2]:
		_clean()
		var f := ConfigFile.new()
		f.set_value("game", "version", v)
		f.set_value("game", "phase" if v == 1 else "phase_well", "build")
		for part: Array in [["now", vent], ["start", survive(clay_room)]]:
			for k in Progress.parts(part[1]):
				f.set_value(part[0] if v == 1 else "well." + part[0], k, part[1].get(k))
		f.save(FILE)
		var bytes := FileAccess.get_file_as_bytes(FILE)
		for stop in 5:
			for g in _files():
				DirAccess.remove_absolute(g)
			_put(FILE, bytes)
			_again()
			var was := Progress.read()
			ok(was.places.has("well") and Progress.same(was.places.well.now, vent), "version %d opens" % v)
			_steps = 0
			_stop_at = stop
			Progress.step = _count
			Progress.save("well", was.places, {})
			Progress.step = Callable()
			_again()
			ok(Progress.read().places.has("well") and Progress.same(Progress.read().places.well.now, vent), "version %d, stopped before step %d" % [v, stop + 1])
		ok(v == 2 or FileAccess.get_file_as_bytes("user://test-safe-v1.cfg") == bytes, "the first version is left beside it")
	_stop_at = 99


## A whole file with values changed by hand. Whatever it says, it is read without an error and what comes out can be played.
func _nonsense() -> void:
	_clean()
	_night(1)
	Journal.put("taught", "tries_well_2", 1)
	var b: BarrelState = BarrelPlace.new().new_game()
	var hay: HaystackState = HaystackPlace.new().new_game()
	Progress.save("barrel", {"barrel": {"now": b, "start": b, "evening": b, "phase": "build"}, "haystack": {"now": hay, "start": hay, "evening": hay, "phase": "build"}},
		{"music": 0.5, "quality": "low", "sound": true})
	var text := FileAccess.get_file_as_string(FILE)
	var lines := text.substr(text.find("\n") + 1).split("\n")
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var values := ["-1", "99999", "nan", "inf", "\"x\"", "null", "[]", "{}", "[1, 2]", "[nan]", "Vector3i(500, 500, 9)", "true", "{\"a\": nan}", "PackedByteArray()"]
	var at: Array[int] = []
	for i in lines.size():
		if lines[i].contains("="):
			at.append(i)
	for n in 700:
		var changed := lines.duplicate()
		var i := at[n % at.size()]
		var to: String = values[dice.randi() % values.size()] if n >= at.size() else "{}"
		changed[i] = lines[i].left(lines[i].find("=") + 1) + to
		for f in _files():
			DirAccess.remove_absolute(f)
		_put(FILE, "\n".join(changed).to_utf8_buffer())
		_again()
		var fine := true
		var was := Progress.read()
		for id: String in was.places:
			for s: GameState in [was.places[id].now, was.places[id].start, was.places[id].evening]:
				fine = fine and is_finite(s.minutes_left) and s.minutes_left >= 0.0 and s.inside(s.player)
				if n % 25 == 0:
					Place.by_id(id).run_search(s)
		for k: String in ["music", "effects", "ambience"]:
			var v: float = Settings.get_value(k)
			fine = fine and v >= 0.0 and v <= 1.0
		fine = fine and Settings.get_value("quality") in ["auto", "low", "medium", "high"]
		for page: Dictionary in Journal.entries():
			fine = fine and page.text is String
		Journal.medal("well", 1)
		NightBook.open("well", 4)
		if not fine or n < 3:
			ok(fine, "%s" % changed[i].left(80))
	ok(true, "700 values changed")
	_clean()
	_night(1)
	text = FileAccess.get_file_as_string(FILE)
	_put(FILE, text.substr(text.find("\n") + 1).replace("version=2", "version={}").to_utf8_buffer())
	ok(_which() == 1, "without a version it is still this one")


func _settings() -> void:
	_clean()
	Settings.put("music", 0.1)
	_steps = 0
	Progress.step = _count
	for i in 20:
		Settings.put("music", 0.2 + i * 0.02, true)
	ok(_steps == 0 and is_equal_approx(Settings.get_value("music"), 0.58), "a slider on its way writes nothing, and holds")
	Settings.write()
	Settings.write()
	ok(_steps == 3, "and is written once")
	Progress.step = Callable()
	_again()
	ok(is_equal_approx(Settings.get_value("music"), 0.58), "where it came to rest")
