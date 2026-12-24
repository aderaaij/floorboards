class_name NightBook
extends RefCounted
## Which nights were reached, and with what: the hideout somebody had on the evening of each night, so that a night can be
## played again. Kept beside the progress, in the same file, in sections of its own that Progress leaves alone:
## book.<place>.<night>.evening, and .now and .start for work that was left for another night. While a night is being played
## its work is among the progress and not here.
##
## Somebody can come to the same night with another hideout. Then the work that was left there is not lost: it is one of the
## others of that night, book.<place>.<night>.other0 and so on, and can be taken up instead.

const MOST := 8 ## Others kept for one night. After that the oldest goes.
const PARTS: Array[String] = ["evening", "now", "start"]

static var _nights: Dictionary = {} ## place -> night -> {evening, others: Array, and perhaps now and start}
static var _finished: Dictionary = {}
static var _from := "-" ## The file this was read from.


static func _load() -> void:
	var from := "" if Progress.off else Progress.path
	if from == _from:
		return
	_from = from
	_finished = {}
	_nights = {}
	var f := Progress.current()
	for id in Place.all_ids():
		_nights[id] = {}
		var ended: Variant = f.get_value("book", "finished_" + id, false)
		_finished[id] = ended is bool and ended
		for night in range(1, Place.by_id(id).night_count() + 1):
			var name_ := "book.%s.%d." % [id, night]
			var page := _take(f, name_, id, night)
			var others: Array[Dictionary] = []
			for i in MOST:
				var other := _take(f, name_ + "other%d." % i, id, night)
				if other.size() == PARTS.size():
					others.append(other)
			if page.has("evening") or others.size() > 0:
				page["others"] = others
				_nights[id][night] = page


static func _take(f: ConfigFile, name_: String, id: String, night: int) -> Dictionary:
	var out := {}
	for what in PARTS:
		var s := Progress._take(f, name_ + what, id)
		if s and s.night == night:
			out[what] = s
	return out


static func _write(id: String, night: int) -> void:
	Progress.change(func(f: ConfigFile) -> void:
		f.set_value("book", "finished_" + id, _finished.get(id, false))
		var page: Dictionary = _nights[id].get(night, {})
		var others: Array = page.get("others", [])
		var name_ := "book.%s.%d." % [id, night]
		_put(f, name_, page)
		for i in MOST:
			_put(f, name_ + "other%d." % i, others[i] if i < others.size() else {}))


static func _put(f: ConfigFile, name_: String, page: Dictionary) -> void:
	for what in PARTS:
		if f.has_section(name_ + what):
			f.erase_section(name_ + what)
		if page.has(what):
			Progress._put(f, name_ + what, page[what])


## A night begins. Work that was left on it, from another time, goes to the others.
static func begin(id: String, evening: GameState) -> void:
	_load()
	var night := evening.night
	var page: Dictionary = _nights[id].get(night, {})
	var others: Array[Dictionary] = []
	others.assign(page.get("others", []))
	if page.has("now"):
		if not (Progress.same(page.now, page.evening) and Progress.same(page.evening, evening)):
			_add(others, {"evening": page.evening, "now": page.now, "start": page.get("start", page.evening)})
	elif page.has("evening") and Progress.same(page.evening, evening):
		return
	elif page.is_empty() and night == 1 and Progress.same(evening, Place.by_id(id).new_game()):
		return # What everybody begins with. Nothing was played yet, so there is nothing to keep.
	_nights[id][night] = {"evening": evening, "others": others}
	_write(id, night)


static func _add(others: Array[Dictionary], page: Dictionary) -> void:
	for o in others:
		if Progress.same(o.now, page.now) and Progress.same(o.evening, page.evening):
			return
	others.append(page)
	if others.size() > MOST:
		others.pop_front()


## Leaves a night that is not over for another one. was: as in Main.kept.
static func put_aside(id: String, was: Dictionary) -> void:
	_load()
	var night: int = was.now.night
	var others: Array[Dictionary] = []
	others.assign(_nights[id].get(night, {}).get("others", []))
	_nights[id][night] = {"evening": was.evening, "now": was.now, "start": was.start, "others": others}
	_write(id, night)


## The night is played now, so its work is no longer here.
static func taken(id: String, night: int) -> void:
	_load()
	var page: Dictionary = _nights[id].get(night, {})
	if page.has("now"):
		page.erase("now")
		page.erase("start")
		_write(id, night)


## How many other hideouts there are for this night.
static func others(id: String, night: int) -> int:
	_load()
	return _nights[id].get(night, {}).get("others", []).size()


## Leaves the hideout of a night and takes up the other one, or the next of them. was and the answer: as in Main.kept.
static func swap(id: String, was: Dictionary) -> Dictionary:
	_load()
	var night: int = was.now.night
	var list: Array[Dictionary] = []
	list.assign(_nights[id].get(night, {}).get("others", []))
	if list.is_empty():
		return was
	var next: Dictionary = list.pop_front()
	_add(list, {"evening": was.evening, "now": was.now, "start": was.start})
	_nights[id][night] = {"evening": next.evening, "others": list}
	_write(id, night)
	return {"now": next.now, "start": next.start, "evening": next.evening, "phase": "build"}


static func finish(id: String) -> void:
	_load()
	if not _finished.get(id, false):
		_finished[id] = true
		_write(id, Place.by_id(id).night_count())


static func is_finished(id: String) -> bool:
	_load()
	return _finished.get(id, false)


## The last night that was reached. now: the one the place is at.
static func reached(id: String, now: int) -> int:
	_load()
	var most := now
	for night: int in _nights[id]:
		most = maxi(most, night)
	return Place.by_id(id).night_count() if _finished.get(id, false) else most


## Is there a hideout from then? Files from before this book know only the night they were at.
static func is_kept(id: String, night: int) -> bool:
	_load()
	return _nights[id].get(night, {}).has("evening")


## The evening of a night with nothing of the player's own in it. Where a place has no special beginning for that night it is
## the place as it was before anybody hid there.
static func scratch(place: Place, night: int) -> GameState:
	var s: GameState = null if night == 1 else place.fresh_night(night)
	if s == null:
		s = place.new_game()
		s.night = night
		s.minutes_total = float(place.night_info(night).minutes)
		s.minutes_left = s.minutes_total
	return s


## {now, start, evening, phase} to take up a night with: the hideout of then, or else from scratch.
static func open(id: String, night: int) -> Dictionary:
	_load()
	var page: Dictionary = _nights[id].get(night, {})
	var place := Place.by_id(id)
	var evening: GameState = page.get("evening")
	if evening == null:
		evening = scratch(place, night)
	return {"now": page.get("now", evening), "start": page.get("start", evening), "evening": evening, "phase": "build"}


## What a night earned, 0 to 3.
static func medal(id: String, night: int) -> int:
	return clampi(Journal.medal(id, night), 0, 3)
