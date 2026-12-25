extends SceneTree
## The choice of a place at several sizes, with the farmhouse in it whether its scene is there or not: every sign can be
## read, and none lies over another or over the way back. See test_front.gd.


func _initialize() -> void:
	create_timer(40.0).timeout.connect(quit.bind(2))
	_run()


func _run() -> void:
	Village.more = [Village.FARM] as Array[String]
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	main.open_places()
	var front: FrontScreen = main.front
	var list: Array[Dictionary] = []
	for s in front.signs:
		list.append(s.place)
	if list.any(func(p: Dictionary) -> bool: return p.id == Village.FARM) != Village.has_farm():
		print("WRONG a sign for a farmhouse that is not there, or none for one that is")
	if not Village.has_farm():
		var last := list[-1].duplicate()
		last.merge({"id": Village.FARM, "title": "The farmhouse", "here": false}, true)
		list.append(last)
	for wide: Vector2i in [Vector2i(1440, 900), Vector2i(1024, 640), Vector2i(2560, 1440), Vector2i(1280, 1024)]:
		root.size = wide
		await create_timer(0.2).timeout
		front.open_places(list)
		front.village.go(true, true)
		await create_timer(0.3).timeout
		var taken: Array[Rect2] = [Rect2(34, front.size.y - 62, 70, 40)]
		for s in front.signs:
			var r := Rect2(s.position, s.size)
			if not Rect2(Vector2.ZERO, front.size).encloses(r):
				print("WRONG %s is not in the picture at %s: %s of %s" % [s.place.id, wide, r, front.size])
			for other in taken:
				if r.intersects(other):
					print("WRONG %s lies over something at %s: %s, %s" % [s.place.id, wide, r, other])
			taken.append(r)
		print("SEEN %d at %s, %s" % [front.signs.size(), wide, front.size])
	quit()
