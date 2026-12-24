class_name DuelWords
extends RefCounted
## What things are called in the duel, and which tiles an action goes over. Static, and it knows only what the searcher knows.

const PLACE: Dictionary[String, String] = {"barrel": "The wine barrel", "haystack": "The haystack"}
const THE: Dictionary[String, String] = {"barrel": "the barrel", "haystack": "the haystack"}
const IS: Dictionary[String, String] = {"wine": "wine", "dry": "nothing, and it is dry", "wood": "wood", "clear": "the rod went through", "hay": "good hay",
	"loose": "loose hay", "hollow": "a hollow", "soft": "somewhere here it gave way"}

## What went into the place, in a sentence.
const TOOL: Dictionary[String, String] = {"knock": "knock", "rod": "rod", "pour": "tap", "prise": "arm", "chop": "axe", "stab": "fork", "dog": "dog", "dig": "spade", "cart": "cart"}
## One line for each thing the searcher can do, for whoever has to hide from it.
const SHORT: Dictionary[String, String] = {"knock": "Hears what is behind one stave", "rod": "Down the hatch, until it hits something", "pour": "Ten tiles of wine out, to see lower",
	"prise": "An arm in: three tiles, through walls", "chop": "A whole column, through everything", "stab": "Four tiles of packed hay, loose is free",
	"dog": "Smells hollows, and pulls to one side", "dig": "Eight tiles in, through anything", "cart": "Takes three whole columns away"}


## The sign that goes with an answer.
static func sign_of(h: Dictionary) -> String:
	var film: Dictionary = h.reply.film
	if h.reply.found:
		return "you"
	match String(h.action.method):
		"knock":
			return film["is"]
		"rod":
			return "wood" if film.end == "wood" else "clear"
		"dog", "pour":
			return h.action.method
		"stab":
			return "wood" if film.end == "wood" else "soft" if film.soft else "hay"
		"dig", "cart":
			return "wood" if film.wood else "loose" if film.soft else "hay"
		"prise", "chop":
			return "wood" if film.wood else "" if h.reply.clues.is_empty() else String(h.reply.clues[-1]["is"])
	return ""


static func minutes(n: float) -> String:
	return "1 minute" if roundi(n) == 1 else "%d minutes" % roundi(n)


## One thing the searcher did, for a list.
static func action(a: Dictionary) -> String:
	var at: Variant = a.get("at")
	match String(a.method):
		"walk":
			return "Walk to %s" % THE.get(a.place, "")
		"give_up":
			return "Give up"
		"knock", "prise":
			return "%s, %s side, row %d" % [String(a.method).capitalize(), "left" if at[0] == 0 else "right", at[1] + 1]
		"rod", "chop":
			return "%s, %s of the hatch" % [String(a.method).capitalize(), ["left", "middle", "right"][clampi(at[0] - BarrelPlace.HATCH[0], 0, 2)]]
		"stab", "dig":
			var name_ := String(a.method).capitalize()
			return "%s from above, column %d" % [name_, at[0]] if at[1] == 0 else "%s from the %s, row %d" % [name_, "left" if at[0] == 0 else "right", at[1]]
		"cart":
			return "Cart, on the %s" % at
	return String(a.method).capitalize()


## Only where, for behind the name of the method.
static func where(method: String, at: Variant) -> String:
	return action({"method": method, "at": at}).substr(method.length()).trim_prefix(",").strip_edges()


## The tiles this action would go over, as far as can be told from outside.
static func reach(outside: Dictionary, method: String, at: Variant) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match method:
		"knock":
			out.append(Vector2i(at[0], at[1]))
		"prise":
			for k in DuelBarrel.PRISE_DEPTH:
				out.append(Vector2i(k if at[0] == 0 else BarrelPlace.W - 1 - k, at[1]))
		"rod", "chop":
			for y in BarrelPlace.H:
				out.append(Vector2i(at[0], y))
		"stab", "dig":
			var from := Vector2i(at[0], at[1])
			var way := Vector2i.DOWN if at[1] == 0 else Vector2i.RIGHT if at[0] == 0 else Vector2i.LEFT
			var long := DuelHaystack.REACH if method == "stab" else DuelHaystack.DIG_DEPTH
			var skin := {}
			for t: Array in outside.get("hay", []) + outside.get("boards", []):
				skin[Vector2i(t[0], t[1])] = true
			for k in HaystackPlace.W:
				if skin.has(from):
					break
				from += way
			for k in long:
				var p := from + way * k
				if p.x >= 0 and p.x < HaystackPlace.W and p.y >= 0 and p.y < HaystackPlace.H - 1:
					out.append(p)
		"cart":
			var been: int = outside.get("carts", [0, 0])[0 if at == "left" else 1]
			for k in DuelHaystack.CART_COLUMNS:
				var x := been * DuelHaystack.CART_COLUMNS + k + 1
				for y in range(1, HaystackPlace.H - 1):
					out.append(Vector2i(x if at == "left" else HaystackPlace.W - 1 - x, y))
	return out


## Which aim of this method a tile of the notebook belongs to, or null when that is not clear.
static func aim_at(outside: Dictionary, method: String, tile: Vector2i, aims: Array) -> Variant:
	var best: Variant = null
	var near := 99
	for at: Variant in aims:
		if at == null:
			return null
		var way := reach(outside, method, at).find(tile)
		if way >= 0 and way < near: # the side that gets there first
			near = way
			best = at
	return best
