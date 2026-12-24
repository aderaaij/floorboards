class_name TopLayer
extends Node
## One rule for everything that can lie over the game, such as a card, the menu, the settings, the journal or a question: only
## the one on top takes the focus and the keys. What lies under it sleeps, and has the focus where it was when it is on top
## again. The layers are children of one control, and the last of them that is visible is the top one, as it is for the eye.

var _house: Control
var _layers: Array[Control] = []
var _top: Control
var _was: Dictionary[Control, Control] = {} ## What had the focus in a layer when another one came over it.


func _init(house: Control) -> void:
	_house = house


func add(layer: Control) -> void:
	_layers.append(layer)
	layer.visibility_changed.connect(_look)
	_look()


func now() -> Control:
	var top: Control = null
	for l in _layers:
		if l.is_visible_in_tree() and (top == null or l.get_index() > top.get_index()):
			top = l
	return top


func _look() -> void:
	if not _house.is_inside_tree():
		return
	var top := now()
	if top == _top:
		return
	if _top and _top.visible:
		_was[_top] = _owner()
	else:
		_was.erase(_top)
	_top = top
	for c in _house.get_children():
		if c is Control:
			(c as Control).focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if top == null or c == top else Control.FOCUS_BEHAVIOR_DISABLED
	_give()


func _owner() -> Control:
	return _house.get_viewport().gui_get_focus_owner()


## The keyboard always has somewhere to begin. The ring shows only once it is used.
func _give() -> void:
	if _top == null:
		return
	var has := _owner()
	if has and (has == _top or _top.is_ancestor_of(has)):
		return
	var to: Control = _was.get(_top)
	if not _can(to):
		to = null
		for b: Control in _top.find_children("*", "BaseButton", true, false):
			if _can(b):
				to = b
				break
	if to:
		to.grab_focus(true)


static func _can(c: Control) -> bool:
	return is_instance_valid(c) and c.is_visible_in_tree() and c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled)


func _process(_dt: float) -> void:
	if _top and _owner() == null: # a button can go while it has the focus
		_give()
