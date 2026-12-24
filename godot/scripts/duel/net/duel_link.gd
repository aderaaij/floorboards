class_name DuelLink
extends Node
## The line between two players. It carries small dictionaries, as JSON, and knows nothing about the game.

signal message(d: Dictionary)
signal joined ## Both are here: at the start, and again after a lost connection. What was sent in between may be lost.
signal away ## The other one's connection broke. Their place is kept.
signal lost ## Our own connection broke. It tries to come back by itself.
signal left(reason: String) ## It is over: "left", "time", "strange", and what SocketLink adds.


func send(_d: Dictionary) -> void:
	pass


## Leaves for good. The node frees itself when it is done.
func close() -> void:
	queue_free()
