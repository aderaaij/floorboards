class_name SearchState
extends RefCounted
## The owner's side of a search. SECRET: only the replies of Duel.act leave this computer. Immutable; act returns a new one.

var yard: YardState ## As it is by now.
var book: SearchBook ## What the searcher knows. Whether an action is allowed is judged by this alone.
var breathed: float = 0.0 ## The part of the hider's air that is used up.
var coughed: bool = false

var minutes_left: float:
	get:
		return book.minutes_left
var here: String:
	get:
		return book.here
var actions: int:
	get:
		return book.history.size()
var found: bool:
	get:
		return book.found
var over: bool:
	get:
		return book.over
