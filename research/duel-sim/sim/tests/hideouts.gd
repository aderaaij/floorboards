extends "res://tests/test_case.gd"
## The hideouts the other tests are about, each built through Sim.apply and carried over from the night before.

var start: GameState = Sim.new_game()
# Night 1
var niche: GameState = build(start, [[DIG, 21, 11, 2], [MOVE, 21, 11, 2]])
var back_niche: GameState = build(start, [[DIG, 20, 11, 3], [MOVE, 20, 11, 3]])
var deep_well: GameState = build(start, [[DIG, 20, 12, 2], [DIG, 20, 13, 2], [MOVE, 20, 13, 2]])
# Night 2
var one_board: GameState = build(survive(niche), [[DIG, 22, 11, 2], [MOVE, 22, 11, 2], [BOARDS, 21, 11, 2]])
var back_corner: GameState = build(survive(back_niche), [[DIG, 20, 11, 4], [DIG, 21, 11, 4], [MOVE, 21, 11, 4]])
var up_bend: GameState = build(survive(niche), [[DIG, 22, 11, 2], [DIG, 22, 10, 2], [MOVE, 22, 10, 2]])
var false_floor: GameState = build(survive(deep_well), [[BOARDS, 20, 12, 2]])
# Night 3
var two_boards: GameState = build(survive(one_board), [[DIG, 23, 11, 2], [MOVE, 23, 11, 2], [BOARDS, 22, 11, 2]])
var clay_room: GameState = build(survive(one_board),
	[[REMOVE, 21, 11, 2], [CLAY, 21, 11, 2], [DIG, 23, 11, 2], [MOVE, 23, 11, 2]])
var crack_dip: GameState = build(survive(back_corner),
	[[DIG, 22, 11, 4], [DIG, 22, 12, 4], [DIG, 22, 13, 4], [DIG, 22, 14, 4], [MOVE, 22, 14, 4]])
# Night 4
var vent: GameState = build(survive(clay_room), [
	[PIPE, 24, 11, 2], [PIPE, 25, 11, 2], [PIPE, 26, 11, 2], [PIPE, 26, 11, 3], [PIPE, 26, 11, 4],
	[PIPE, 26, 10, 4], [PIPE, 26, 9, 4], [PIPE, 26, 8, 4], [PIPE, 26, 7, 4]])
var big_room: GameState = build(survive(clay_room),
	[[DIG, 22, 12, 2], [DIG, 23, 12, 2], [DIG, 22, 11, 3], [DIG, 23, 11, 3], [DIG, 23, 11, 1]])
var deep_dip: GameState = build(survive(crack_dip), [[DIG, 22, 15, 4], [DIG, 22, 16, 4], [MOVE, 22, 16, 4]])
var swap_for_clay: GameState = build(survive(two_boards), [
	[REMOVE, 21, 11, 2], [CLAY, 21, 11, 2], [REMOVE, 22, 11, 2],
	[DIG, 22, 12, 2], [DIG, 23, 12, 2], [DIG, 22, 11, 3], [DIG, 23, 11, 3], [DIG, 23, 11, 1]])
