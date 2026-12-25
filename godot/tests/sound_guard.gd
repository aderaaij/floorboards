extends SceneTree
## Plays through everything the sound does, quickly, and looks whether a player that was playing got another volume or another
## bus. That can crash Godot 4.8 (see AudioBuses), too seldom to wait for, so the cause is tested and not the crash.
## test_sound.gd starts this as a game of its own, because it needs frames.

const FRAMES := 2000
const PHASES: Array[String] = ["brief", "build", "arriving", "search", "found", "build", "search", "survived", "brief", "end", "duel_start", "duel_build", "duel_search"]
const PLACES: Array[String] = ["well", "barrel", "haystack", "horse", "nowhere_yet"]

var audio: GameAudio
var frames := 0
var was := {}
var wrong := {}
var buses := 0
var started := 0
var farm: FarmSounds
var visit: Object


func _process(_dt: float) -> bool:
	if frames % 700 == 0: # another scene
		if audio:
			root.remove_child(audio)
			audio.queue_free()
		audio = GameAudio.new()
		root.add_child(audio)
		if buses == 0:
			buses = AudioServer.bus_count
	frames += 1
	if frames > FRAMES: # the sound thread has let go of everything by now
		if frames == FRAMES + 1:
			OS.delay_msec(400)
		return frames > FRAMES + 4
	_look()
	_play()
	if frames < FRAMES:
		return false
	if AudioServer.bus_count != buses:
		wrong["buses came or went"] = true
	print("RESULT ", JSON.stringify({"wrong": wrong.keys(), "started": started, "frames": frames}))
	audio.stop()
	farm.stop()
	return false


func _play() -> void:
	var keys := GameAudio.SETS.keys() + GameAudio.MADE.keys()
	if frames % 3 == 0:
		audio.cue(keys[(frames / 3) % keys.size()], -float(frames % 12), frames % 2 == 0)
	audio.follow(PHASES[frames / 23 % PHASES.size()], PLACES[frames / 97 % PLACES.size()], frames / 200, 1.0 - fmod(frames / 150.0, 1.0))
	audio.nearness(absf(sin(frames * 0.05)), sin(frames * 0.09))
	audio.hush(float(frames / 60 % 2))
	audio.night("cellar" if frames / 180 % 2 else "yard")
	audio.pour(absf(sin(frames * 0.02)))
	audio.roll(maxf(0.0, sin(frames * 0.03)))
	if frames % 211 == 0:
		audio.title(true)
	if frames % 50 == 0:
		audio.air.event("owl_1", -20.0)
	Settings.put("music", 0.4 + 0.1 * (frames % 3))
	_farmhouse()


## The minute of the farmhouse, twice as fast, with the camera going up and down through the floor.
func _farmhouse() -> void:
	if farm == null:
		farm = FarmSounds.new()
		root.add_child(farm)
		visit = load("res://tests/farm_visit_stub.gd").new()
		farm.begin(visit, visit.CREAKY)
	visit.step(2.0 / 60.0)
	farm.below = 0.5 + 0.5 * sin(frames * 0.01)
	if frames % 40 == 0:
		farm.point(frames / 40 % 14, frames % 80 == 0)
		farm.job(FarmSounds.JOBS.keys()[frames / 40 % FarmSounds.JOBS.size()])
	if frames % 25 == 0:
		farm.cue(FarmSounds.KINDS.keys()[frames / 25 % FarmSounds.KINDS.size()])
	if absf(visit.now - 52.0) < 0.02: # in the turn, with the breath held
		if farm._loops.clock.playing or farm._ticking or farm._db["Rain"] > -79.0 or farm._db["Low Note"] > -79.0:
			wrong["the turn is not silent"] = true
		if farm._dulled < 1.0 or farm._db["Heart"] < -1.0:
			wrong["a held breath does not take the world away"] = true
	if absf(visit.now - 63.0) < 0.02 and not farm._loops.clock.playing:
		wrong["the clock does not go on when he has left"] = true


func _look() -> void:
	var now := {}
	for p: AudioStreamPlayer in root.find_children("*", "AudioStreamPlayer", true, false):
		if not p.playing:
			continue
		var id := p.get_stream_playback().get_instance_id()
		now[id] = [p.volume_db, p.bus]
		if not was.has(id):
			started += 1
		elif was[id][0] != p.volume_db:
			wrong["volume of a playing player on " + str(p.bus)] = true
		elif was[id][1] != p.bus:
			wrong["bus of a playing player: %s to %s" % [was[id][1], p.bus]] = true
	was = now
