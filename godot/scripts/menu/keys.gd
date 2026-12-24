class_name Keys
extends RefCounted
## What the keys are called on this computer.


static func is_mac() -> bool:
	return OS.has_feature("macos") or OS.has_feature("web_macos")


## Cmd on a Mac, Ctrl everywhere else.
static func command() -> String:
	return "Cmd" if is_mac() else "Ctrl"


static func undo() -> String:
	return command() + " + Z"


static func fullscreen() -> String:
	return "F11, or Ctrl + Cmd + F" if is_mac() else "F11"
