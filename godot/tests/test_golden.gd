extends "res://tests/test_case.gd"
## The rules at depth 1 against golden.json, written by the browser version (see export_golden.ts).

const SMOKE_TOLERANCE := 0.002


func run() -> bool:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/golden.json"))
	var searches := 0
	var matched := 0
	var checks := 0
	for c: Dictionary in data.cases:
		var s := Sim.new_game(1)
		s.minutes_left = 500.0
		s.minutes_total = 500.0
		for j: Array in c.jobs:
			s = Sim.apply(s, int(j[0]) as Sim.Job, Vector3i(int(j[1]), int(j[2]), 0))
			if s == null:
				break
		if not ok(s != null, "%s: every job is allowed" % c.name):
			continue
		var tiles := ""
		for t in s.grid:
			tiles += str(t)
		ok(tiles == c.grid and s.minutes_left == c.left and s.spoil == c.spoil and s.idx(s.player) == int(c.player),
			"%s: the same hideout" % c.name)
		if c.has("checks"):
			checks += 1
			ok(_checks(s) == c.checks, "%s: check says the same everywhere" % c.name)
		for n in (c.nights as Array).size():
			s.night = n + 1
			searches += 1
			var wrong := _difference(Sim.run_search(s), c.nights[n], s)
			if ok(wrong == "", "%s, night %d: %s" % [c.name, n + 1, wrong]):
				matched += 1
	note("golden: %d of %d searches match (%d hideouts, %d with every check compared)" % [matched, searches, data.cases.size(), checks])
	return true


func _checks(s: GameState) -> String:
	var poor := s.copy()
	poor.minutes_left = 7.0
	var said := PackedStringArray()
	for job: Sim.Job in Sim.Job.values():
		for i in s.grid.size():
			var c := Sim.check(poor, job, Senses.pos_of(i))
			said.append(c.reason + str(c.cost))
	return "|".join(said).md5_text()


func _difference(r: SearchResult, want: Dictionary, s: GameState) -> String:
	if r.found != want.found or r.kind != want.kind:
		return "found %s %s, not %s %s" % [r.found, r.kind, want.found, want.kind]
	if r.found and s.idx(r.at) != int(want.at):
		return "the giveaway is in another place"
	if r.path.size() != want.path.size():
		return "the path has another length"
	for i in r.path.size():
		if s.idx(r.path[i]) != int(want.path[i]):
			return "the path goes another way"
	if [r.title, r.hint, r.closest] != want.text:
		return "the text is different"
	if r.frames.size() != int(want.count):
		return "%d frames, not %d" % [r.frames.size(), want.count]
	var captions := []
	for i in r.frames.size():
		if r.frames[i].caption != "":
			captions.append([float(i), r.frames[i].caption])
	if captions != want.captions:
		return "the captions are different"
	for f: Array in want.frames:
		var got: Dictionary = r.frames[int(f[0])]
		var sum := 0
		for i: int in got.lit:
			sum += i
		var same: bool = (absf(got.minute - f[1]) < 1e-5 and absf(got.air - f[2]) < 1e-5 and absf(got.soldier.x - f[3]) < 1e-3
			and absf(got.soldier.y - f[4]) < 1e-3 and got.soldier.z == 0.0 and got.pose == f[5] and got.facing == int(f[6])
			and got.lit.size() == int(f[7]) and sum == int(f[8]) and got.smoke.is_empty() != f[9])
		if not same:
			return "frame %d is different" % f[0]
	for shot: Array in want.smoke:
		var full := PackedFloat32Array()
		full.resize(s.grid.size())
		for k in range(0, shot[1].size(), 2):
			full[int(shot[1][k])] = shot[1][k + 1]
		var got: PackedFloat32Array = r.frames[int(shot[0])].smoke
		for i in full.size():
			if absf(full[i] - got[i]) > SMOKE_TOLERANCE:
				return "smoke in frame %d, tile %d: %f, not %f" % [shot[0], i, got[i], full[i]]
	return ""
