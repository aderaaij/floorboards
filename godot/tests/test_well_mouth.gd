extends "res://tests/hideouts.gd"
## What the picture says about the end of a pipe is what the search goes by.


func run() -> bool:
	for x in Sim.W:
		for z in 5:
			var s := on_night(Sim.new_game(), 4)
			if s.tile(Vector3i(x, Sim.SURFACE, z)) != Sim.Tile.DIRT:
				continue
			s.grid[s.idx(Vector3i(x, Sim.SURFACE, z))] = Sim.Tile.PIPE
			ok(WellPlace.mouths(s) == [Vector3i(x, Sim.SURFACE, z)], "the mouth at %d, %d" % [x, z])
			ok(WellPlace.mouth_hidden(s) == Yard.BUSHES.has(Vector2i(x, z)), "in a bush or not at %d, %d" % [x, z])
			var r := Sim.run_search(s)
			ok((r.kind == "pipe") == (not WellPlace.mouth_hidden(s)), "and he sees the same at %d, %d: %s" % [x, z, r.kind])
	ok(WellPlace.mouth_hidden(Sim.new_game()), "no pipe, nothing to see")
	return true
