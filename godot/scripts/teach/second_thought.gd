class_name SecondThought
extends RefCounted
## Whoever has looked at everything he will do knows how it ends. What nobody can look up is whether he stops once more on
## his way out. Now and then he does, and goes on. It is only in the picture: the rules know nothing of it, he finds nothing,
## and the list is still the whole truth about what he looks for.

const HOLDS := 1.7 ## Seconds that nobody moves.
const ONE_IN := 3

## By how the leaving begins: what is said when he stops, and when he goes on.
const LINES: Array[Array] = [
	["All asleep.", "One of them sits up.", "He lies down again."],
	["They go in to eat.", "One of them looks back.", "He goes in after the others."],
	["", "The steps stop.", "They go on."],
]


## {frame, stop, go}, or empty when he just leaves. The first night of a place is without, and so is a search that was seen.
static func of(film: Film, frames: int, place: String, s: GameState) -> Dictionary:
	if film.caught >= 0 or film.leaves < 0 or s.night < 2 or frames - film.leaves < 8:
		return {}
	if hash([place, s.night, s.visit, s.grid]) % ONE_IN != 0:
		return {}
	return {"frame": film.leaves + (frames - film.leaves) / 2}


static func lines(caption: String) -> Array:
	for l in LINES:
		if caption.begins_with(l[0]):
			return l
	return LINES[-1]
