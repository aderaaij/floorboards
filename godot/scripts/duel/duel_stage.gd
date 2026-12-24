class_name DuelStage
extends Control
## What lies over the picture for a moment: the dark that closes in while everybody holds their breath, the word that falls
## when somebody is found, and the noises of the other player.

const BUBBLE := 2.8 ## Seconds.

var calm := false
var top := 132.0
var middle := 0.5 ## Of the free part of the window, for the word.

var _dark := 0.0
var _dark_to := 0.0
var _word := ""
var _word_for := 0.0
var _word_hot := true
var _who: DuelWho
var _sign := ""
var _sign_for := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## The dark closes in, or lets go.
func hold(on: bool) -> void:
	_dark_to = 1.0 if on else 0.0


## One word that falls on the picture and stays a while.
func stamp(word: String, hot := true) -> void:
	_word = word
	_word_hot = hot
	_word_for = 0.0


func noise(who: DuelWho, what: String) -> void:
	_who = who
	_sign = what
	_sign_for = 0.0


func clear() -> void:
	_dark = 0.0
	_dark_to = 0.0
	_word = ""
	_sign = ""
	queue_redraw()


func _process(dt: float) -> void:
	var was := _dark
	_dark = move_toward(_dark, _dark_to, dt * (3.4 if _dark_to > _dark else 2.2))
	if _word != "":
		_word_for += dt
		if _word_for > 2.6:
			_word = ""
		queue_redraw()
	if _sign != "":
		_sign_for += dt
		if _sign_for > BUBBLE:
			_sign = ""
		queue_redraw()
	if _dark != was:
		queue_redraw()


func _draw() -> void:
	if _dark > 0.0:
		var d := smoothstep(0.0, 1.0, _dark)
		var bar := size.y * 0.075 * d
		draw_rect(Rect2(0, 0, size.x, bar), Color(0.02, 0.03, 0.05, 0.92))
		draw_rect(Rect2(0, size.y - bar, size.x, bar), Color(0.02, 0.03, 0.05, 0.92))
		for i in 10: # from the edges inwards
			var w := size.x * 0.034 * (i + 1)
			var c := Color(0.02, 0.03, 0.05, 0.062 * d)
			draw_rect(Rect2(0, bar, w, size.y - bar * 2), c)
			draw_rect(Rect2(size.x - w, bar, w, size.y - bar * 2), c)
	if _word != "":
		var land := 1.0 if calm else minf(1.0, _word_for / 0.16)
		var fade := 1.0 - smoothstep(2.1, 2.6, _word_for)
		var big := 104 if size.y > 760 else 76
		var wide := GameTheme.SIGN.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		draw_set_transform(Vector2(size.x * middle, size.y * 0.27), -0.055, Vector2.ONE * lerpf(1.9, 1.0, land * land))
		var ink := GameTheme.LANTERN if _word_hot else GameTheme.MOON
		var r := Rect2(-wide / 2 - 26, -big * 0.86, wide + 52, big * 1.14)
		var b := StyleBoxFlat.new()
		b.bg_color = Color(GameTheme.NIGHT, 0.72 * fade * land)
		b.border_color = Color(ink, fade * land)
		b.set_border_width_all(6)
		b.set_corner_radius_all(6)
		draw_style_box(b, r)
		draw_string(GameTheme.SIGN, Vector2(-wide / 2, 0), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(ink, fade * land))
		draw_set_transform(Vector2.ZERO)
	if _sign != "" and _who:
		var text := _who.say(SignBar.DOES[_sign], _sign)
		var wide := GameTheme.SIGN.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 118
		var come := minf(1.0, _sign_for * 5.0)
		var go := smoothstep(BUBBLE - 0.3, BUBBLE, _sign_for)
		var shake := sin(_sign_for * 46.0) * 5.0 * maxf(0.0, 1.0 - _sign_for * 2.2) if _sign == "knock" and not calm else 0.0
		var r := Rect2(size.x * middle - wide / 2 + shake, top - 64.0 * (1.0 - come) - 64.0 * go, wide, 56)
		DuelPaper.sheet(self, r, 7)
		DuelFaces.head(self, r.position + Vector2(33, 31), 17.0, _who.index)
		draw_string(GameTheme.SIGN, r.position + Vector2(60, 37), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, DuelPaper.INK)
		SignBar.icon(self, _sign, r.position + Vector2(wide - 32, 28), 1.0, DuelPaper.INK)
