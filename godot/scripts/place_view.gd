class_name PlaceView
extends Node3D
## One place to hide, as seen and staged: its world, its camera, and how the search plays out in it. The nights, the clock,
## undo and the results are the same everywhere and live in main.gd. The rules are in Place.

var place: Place
var rig: CameraRig
var audio: GameAudio
var hider: HiderFigure
var soldier: SoldierFigure
var marks: Marks
var result: SearchResult ## Set while a search is shown.
var state: GameState

var ending_title := ""
var ending_text := ""
var start_words := "Get to work" ## On the first night's card.
var first_words := "" ## Said when the first night begins.
var air_hint := ""
var clock_words := " until\nthe patrol"
var come_words := "Let the patrol come"
var fresh_words := "" ## Offers an untouched place for a night that cannot be saved any more.
var vented_words := "Air gets in\nfrom outside"
var covered := 0.0 ## How far the list reaches into the picture from the left, while they search.
var they := false ## It is a group that comes, not one man with a lantern.
var men := 1 ## How many are drawn on the order.
var muffled := true ## His steps are heard through something thick.


## Called once, before anything else. Sets the camera's limits.
func open(place_: Place, rig_: CameraRig, audio_: GameAudio) -> void:
	place = place_
	rig = rig_
	audio = audio_


func begin_night(s: GameState) -> void:
	state = s
	_cast(s)


## way: 0 far off, 1 here. ghost: where the hovered job would put him, or -1. on_road: he has not arrived yet.
func set_clock(_way: float, _ghost: float, _on_road: bool) -> void:
	pass


## Draws the state. building is false once the search runs; open_view is the whole hideout laid open.
func show_state(s: GameState, _layer: int, _open_view: bool, _building: bool) -> void:
	state = s


func seat_player(s: GameState, at_once: bool) -> void:
	hider.place(s.player, at_once)


# --- Pointing and working ----------------------------------------------------------------------------------------

## Why a job cannot be done here, in the words of the rules, or in better ones when the picture shows what was meant.
func refusal(_job: int, _at: Vector3i, reason: String) -> String:
	return reason


func tile_under(mouse: Vector2, layer: int) -> Variant:
	var hit: Variant = rig.on_layer(mouse, layer)
	if hit == null:
		return null
	var v: Vector3 = hit
	var p := Vector3i(floori(v.x), 6 - floori(v.y), layer)
	return p if state.inside(p) and can_point(p) else null


func can_point(_p: Vector3i) -> bool:
	return true


## The part of the window that a tile covers.
func tile_rect(p: Vector3i) -> Rect2:
	var m := MeshKit.at(p) + Vector3(0, 0, 0.5)
	var r := Rect2(rig.unproject_position(m + Vector3(-0.5, -0.5, 0)), Vector2.ZERO)
	for c: Vector3 in [Vector3(0.5, -0.5, 0), Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0)]:
		r = r.expand(rig.unproject_position(m + c))
	return r


## Marks the tile under the mouse, or nothing for null.
func hover(_job: int, at: Variant, ok: bool) -> void:
	marks.hover(at, ok)


## A price as the toolbar shows it.
func price_words(price: String) -> String:
	return price if price == "free" else price + " min"


## What the job is called at this tile.
func job_name(_job: int, _at: Vector3i, name_: String) -> String:
	return name_


func job_hint(_job: int) -> String:
	return ""


## What stands beside the minutes of air, when no air gets in. info: what night_info says of the coming patrol.
func air_words(_s: GameState, info: Dictionary) -> String:
	return "minutes of air\n" + ("and he stays %d" % info.stay if info.has("stay") else "where you are")


## The sound and the dust of a job just done.
func worked(_job: int, _at: Vector3i, _before: GameState, _after: GameState) -> void:
	pass


## What lies on a tile, as a colour, for the crumbs of a job.
func stuff_at(s: GameState, p: Vector3i) -> Color:
	var t := s.tile(p)
	if s is BarrelState:
		return BarrelWorks.HOSE if (s as BarrelState).hoses[s.idx(p)] and t == BarrelState.Tile.OPEN else Works.WOOD
	if s is HaystackState:
		return Works.WOOD if t == HaystackState.Tile.BOARD else HayStack.HAY
	match t:
		Sim.Tile.STONE:
			return Color("93a5b0")
		Sim.Tile.BOARDS:
			return Works.WOOD
		Sim.Tile.CLAY:
			return Works.CLAY_LIGHT
		Sim.Tile.PIPE:
			return Works.PIPE
	return Color("77707b")


## How much a job weighs in the hand: 1 is breaking stone.
func weight_of(job: int, at: Vector3i, before: GameState) -> float:
	match job:
		Place.Job.DIG:
			return 1.0 if before.tile(at) == Sim.Tile.STONE else 0.55
		Place.Job.WALL, Place.Job.BOARD, Place.Job.BOARDS:
			return 0.5
		Place.Job.MOVE, Place.Job.COMB, Place.Job.HOSE:
			return 0.15
		Place.Job.SCATTER:
			return 0.8
	return 0.35


## The tile where what a job puts down comes to lie.
func ends_at(_job: int, at: Vector3i, _before: GameState) -> Vector3i:
	return at


## Where a point of the hideout is now, for a place that moves.
func in_world(at: Vector3) -> Vector3:
	return at


## The middle of the player, wherever they are.
func me() -> Vector3:
	return MeshKit.at(state.player)


## The outside of a shoulder, where a rod or a fork comes to rest when it finds the player. Never the head: it hurts nobody.
## side: -1 left in the picture, 1 right. A figure that has nodes called ShoulderL and ShoulderR is asked, for any other this
## is where the shoulder of someone sitting is.
func shoulder(side: float) -> Vector3:
	var n := hider.find_child("ShoulderL" if side < 0.0 else "ShoulderR", true, false) as Node3D
	if n:
		return n.global_position
	return hider.position + Vector3(side * 0.22, 0.41, -0.03) * hider.scale.x


## How far from the middle something this thick has to stay to pass the head, hair and all.
func past_head(thick: float) -> float:
	return 0.215 * hider.scale.x + thick


## by: how much of the picture a close look takes, 0 to 1. A view can put away what would lie across it.
func close_up(_by: float) -> void:
	pass


## Points out what one check reaches, or nothing for an empty one.
func show_check(_check: Dictionary) -> void:
	pass


var dreads := "" ## How the player looks while a check is pointed at that would find them. Empty when it would not.


func idle(dt: float) -> void:
	hider.watch_for = _pointed_at(dt)
	var late := 1.0 - state.minutes_left / maxf(1.0, state.minutes_total) if state else 0.0
	hider.act(dt, 0.4 * smoothstep(0.7, 1.0, late), 0.0, 0.4 + sin(Time.get_ticks_msec() * 0.0003) * 0.3, dreads, 0.0, 0.18)


# --- The morning -------------------------------------------------------------------------------------------------

var has_dawn := false ## This place shows what becomes of the player after the last night.


## How close it came, in the words of the rules, or in better ones when the picture shows more than they say.
func near_words(r: SearchResult) -> String:
	return r.closest


## The grey before the day, while they breathe out. k: 0 night, 1 as light as it gets on an ordinary morning.
func first_light(_k: float) -> void:
	pass


## The night is over for good. at_end: it was seen before, or is skipped.
func begin_dawn(_at_end: bool) -> void:
	pass


## The morning goes on. True when it is told, and the card may come. It is called after that too.
func dawn(dt: float) -> bool:
	idle(dt)
	return true


# --- The search --------------------------------------------------------------------------------------------------

func start_search(r: SearchResult) -> void:
	result = r
	hider.safe = false
	_leaves_at = r.frames.size()
	while _leaves_at > 0 and r.frames[_leaves_at - 1].pose in ["walk", "climb"] and r.frames[_leaves_at - 1].check == -1:
		_leaves_at -= 1


func end_search() -> void:
	result = null
	hider.safe = false
	hider.watch_for = HiderFigure.NOWHERE
	soldier.going = false
	soldier.easy = false


# --- The people --------------------------------------------------------------------------------------------------

var _leaves_at := 0 ## The frame from which he only walks away.
var _mouse := Vector2.ZERO
var _still := 9.0


## Who comes tonight, and what the work here leaves on the player.
func _cast(s: GameState) -> void:
	soldier.dress(Cast.who(place.id(), s.night, s.visit))
	if s.visit == 0:
		hider.belong(place.id())
	if not soldier.spoke.is_connected(_say):
		soldier.spoke.connect(_say)


func _say(key: String) -> void:
	audio.cue(key)


## The player in the picture looks where the player at the desk points, for as long as the mouse is alive.
func _pointed_at(dt: float) -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	_still = 0.0 if mouse != _mouse else _still + dt
	_mouse = mouse
	if _still > 2.5 or not state:
		return HiderFigure.NOWHERE
	var hit: Variant = rig.on_layer(mouse, state.player.z)
	return hit if hit != null else HiderFigure.NOWHERE


## Tells the two of them how things stand in this frame, before they act.
func _direct(a: Dictionary, i: int, phase: String) -> void:
	var found: bool = a.pose == "found"
	hider.safe = phase == "survived"
	hider.watch_for = soldier.lantern.global_position if soldier.visible else HiderFigure.NOWHERE
	soldier.going = not result.found and i >= _leaves_at
	soldier.easy = a.pose == "look" and not (a.get("smoke", PackedFloat32Array()) as PackedFloat32Array).is_empty()
	soldier.watch_for = SoldierFigure.NOWHERE
	if found:
		soldier.watch_for = MeshKit.at(result.at) if result.kind in ["pipe", "wall", "thunk", "tap"] else hider.to_global(Vector3(0, 0.55, 0.2))


## The player's hands go to the job just done.
func _hands_on(job: int, at: Vector3i) -> void:
	if job != Place.Job.MOVE and job != Place.Job.SCATTER:
		hider.works(MeshKit.at(at), job in [Place.Job.BOARDS, Place.Job.CLAY, Place.Job.WALL, Place.Job.STUFF, Place.Job.BOARD, Place.Job.COMB, Place.Job.PIPE, Place.Job.HOSE])


## Shows the moment at playhead. Returns how near he is to the player, 0 to 1.
func play(_dt: float, _playhead: float, _phase: String, _fast: bool) -> float:
	return 0.0


## How fast the film runs at this moment, against ten frames a second.
func tempo(_playhead: float) -> float:
	return 1.0


## Which of the checks found the player, or -1 when that is not known.
func failed_check(_checks: Array) -> int:
	return result.failed_check


## Points at what gave the player away.
func show_giveaway() -> void:
	marks.show_giveaway(result)


## Moves the camera during the search.
func guide(_playhead: float, _fast: bool) -> void:
	pass


func frame_result() -> void:
	pass


## How scared the player looks when found.
func mood_of(kind: String) -> String:
	return {"smoke": "cough", "air": "gasp"}.get(kind, "seen")
