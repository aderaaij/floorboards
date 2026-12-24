class_name DuelWho
extends RefCounted
## One of the two players, as the sentences need them. Whether it is the player at this computer is kept apart from the name,
## so nobody can become "You" by typing it.

const PLAYER: Array[String] = ["Player 1", "Player 2"]

var index := 0 ## The seat, and with it the coat.
var me := false ## Only on two computers.
var known := true ## Has a name.
var title := "" ## The name, or what stands for it at the start of a sentence.


func _init(index_: int, name_: String, me_ := false, known_ := true) -> void:
	index = index_
	title = name_
	me = me_
	known = known_


## Two players at one computer. An empty name becomes Player 1 or 2, and two of the same are told apart.
static func pair(a: String, b: String) -> Array[DuelWho]:
	var x := DuelGuard.name_of(a)
	var y := DuelGuard.name_of(b)
	x = x if x else PLAYER[0]
	y = y if y else PLAYER[1]
	if x.to_lower() == y.to_lower():
		y = y.left(DuelGuard.MAX_NAME - 2).strip_edges() + " 2"
	return [DuelWho.new(0, x), DuelWho.new(1, y)]


## Us, and whoever is on the other side.
static func across(theirs: String) -> Array[DuelWho]:
	var n := DuelGuard.name_of(theirs)
	if n.to_lower() in ["", "you", "the other", "nobody"]:
		return [DuelWho.new(0, "You", true), DuelWho.new(1, "The other player", false, false)]
	return [DuelWho.new(0, "You", true), DuelWho.new(1, n)]


## At the start of a sentence.
func subject() -> String:
	return title


## Anywhere else.
func object() -> String:
	return "you" if me else title if known else "the other player"


func whose() -> String:
	return "your" if me else title + "'s" if known else "their"


func s_whose() -> String:
	return whose().left(1).to_upper() + whose().substr(1)


## say("hides", "hide") is what this player does.
func say(they_do: String, you_do: String) -> String:
	return "%s %s" % [title, you_do if me else they_do]
