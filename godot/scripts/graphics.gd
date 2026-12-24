class_name Graphics
extends RefCounted
## How much this computer can draw. Ask Graphics.level before adding something expensive.

enum {LOW, MEDIUM, HIGH}


class Bus extends RefCounted:
	signal changed


static var bus := Bus.new()
static var level: int = HIGH
