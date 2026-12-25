extends "res://tests/test_case.gd"
## The visit to the farmhouse, played by a bot. What is easy, what is possible, and that nothing comes out of the blue.

const Bot := preload("res://tests/farm_bot.gd")
const J := FarmPlace.Job


func run() -> bool:
	_words()
	_same()
	return true


## The kitchen after these jobs, each of which has to be allowed.
func evening(jobs: Array) -> FarmState:
	var s := FarmPlace.new_game()
	for j: Array in jobs:
		var c := FarmPlace.check(s, j[0], j[1])
		if not ok(c.ok, "%s at %s: %s" % [J.find_key(j[0]), j[1], c.reason]):
			return s
		s = FarmPlace.apply(s, j[0], j[1])
	return s


## The rules know only ids; for every one of them there are words.
func _words() -> void:
	for id in Visit.WAYS:
		for n in range(1, Visit.WAYS[id] + 1):
			ok(FarmTalk.line("%s_%d" % [id, n]) != "", "words for %s_%d" % [id, n])
	for b in FarmPlace.plan():
		ok(FarmTalk.of("plan", b.id) != "", "words for %s" % b.id)
	for l: Dictionary in FarmTalk.all().lines.values() + FarmTalk.all().answers.values():
		ok(l.text != "" and not l.text.contains("!"), l.text)


func _same() -> void:
	var one := Bot.new().play(FarmPlace.new_game(), 5)
	var two := Bot.new().play(FarmPlace.new_game(), 5)
	ok(one.log_ == two.log_ and one.over == two.over and one.t == two.t, "the same visit twice")
	ok(one.over == &"found", "nothing done, and he finds them")
