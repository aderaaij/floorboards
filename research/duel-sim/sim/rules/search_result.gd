class_name SearchResult
extends RefCounted
## What the soldier's visit came to, and the frames to play it back.

var found: bool = false
var closest: String = "" ## When not found: the nearest thing to a giveaway.
var kind: String = "" ## "seen", "pipe", "smoke", "air", "rod", "wall", "tap", "level", or "" when not found.
var failed_check: int = -1 ## Which check of the night found the player, where the place has a list of them. -1 when none.
var at: Vector3i = Vector3i.ZERO ## The tile to point at.
var path: Array[Vector3i] = [] ## How it reached the player. Empty when there is no route to show.
var title: String = ""
var hint: String = ""
var frames: Array[Dictionary] = [] ## 10 per second. The keys are listed in DESIGN-3D.md and DESIGN-BARREL.md.
