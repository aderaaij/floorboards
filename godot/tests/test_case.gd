extends RefCounted
## What every test file shares: counting, and building hideouts through Sim.apply only.

const DIG := Sim.Job.DIG
const BOARDS := Sim.Job.BOARDS
const CLAY := Sim.Job.CLAY
const PIPE := Sim.Job.PIPE
const REMOVE := Sim.Job.REMOVE
const MOVE := Sim.Job.MOVE
const SCATTER := Sim.Job.SCATTER

var passed: int = 0
var failures: PackedStringArray = PackedStringArray()
var notes: PackedStringArray = PackedStringArray()


## Returns true at the very end: a script error on the way ends it early, and that must not look like a pass.
func run() -> bool:
	return true


## The file for saves of this test in this run. Other runs on the same computer use the same folder at the same time, so the
## number of the process is in the name.
static func own_file(what: String) -> String:
	return "user://test-%s-%d.cfg" % [what, OS.get_process_id()]


## Everything beside it as well: the backup, a damaged one, the older version.
static func files_of(file: String) -> Array[String]:
	var out: Array[String] = []
	var name_ := file.get_file().get_basename()
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with(name_ + ".") or f.begins_with(name_ + "-"):
			out.append("user://" + f)
	return out


static func throw_away(file: String) -> void:
	for f in files_of(file):
		DirAccess.remove_absolute(f)


func ok(condition: bool, what: String) -> bool:
	if condition:
		passed += 1
	else:
		failures.append(what)
	return condition


func note(text: String) -> void:
	notes.append(text)


## The next night, but only if tonight was survived.
func survive(s: GameState) -> GameState:
	var r := Sim.run_search(s)
	if not ok(not r.found, "night %d should be survived: %s" % [s.night, r.title]):
		return null
	return Sim.next_night(s)


## The same hideout on another night.
func on_night(s: GameState, night: int) -> GameState:
	var t := s.copy()
	t.night = night
	return t


func spent(s: GameState) -> int:
	return roundi(s.minutes_total - s.minutes_left)


## Jobs as [job, x, y, z]. Null, and a failed test, as soon as one is refused.
func build(s: GameState, jobs: Array) -> GameState:
	for j: Array in jobs:
		if s == null:
			return null
		var at := Vector3i(j[1], j[2], j[3])
		var c := Sim.check(s, j[0], at)
		if not ok(c.ok, "%s at %s on night %d: %s" % [Sim.Job.find_key(j[0]), at, s.night, c.reason]):
			return null
		s = Sim.apply(s, j[0], at)
	return s
