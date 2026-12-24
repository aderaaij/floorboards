extends "res://tests/hideouts.gd"
## A night that was reached can be played again, and nothing that was reached is lost by it. In a file of its own.

const FILE := "user://test-book.cfg"


func run() -> bool:
	var path := Progress.path
	var off := Progress.off
	Progress.path = FILE
	Progress.off = false
	_clean()
	_nights()
	_old_file()
	_clean()
	Progress.path = path
	Progress.off = off
	NightBook._from = "-"
	return true


func _clean() -> void:
	NightBook._from = "-"
	for f: String in [FILE, FILE + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


## As if the game was closed and opened.
func _again() -> void:
	NightBook._from = "-"


func _nights() -> void:
	var place := HaystackPlace.new()
	var one := place.new_game()
	var two := place.fresh_night(2)
	var three := place.fresh_night(3)
	for s: GameState in [one, two, three]:
		NightBook.begin("haystack", s)
	Progress.save("haystack", {"haystack": {"now": three, "start": three, "evening": three, "phase": "build"}}, {})
	_again()
	ok(NightBook.reached("haystack", 1) == 3, "three nights were reached")
	ok(NightBook.reached("well", 1) == 1, "and one of the well")
	ok(Progress.same(NightBook.open("haystack", 2).now, two), "the second opens on its evening")
	# half way through the third, back to the first
	var worked := place.apply(three, Place.Job.PULL, Vector3i(5, 9, 0))
	if worked == null:
		worked = place.spend_minutes(three, 3.0)
	NightBook.put_aside("haystack", {"now": worked, "start": three, "evening": three})
	Progress.save("haystack", {"haystack": NightBook.open("haystack", 1)}, {})
	_again()
	ok(NightBook.reached("haystack", 1) == 3, "the third is not lost")
	var page := NightBook.open("haystack", 3)
	ok(Progress.same(page.now, worked) and Progress.same(page.start, three), "nor the work in it")
	ok(Progress.read().places.haystack.now.night == 1, "and the first is what is played")
	NightBook.finish("haystack")
	_again()
	ok(NightBook.is_finished("haystack") and NightBook.reached("haystack", 1) == 4, "finished stays finished")
	NightBook.begin("haystack", place.fresh_night(4))
	ok(Progress.same(NightBook.open("haystack", 3).now, worked), "another night does not touch it")
	NightBook.taken("haystack", 3)
	ok(Progress.same(NightBook.open("haystack", 3).now, three), "work that was taken up is no longer in the book")


## From before there was a book: only what can be promised is offered.
func _old_file() -> void:
	_clean()
	var now: GameState = vent
	Progress.save("well", {"well": {"now": now, "start": now, "evening": now, "phase": "build"}}, {})
	_again()
	ok(NightBook.reached("well", now.night) == now.night, "the well is where it was")
	ok(not NightBook.open("well", 1).is_empty(), "the first night can always be played")
	ok(NightBook.open("well", 2).is_empty(), "the hideout of the second is not known")
