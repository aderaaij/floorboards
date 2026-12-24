class_name DuelPlace
extends RefCounted
## What a place adds for the duel: how the player leaves it, how it looks from outside and how it answers a searcher.
## No state of its own. Occupied says whether the hider is in this place; when not, whoever is in the state is ignored.

const SIDES: Array[String] = ["left", "right"]


static func by_id(place_id: String) -> DuelPlace:
	match place_id:
		"barrel":
			return DuelBarrel.new()
		"haystack":
			return DuelHaystack.new()
	return null


func rules() -> Place:
	return null


## The untouched place.
func untouched() -> GameState:
	return null


## With nobody inside. Null when the player cannot get out.
func leave(_s: GameState) -> GameState:
	return null


## {method, name, price, aim, hint}
func methods() -> Array[Dictionary]:
	return []


## Does this method change what the others would find?
func changes(_method: String) -> bool:
	return false


## Every aim a method has in this place, whatever happened to it.
func aims(_method: String) -> Array:
	return [null]


## Why this aim makes no sense, judged by what can be seen, or "".
func aim_problem(_outside: Dictionary, _method: String, _at: Variant) -> String:
	return ""


## Plain values only, and only what can be seen from outside.
func outside(_s: GameState, _occupied: bool) -> Dictionary:
	return {}


## An outside from another computer, checked and in the usual form. Empty when it cannot be one.
func read_outside(_d: Dictionary) -> Dictionary:
	return {}


## {state, clues, film, found}
func perform(_s: GameState, _occupied: bool, _method: String, _at: Variant) -> Dictionary:
	return {}


## A film from another computer, checked. Null when it cannot be one.
func read_film(_method: String, _film: Dictionary) -> Variant:
	return null


## What the searcher reads after an action.
func words(_method: String, _film: Dictionary, _found: bool) -> String:
	return ""


func in_grid(_x: int, _y: int) -> bool:
	return false


func clue_kinds() -> Array[String]:
	return []


# --- Reading what another computer sent -------------------------------------------------------------------------

## A whole number between these two, or -1. Numbers come out of JSON as floats.
static func whole(v: Variant, low: int, high: int) -> int:
	if (v is int or v is float) and v >= low and v <= high and v == floorf(v):
		return int(v)
	return -1


## A list of [x, y] inside the grid, or [x, y, n] with n from low to high, sorted and without doubles. Null when it is not.
func read_tiles(v: Variant, extra: bool = false, low: int = 0, high: int = 0) -> Variant:
	if not v is Array or v.size() > 250:
		return null
	var out := []
	for t: Variant in v:
		if not t is Array or t.size() != (3 if extra else 2):
			return null
		var x := whole(t[0], 0, 99)
		var y := whole(t[1], 0, 99)
		if x < 0 or y < 0 or not in_grid(x, y):
			return null
		if extra:
			var n := whole(t[2], low, high)
			if n < 0:
				return null
			out.append([x, y, n])
		else:
			out.append([x, y])
		if out.size() > 1 and not (out[-2][1] < y or (out[-2][1] == y and out[-2][0] < x)):
			return null
	return out


## A film with exactly these keys. A spec is [low, high] for a number, or a list of words. Found films also say where.
func read_keys(film: Dictionary, spec: Dictionary) -> Variant:
	var out := {}
	for key: String in spec:
		var allowed: Array = spec[key]
		var v: Variant = film.get(key)
		if allowed[0] is String:
			if not v is String or not allowed.has(v):
				return null
			out[key] = v
		else:
			var n := whole(v, allowed[0], allowed[1])
			if n < 0:
				return null
			out[key] = n
	if film.has("at"):
		var at: Variant = read_tiles([film.at])
		if at == null:
			return null
		out["at"] = at[0]
	return out if out.size() == film.size() else null


static func clue(p: Vector3i, what: String) -> Dictionary:
	return {"at": [p.x, p.y], "is": what}


static func answer(s: GameState, clues: Array, film: Dictionary, found: bool, at: Vector3i = Vector3i.ZERO) -> Dictionary:
	if found:
		film["at"] = [at.x, at.y]
	return {"state": s, "clues": clues, "film": film, "found": found}
