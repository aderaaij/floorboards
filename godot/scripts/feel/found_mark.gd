class_name FoundMark
extends RefCounted
## Says in a preview that a check would find the player there. A word, for a cross reads as blocked.


## parent: whatever is emptied when the preview goes. at: the middle of the word.
static func put(parent: Node3D, at: Vector3, colour: Color) -> void:
	var word := Label3D.new()
	word.text = "found"
	word.font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	word.font_size = 96
	word.pixel_size = 0.0062
	word.modulate = colour
	word.outline_size = 30
	word.outline_modulate = Color(0.05, 0.08, 0.12, 0.95)
	word.no_depth_test = true
	word.shaded = false
	word.render_priority = 9
	word.outline_render_priority = 8
	word.position = at
	parent.add_child(word)
