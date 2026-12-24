class_name Director
extends Node
## Everything that is only there to be felt: the weight of a job, the minutes leaving the clock, and how a search is filmed. It
## changes no state of the game, and main.gd would play the same night without it.

const CLOSE := 0.92 ## How much of the picture a near miss takes.

var lens: Lens
var cinema: Cinema
var film: Film ## The search that is shown, or null.

var _rig: CameraRig
var _audio: GameAudio
var _hud: Hud
var _view: PlaceView
var _tags: PriceTags
var _chips: Chips
var _ghost: JobGhost
var _cracks: Cracks
var _seen_night := "" ## Which patrol was watched last, and what he did there.
var _seen: Dictionary[int, PackedStringArray] = {}
var _frozen := 0.0
var _near := 0.0
var _close := 0.0 ## How much of the picture is a close look.
var _since_check := 0.0
var _at_check := -2
var _why := false ## The giveaway is drawn.
var _hush_said := false
var _clock_pop := 0.0
var _shaken: Control
var _shaken_for := 1.0
var _shaken_at := 0.0
var _heart := 0.0
var _offers := 2 ## How often the player is still told that they can hurry.


func _init(rig: CameraRig, audio: GameAudio, hud: Hud) -> void:
	_rig = rig
	_audio = audio
	_hud = hud


func _ready() -> void:
	lens = Lens.new()
	add_child(lens)
	_chips = Chips.new()
	add_child(_chips)
	_ghost = JobGhost.new()
	add_child(_ghost)
	_cracks = Cracks.new()
	add_child(_cracks)
	cinema = Cinema.new(_hud)
	_hud.get_parent().add_child(cinema)
	_hud.get_parent().move_child(cinema, 0) # the controls lie over it
	_tags = PriceTags.new()
	_hud.get_parent().add_child(_tags)


func set_view(view: PlaceView) -> void:
	_view = view


# --- Building ----------------------------------------------------------------------------------------------------

## A job was done. n: which one it is of those that were done at once.
func did(job: int, at: Vector3i, before: GameState, after: GameState, n := 0) -> void:
	var weight := _view.weight_of(job, at, before)
	at = _view.ends_at(job, at, before)
	if job in Chips.TAKES:
		_chips.play(at, Chips.CRUMBLE, _view.stuff_at(before, at), n * 0.02)
	elif job in Chips.PUTS:
		_chips.play(at, Chips.PRESS, _view.stuff_at(after, at), n * 0.02)
	if job in Chips.TAKES or job in Chips.PUTS:
		_view.marks.stamp(at)
	_rig.push(weight if n == 0 else weight * 0.3)
	if weight >= 0.9 and n == 0:
		_rig.shake(0.35)
	_spend(after.minutes_left - before.minutes_left)


## Back from one state to an older one: what was dug fills up again, the last tile first.
func undone(from: GameState, to: GameState) -> void:
	_spend(to.minutes_left - from.minutes_left)
	_rig.push(-0.4)
	var n := 0
	for i in range(from.grid.size() - 1, -1, -1):
		if from.grid[i] == to.grid[i] or n >= Chips.MOST:
			continue
		var at := Senses.pos_of(i)
		if from is BarrelState:
			at = (from as BarrelState).pos(i)
		elif from is HaystackState:
			at = (from as HaystackState).pos(i)
		elif from is HorseState:
			at = (from as HorseState).pos(i)
		var filled := _solid(to, to.grid[i]) and not _solid(from, from.grid[i])
		_chips.play(at, Chips.GATHER if filled else Chips.LIFT, _view.stuff_at(to if filled else from, at), n * 0.025)
		n += 1


static func _solid(s: GameState, t: int) -> bool:
	if s is BarrelState:
		return t == BarrelState.Tile.WALL
	if s is HaystackState:
		return t == HaystackState.Tile.HAY
	if s is HorseState:
		return t != HorseState.Tile.OPEN
	return t == Sim.Tile.DIRT or t == Sim.Tile.STONE


func _spend(minutes: float) -> void:
	if absf(minutes) >= 0.5:
		_tags.add(minutes, _hud.minutes.get_global_rect())
		_clock_pop = 1.0


## No. on: what shakes its head, the tip beside the tile when it is not given.
func refused(on: Control = null) -> void:
	_view.marks.refuse()
	_shaken = on if on else _hud.tip
	_shaken_for = 0.0


func hovering(job: int, at: Variant) -> void:
	_ghost.show_job(job, at)


## left: the part of the minutes that is still there.
func building(dt: float, left: float, pressed: bool) -> void:
	var worry := smoothstep(0.22, 0.03, left) * (1.0 if pressed else 0.45 if left > 0.0 else 0.2)
	lens.unrest = worry
	lens.centre = _on_screen(_view.me())
	if worry > 0.1:
		_heart -= dt
		if _heart <= 0.0:
			_heart = lerpf(1.3, 0.75, worry)
			lens.beat(worry * 0.8)
			if pressed:
				_audio.play("heart", lerpf(-20.0, -8.0, worry))


# --- He comes ----------------------------------------------------------------------------------------------------

func arrive(again: bool) -> void:
	lens.unrest = 0.0
	lens.film = 1.0
	lens.tense = 0.25
	cinema.on = true
	cinema.replaying = false
	cinema.held = false
	cinema.quiet()
	cinema.offer_to_hurry(_offers > 0)
	_offers -= 1
	cinema.say("They are back." if again else "There is the lantern.", true)
	hovering(0, null)
	_audio.cue("lantern_near")
	_rig.pace = 0.8
	_rig.to_distance *= 0.92
	_rig.to_pitch = maxf(0.05, _rig.to_pitch - 0.07)


func begin(place: Place, state: GameState, result: SearchResult, again: bool) -> void:
	film = Film.new(place, state, result, _view.tempo)
	var night := "%s %d %d" % [place.id(), state.night, state.visit]
	if not again:
		if night == _seen_night:
			film.recall(_seen)
		_seen_night = night
		_seen = film.memory()
	cinema.on = true
	cinema.replaying = again
	cinema.held = false
	cinema.offer_to_hurry(false)
	if again:
		cinema.quiet()
	lens.film = 1.0
	lens.spent = 0.0
	_from_here()


func _from_here() -> void:
	_frozen = 0.0
	_why = false
	_hush_said = false
	_at_check = -2


## The film was moved to another place.
func moved(playhead: float) -> void:
	_from_here()
	lens.spent = 0.0
	cinema.quiet()
	cinema.held = false
	cinema.say(film.caption_at(int(playhead)))


## Where the film is after dt, when it would have gone on by so many frames.
func advance(dt: float, playhead: float, by: float, fast: bool) -> float:
	if cinema.held:
		return playhead
	if _frozen > 0.0 and not fast:
		_frozen -= dt
		return playhead
	if fast:
		_frozen = 0.0
		return playhead + by
	var to := playhead + by * film.pace(playhead)
	var stop := film.stop_between(playhead, to)
	if stop >= 0: # to the very frame, for that is where the fork is deepest
		_frozen = film.stop_for(stop)
		return stop
	return to


## Out of a slow moment. False when there was none.
func hurry(playhead: float) -> bool:
	if _frozen > 0.0:
		_frozen = 0.0
		return true
	return film != null and film.let_go(playhead)


## What has to be said or shown now that the film went on from one frame to another.
func passed(from: int, to: int, frames: Array[Dictionary], result: SearchResult) -> void:
	for n in range(from + 1, to + 1):
		if frames[n].caption != "":
			cinema.say(frames[n].caption, n == film.caught)
		if n == film.caught:
			lens.shock()
			_rig.shake(0.55)
			_audio.cue("reveal_found")
			_audio.cue("hider_gasp")
		if n == film.leaves:
			_audio.hush(0.45)
			_audio.cue("hider_breath")
	var line := film.line_between(from, to)
	if line:
		cinema.say(line, true)
		_audio.cue("near_miss")
	if film.caught >= 0 and to >= film.caught + 8 and not _why:
		_why = true
		_view.show_giveaway()


## After guide() has framed the scene: closer when he is, and on the moment itself when there is one.
func direct(playhead: float, near: float, fast: bool) -> void:
	var me := _view.me()
	if film.caught >= 0 and playhead >= film.caught:
		if playhead < film.caught + 8:
			_rig.lean_in(me, _why_at(), 0.9)
			_rig.pace = 2.0 if Settings.get_value("calm") else 7.0
		else:
			_view.frame_result()
		return
	var m := film.moment(playhead)
	if not m.is_empty():
		var by: float = m.by * CLOSE
		_rig.lean_in(me, _view.in_world(m.at), by)
		_rig.to_pitch = lerpf(_rig.to_pitch, 0.05, by * 0.8)
		_rig.pace = lerpf(_rig.pace, 3.0 if fast else 1.9, by)
	elif film.leaves < 0 or playhead < film.leaves:
		_rig.lean_in(me, me, near * near * 0.6)


## The end of what gave the player away that is worth a close look.
func _why_at() -> Vector3:
	var at := _view.in_world(MeshKit.at(_view.result.at))
	var me := _view.me()
	var face := _view.soldier.global_position + Vector3(0, 1.75 * _view.soldier.scale.y, 0)
	if _view is BarrelView and at.distance_to(me) < 1.6 and absf(face.x - me.x) < 2.6 and face.y > me.y and face.y - me.y < 5.0:
		return face # he is right above, and has a head as well
	return at if at.distance_to(me) < 9.0 else me


func watch(dt: float, playhead: float, near: float, frame: Dictionary, over: bool) -> void:
	_near = lerpf(_near, near, 1.0 - exp(-dt * 4.0))
	var m := film.moment(playhead)
	var by: float = m.get("by", 0.0)
	var found := film.caught >= 0 and playhead >= film.caught - 3 and playhead < film.caught + 10
	_close = move_toward(_close, 1.0 if found else smoothstep(0.0, 0.5, by), dt * 3.0)
	_view.close_up(_close if not over else 0.0)
	var check := film.check_at(int(playhead))
	_since_check = _since_check + dt if check == _at_check else 0.0
	_at_check = check
	var gone := film.leaves >= 0 and playhead > film.leaves + 4
	var short := smoothstep(0.7, 1.0, 1.0 - float(frame.air)) * 0.4 if frame.air >= 0.0 else 0.0
	lens.tense = 0.0 if over else clampf(maxf(_near * 0.7, by) + short, 0.0, 1.0) * (0.35 if gone else 1.0)
	lens.focus = _rig.distance
	_rig.tremble = 0.0 if over else lens.tense
	_cracks.show_light(_view.state, frame, _view.soldier.lantern.global_position, not over)
	# first at him, for what he is going to do, and then at the one who waits for it
	var me := _view.me()
	var him := _view.soldier.global_position + Vector3(0, _view.soldier.scale.y, 0)
	var look := him.lerp(me, 1.0 if over else smoothstep(0.7, 2.6, _since_check) * 0.8)
	if by > 0.0:
		look = look.lerp((_view.in_world(m.at) + me) * 0.5, by)
	lens.centre = _on_screen(look)


func beat(near: float) -> void:
	lens.beat(0.25 + near * 0.75)


func finished(found: bool) -> void:
	lens.film = 0.4 if found else 0.0
	lens.tense = 0.0
	_rig.tremble = 0.0
	cinema.on = false
	cinema.held = false
	_audio.cue("lose" if found else "hider_sigh")
	if not found:
		_audio.cue("win")
	if found and not _why:
		_why = true
		_view.show_giveaway()


## Back to work, or to another place.
func leave() -> void:
	film = null
	_close = 0.0
	if _view:
		_view.close_up(0.0)
	lens.clear()
	_cracks.show_light(null, {}, Vector3.ZERO, false)
	cinema.on = false
	cinema.quiet()
	_rig.tremble = 0.0


func _on_screen(at: Vector3) -> Vector2:
	if _rig.is_position_behind(at):
		return Vector2(0.5, 0.5)
	return (_rig.unproject_position(at) / get_viewport().get_visible_rect().size).clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9))


func _process(dt: float) -> void:
	if _clock_pop > 0.0:
		_clock_pop = maxf(0.0, _clock_pop - dt * 5.0)
		_hud.minutes.pivot_offset = _hud.minutes.size * 0.5
		_hud.minutes.scale = Vector2.ONE * (1.0 + 0.16 * _clock_pop * _clock_pop)
	if _shaken_for < 0.34 and is_instance_valid(_shaken):
		_shaken_for += dt
		var by := sin(_shaken_for * 46.0) * 7.0 * maxf(0.0, 1.0 - _shaken_for / 0.34)
		if _shaken == _hud.tip: # put in its place again in every frame
			_shaken.position.x += by
		else:
			_shaken.position.x += by - _shaken_at
			_shaken_at = by if _shaken_for < 0.34 else 0.0
