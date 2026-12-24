extends "res://tests/test_case.gd"
## The rules of the duel give the same answers on every computer. Run this on Windows and on Linux as well.


func run() -> bool:
	var c := DuelCheck.new()
	var got := c.run()
	ok(got.size() == DuelCheck.EXPECTED.size(), "%d texts to compare, %d expected" % [got.size(), DuelCheck.EXPECTED.size()])
	for i in mini(got.size(), DuelCheck.EXPECTED.size()):
		ok(got[i] == DuelCheck.EXPECTED[i], "yards %d to %d: %s, and not %s as on the computer this was written on" % [i * DuelCheck.BLOCK, (i + 1) * DuelCheck.BLOCK - 1, got[i], DuelCheck.EXPECTED[i]])
	if got != DuelCheck.EXPECTED:
		note("If a rule was changed on purpose: raise Duel.VERSION, and in DuelCheck const EXPECTED: Array[String] = %s" % JSON.stringify(got))
	ok(c.found > 50 and c.coughs > 50, "people are found (%d) and cough (%d)" % [c.found, c.coughs])
	note("%d yards, %d jobs, %d answers, %d found, %d coughs, on %s, %s" % [c.yards, c.jobs, c.answers, c.found, c.coughs, OS.get_name(), Engine.get_architecture_name()])
	note("may differ between computers, nothing in the duel depends on them: %s" % DuelCheck.engine_marks())
	return true
