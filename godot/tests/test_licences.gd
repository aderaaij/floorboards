extends "res://tests/test_case.gd"
## The licences can be read in the app itself where there are no files beside it.


func run() -> bool:
	var parts := LicencesSheet.parts()
	var all := "\n".join(parts)
	for must: String in ["Kay Lousberg", "Lennart Demes", "Jeremy Tribby", "Kenney", "SIL OPEN FONT LICENSE", "Godot Engine contributors", "FreeType", "CC0 1.0"]:
		ok(all.contains(must), "the licences name " + must)
	ok(not parts[0].contains("|") and not parts[0].contains("---"), "no table marks are left in the credits")
	for name_: String in Engine.get_license_info():
		ok(all.contains(name_), "the text of " + name_)
	return true
