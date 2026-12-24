extends "res://tests/hideouts.gd"
## The journal: that it can be written and read, that it does not repeat itself, and that nothing else in the file suffers.

const FILE := "user://test-journal.cfg"


func run() -> bool:
	var path := Progress.path
	var off := Progress.off
	Progress.path = FILE
	Progress.off = false
	_clean()
	_letters()
	_variety()
	_kept()
	_older()
	_clean()
	Progress.path = path
	Progress.off = off
	Journal.reread()
	return true


func _clean() -> void:
	for f: String in [FILE, "user://test-journal-v1.cfg", FILE + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	Journal.reread()


func _all_lines() -> Array[String]:
	var out: Array[String] = []
	for group: Dictionary in [Pages.VISIT, Pages.CLOSE, Pages.WITH, Pages.MORE]:
		for key: String in group:
			for line: String in group[key]:
				out.append(line)
	return out


func _letters() -> void:
	for line in _all_lines():
		for c in line.format({"air": "four", "left": "12", "tries": "three"}):
			ok(c == " " or Hand.has(c), "the hand can write %s in: %s" % [c, line])
		ok(not line.contains("!"), "a quiet voice: %s" % line)
	for near: Array in Pages.NEAR:
		ok(Pages.CLOSE.has(near[1]), "there is a line for %s" % near[0])
	for c in "0123456789":
		ok(Hand.has(c), "the hand can write %s" % c)
	for id: String in Par.NIGHTS:
		for n in range(1, Place.by_id(id).night_count() + 1):
			ok(Pages.VISIT.has(id + str(n)), "%s %d has lines of its own" % [id, n])


## The same night ten times over, and a whole game.
func _variety() -> void:
	var said := []
	var pages := {}
	for i in 10:
		pages[Pages.write(_facts("well", 2, "He never came close.", 3), said)] = true
	ok(pages.size() == 10, "ten different pages for one night: %d" % pages.size())
	said = []
	var lines := {}
	var count := 0
	for id: String in Par.NIGHTS:
		for n in range(1, Par.NIGHTS[id].size() + 1):
			var text := Pages.write(_facts(id, n, "He never came close.", 5), said)
			ok(text.length() < 300 and not text.contains("{"), "short enough: %s" % text)
			for l in text.split(". "):
				lines[l] = true
				count += 1
	ok(lines.size() >= count * 0.75, "a game through, %d of %d sentences are new" % [lines.size(), count])


func _facts(id: String, night: int, closest: String, left: int) -> Dictionary:
	return {"place": id, "night": night, "closest": closest, "used": ["dig", "wall", "pull"] as Array[String], "left": left, "tries": 1,
		"dare": false, "last": false}


func _kept() -> void:
	ok(Journal.medal("well", 1) == 0 and Journal.best("well", 1).is_empty() and Journal.entries().is_empty(), "empty to begin with")
	var evening := survive(niche)
	Progress.save("well", {"well": {"now": evening, "start": evening, "evening": evening, "phase": "build"}}, {"sound": false})
	Journal.put("medals", "well_1", {"survived": true, "quick": true, "dare": false, "left": 12})
	Journal.add({"place": "moat", "night": 9, "text": "They were here again tonight.", "left": 3, "medals": {}})
	Journal.reread()
	ok(Journal.medal("well", 1) == 2 and Journal.best("well", 1).left == 12, "the buttons come back")
	ok(Journal.medal("moat", 9) == 0 and Journal.entries().size() == 1, "and the pages")
	var was := Progress.read()
	ok(Progress.same(was.places.well.now, evening) and was.settings.sound == false, "the hideout is still there")
	Progress.save("well", was.places, {})
	Journal.reread()
	ok(Journal.medal("well", 1) == 2 and Journal.entries()[0].text.begins_with("They"), "saving the game leaves them alone")
	for i in Journal.MOST + 5:
		Journal.add({"text": str(i)})
	ok(Journal.entries().size() == Journal.MOST and Journal.entries()[-1].text == str(Journal.MOST + 4), "the oldest pages fall out")
	var back := Progress.unpack(Place.by_id("well"), Progress.pack(evening))
	ok(back != null and Progress.same(back, evening), "a state packs and unpacks")
	ok(Progress.unpack(Place.by_id("well"), {}) == null, "nothing unpacks to nothing")


## A file from version 1 is not touched before the game itself converts it, and one with nonsense in it still opens.
func _older() -> void:
	_clean()
	var f := ConfigFile.new()
	f.set_value("game", "version", 1)
	f.set_value("game", "phase", "build")
	for part: Array in [["now", vent], ["start", survive(clay_room)]]:
		for k in Progress.parts(part[1]):
			f.set_value(part[0], k, part[1].get(k))
	f.save(FILE)
	var before := FileAccess.get_file_as_string(FILE)
	Journal.put("medals", "well_1", {"survived": true})
	ok(FileAccess.get_file_as_string(FILE) == before, "version 1 is left as it is")
	Progress.save("well", Progress.read().places, {})
	Journal.put("medals", "well_1", {"survived": true})
	Journal.reread()
	ok(Journal.medal("well", 1) == 1 and Progress.same(Progress.read().places.well.now, vent), "and afterwards both are kept")
	f = ConfigFile.new()
	f.set_value("game", "version", 2)
	f.set_value("medals", "well_1", "nonsense")
	f.set_value("journal", "pages", 7)
	f.save(FILE)
	Journal.reread()
	ok(Journal.medal("well", 1) == 0 and Journal.entries().is_empty(), "damaged sections count as empty")
