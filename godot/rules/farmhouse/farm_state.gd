class_name FarmState
extends RefCounted
## The kitchen on the evening before the visit, and the hollow under it. Never changed: FarmPlace.apply gives a new one.

enum Flag { CREAKS = 1, NAILED = 2, RUG = 4, CLUE = 8 }

const BOARDS := 14
const HOLLOW := Vector2i(2, 12) ## The first and the last board with room under it.
const DOOR := 1
const STOVE := 3
const DRESSER := 10
const WINDOW := 12
const MILK := 9 ## Where the can and its pump stand.

var boards := PackedByteArray()
var table := 6 ## Its leftmost board. It is three wide: his chair at the left end, the farmer's at the right.
var folk: Array[int] = [5, 7, 10] ## The leftmost board of each of the three. They take two.
var blankets: Array[bool] = [false, false, false]
var clues: Array[StringName] = [&"cup", &"mitten", &"sawdust", &"blanket"]
var minutes_left := 0.0
var minutes_total := 0.0


func copy() -> FarmState:
	var s := FarmState.new()
	s.boards = boards.duplicate()
	s.table = table
	s.folk = folk.duplicate()
	s.blankets = blankets.duplicate()
	s.clues = clues.duplicate()
	s.minutes_left = minutes_left
	s.minutes_total = minutes_total
	return s


func has(board: int, flag: int) -> bool:
	return board >= 0 and board < BOARDS and boards[board] & flag != 0


## The rug's leftmost board, or -1 while it is rolled up.
func rug() -> int:
	for i in BOARDS:
		if boards[i] & Flag.RUG:
			return i
	return -1


func his_chair() -> int:
	return table


func my_chair() -> int:
	return table + 2


func under_table(board: int) -> bool:
	return board >= table and board <= table + 2


func creaks(board: int) -> bool:
	return has(board, Flag.CREAKS) and not has(board, Flag.NAILED)


## New heads in an old floor, with nothing over them.
func shows_nails(board: int) -> bool:
	return has(board, Flag.NAILED) and not has(board, Flag.RUG) and not under_table(board)


## How many boards there are between somebody below and a board above. 0: right under it.
func far(who: int, board: float) -> float:
	return maxf(0.0, maxf(folk[who] - board, board - folk[who] - 1.0))


## Where a clue lies, for pointing at it.
func clue_at(clue: StringName) -> int:
	match clue:
		&"cup":
			return DRESSER
		&"mitten":
			return STOVE
		&"sawdust":
			return FarmPlace.SAWDUST
		&"blanket":
			return my_chair()
	return -1
