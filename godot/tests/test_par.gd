extends "res://tests/hideouts.gd"
## Every button of every night can be earned: a hideout for each, built through the rules from a state that was reached by
## surviving the nights before it, or from one the game itself offers.

var well: WellPlace = WellPlace.new()
var barrels = load("res://tests/barrels.gd").new()
var hays = load("res://tests/haystacks.gd").new()
var horses = load("res://tests/horses.gd").new()

const YAWN := [[Place.Job.MOVE, 16, 9], [Place.Job.PULL, 15, 9], [Place.Job.PULL, 14, 9], [Place.Job.STUFF, 15, 5], [Place.Job.STUFF, 5, 1],
	[Place.Job.PULL, 13, 9], [Place.Job.MOVE, 13, 9], [Place.Job.STUFF, 15, 9], [Place.Job.PULL, 12, 9], [Place.Job.MOVE, 12, 9],
	[Place.Job.BOARD, 14, 9], [Place.Job.PULL, 11, 9], [Place.Job.BOARD, 11, 9], [Place.Job.PULL, 12, 8], [Place.Job.BOARD, 12, 8],
	[Place.Job.PULL, 13, 8], [Place.Job.BOARD, 13, 8]]


## As the horse stands before the road, for the dares of nights 2 and 3.
const LEVEL := [[Place.Job.REMOVE, 9, 8], [Place.Job.STONE, 2, 8], [Place.Job.STRAW, 8, 7], [Place.Job.STRAW, 5, 7], [Place.Job.STRAW, 4, 7],
	[Place.Job.STRAW, 2, 7], [Place.Job.STRAW, 4, 6], [Place.Job.STRAW, 4, 5], [Place.Job.STRAW, 13, 2], [Place.Job.MOVE, 2, 6]]
const STAYS := [
	[Place.Job.STRAW, 9, 8], [Place.Job.STRAW, 2, 8], [Place.Job.STRAW, 10, 7], [Place.Job.STRAW, 9, 7], [Place.Job.STRAW, 8, 7], [Place.Job.STONE, 7, 7],
	[Place.Job.STRAW, 3, 7], [Place.Job.STRAW, 2, 7], [Place.Job.STRAW, 1, 7], [Place.Job.STRAW, 10, 6], [Place.Job.STRAW, 8, 6], [Place.Job.STRAW, 7, 6],
	[Place.Job.STRAW, 2, 6], [Place.Job.STRAW, 1, 6], [Place.Job.STRAW, 10, 5], [Place.Job.STRAW, 8, 5], [Place.Job.STRAW, 11, 3], [Place.Job.MOVE, 4, 7],
	[Place.Job.MOVE, 4, 7], [Place.Job.STRAW, 6, 7], [Place.Job.STRAW, 5, 7], [Place.Job.STRAW, 6, 6], [Place.Job.MOVE, 3, 6]]


func run() -> bool:
	horses.build_all()
	_buttons()
	_not_for_nothing()
	_unknown()
	failures.append_array(barrels.failures)
	failures.append_array(hays.failures)
	failures.append_array(horses.failures)
	return true


## [place, night, the evening it began with, the hideout at the first patrol, the hideout at the second or null]
func _cases() -> Array:
	var b = barrels
	var h = hays
	var room5 := survive(big_room)
	var still := build(room5, [[DIG, 24, 11, 2], [DIG, 24, 12, 2], [DIG, 24, 11, 3], [DIG, 24, 11, 1], [SCATTER, 0, 0, 0]])
	var vent5 := survive(vent)
	var tall4: BarrelState = b.outlive(b.tall)
	var gap4 := b.barrel.next_visit(tall4) as BarrelState
	var hay4: HaystackState = h.hay.next_night(h.low_right)
	var o: HorsePlace = horses.horse
	var in_horse: Dictionary = horses.built
	return [
		[well, 1, "quick", start, niche],
		[well, 1, "dare", start, deep_well],
		[well, 2, "quick", survive(back_niche), back_corner],
		[well, 2, "dare", survive(niche), up_bend],
		[well, 3, "quick", survive(back_corner), build(survive(back_corner), [[CLAY, 20, 11, 3]])],
		[well, 3, "dare", survive(back_corner), crack_dip],
		[well, 4, "quick", survive(crack_dip), deep_dip],
		[well, 4, "dare", survive(clay_room), vent],
		[well, 5, "quick", vent5, vent5, build(well.next_visit(vent5), [[REMOVE, 26, 7, 4], [DIG, 22, 12, 2], [DIG, 23, 12, 2]])],
		[well, 5, "dare", room5, still, well.next_visit(still)],
		[b.barrel, 1, "quick", b.full, b.corner],
		[b.barrel, 1, "dare", b.full, b.false_floor],
		[b.barrel, 2, "quick", b.outlive(b.corner), b.air_hose],
		[b.barrel, 2, "dare", b.outlive(b.corner), b.air_hose],
		[b.barrel, 3, "quick", b.outlive(b.tap_hose), b.tall_at_tap],
		[b.barrel, 3, "dare", b.outlive(b.tap_hose), b.tall_at_tap],
		[b.barrel, 4, "quick", tall4, tall4, b.fit(gap4, [[REMOVE_, 0, 6], [b.WALL, 0, 8], [b.WALL, 1, 8], [REMOVE_, 1, 7]])],
		[b.barrel, 4, "dare", tall4, tall4, b.fit(gap4, [[REMOVE_, 0, 6], [b.WALL, 0, 8], [b.WALL, 1, 8], [REMOVE_, 1, 7]])],
		[h.hay, 1, "quick", h.whole, h.straight_down],
		[h.hay, 1, "dare", h.whole, h.fit(h.straight_down, [[h.STUFF, 5, 1], [h.STUFF, 11, 1], [h.COMB, 5, 1], [h.COMB, 11, 1]])],
		[h.hay, 2, "quick", h.outlive(h.straight_down), h.further_down],
		[h.hay, 2, "dare", h.hay.fresh_night(2), h.decoys],
		[h.hay, 3, "quick", h.outlive(h.deep_bend), h.middle],
		[h.hay, 3, "dare", h.hay.fresh_night(3), h.fit(h.hay.fresh_night(3), YAWN)],
		[h.hay, 4, "quick", hay4, hay4, h.from_low_right],
		[h.hay, 4, "dare", h.hay.fresh_night(4), h.bend_right, h.move_on],
		[o, 1, "quick", o.new_game(), in_horse.n1a],
		[o, 1, "dare", o.new_game(), in_horse.n1d],
		[o, 2, "quick", o.next_night(in_horse.n1b), in_horse.n1b2],
		[o, 2, "dare", o.next_night(in_horse.n1a), _work(o, o.next_night(in_horse.n1a), LEVEL)],
		[o, 3, "quick", o.next_night(in_horse.n2a), in_horse.n2a3],
		[o, 3, "dare", o.fresh_night(3), _work(o, o.fresh_night(3), STAYS)],
		[o, 4, "quick", o.fresh_night(4), in_horse.n4a, in_horse.n4a5],
		[o, 4, "dare", o.fresh_night(4), in_horse.n4b, in_horse.n4b5],
	]


func _work(place: Place, s: GameState, jobs: Array) -> GameState:
	for j: Array in jobs:
		if s:
			s = place.apply(s, j[0], Vector3i(j[1], j[2], 0))
	return s


const REMOVE_ := Place.Job.REMOVE


func _buttons() -> void:
	var seen := {}
	for c: Array in _cases():
		var place: Place = c[0]
		var what := "%s %d, %s" % [place.id(), c[1], c[2]]
		var searched: Array = c.slice(4)
		if not ok(not searched.has(null) and c[3] != null, "%s: it can be built" % what):
			continue
		var record := {"evening": c[3], "searched": searched, "results": searched.map(func(s: GameState) -> SearchResult: return place.run_search(s))}
		ok(searched[0].night == c[1] and searched.size() == place.visit_count(c[1]), "%s: on its night" % what)
		var j := Par.judge(place, record)
		ok(j.survived and j[c[2]], "%s: %s, %s" % [what, j, record.results.map(func(r: SearchResult) -> String: return r.title + r.closest)])
		seen["%s%d%s" % [place.id(), c[1], c[2]]] = true
		note("%s: %d left over, asked %d" % [what, j.left, Par.of(place.id(), c[1]).leave])
	for id: String in Par.NIGHTS:
		ok(Par.NIGHTS[id].size() == Place.by_id(id).night_count(), "%s has a line for every night" % id)
		for night in range(1, Par.NIGHTS[id].size() + 1):
			ok(seen.has("%s%dquick" % [id, night]) and seen.has("%s%ddare" % [id, night]), "%s %d is proven" % [id, night])


## The usual answers do not bring the dare by accident, and being found brings nothing.
func _not_for_nothing() -> void:
	var b = barrels
	var h = hays
	for c: Array in [[well, start, niche], [well, survive(niche), one_board], [well, survive(one_board), clay_room], [well, survive(clay_room), big_room],
			[b.barrel, b.full, b.corner], [b.barrel, b.outlive(b.corner), b.wider], [b.barrel, b.outlive(b.air_hose), b.tall],
			[h.hay, h.whole, h.foot_bend], [h.hay, h.hay.fresh_night(2), h.low], [h.hay, h.outlive(h.low), h.boarded],
			[horses.horse, horses.horse.new_game(), horses.built.n1b], [horses.horse, horses.horse.fresh_night(2), horses.built.n2a],
			[horses.horse, horses.horse.fresh_night(3), horses.built.n3a]]:
		var place: Place = c[0]
		var j := Par.judge(place, {"evening": c[1], "searched": [c[2]], "results": [place.run_search(c[2])]})
		ok(j.survived and not j.dare, "%s %d: hidden, and no dare" % [place.id(), c[2].night])
	for id in Place.all_ids():
		var place := Place.by_id(id)
		var s := place.new_game()
		var j := Par.judge(place, {"evening": s, "searched": [s], "results": [place.run_search(s)]})
		ok(not j.survived and not j.quick and not j.dare, "%s: doing nothing earns nothing" % id)


class Moat extends BarrelPlace:
	func id() -> String:
		return "moat"


## A place nobody wrote anything for yet.
func _unknown() -> void:
	var moat := Moat.new()
	ok(Par.of("moat", 1).is_empty() and Par.of("well", 99).is_empty(), "no par")
	var j := Par.judge(moat, {"evening": barrels.full, "searched": [barrels.corner], "results": [moat.run_search(barrels.corner)]})
	ok(j.survived and not j.quick and not j.dare, "one button")
	var solver := Solver.of(moat, moat.new_game())
	while not solver.step():
		pass
	ok(solver.best.is_empty(), "no plan, and it says so")
	ok(Lessons.first_night(moat, moat.new_game(), {}).is_empty(), "no lessons")
	var text := Pages.write({"place": "moat", "night": 1, "closest": "The moat was deep.", "used": Pages.used(moat, barrels.full, barrels.corner), "left": 3,
		"tries": 1, "dare": false, "last": false}, [])
	ok(text.length() > 30, "a plain page: %s" % text)
