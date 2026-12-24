class_name KeyPlaces
extends RefCounted
## Which key was meant, on any keyboard. Number keys and Q and E count by their place: on a French keyboard the numbers need
## shift, and the key left of W is an A. Other letters count by what is printed on them, unless that is not a Latin
## letter; then their place decides too.

const BY_PLACE: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_Q, KEY_E]


## Compare this with KEY_Q, KEY_1, KEY_ENTER and so on instead of the event's keycode.
static func of(k: InputEventKey) -> Key:
	var here := k.physical_keycode
	if here == KEY_NONE: # made by a program, not by a keyboard
		return k.keycode
	if here in BY_PLACE:
		return here
	if k.keycode in BY_PLACE: # the letter Q, but somewhere else
		return KEY_NONE
	if k.keycode >= KEY_KP_1 and k.keycode <= KEY_KP_9:
		return (KEY_1 + k.keycode - KEY_KP_1) as Key
	if k.keycode == KEY_KP_ENTER:
		return KEY_ENTER
	if k.keycode > 0x7f and k.keycode < KEY_SPECIAL and here >= KEY_A and here <= KEY_Z:
		return here
	return k.keycode


## What is printed on the key in this place, for the hints on the screen.
static func label(key: Key) -> String:
	if DisplayServer.get_name() == "headless" or not key in BY_PLACE:
		return OS.get_keycode_string(key)
	var there := DisplayServer.keyboard_get_label_from_physical(key)
	return OS.get_keycode_string(there if there != KEY_NONE else key)


## F11, Alt and Enter as on Windows, or Command, Control and F as on a Mac.
static func fullscreen(k: InputEventKey) -> bool:
	if not k.pressed or k.echo:
		return false
	return k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed) or (k.keycode == KEY_F and k.meta_pressed and k.ctrl_pressed)


## Command and Z, or Control and Z.
static func undo(k: InputEventKey) -> bool:
	return k.pressed and of(k) == KEY_Z and (k.meta_pressed or k.ctrl_pressed) and not k.shift_pressed and not k.alt_pressed
