class_name SceneSwap
extends RefCounted
## Goes from the single player to the duel and back.


## Puts another scene in the place of this one, also when a test started it.
static func swap(from: Node, path: String) -> void:
	var tree := from.get_tree()
	var next: Node = (load(path) as PackedScene).instantiate()
	var parent := from.get_parent()
	parent.remove_child(from)
	from.queue_free()
	var bus := AudioServer.get_bus_index("Ground") # each game makes its own
	if bus > 0:
		AudioServer.remove_bus(bus)
	parent.add_child(next)
	if parent == tree.root:
		tree.current_scene = next
