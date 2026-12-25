extends Node
## Looks after the game as a program on somebody's computer, whatever scene is running: the size and place of the window, how
## much is drawn, what happens in the background and when the game is started twice. An autoload, so it is there first.

const AWAKE := 3.0 ## Seconds after a start or a change in which slow frames say nothing: shaders are still being made.
const LOOK := 90 ## Frames that are judged together.
const SLOW := 1.35 ## This many times longer than a frame should take is slow.
const PATIENCE := 4 ## So many slow looks in a row before anything changes, later on. At the start two are enough.
const BACKGROUND_FPS := 20
const BACKGROUND_DB := -14.0

var _headless := DisplayServer.get_name() == "headless"
var _wait := AWAKE
var _times: PackedFloat32Array = []
var _slow := 0
var _quick := 0
var _looks := 0
var _went_down := false
var _away := false
var _fps := 60
var _lock: CopyLock
var _lock_in := 0.0
var _twice: Label ## Over everything, in a copy that keeps nothing.


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if "--check" in OS.get_cmdline_user_args():
		_check_rules()
		return
	if _headless:
		set_process(false)
		return
	if Graphics.old_renderer():
		OldShaders.translate()
	Graphics.start(get_tree())
	Graphics.bus.changed.connect(_fresh_look)
	get_window().size_changed.connect(Graphics.fit)
	RenderingServer.viewport_set_measure_render_time(get_window().get_viewport_rid(), true)
	_set_fps()
	add_child(WarmUp.new())
	if not _driven():
		_place_window()
		_take_lock()


## Started with "-- --check": says whether this computer works out the same duels as the one the game was made on, and stops.
func _check_rules() -> void:
	set_process(false)
	_headless = true # nothing else to look after
	var text := DuelCheck.report()
	print(text)
	print("Progress is kept in ", OS.get_user_data_dir())
	if DisplayServer.get_name() != "headless":
		OS.alert(text, ProjectSettings.get_setting("application/config/name"))
	get_tree().quit(0 if text.contains("the same as") else 1)


## Run by a script, as the tests and the drivers do: those choose their own window.
func _driven() -> bool:
	return not is_inside_tree() or get_tree().get_script() != null


func _notification(what: int) -> void:
	if _headless or _driven():
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_set_away(true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_set_away(false)
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			_keep_window()
			if _lock:
				_lock.leave()
			_lock = null
			_lock_in = 0.0


func _process(dt: float) -> void:
	if _lock_in > 0.0:
		_lock_in -= dt
		if _lock_in <= 0.0:
			_mind_lock()
	_judge(dt)


# --- How much to draw --------------------------------------------------------------------------------------------

func _fresh_look() -> void:
	_wait = AWAKE
	_slow = 0
	_quick = 0
	_times.clear()
	_set_fps()


func _set_fps() -> void:
	_fps = Graphics.frames(DisplayServer.screen_get_refresh_rate(get_window().current_screen), Graphics.level)
	Engine.max_fps = BACKGROUND_FPS if _away else _fps


func _judge(dt: float) -> void:
	if _away or not Graphics.is_auto() or get_window().mode == Window.MODE_MINIMIZED or not DisplayServer.window_can_draw():
		return
	if _wait > 0.0:
		_wait -= minf(dt, 0.1)
		return
	_times.append(dt)
	if _times.size() < LOOK:
		return
	_times.sort()
	var middle := _times[LOOK / 2]
	_times.clear()
	_looks += 1
	# Compared with 60 frames at the most: nobody needs 120, and a screen of 30 is not the card's fault.
	if middle > SLOW / minf(60.0, _fps):
		_quick = 0
		_slow += 1
		if _slow >= (2 if _looks < 8 else PATIENCE):
			_down()
	else:
		_slow = 0
		_quick += 1
		_up()


func _down() -> void:
	_went_down = true
	if Graphics.level > Graphics.LOW:
		Graphics.learn(Graphics.level - 1)
	elif Graphics.squeeze > 0.55:
		Graphics.squeeze *= 0.8
		Graphics.fit()
		_fresh_look()


## Once, and only in the beginning, when the card turns out to be idle most of the time. Never back up after a step down.
func _up() -> void:
	if _went_down or _looks > 12 or _quick != 3 or Graphics.level == Graphics.HIGH:
		return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_window().get_viewport_rid())
	# Some drivers do not say, and then it stays as it is. High takes two to three times as much as medium.
	if gpu > 0.0 and gpu < 3.5:
		Graphics.learn(Graphics.level + 1)
		_looks = 13


# --- In the background -------------------------------------------------------------------------------------------

## Fewer frames and softer sound. Not silent: in a duel over the internet the bell must still be heard.
func _set_away(on: bool) -> void:
	if on == _away:
		return
	_away = on
	_times.clear()
	_set_fps()
	var master := AudioServer.get_bus_index("Master")
	var way := create_tween()
	way.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(master, db), AudioServer.get_bus_volume_db(master),
		BACKGROUND_DB if on else 0.0, 0.8 if on else 0.25)


# --- The window --------------------------------------------------------------------------------------------------

## As it was left. The first time: most of the screen, in the shape of the game, and never larger than the screen.
func _place_window() -> void:
	var w := get_window()
	if w.mode != Window.MODE_WINDOWED or w.is_embedded():
		return
	var kept: Rect2i = Settings.get_value("window")
	var frame := w.get_size_with_decorations() - w.size
	var screen := w.current_screen
	if kept.size.x > 0:
		for i in DisplayServer.get_screen_count():
			if DisplayServer.screen_get_usable_rect(i).has_point(kept.get_center()):
				screen = i
	var room := DisplayServer.screen_get_usable_rect(screen)
	var r := place(room, frame, DisplayServer.screen_get_scale(screen), kept)
	w.size = r.size
	w.position = r.position


## Where the inside of the window goes on a screen with this much room.
static func place(room: Rect2i, frame: Vector2i, scale: float, kept: Rect2i) -> Rect2i:
	var most := room.size - frame
	var size := kept.size
	if size.x <= 0:
		var by := minf(most.x * 0.86 / 1440.0, most.y * 0.86 / 900.0)
		if minf(most.x / 1440.0, most.y / 900.0) < 1.0: # a small screen is used whole
			by = minf(most.x / 1440.0, most.y / 900.0)
		by = minf(by, 1.25 * maxf(1.0, scale))
		size = Vector2i(roundi(1440 * by), roundi(900 * by))
	size = size.min(most).max(Vector2i(640, 400).min(most))
	var at := room.position + (room.size - size - frame) / 2 + Vector2i(frame.x / 2, frame.y)
	if kept.size.x > 0 and Rect2i(room.position, room.size).encloses(Rect2i(kept.position, size)):
		at = kept.position
	return Rect2i(at, size)


func _keep_window() -> void:
	var w := get_window()
	if _driven() or w.mode != Window.MODE_WINDOWED:
		return
	Settings.put("window", Rect2i(w.position, w.size))


# --- Started twice -----------------------------------------------------------------------------------------------

## See CopyLock. A second copy says so in its title, and on the screen for when there is no title.
func _take_lock() -> void:
	Progress.start()
	if Progress.off:
		return
	_lock = CopyLock.new()
	_lock.take()
	_lock_in = CopyLock.EVERY
	_say_twice()


func _mind_lock() -> void:
	_lock_in = CopyLock.EVERY
	_lock.mind()
	_say_twice()


func _say_twice() -> void:
	var name_: String = ProjectSettings.get_setting("application/config/name")
	var says := ""
	if _lock.state != CopyLock.FIRST:
		name_ += " (open twice: this one keeps nothing)"
	if _lock.state == CopyLock.SECOND:
		says = "The other game has closed, but this one still keeps nothing.\nClose it and start again." if _lock.gone else "The game is open twice.\nThis one keeps nothing."
	if get_window().title != name_:
		get_window().title = name_
	if says != "" and _twice == null:
		var above := CanvasLayer.new()
		above.layer = 120
		add_child(above)
		_twice = Label.new()
		_twice.theme = GameTheme.build()
		_twice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_twice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_twice.add_theme_color_override("font_color", GameTheme.LANTERN)
		_twice.add_theme_color_override("font_outline_color", GameTheme.NIGHT)
		_twice.add_theme_constant_override("outline_size", 8)
		_twice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_twice.offset_top = 62 # under the menu row, where every screen is empty
		_twice.offset_right = -26
		above.add_child(_twice)
	if _twice:
		_twice.text = says
