extends "res://tests/haystacks.gd"
## Crawling with Shift is nothing but jobs that could be done one by one, at the same price, and it leads to the same hideout.


func run() -> bool:
	_same_as_by_hand("along the foot", whole, line(1, 9, 6, 9))
	_same_as_by_hand("from the left", hay.fresh_night(2), line(1, 8, 6, 8))
	_same_as_by_hand("down from the top", whole, line(8, 1, 8, 5))
	_same_as_by_hand("round a bend", hay.fresh_night(4), line(13, 4, 10, 4) + line(10, 5, 10, 7))
	ok(HayCrawl.steps(hay, whole, Vector3i(8, 5, 0)).is_empty(), "nothing where the pull is refused")
	var poor: HaystackState = whole.copy()
	poor.minutes_left = 2.0
	ok(HayCrawl.steps(hay, poor, Vector3i(1, 9, 0)).size() == 1, "no more than the minutes allow")
	ok(HayCrawl.can(hay, PULL) and not HayCrawl.can(hay, STUFF) and not HayCrawl.can(WellPlace.new(), Place.Job.DIG), "only for pulling hay")
	return true


func _same_as_by_hand(what: String, from: HaystackState, tiles: Array) -> void:
	var s := from
	var spent := 0
	for t: Array in tiles:
		var list := HayCrawl.steps(hay, s, Vector3i(t[0], t[1], 0))
		if not ok(not list.is_empty(), "%s: a way to %s" % [what, t]):
			return
		for j in list:
			var c := hay.check(s, j[0], j[1])
			ok(c.ok, "%s: %s at %s: %s" % [what, Place.Job.find_key(j[0]), j[1], c.reason])
			spent += c.cost
			s = hay.apply(s, j[0], j[1])
	var end: Array = tiles[-1]
	ok(not s.outside and s.seat.has(Vector3i(end[0], end[1], 0)), "%s: they lie at the end of it" % what)
	ok(from.minutes_left - s.minutes_left == spent, "%s: it costs what the jobs cost" % what)
	var hand := fit(from, tunnel(tiles))
	ok(hand != null and hand.grid == s.grid and hand.loose == s.loose and hand.carried == s.carried, "%s: the same hideout as by hand" % what)
	ok(hand != null and hand.minutes_left == s.minutes_left, "%s: and as many minutes" % what)
