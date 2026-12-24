extends "res://tests/hideouts.gd"
## Fast enough to wait for, and fast enough to ask in every frame.

const SEARCH_LIMIT_MS := 500.0
const FRAME_LIMIT_MS := 1.0


func run() -> bool:
	var slowest := 0.0
	for c: Array in [["vent", vent], ["big room", big_room], ["deep dip", deep_dip], ["swap", swap_for_clay],
			["warren of 60", _warren(60, false)], ["warren of 200", _warren(200, false)], ["warren of 200, boarded", _warren(200, true)]]:
		var s := on_night(c[1], 4)
		var best := INF
		for i in 3:
			var from := Time.get_ticks_usec()
			Sim.run_search(s)
			best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
		slowest = maxf(slowest, best)
		note("night 4 search, %s: %.0f ms" % [c[0], best])
	ok(slowest < SEARCH_LIMIT_MS, "the slowest search takes %.0f ms" % slowest)

	var big := _warren(200, false)
	var start_air := Time.get_ticks_usec()
	for i in 20:
		Sim.air_info(big)
	var air := (Time.get_ticks_usec() - start_air) / 20000.0
	var start_check := Time.get_ticks_usec()
	for i in 1000:
		Sim.check(big, DIG, Senses.pos_of(hash(i) % big.grid.size()))
	var each := (Time.get_ticks_usec() - start_check) / 1000000.0
	var start_first := Time.get_ticks_usec()
	Sim.check(big.copy(), DIG, Vector3i(21, 12, 2))
	var first := (Time.get_ticks_usec() - start_first) / 1000.0
	ok(air < FRAME_LIMIT_MS, "air_info takes %.2f ms" % air)
	ok(each < FRAME_LIMIT_MS and first < FRAME_LIMIT_MS, "check takes %.3f ms, %.2f ms the first time" % [each, first])
	note("200 tiles: air_info %.2f ms, check %.4f ms, first check on a new hideout %.2f ms" % [air, each, first])
	return true


## Far more digging than four nights allow, open to the smoke. The player sits deep in the well's own shadow.
func _warren(tiles: int, boarded: bool) -> GameState:
	var s := deep_dip.copy()
	s.minutes_left = 100000.0
	var queue: Array[Vector3i] = [s.player]
	var at := 0
	while at < queue.size() and s.spoil < tiles:
		for d in Senses.NEIGHBOURS:
			var n := Sim.apply(s, DIG, queue[at] + d) if queue[at].y + d.y >= 16 else null
			if n:
				s = n
				queue.append(queue[at] + d)
		at += 1
	ok(s.spoil >= tiles, "the warren has %d tiles" % s.spoil)
	if boarded:
		for i in range(1, queue.size(), 3):
			s = Sim.apply(s, BOARDS, queue[i])
	return s
