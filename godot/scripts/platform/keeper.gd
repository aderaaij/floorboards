extends Node
## Looks after the game as a program on somebody's computer, whatever scene is running: the size and place of the window, how
## much is drawn, what happens in the background and when the game is started twice. An autoload, so it is there first.

const AWAKE := 3.0 ## Seconds after a start or a change in which slow frames say nothing: shaders are still being made.
const BACKGROUND_FPS := 20
const BACKGROUND_DB := -14.0

var _headless := DisplayServer.get_name() == "headless"
var _wait := AWAKE
var _pace: Pace
var _last := 0 ## When the last frame was, by the clock: the game may run faster or slower than that.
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
	if Touch.on:
		_for_fingers()
	if _headless:
		set_process(false)
		return
	if Graphics.old_renderer():
		OldShaders.translate()
	Graphics.start(get_tree())
	_judge_anew()
	Graphics.bus.changed.connect(_fresh_look)
	Graphics.bus.covered.connect(_covered)
	Settings.bus.changed.connect(func(key: String) -> void:
		if key == "quality":
			_judge_anew())
	get_window().size_changed.connect(Graphics.fit)
	RenderingServer.viewport_set_measure_render_time(get_window().get_viewport_rid(), true)
	_set_fps()
	add_child(WarmUp.new())
	if not _driven() and not Touch.is_device(): # there an app has no window, and never runs twice
		_place_window()
		_take_lock()


# --- For fingers -------------------------------------------------------------------------------------------------

var _relaid := 0 ## How often in a row the window had the shape of the other layout.


func _for_fingers() -> void:
	if not Touch.is_device():
		Input.emulate_touch_from_mouse = true
	Touch.keep_awake(false)
	get_tree().node_added.connect(Touch.roomy)
	var finger := [Touch.finger()]
	Touch.bus.changed.connect(func() -> void:
		if finger[0] != Touch.finger():
			finger[0] = Touch.finger()
			Touch.roomy_again(get_tree().root))


## The mouse that Godot makes out of a finger stays where the finger was, and what lies there would stay lit. It goes away.
func _input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if Touch.on and t and not t.pressed and t.index == 0:
		_leave.call_deferred()


func _leave() -> void:
	var m := InputEventMouseMotion.new()
	m.position = Vector2(-4000, -4000)
	m.global_position = m.position
	m.device = InputEvent.DEVICE_ID_EMULATION
	get_viewport().push_input(m)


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
	if _headless: # it is switched on again after _enter_tree
		return
	if _lock_in > 0.0:
		_lock_in -= dt
		if _lock_in <= 0.0:
			_mind_lock()
	if Touch.on and Engine.get_process_frames() % 30 == 0:
		Touch.look_again(get_window())
		_relaid = _relaid + 1 if Touch.is_device() and Touch.outgrown(get_window()) else 0
		if _relaid == 3: # it stays like that. What was dug is kept first; then everything is laid out anew
			var scene := get_tree().current_scene
			if scene and scene.has_method("_put_down"):
				scene._put_down()
			get_tree().reload_current_scene.call_deferred()
	var now := Time.get_ticks_usec()
	_judge((now - _last) / 1e6)
	_last = now


# --- How much to draw --------------------------------------------------------------------------------------------

## A level that is lower than the first guess was found on some other evening, and may be left again.
func _judge_anew() -> void:
	_pace = Pace.new(Graphics.level, Graphics.is_auto() and Graphics.level < Graphics.first_guess())
	_fresh_look()


func _fresh_look() -> void:
	_wait = AWAKE
	_pace.pause()
	_set_fps()


func _set_fps() -> void:
	_fps = Graphics.frames(DisplayServer.screen_get_refresh_rate(get_window().current_screen), Graphics.level)
	if Touch.on: # a quiet game, and a battery
		_fps = mini(_fps, 60)
	Engine.max_fps = BACKGROUND_FPS if _away else _fps


func _judge(seconds: float) -> void:
	if _away or not Graphics.is_auto() or get_window().mode == Window.MODE_MINIMIZED or not DisplayServer.window_can_draw():
		_pace.pause()
		return
	if _wait > 0.0:
		_wait -= minf(seconds, 0.1)
		return
	# Compared with 60 frames at the most: nobody needs 120, and a screen of 30 is not the card's fault.
	if _pace.frame(seconds, Graphics.spent(), 1.0 / minf(60.0, _fps)) == Pace.DOWN:
		_draw_as_judged()
	elif _pace.worth_keeping():
		Graphics.keep()


func _covered() -> void:
	if _pace.may_rise and Graphics.is_auto():
		_pace.rise()
		_draw_as_judged()


func _draw_as_judged() -> void:
	Graphics.squeeze = _pace.squeeze
	Graphics.put(_pace.level)
	_fresh_look()


# --- In the background -------------------------------------------------------------------------------------------

## Fewer frames and softer sound. Not silent: in a duel over the internet the bell must still be heard.
func _set_away(on: bool) -> void:
	if on == _away:
		return
	_away = on
	_pace.pause()
	_set_fps()
	if Touch.is_device(): # the system stops the sound there, and nothing is drawn
		return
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
	if Touch.on:
		var full := DisplayServer.screen_get_usable_rect(w.current_screen)
		var by := minf(maxf(2.0, DisplayServer.screen_get_scale(w.current_screen)), minf(full.size.x * 0.96 / Touch.shape().x, full.size.y * 0.9 / Touch.shape().y))
		w.size = Vector2i((Touch.shape() * by).round())
		w.position = full.position + (full.size - w.size) / 2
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
	if _driven() or Touch.on or w.mode != Window.MODE_WINDOWED:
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
