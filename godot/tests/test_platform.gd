extends "res://tests/test_case.gd"
## Windows, keys, graphics cards and shaders on computers we do not have.

const KeeperScript := preload("res://scripts/platform/keeper.gd")


func run() -> bool:
	_cards()
	_frames()
	_windows()
	_keys()
	_shaders()
	_folder()
	return true


## The game was called Hiding until 0.7. Everybody's progress is in the folder with that name, and Godot would look in a new one.
func _folder() -> void:
	const OLD := "Godot/app_userdata/Hiding"
	ok(ProjectSettings.get_setting("application/config/use_custom_user_dir") == true, "the folder does not follow the name of the game")
	ok(ProjectSettings.get_setting("application/config/custom_user_dir_name") == OLD, "it is the first one")
	ok(ProjectSettings.get_setting("application/config/custom_user_dir_name.linuxbsd") == OLD.replace("Godot", "godot"), "in small letters on Linux, where that matters")
	var here := OLD.replace("Godot", "godot") if OS.has_feature("linuxbsd") else OLD
	ok(OS.get_user_data_dir() == OS.get_data_dir().path_join(here), "and that is where it is kept: %s" % OS.get_user_data_dir().right(30))
	ok(Progress.PATH == "user://progress.cfg" and Progress.HEAD == "; hiding-save ", "under the same names as ever")


func _cards() -> void:
	const INSIDE := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	const OWN := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	for c: Array in [["Apple M5 Pro (Apple9)", INSIDE, Graphics.HIGH], ["Apple M1", INSIDE, Graphics.MEDIUM], ["NVIDIA GeForce RTX 3060 Laptop GPU", OWN, Graphics.HIGH],
			["NVIDIA GeForce GTX 1650", OWN, Graphics.HIGH], ["NVIDIA GeForce GTX 960M", OWN, Graphics.MEDIUM], ["NVIDIA GeForce MX150", OWN, Graphics.MEDIUM],
			["AMD Radeon RX 6600", OWN, Graphics.HIGH], ["AMD Radeon RX 560", OWN, Graphics.MEDIUM], ["Intel(R) Iris(R) Xe Graphics", INSIDE, Graphics.MEDIUM],
			["Intel(R) UHD Graphics 620", INSIDE, Graphics.LOW], ["AMD Radeon 780M Graphics (RADV PHOENIX)", INSIDE, Graphics.MEDIUM],
			["AMD Custom GPU 0405", INSIDE, Graphics.LOW], ["llvmpipe (LLVM 17.0.6, 256 bits)", RenderingDevice.DEVICE_TYPE_CPU, Graphics.LOW], ["", RenderingDevice.DEVICE_TYPE_OTHER, Graphics.LOW]]:
		var got := Graphics.guess(c[0], c[1], false)
		ok(got == c[2], "%s is guessed %s" % [c[0], Graphics.NAMES[got]])
		ok(Graphics.guess(c[0], c[1], true) == Graphics.LOW, "%s with OpenGL is low" % c[0])


func _frames() -> void:
	for c: Array in [[60.0, 60, 60], [59.94, 60, 60], [120.0, 60, 120], [144.0, 72, 72], [165.0, 55, 83], [75.0, 75, 75], [240.0, 60, 120], [30.0, 30, 30], [-1.0, 60, 60]]:
		var low := Graphics.frames(c[0], Graphics.LOW)
		var high := Graphics.frames(c[0], Graphics.HIGH)
		ok(low == c[1] and high == c[2], "a screen of %s: %d and %d frames" % [c[0], low, high])


func _windows() -> void:
	var frame := Vector2i(16, 39)
	for c: Array in [[Rect2i(0, 0, 1366, 728), 1.0], [Rect2i(0, 0, 1280, 680), 1.0], [Rect2i(0, 25, 1470, 860), 2.0], [Rect2i(0, 0, 1920, 1040), 1.0],
			[Rect2i(0, 0, 3840, 2080), 2.0], [Rect2i(1920, 0, 2560, 1400), 1.0], [Rect2i(-1080, 0, 1080, 1880), 1.0], [Rect2i(0, 0, 1024, 560), 1.0]]:
		var room: Rect2i = c[0]
		var r: Rect2i = KeeperScript.place(room, frame, c[1], Rect2i())
		var outer := Rect2i(r.position - Vector2i(8, 39), r.size + frame)
		ok(room.encloses(outer), "on %s it fits: %s" % [room, r])
		ok(absf(r.size.x / float(r.size.y) - 1.6) < 0.01, "and keeps its shape: %s" % r.size)
	var kept := Rect2i(100, 120, 1200, 700)
	ok(KeeperScript.place(Rect2i(0, 0, 1920, 1040), frame, 1.0, kept) == kept, "a window comes back where it was")
	var gone: Rect2i = KeeperScript.place(Rect2i(0, 0, 1366, 728), frame, 1.0, Rect2i(2500, 100, 2000, 1200))
	ok(Rect2i(0, 0, 1366, 728).encloses(gone), "but not on a screen that is gone: %s" % gone)


func _key(printed: Key, place: Key) -> Key:
	var k := InputEventKey.new()
	k.keycode = printed
	k.physical_keycode = place
	return KeyPlaces.of(k)


func _keys() -> void:
	ok(_key(KEY_Q, KEY_Q) == KEY_Q and _key(KEY_1, KEY_1) == KEY_1 and _key(KEY_V, KEY_V) == KEY_V, "an American keyboard")
	ok(_key(KEY_A, KEY_Q) == KEY_Q and _key(KEY_Q, KEY_A) == KEY_NONE and _key(KEY_AMPERSAND, KEY_1) == KEY_1, "a French one")
	ok(_key(KEY_Z, KEY_Y) == KEY_Z, "a German Z is a Z")
	ok(_key(0x43c as Key, KEY_V) == KEY_V, "a Russian keyboard goes by place")
	ok(_key(KEY_KP_3, KEY_KP_3) == KEY_3 and _key(KEY_KP_ENTER, KEY_KP_ENTER) == KEY_ENTER, "the number pad")
	ok(_key(KEY_E, KEY_NONE) == KEY_E, "keys made by a program")
	ok(_key(KEY_LEFT, KEY_LEFT) == KEY_LEFT and _key(KEY_ESCAPE, KEY_ESCAPE) == KEY_ESCAPE, "keys without a letter")


## Only a graphics card can say whether they work. This sees to it that none is skipped, half rewritten or rewritten twice.
func _shaders() -> void:
	var n := 0
	for f in ResourceLoader.list_directory("res://shaders/"):
		if not f.ends_with(".gdshader"):
			continue
		var s: Shader = load("res://shaders/" + f)
		var code := OldShaders.translated(s.code)
		if s.get_mode() == Shader.MODE_CANVAS_ITEM:
			ok(code == s.code, "%s is flat and stays as it is" % f)
			continue
		n += 1
		ok(not code.contains("#include") and code.count("{") == code.count("}") and code.count("(") == code.count(")"), "%s is whole" % f)
		ok(not s.code.contains("blend_add") or not s.code.contains("ALPHA") or code.count("ALPHA = 1.0;") > 0, "%s adds its light with the alpha in it" % f)
		ok(code.count("vec3 _out(") == 1 and code.contains("= _out("), "%s gives its colours back" % f)
		for m in RegEx.create_from_string("uniform\\s+vec\\d\\s+(\\w+)\\s*:[^;=]*source_color").search_all(code):
			var name := m.get_string(1)
			var bare := RegEx.create_from_string("(?<![\\w.(])%s(?!\\w)|(?<!_lin)\\(%s(?!\\w)" % [name, name]).search_all(code).size()
			ok(bare == 1, "%s: %s is made linear wherever it is used" % [f, name])
	note("%d shaders rewritten for OpenGL" % n)
