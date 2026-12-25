extends "res://tests/test_case.gd"
## What fingers mean, how large things are on a phone, and where the glass goes. And that a computer notices nothing of it.


func run() -> bool:
	_computer()
	_fingers()
	_two_fingers()
	_shapes()
	_glass()
	_words()
	_settings()
	Touch.pretend("")
	return true


func _computer() -> void:
	ok(not Touch.on and not Touch.compact and not Touch.is_device(), "a computer is not a phone")
	ok(Touch.margins == Vector4.ZERO and Touch.point == 1.0, "and has no margins")
	ok(Touch.dock() == Hud.DOCK and FarmHud.earth() == FarmHud.EARTH and CheckList.room() == CheckList.WIDE, "sizes are what they were")
	var text := "Point at a line. Click. Press space or click to hurry"
	ok(Touch.words(text) == text, "words are what they were")
	var w := Window.new()
	w.size = Vector2i(1000, 500)
	Touch.settle(w)
	Touch.fit(w)
	ok(w.content_scale_size == Vector2i.ZERO and not Touch.compact, "and the window is left alone")
	w.free()


func _fingers() -> void:
	Touch.pretend("iphone")
	Touch.point = 1.0
	var f := Fingers.new()
	ok(f.press(0, Vector2(10, 10), 0.0) == Fingers.AIM and f.aiming(), "a finger points")
	ok(f.move(0, Vector2(60, 10), 0.3) == Fingers.AIM and f.at == Vector2(60, 10), "and goes on pointing")
	ok(is_equal_approx(f.held(0.3), 0.3), "it is known for how long")
	ok(f.lift(0, Vector2(60, 10), 0.6) == Fingers.DO and f.at == Vector2(60, 10) and f.count() == 0, "lifted, it does the job there")
	# the tip rolls while it is lifted
	f.press(0, Vector2(100, 100), 1.0)
	f.move(0, Vector2(104, 103), 1.48)
	ok(f.lift(0, Vector2(107, 106), 1.5) == Fingers.DO and f.at == Vector2(100, 100), "a tip that rolls does not count: %s" % f.at)
	f.press(0, Vector2(100, 100), 2.0)
	f.move(0, Vector2(150, 100), 2.05)
	ok(f.lift(0, Vector2(160, 100), 2.06) == Fingers.DO and f.at == Vector2(160, 100), "a quick slide does: %s" % f.at)
	f.press(0, Vector2(5, 5), 3.0)
	ok(f.cancel() == Fingers.LET_GO and f.count() == 0, "taken away by the system, it does nothing")
	ok(f.lift(0, Vector2(5, 5), 3.1) == Fingers.NOTHING, "also not afterwards")
	ok(f.move(3, Vector2.ZERO, 3.2) == Fingers.NOTHING, "a finger that was never put down")


func _two_fingers() -> void:
	var f := Fingers.new()
	f.press(0, Vector2(100, 100), 0.0)
	ok(f.press(1, Vector2(200, 100), 0.1) == Fingers.LET_GO, "a second finger takes back the job")
	ok(f.move(1, Vector2(300, 100), 0.2) == Fingers.VIEW and is_equal_approx(f.pinch, 2.0), "apart is closer: %s" % f.pinch)
	ok(f.slide == Vector2(50, 0) and f.middle == Vector2(200, 100), "the middle goes along")
	f.move(1, Vector2(299, 105), 0.3)
	ok(f.twist == 0.0, "a little askew is not a turn")
	f.move(1, Vector2(270, 180), 0.4)
	ok(f.twist > 0.1, "a real turn is")
	ok(f.lift(0, Vector2(100, 100), 0.5) == Fingers.NOTHING and f.move(1, Vector2(10, 10), 0.6) == Fingers.NOTHING, "the finger that stays does nothing")
	ok(f.lift(1, Vector2(10, 10), 0.7) == Fingers.NOTHING, "nor when it leaves")
	ok(f.press(0, Vector2.ZERO, 0.8) == Fingers.AIM, "then it begins again")
	f.press(1, Vector2.ZERO, 0.9)
	f.move(0, Vector2(1, 0), 1.0)
	ok(is_finite(f.pinch) and f.pinch > 0.0, "two fingers on one spot break nothing")


func _shapes() -> void:
	for id: String in Touch.SHAPES:
		Touch.pretend(id)
		var points := Touch.shape()
		var w := Window.new()
		w.size = Vector2i(points * 2.0)
		Touch.settle(w)
		ok(Touch.compact == not id.begins_with("ipad") and Touch.compact == not id == "mini" or id in ["mini", "ipad", "ipad13"] and not Touch.compact, "%s has the right layout" % id)
		var units := Vector2(w.content_scale_size)
		var least := Touch.LEAST_PHONE if Touch.compact else Touch.LEAST
		ok(units.x >= least.x - 1.0 and units.y >= least.y - 1.0, "%s has room for everything: %s" % [id, units])
		ok(absf(units.x / units.y - points.x / points.y) < 0.01, "%s is not stretched" % id)
		ok(Touch.finger() * Touch.point >= Touch.FINGER - 0.01, "%s: a finger is 44 points" % id)
		ok(14.0 * Touch.point >= (11.0 if id != "duo-closed" else 10.9), "%s: the smallest words are %.1f points" % [id, 14.0 * Touch.point])
		ok(is_equal_approx(Touch.margins.x * Touch.point, Touch.SHAPES[id][1].x), "%s: the notch in units" % id)
		var rail := units.y - Touch.finger() - 4.0 - Touch.inset(10.0).w
		var most := 0
		for place: Array in [["well", WellPlace], ["barrel", BarrelPlace], ["haystack", HaystackPlace], ["horse", HorsePlace]]:
			most = maxi(most, place[1].new().jobs().size())
		var tall := TouchHud.job_height(rail, most)
		ok(tall * most <= rail and tall * Touch.point >= 43.0, "%s: %d jobs fit above each other, %.1f points each" % [id, most, tall * Touch.point])
		var lying := w.content_scale_size
		var finger := Touch.finger()
		if Touch.compact and Touch.shape().y < 600.0: # held upright when it starts
			w.size = Vector2i(w.size.y, w.size.x)
			Touch.settle(w)
			ok(Touch.compact and Touch.finger() == finger and w.content_scale_size == lying, "%s: started upright, it is laid out lying down" % id)
			w.size = Vector2i(w.size.y, w.size.x)
			Touch.settle(w)
		var b := Button.new()
		b.tooltip_text = "x"
		Touch.roomy(b)
		ok(b.custom_minimum_size.x >= Touch.finger() and b.custom_minimum_size.y >= Touch.finger() and b.tooltip_text == "", "%s: a button is made large enough" % id)
		var was := Touch.point
		Touch.point = was * 0.5
		Touch.roomy(b)
		Touch.point = was
		Touch.roomy(b)
		ok(b.custom_minimum_size == Vector2(Touch.finger(), Touch.finger()), "%s: and follows when the finger changes" % id)
		b.free()
		w.free()
	ok(Touch._inside(Rect2i(186, 0, 2250, 1146), Vector2i(2622, 1206), Vector2(3, 3)) == Vector4(62, 0, 62, 20), "the safe area of an iPhone")


func _glass() -> void:
	Touch.pretend("iphone")
	var room := Rect2(70, 55, 700, 300)
	var half := TouchHand.WIDE * 0.5
	for x in range(70, 771, 20):
		for y in range(55, 356, 20):
			var finger := Vector2(x, y)
			var at := TouchHand.glass_at(finger, room)
			var glass := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
			if not room.grow(0.5).encloses(glass) or at.distance_to(finger) < half + 8.0:
				ok(false, "the glass for %s is at %s" % [finger, at])
				continue
			passed += 1
			for tip: Vector2 in [Vector2(90, 30), Vector2(260, 48)]:
				var p := TouchHand.tip_at(tip, glass, Rect2(8, 8, 934, 420), room, finger)
				ok(Rect2(8, 8, 934, 420).encloses(Rect2(p, tip)) and not Rect2(p, tip).intersects(glass.grow(-2.0)), "the words for %s are at %s" % [finger, p])


func _words() -> void:
	Touch.pretend("iphone")
	for file in ["res://data", "res://scripts"]:
		ok(DirAccess.dir_exists_absolute(file), file)
	ok(Touch.words("Point at a line. See") == "Tap a line. See", "a line is tapped")
	ok(not Touch.words("Press space or click to hurry").to_lower().contains("click"), "nobody clicks")
	ok(Touch.words("") == "", "nothing stays nothing")


func _settings() -> void:
	ok(int(ProjectSettings.get_setting("audio/general/ios/session_category")) == 3, "the sound is heard on an iPhone that is set to silent")
	ok(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "a phone lies on its side, either way round")
	ok(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "a computer draws as it did")
	ok(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == "mobile", "a phone draws the light way")
	var f := ConfigFile.new()
	ok(f.load("res://export_presets.cfg") == OK, "the presets")
	for i in 4:
		if f.get_value("preset.%d" % i, "platform") == "iOS":
			var o := "preset.%d.options" % i
			ok(f.get_value(o, "application/app_store_team_id") == "YOURTEAMID" and str(f.get_value(o, "application/bundle_identifier")).begins_with("com.example."), "nobody's own names in the preset for iOS")
			ok(f.get_value(o, "application/short_version") == ProjectSettings.get_setting("application/config/version"), "the version")
