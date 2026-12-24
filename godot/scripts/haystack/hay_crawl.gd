class_name HayCrawl
extends RefCounted
## Digging on through the hay in one go, for whoever holds Shift: pull a tile out, crawl into it, and stuff what lies behind
## shut again. It only strings jobs together that the player could do one by one, at the same price.

const TIP := "Hold Shift to pull, crawl in and stuff shut in one go"


static func can(place: Place, job: int) -> bool:
	return place is HaystackPlace and job == Place.Job.PULL


## The jobs for one tile, as [job, tile]. Empty when the pull itself is refused, or when it is not a place to crawl.
static func steps(place: Place, s: GameState, at: Vector3i) -> Array[Array]:
	var out: Array[Array] = []
	var before := s as HaystackState
	var now := place.apply(s, Place.Job.PULL, at) as HaystackState
	if now == null:
		return out
	out.append([Place.Job.PULL, at])
	if not now.seat.has(at) or now.outside:
		var moved := place.apply(now, Place.Job.MOVE, at) as HaystackState
		if moved == null or moved.outside:
			return out
		out.append([Place.Job.MOVE, at])
		now = moved
	for p in _behind(before, now):
		var shut := place.apply(now, Place.Job.STUFF, p) as HaystackState
		if shut:
			out.append([Place.Job.STUFF, p])
			break
	return out


## The open tiles they came through, the nearest first.
static func _behind(before: HaystackState, now: HaystackState) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for p in before.seat:
		if not before.outside and not now.seat.has(p) and now.tile(p) == HaystackState.Tile.OPEN:
			out.append(p)
	return out
