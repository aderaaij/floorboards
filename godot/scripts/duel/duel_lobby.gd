class_name DuelLobby
extends Control
## Beside the words of the lobby: who is there. The other player is an outline until they come in.

const PLACE_LIT := 0.95

var you := "You"
var them := "" ## The name, once they are here.
var here := false ## The other one is in the room.
var met := false ## And said hello.
var relay := "" ## "" not asked yet, "calling", "there", "lost", "silent"
var waiting := false ## We have a room with a place free.

var _time := 0.0
var _came := 0.0
var _drawn := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_time += dt
	_came = move_toward(_came, 1.0 if met else 0.0, dt * 2.4)
	_drawn += dt
	if _drawn >= DuelCover.FRAME:
		_drawn = 0.0
		queue_redraw()


func _draw() -> void:
	if size.x < 900:
		return
	var s := minf(size.y * 0.085, size.x * 0.048)
	var ground := size.y * 0.62
	var mid := size.x * 0.79
	draw_set_transform(Vector2(mid, ground), 0.0, Vector2(1, 0.22))
	DuelFaces.glow(self, Vector2.ZERO, s * 4.8, 0.4)
	draw_set_transform(Vector2.ZERO)
	DuelFaces.glow(self, Vector2(mid, ground - s * 0.35), s * 3.6, 0.7)
	DuelFaces.draw(self, Vector2(mid - s * 1.75, ground), s, 0, "hide", _time, PLACE_LIT, 0.0, 0.9)
	if _came > 0.0:
		DuelFaces.draw(self, Vector2(mid + s * 1.75, ground - absf(sin(_came * PI)) * s * 0.5), s, 1, "hide", _time, PLACE_LIT * _came, 0.0, -0.9)
	else:
		DuelFaces.draw(self, Vector2(mid + s * 1.75, ground), s, 1, "shape", _time if waiting else 0.0)
	DuelFaces.lamp(self, Vector2(mid, ground - s * 0.85), s * 0.8, _time)
	for i in 2:
		var x := mid + (i * 2 - 1) * s * 1.75
		var name_ := you if i == 0 else them if met else "Nobody yet"
		var letters := 24
		while letters > 14 and GameTheme.SIGN.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > s * 3.3:
			letters -= 1
		draw_string(GameTheme.SIGN, Vector2(x - s * 1.75, ground + 42), name_, HORIZONTAL_ALIGNMENT_CENTER, s * 3.5, letters, GameTheme.MOON if i == 0 or met else GameTheme.MOON_FAINT)
	var rows := [["Relay", {"": "not called yet", "calling": "calling", "there": "connected", "lost": "lost, trying again", "silent": "no answer"}[relay], relay == "there", relay in ["calling", "lost"]],
		["Other player", "here" if met else "just came in" if here else "waiting for them" if waiting else "not here", met, waiting or here]]
	for i in 2:
		var y := ground + 84 + i * 27
		var x := mid - s * 2.6
		var c := Vector2(x, y - 5)
		if rows[i][2]:
			draw_polyline([c + Vector2(-6, 0), c + Vector2(-2, 4), c + Vector2(6, -6)], GameTheme.MOON, 2.6, true)
		elif rows[i][3]:
			draw_arc(c, 5.0, _time * 4.0, _time * 4.0 + 4.2, 14, GameTheme.MOON_DIM, 2.0, true)
		else:
			draw_arc(c, 4.4, 0, TAU, 14, GameTheme.MOON_FAINT, 1.4, true)
		draw_string(GameTheme.TEXT_STRONG, Vector2(x + 16, y), "%s: %s" % [rows[i][0], rows[i][1]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GameTheme.MOON if rows[i][2] else GameTheme.MOON_DIM)
