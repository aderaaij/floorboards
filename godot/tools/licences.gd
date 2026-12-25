extends SceneTree
## Prints the licences of the engine and of everything in it, which have to travel with the game. For build.ts.


func _init() -> void:
	print("Floorboards is made with Godot Engine.\n\n", Engine.get_license_text(), "\n\nParts of it are by others:\n")
	for c: Dictionary in Engine.get_copyright_info():
		print(c.name)
		for p: Dictionary in c.parts:
			for line: String in p.copyright:
				print("    (c) ", line)
			print("    Licence: ", p.license)
	var texts := Engine.get_license_info()
	for name: String in texts:
		print("\n\n", name, "\n", "-".repeat(name.length()), "\n\n", texts[name])
	quit()
