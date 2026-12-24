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
var muffled := true ## His steps are heard through something thick.


## Called once, before anything else. Sets the camera's limits.
func open(place_: Place, rig_: CameraRig, audio_: GameAudio) -> void:
	place = place_
	rig = rig_
	audio = audio_


func begin_night(s: GameState) -> void:
	state = s


## way: 0 far off, 1 here. ghost: where the hovered job would put him, or -1. on_road: he has not arrived yet.
func set_clock(_way: float, _ghost: float, _on_road: bool) -> void:
	pass


## Draws the state. building is false once the search runs; open_view is the whole hideout laid open.
func show_state(s: GameState, _layer: int, _open_view: bool, _building: bool) -> void:
	state = s


func seat_player(s: GameState, at_once: bool) -> void:
	hider.place(s.player, at_once)


# --- Pointing and working ----------------------------------------------------------------------------------------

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


func idle(dt: float) -> void:
	hider.act(dt, 0.0, 0.0, 0.4 + sin(Time.get_ticks_msec() * 0.0003) * 0.3, "", 0.0, 0.18)


# --- The search --------------------------------------------------------------------------------------------------

func start_search(r: SearchResult) -> void:
	result = r


func end_search() -> void:
	result = null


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
