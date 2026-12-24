class_name LocalLink
extends DuelLink
## Two players on one computer. Everything still goes through JSON and the guard, so both ways to play are the same game.

var other: LocalLink
var cut := false ## For the tests: a line that swallows everything.


static func pair() -> Array[LocalLink]:
	var a := LocalLink.new()
	var b := LocalLink.new()
	a.other = b
	b.other = a
	return [a, b]


## Say that both are here.
func open() -> void:
	for l: LocalLink in [self, other]:
		l.joined.emit.call_deferred()


func send(d: Dictionary) -> void:
	if is_instance_valid(other) and not cut:
		other._take.call_deferred(JSON.stringify(d))


func _take(text: String) -> void:
	if cut:
		return
	var d: Variant = DuelGuard.parse(text)
	if d is Dictionary:
		message.emit(d)
	else:
		left.emit("strange")


func close() -> void:
	if is_instance_valid(other):
		other.left.emit.call_deferred("left")
		other.other = null
	other = null
	queue_free()
