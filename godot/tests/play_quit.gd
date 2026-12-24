extends SceneTree
## Quits the game at an awkward moment. Started by test_quit.gd with --at=, see there. Exit code 0 when it really ended.

var m: Node


func _initialize() -> void:
	create_timer(8.0).timeout.connect(func() -> void:
		print("FAILED it is still open")
		quit(1))
	_run()


func _run() -> void:
	await process_frame
	var at := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			at = a.trim_prefix("--at=")
	change_scene_to_file("res://scenes/duel.tscn" if at == "duel_back" else "res://scenes/main.tscn")
	await create_timer(1.0).timeout
	m = current_scene
	match at:
		"shutters": # quit() waits while the shutters bring in the duel
			m.front.duel_wanted.emit()
			await create_timer(0.1).timeout
			m.quit()
		"window":
			m.front.duel_wanted.emit()
			await create_timer(0.1).timeout
			m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
			m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		"opening": # the duel has just come
			m.front.duel_wanted.emit()
			while current_scene == m or current_scene == null:
				await process_frame
			current_scene.quit()
		"duel_back": # back to the single player while the duel says goodbye
			m.quit()
			m._back()
	print("ASKED")
