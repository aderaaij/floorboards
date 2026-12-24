extends "res://tests/hideouts.gd"
## What pointing at a check shows is what the search then does: found where it finds them, and nothing before that.


func run() -> bool:
	var place := WellPlace.new()
	var some := 0
	var found := {}
	for v in get_property_list():
		if not v.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or not get(v.name) is GameState:
			continue
		var built: GameState = get(v.name)
		for night in range(1, Sim.NIGHT_COUNT + 1): # also the hideouts that are not good enough
			var s := built.copy()
			s.night = night
			s.visit = 0
			while s:
				some += 1
				_same(place, s, "%s on night %d.%d" % [v.name, night, s.visit], found)
				s = Sim.next_visit(s)
	ok(some > 60, "%d nights were compared" % some)
	ok(found.has("look") and found.has("climb") and found.has("smoke"), "each check found somebody: %s" % [found.keys()])
	var bare := vent.copy()
	bare.bushes.clear()
	ok(WellPreview.sight(bare, WellPlace.LOOK).found and Sim.run_search(bare).kind == "pipe", "a bare pipe")
	# in every layer, and round no corner
	var s := build(survive(niche), [[DIG, 22, 11, 2], [DIG, 22, 12, 2], [MOVE, 22, 12, 2]])
	if s:
		ok(WellPreview.sight(s, WellPlace.CLIMB).found == (Sim.run_search(s).kind == "seen"), "one step aside and one down")
	return true


func _same(place: WellPlace, s: GameState, what: String, found: Dictionary) -> void:
	var r := Sim.run_search(s)
	for c: Dictionary in place.night_info(s.night, s.visit).checks:
		if c.kind == "cut":
			continue
		var says := false
		if c.kind == "smoke":
			var field := Search.pots_of(s)
			var left := Search.burn_steps(s)
			while left > 0 and field.peak < SmokeField.COUGH:
				left -= field.burn(mini(4, left))
			says = field.peak >= SmokeField.COUGH
		else:
			says = WellPreview.sight(s, c).found
		var here: bool = r.found and (r.kind == "smoke" and c.kind == "smoke" or r.kind == "pipe" and (c.kind == "yard" or c.get("yard", false))
			or r.kind == "seen" and c.kind == ("look" if r.title == "He saw you from the rim" else "climb"))
		if r.found and r.kind == "air":
			return # the air has a clock of its own
		ok(says == here, "%s: %s says %s" % [what, c.kind, says])
		if here:
			found[c.kind] = true
			return
