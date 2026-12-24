class_name Timetable
extends RefCounted
## How long each thing on his list takes him, and at which of them the player's air would run out. Only for places where the
## air counts: those whose night_info says how long he stays.


static func counts(info: Dictionary) -> bool:
	return info.has("stay")


## The minutes for every check of a patrol. longer: what a heap that is too big adds. It goes to the smoke, or to the look.
static func minutes(info: Dictionary, longer := 0) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not counts(info):
		return out
	var most := -1
	for c: Dictionary in info.get("checks", []):
		out.append(int(c.get("minutes", c.get("amount", WellPlace.WALK if c.kind in ["look", "climb"] else 0))))
		if c.kind == "smoke" or c.kind == "look" and most < 0:
			most = out.size() - 1
	if most >= 0:
		out[most] += longer
	return out


static func longer(place: Place, s: GameState) -> int:
	return maxi(0, s.spoil - Sim.NORMAL_HEAP) if place.id() == "well" else 0


## The check during which the air runs out, or -1 when it lasts.
static func runs_out(takes: PackedInt32Array, air: Dictionary) -> int:
	if air.vented:
		return -1
	var gone := 0
	for i in takes.size():
		gone += takes[i]
		if gone > float(air.minutes) + 0.001:
			return i
	return -1


static func stays(takes: PackedInt32Array) -> int:
	var all := 0
	for n in takes:
		all += n
	return all


static func words(n: int) -> String:
	return "1 minute" if n == 1 else "%d minutes" % n


## What a job does to the air, for the label beside the mouse. What is too short is held against his visit.
static func change(now: int, then: int, stay: int, they := false) -> String:
	if stay > 0 and then < stay:
		return "Air for %s, %s %d" % [words(then), "they stay" if they else "he stays", stay]
	return "Air for %s instead of %d" % [words(then), now]


## Beside the number of minutes, when they are too few.
static func short(air: int, at: int, stay: int, they := false) -> String:
	return "%s of air, %s %d\nIt runs out at number %d" % ["minute" if air == 1 else "minutes", "they stay" if they else "he stays", stay, at + 1]


## Under the title when it was the air.
static func lost(air: int, stay: int, they := false) -> String:
	return "Your air lasted %s, and %s %d." % [words(air), "they stay" if they else "he stays", stay]
