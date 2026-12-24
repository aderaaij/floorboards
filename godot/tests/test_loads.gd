extends "res://tests/test_case.gd"
## Every script and every scene of the game can be made. A script that does not compile is otherwise only noticed by whoever
## opens the screen that needs it: that is how two players once stayed a dark blue window.


func run() -> bool:
	var scripts := 0
	for dir in ["res://scripts", "res://rules"]:
		for path in _files(dir):
			if path.ends_with(".gd"):
				scripts += 1
				var s := load(path) as GDScript
				ok(s != null and (s.can_instantiate() or s.is_abstract()), "%s compiles" % path)
	ok(scripts > 100, "and all of them were looked at: %d" % scripts)
	for path in _files("res://"):
		if path.ends_with(".tscn") and not path.begins_with("res://build"):
			var p := load(path) as PackedScene
			ok(p != null and p.can_instantiate(), "%s can be made" % path)
	return true


func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			out.append_array(_files(dir.path_join(d)))
	return out
