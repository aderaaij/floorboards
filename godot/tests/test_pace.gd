extends "res://tests/test_case.gd"
## Evenings with made-up frame times: when automatic quality goes down, when it does not, and that it comes back.

const DUE := 1.0 / 60.0
const COST: Array[float] = [4.0, 7.0, 10.0] ## Milliseconds of the card at each level on a computer that can do all of it.

var downs := 0
var rises := 0
var dice := RandomNumberGenerator.new()


func run() -> bool:
	_fine()
	_stalls()
	_busy_processor()
	_bad_minute()
	_weak_card()
	_very_weak_card()
	_silent_driver()
	_border()
	_guessed_too_low()
	return true


## Plays so many seconds. weight: how much slower the card is than the one of COST. work: milliseconds of the processor.
## A frame waits for the screen, so it takes one, two or three times DUE. Every half minute the picture is covered once.
func _play(p: Pace, seconds: float, weight: float, work := 3.0, tells := true, stall := 0) -> void:
	var t := 0.0
	var covered := 0.0
	var n := 0
	while t < seconds:
		n += 1
		var card := COST[p.level] * p.squeeze * p.squeeze * weight * dice.randf_range(0.93, 1.07)
		var took := ceilf(maxf(card, work) / 1000.0 / DUE - 0.02) * DUE
		if stall > 0 and n % stall == 0:
			took += 0.4
		t += took
		covered += took
		if p.frame(took, card if tells else 0.0, DUE) == Pace.DOWN:
			downs += 1
		if covered > 30.0:
			covered = 0.0
			if p.may_rise:
				p.rise()
				rises += 1


func _new(level: int, fell := false) -> Pace:
	downs = 0
	rises = 0
	dice.seed = 4
	return Pace.new(level, fell)


func _fine() -> void:
	var p := _new(2)
	_play(p, 1200.0, 1.0)
	ok(downs == 0 and rises == 0 and p.level == 2 and p.worth_keeping(), "a computer that can do it is left alone, and that is kept")
	ok(not p.worth_keeping(), "once")


func _stalls() -> void:
	for every: int in [60, 12, 4]:
		var p := _new(2)
		_play(p, 300.0, 1.0, 3.0, true, every)
		ok(downs == 0, "one frame of %d that takes half a second is not a slow card" % every)


func _busy_processor() -> void:
	var p := _new(2)
	_play(p, 60.0, 1.0, 45.0)
	ok(downs == 0 and p.level == 2, "a minute of 20 frames a second with a card that is idle changes nothing")


## Another program has the card for a minute.
func _bad_minute() -> void:
	var p := _new(2)
	_play(p, 120.0, 1.0)
	_play(p, 60.0, 3.5)
	ok(p.level < 2 and not p.worth_keeping(), "a bad minute: level %d, squeeze %.2f, and it is not remembered" % [p.level, p.squeeze])
	ok(rises == 0, "not up and down in it")
	_play(p, 240.0, 1.0)
	ok(p.level == 2 and p.squeeze == 1.0, "four minutes later all is back: level %d, squeeze %.2f" % [p.level, p.squeeze])
	ok(rises == 1, "in one step, for it is known what fits: %d" % rises)
	var d := downs
	_play(p, 600.0, 1.0)
	ok(downs == d and p.worth_keeping(), "and it stays")


func _weak_card() -> void:
	var p := _new(2)
	_play(p, 1800.0, 2.0)
	ok(p.level == 1 and p.squeeze == 1.0 and downs == 1 and rises == 0, "a card that can do medium gets medium: %d, %.2f, %d down, %d up" % [p.level, p.squeeze, downs, rises])
	ok(p.worth_keeping(), "and that is kept")
	p = _new(2)
	_play(p, 1800.0, 3.3)
	ok(p.level == 0 and p.squeeze == 1.0 and downs == 2, "low is fast enough, so it keeps all its lines: %d, %.2f" % [p.level, p.squeeze])


func _very_weak_card() -> void:
	var p := _new(2)
	_play(p, 25.0, 6.0)
	ok(p.squeeze == 1.0, "fewer lines are not for the first half minute")
	_play(p, 1800.0, 6.0)
	ok(p.level == 0 and p.squeeze < 1.0 and p.squeeze > 0.5 and rises == 0, "but when low is too slow for long: %.2f" % p.squeeze)
	ok(not p.worth_keeping(), "that is found out again every time")


## The driver does not say what the card needs.
func _silent_driver() -> void:
	var p := _new(2)
	_play(p, 1800.0, 2.0, 3.0, false)
	ok(p.level == 1 and p.squeeze == 1.0 and downs <= 4, "without a word from the card: level %d, %d down, %d up in half an hour" % [p.level, downs, rises])
	p = _new(2)
	_play(p, 200.0, 1.0, 45.0, false)
	ok(p.squeeze == 1.0 and downs <= 2, "a busy processor: tried %d times, and it did not help" % downs)
	_play(p, 300.0, 1.0, 3.0, false)
	ok(p.level == 2, "so it was taken back: level %d" % p.level)


## Medium looks as if there was room above, and there is not. It must not swing all evening.
func _border() -> void:
	var p := _new(2)
	_play(p, 40.0, 1.9)
	ok(p.level == 1, "high is too much")
	for i in 6:
		_play(p, 300.0, 0.95) # room
		_play(p, 90.0, 1.9)
	ok(downs <= 7, "%d times down in forty minutes that change all the time" % downs)


func _guessed_too_low() -> void:
	var p := _new(0)
	_play(p, 300.0, 0.7)
	ok(p.level == 2 and downs == 0, "a guess that was too low is mended: level %d" % p.level)
	p = _new(0, true)
	_play(p, 400.0, 0.7)
	ok(p.level == 2, "and so is a level kept from a bad evening: level %d" % p.level)
	p = _new(0)
	_play(p, 600.0, 2.0)
	ok(p.level == 0 or downs <= 1, "but not without room: level %d, %d down" % [p.level, downs])
