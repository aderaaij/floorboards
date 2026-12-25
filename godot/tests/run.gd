extends SceneTree
## Every test: Godot --headless --path godot --script res://tests/run.gd. Exit code 0 only when all pass.

const FILES: Array[String] = ["test_loads.gd", "test_golden.gd", "test_nights.gd", "test_rules.gd", "test_speed.gd",
	"test_barrel_rules.gd", "test_barrel_nights.gd",
	"test_haystack_rules.gd", "test_haystack_nights.gd", "test_horse_rules.gd", "test_horse_nights.gd", "test_well_patrols.gd", "test_well_mouth.gd", "test_well_preview.gd", "test_barrel_patrols.gd", "test_saves.gd", "test_safe_saves.gd", "test_play_saves.gd", "test_play_keys.gd", "test_quit.gd", "test_front.gd", "test_night_book.gd", "test_farm_room.gd", "test_hay_crawl.gd",
	"test_duel_yard.gd", "test_duel_search.gd",
	"test_duel_net.gd", "test_duel_people.gd", "test_duel_awards.gd", "test_duel_play.gd", "test_duel_same.gd", "test_sound.gd", "test_platform.gd", "test_pace.gd", "test_two_copies.gd",
	"test_foretold.gd", "test_promises.gd", "test_par.gd", "test_hints.gd", "test_journal.gd", "test_film.gd",
	"test_farm_talk.gd", "test_farm_lens.gd", "test_farm_visit.gd", "test_farm_keys.gd", "test_farm_people.gd",
	"test_touch.gd", "test_play_touch.gd", "test_licences.gd"]


## A script error only ends the function it is in, so the test around it would go on and look fine.
class ErrorCount extends Logger:
	var errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool,
			type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			errors += 1


func _init() -> void:
	quit(_run())


func _run() -> int:
	# A fresh checkout has no list of class names yet, and only the editor can make one. Do that, then start over.
	if not FileAccess.file_exists("res://.godot/global_script_class_cache.cfg"):
		var project := ProjectSettings.globalize_path("res://")
		OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--import"])
		if not FileAccess.file_exists("res://.godot/global_script_class_cache.cfg"):
			printerr("Could not import the project")
			return 1
		var output := []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--script", "res://tests/run.gd"], output, true)
		print("".join(output))
		return code

	var log_errors := ErrorCount.new()
	OS.add_logger(log_errors)
	var passed := 0
	var failed := 0
	for file in FILES:
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			printerr("%s does not load" % file)
			failed += 1
			continue
		var start := Time.get_ticks_msec()
		var test: RefCounted = script.new()
		var errors := log_errors.errors
		if test.run() != true or log_errors.errors != errors:
			test.failures.append("there were script errors")
		print("%s: %d passed, %d failed (%.1f s)" % [file, test.passed, test.failures.size(), (Time.get_ticks_msec() - start) / 1000.0])
		for text: String in test.notes:
			print("  ", text)
		for text: String in test.failures.slice(0, 20):
			printerr("  FAILED ", text)
		passed += test.passed
		failed += test.failures.size()
	OS.remove_logger(log_errors)
	print("%d passed, %d failed" % [passed, failed])
	return 0 if failed == 0 else 1
