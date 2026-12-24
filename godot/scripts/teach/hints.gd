class_name Hints
extends RefCounted
## Help in steps, from what he will notice to what to do next. It is worked out from the hideout as it stands: the rules play
## the search on a copy, and a Solver looks for a way out. Nothing is said to work that the rules did not see work.
##
## Runs in a thread, or a few milliseconds a frame where there are none.

const PATIENCE := 25000 ## Milliseconds to look for a way, and half of that again for one from an earlier moment.

## What helps against what found the player, by SearchResult.kind. A new place: its kinds here, or the hint goes without.
const HELPS: Dictionary[String, String] = {
	"seen": "He only sees along straight lines through open space. A bend or something solid ends one.",
	"smoke": "Smoke has to be shut out, or be made to sink a long way.",
	"air": "A bigger room holds more air. A way in for fresh air is better still.",
	"pipe": "The end of a pipe or a hose has to be covered, or it has to go.",
	"rod": "The rod only goes where his list says, and only so deep.",
	"wall": "What is made of wood has to be out of reach of the rod, and under the wine when he looks.",
	"tap": "The tap needs wine that can still flow to it.",
	"level": "Walls push the wine up, bailing takes it down.",
	"fork": "Be deeper than the fork, or give him something worse to look at. He goes for that first.",
	"thunk": "A board has to lie where he does not stab.",
	"scent": "Scent fades in packed hay and stops at a board.",
	"cart": "Be further in than the cart goes, and leave no wood there.",
	"noise": "What slides two tiles onto bare wood is heard. Give it straw to land in, or no room to slide.",
	"tips": "Weigh it out. A thing weighs more the further it is from the middle, and so do you.",
	"sawn": "Whoever is in the end that they saw off goes with it. Lie somewhere else by then.",
	"spill": "The end that they saw off has to be empty of stones and straw. Braces may stay.",
	"knock": "All hollow is fine and all full is fine. One of each is what he listens for.",
	"spear": "A brace stops a spear. Straw only slows it.",
	"stuck": "Keep a way open to the hatch. Straw lets you through, stones and braces do not.",
}


## Everything a thread needs, and what it found.
class Work extends RefCounted:
	var place: Place
	var state: GameState
	var earlier: Array = [] ## Moments to try as well: [[state, words], ...].
	var stop := false
	var looked := false ## now is known.
	var now: SearchResult
	var plan: Dictionary = {}
	var plan_from := "" ## Empty when the plan starts here; else the words for the earlier moment it starts from.
	var over := false
	var tried := 0
	var patience := PATIENCE
	var _solver: Solver
	var _until := 0

	## One step. True when it is over.
	func step() -> bool:
		if stop:
			over = true
		elif not looked:
			now = place.run_search(state)
			looked = true
			over = not now.found # Nothing to help with.
		elif _solver == null:
			_solver = Solver.of(place, state)
			_until = Time.get_ticks_msec() + patience
		else:
			var done := _solver.step()
			# On two patrols it goes on for a while in the hope of a plan for both.
			if done or Time.get_ticks_msec() > _until:
				tried += _solver.tried
				plan = _solver.best
				if not plan.is_empty() or earlier.is_empty():
					over = true
				else:
					var e: Array = earlier.pop_front()
					plan_from = e[1]
					_solver = Solver.of(place, e[0])
					@warning_ignore("integer_division")
					_until = Time.get_ticks_msec() + patience / 2
		return over

	func run() -> void:
		while not step():
			pass


var work: Work
var _task := -1


static func threads() -> bool:
	return not OS.has_feature("web") or OS.has_feature("threads")


func begin(place: Place, state: GameState, earlier: Array) -> void:
	cancel()
	work = Work.new()
	work.place = Place.by_id(place.id())
	work.state = state.copy()
	for e: Array in earlier:
		work.earlier.append([e[0].copy(), e[1]])
	if threads():
		_task = WorkerThreadPool.add_task(work.run)


## Call every frame. For where there are no threads.
func tick() -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
	elif work and not work.over:
		var from := Time.get_ticks_usec()
		while Time.get_ticks_usec() - from < 4000 and not work.step():
			pass


## Waits for the thread, a step at the most.
func cancel() -> void:
	if work:
		work.stop = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	work = null


# --- Words -------------------------------------------------------------------------------------------------------

## The first step: what kind of thing helps against what would happen now. How it ended the player has just seen, so that is
## only said when there is nothing better.
static func idea(r: SearchResult, they := false) -> String:
	if not r.found:
		return "I went through %s whole list. As it is now, %s not find you." % ["their" if they else "his", "they do" if they else "he does"]
	return HELPS.get(r.kind, "If %s came now, it would end with this: %s." % ["they" if they else "he", r.title])


## The second: which jobs a way that works is made of.
static func way(plan: Dictionary, place: Place) -> String:
	var out := ""
	if not plan.is_empty():
		var names: Array[String] = []
		for b in place.jobs():
			if b.job != Place.Job.MOVE and plan.jobs.any(func(j: Array) -> bool: return j[0] == b.job):
				names.append(b.name)
		if names.size() > 0:
			var list := names[0]
			for i in range(1, names.size()):
				list += (" and " if i == names.size() - 1 else ", ") + names[i]
			out = "There is a way from here. I would use %s." % list
		else:
			out = "There is a way from here, and you only have to move."
	return out


## When there is no plan from here.
static func stuck(w: Work, minutes: int) -> String:
	if not w.plan.is_empty():
		return "From here I found nothing that fits in %s. %s I did." % ["%d minutes" % minutes if minutes != 1 else "one minute", w.plan_from]
	return "I found no way with the %s left. That does not mean there is none." % ("%d minutes" % minutes if minutes != 1 else "one minute")


## One job of a plan.
static func next_job(plan: Dictionary, at: int, place: Place, view: PlaceView) -> String:
	var j: Array = plan.jobs[at]
	for b in place.jobs():
		if b.job == j[0]:
			var name_ := view.job_name(j[0], j[1], b.name)
			return "%s%s" % ["First: " if at == 0 and plan.jobs.size() > 1 else "Then: " if at < plan.jobs.size() - 1 else "Last: ", name_.to_lower()]
	return ""
