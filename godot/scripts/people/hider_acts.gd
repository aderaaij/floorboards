class_name HiderActs
extends RefCounted
## What the hider does while you think, after a job, when he comes near and when he has gone.

const LONG := {"hands": 2.2, "nose": 1.3, "scarf": 1.6, "drum": 2.6, "neck": 2.4, "nod": 4.4, "hair": 1.6, "up": 2.4, "shoe": 2.2,
	"dig": 0.85, "press": 0.8, "wipe": 1.6, "shake": 1.2, "feet": 1.7, "sneeze": 2.4, "straw": 2.2,
	"planks": 4.2, "heart": 3.4, "grip": 1.6}
## For when nothing asks for anything, by place: earth, wine or hay.
const WAYS := {"well": ["hands", "up", "drum", "scarf", "nose", "nod", "neck", "shoe"], "barrel": ["feet", "hands", "up", "scarf", "drum", "neck", "nose", "nod"],
	"haystack": ["straw", "up", "hair", "nose", "drum", "sneeze", "scarf", "nod"],
	"horse": ["planks", "up", "heart", "straw", "hands", "grip", "drum", "nod"]}
const AFTER := {"well": ["wipe", "shake"], "barrel": ["feet", "wipe", "shake"], "haystack": ["straw", "wipe", "sneeze"], "horse": ["wipe", "heart", "straw"]}

var head := Vector3.ZERO
var chest := Vector3.ZERO
var sink := 0.0 ## How far the whole of them sinks into itself.
var shrug := 0.0
var left := Vector3.ZERO
var right := Vector3.ZERO
var left_in := "chest"
var right_in := "chest"
var left_w := 0.0
var right_w := 0.0
var lids := 1.0
var brow := 0.0
var worry := 0.0
var gape := 0.0
var grin := 0.0
var eyes := Vector2.ZERO
var follow := 1.0 ## How much the head goes with what they look at.
var foot := 0.0 ## The left foot off the ground.
var foot_shake := 0.0
var kneel := 0.0 ## Up on the knees, to work.
var prop := ""


func clear() -> void:
	head = Vector3.ZERO
	chest = Vector3.ZERO
	sink = 0.0
	shrug = 0.0
	left_w = 0.0
	right_w = 0.0
	lids = 1.0
	brow = 0.0
	worry = 0.0
	gape = 0.0
	grin = 0.0
	eyes = Vector2.ZERO
	follow = 1.0
	foot = 0.0
	foot_shake = 0.0
	kneel = 0.0
	prop = ""


func _l(at: Vector3, space: String, w: float) -> void:
	left = at
	left_in = space
	left_w = w


func _r(at: Vector3, space: String, w: float) -> void:
	right = at
	right_in = space
	right_w = w


## towards: where the work is, from the chest, in the space of the figure.
func play(what: String, t: float, towards: Vector3) -> void:
	var w := BodyRig.swell(t, LONG[what])
	match what:
		"hands": # rubbed warm, and breathed on
			var rub := sin(t * 17.0) * 0.022
			var up := BodyRig.swell(t - 1.0, 0.9)
			_l(Vector3(-0.018, 0.15 + rub + 0.1 * up, 0.2), "chest", w)
			_r(Vector3(0.018, 0.15 - rub + 0.1 * up, 0.2), "chest", w)
			head.x = 0.2 * w
			gape = 0.35 * up
			shrug = 0.02 * w
			follow = 1.0 - 0.7 * w
		"nose":
			_l(Vector3(-0.012 + sin(t * 20.0) * 0.012, 0.105, 0.16), "head", w)
			lids = 1.0 - 0.6 * w
			head.z = 0.05 * w
		"scarf": # up over the chin
			var up := smoothstep(0.35, 0.7, t)
			_l(Vector3(-0.06, 0.01 + 0.055 * up, 0.13), "head", w)
			_r(Vector3(0.06, 0.01 + 0.055 * up, 0.13), "head", w)
			head.x = (0.1 - 0.16 * up) * w
			lids = 1.0 - 0.5 * BodyRig.swell(t - 0.7, 0.7)
			shrug = 0.022 * w * up
		"drum": # fingers on a knee
			head.z = 0.09 * w
			eyes = Vector2(0.7 * sin(t * 1.3), 0.6) * w
			brow = 0.3 * w
			foot = 0.02 * maxf(0.0, sin(t * 13.0)) * w
		"neck":
			head = Vector3(0.12 * sin(t * 2.7), 0, 0.3 * sin(t * 2.7)) * w
			lids = 1.0 - 0.85 * w
			follow = 1.0 - w
		"nod": # not now
			var off := smoothstep(0.3, 2.9, t) * (1.0 - smoothstep(3.0, 3.08, t))
			var jolt := BodyRig.swell(t - 3.0, 1.1, 0.06, 0.7)
			head = Vector3(0.62 * off + 0.05 * off * sin(t * 2.5) - 0.2 * jolt, 0, 0.16 * off)
			lids = lerpf(1.0, 0.0, smoothstep(0.2, 1.6, t) * (1.0 - smoothstep(3.0, 3.06, t))) + 0.5 * jolt
			brow = jolt
			sink = 0.02 * off
			follow = 1.0 - maxf(off, jolt)
			if t > 3.3:
				eyes.x = sin(t * 9.0) * jolt
		"hair":
			_r(Vector3(0.09 - 0.05 * sin(t * 4.0), 0.27, 0.08), "head", w)
			head = Vector3(0.1, 0, -0.1) * w
			lids = 1.0 - 0.4 * w
		"up": # was that something?
			head = Vector3(-0.3 * w, 0.25 * sin(t * 1.9) * w, 0.05 * w)
			eyes.y = w
			lids = 1.0 + 0.25 * w
			brow = 0.7 * w
			worry = 0.6 * w
			follow = 1.0 - w
		"shoe":
			_l(Vector3(-0.09, 0.09, 0.32), "rig", w)
			_r(Vector3(-0.05 + 0.02 * sin(t * 9.0), 0.1 + 0.02 * absf(cos(t * 9.0)), 0.33), "rig", w)
			head.x = 0.42 * w
			chest.x = 0.18 * w
			follow = 1.0 - w
		"dig":
			# both hands back, then in, and what comes loose is pulled away
			var k := fposmod(t, 0.42) / 0.42
			var go := lerpf(-1.0, 1.0, smoothstep(0.28, 0.42, k)) * (1.0 - smoothstep(0.62, 1.0, k)) - smoothstep(0.62, 1.0, k)
			kneel = BodyRig.swell(t, LONG.dig, 0.08, 0.22)
			var to := towards.normalized() * (0.27 + 0.17 * go)
			_l(Vector3(-0.05, 0.3 + 0.03 * go, 0.12) + to, "rig", kneel)
			_r(Vector3(0.06, 0.3 - 0.03 * go, 0.12) + to, "rig", kneel)
			chest = Vector3(0.28 + 0.24 * go - towards.normalized().y * 0.3, 0, -towards.normalized().x * 0.2) * kneel
			lids = 1.0 - 0.35 * kneel
			worry = -0.5 * kneel
		"press": # a wall is pushed home
			var go := BodyRig.swell(t - 0.2, 0.45, 0.08, 0.2)
			kneel = BodyRig.swell(t, LONG.press, 0.16, 0.22)
			var to := towards.normalized() * (0.2 + 0.15 * go)
			_l(Vector3(-0.09, 0.36, 0.12) + to, "rig", kneel)
			_r(Vector3(0.09, 0.36, 0.12) + to, "rig", kneel)
			chest = Vector3(0.12 + 0.2 * go, 0, 0) * kneel
			lids = 1.0 - 0.6 * go
			worry = -0.6 * kneel
		"wipe": # the forehead, with a sleeve
			var over := smoothstep(0.35, 1.0, t)
			_r(Vector3(-0.09 + 0.2 * over, 0.2, 0.17), "head", w)
			head = Vector3(-0.1, 0.12 - 0.24 * over, 0) * w
			lids = 1.0 - 0.9 * BodyRig.swell(t - 0.25, 0.9)
			sink = 0.012 * smoothstep(1.0, 1.3, t) * w
			gape = 0.35 * BodyRig.swell(t - 0.9, 0.6)
		"shake": # it is everywhere
			head = Vector3(0.12, 0.5 * sin(t * 24.0), 0.12 * sin(t * 24.0 + 1.0)) * w
			chest.z = 0.05 * sin(t * 24.0) * w
			lids = 1.0 - 0.95 * w
			shrug = 0.02 * w
			follow = 1.0 - w
		"feet": # wet
			foot = 0.09 * w
			foot_shake = sin(t * 26.0) * BodyRig.swell(t - 0.3, 1.0)
			head = Vector3(0.3, -0.1, 0.06) * w
			worry = 0.5 * w
			lids = 1.0 - 0.25 * w
			follow = 1.0 - 0.8 * w
		"sneeze": # held in with both hands, and then a look up: did anybody hear that?
			var build := smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(0.92, 0.97, t))
			var out := BodyRig.swell(t - 0.92, 0.45, 0.05, 0.3)
			var after := BodyRig.swell(t - 1.35, 1.0)
			head = Vector3(-0.32 * build + 0.4 * out - 0.2 * after, 0.2 * sin(t * 3.0) * after, 0)
			sink = 0.03 * out
			lids = 1.0 - maxf(build * 0.9, out) + 0.45 * after
			brow = after
			worry = maxf(build, after)
			gape = 0.5 * build * (1.0 - smoothstep(0.6, 0.8, t))
			var m := smoothstep(0.55, 0.85, t) * (1.0 - smoothstep(1.7, 2.1, t))
			_l(Vector3(-0.022, 0.09, 0.165), "head", m)
			_r(Vector3(0.022, 0.08, 0.17), "head", m)
			follow = 1.0 - maxf(build, maxf(out, after))
		"straw": # one out of the hair, looked at, and away with it
			var out := smoothstep(0.65, 1.0, t)
			_r(Vector3(0.09, 0.27, 0.05).lerp(Vector3(0.05, 0.02, 0.27), out), "head", w)
			prop = "straw" if t > 0.6 and t < 1.75 else ""
			head = Vector3(0.12 * out, 0.1, -0.08) * w
			eyes = Vector2(0.4, -0.5) * w * out
			follow = 1.0 - 0.8 * w
		"planks": # counted, one by one, and then there is one too many
			var nth := minf(floorf(t / 0.42), 7.0)
			var tap := 1.0 - minf(1.0, fposmod(t, 0.42) / 0.16)
			var lost := smoothstep(3.0, 3.3, t) * w
			_r(Vector3(0.1 + 0.012 * nth, 0.12 + 0.035 * nth, 0.27 - 0.02 * tap), "chest", w * (1.0 - lost))
			head = Vector3(0.1 - 0.06 * nth, -0.12 - 0.02 * nth, 0.2 * lost) * w
			eyes = Vector2(0.5, -0.3 + 0.16 * nth) * w * (1.0 - lost)
			gape = 0.12 * tap * w
			brow = lost
			worry = 0.4 * lost
			follow = 1.0 - w
		"heart": # a hand flat on the wood, where a horse would have one
			var beat := maxf(BodyRig.swell(fposmod(t, 1.1), 0.2, 0.05, 0.12), 0.7 * BodyRig.swell(fposmod(t, 1.1) - 0.26, 0.2, 0.05, 0.12))
			_l(Vector3(-0.16, 0.25, 0.2 + 0.014 * beat), "chest", w)
			head = Vector3(0.05, 0.22, 0.2) * w
			lids = 1.0 - 0.8 * w
			grin = 0.35 * w
			follow = 1.0 - w
		"grip": # would that hold, in a bend?
			hold(w * 0.9, 0.0, t)


## Both arms out against the wood, and leaning the other way. k: how hard. side: -1 to 1, where the road is throwing them.
func hold(k: float, side: float, clock: float) -> void:
	var shiver := 0.006 * sin(clock * 27.0)
	_l(Vector3(-0.24, 0.2 + shiver, 0.13), "chest", maxf(left_w, k))
	_r(Vector3(0.24, 0.2 - shiver, 0.13), "chest", maxf(right_w, k))
	head.z -= 0.22 * side * k
	chest.z -= 0.12 * side * k
	shrug = maxf(shrug, 0.02 * k)
	lids = lerpf(lids, 0.55, k * absf(side))
	worry = maxf(worry, 0.7 * k)


## He is close by: smaller, both hands over the mouth, and no breath at all.
func hush(k: float, clock: float) -> void:
	_l(Vector3(-0.024, 0.068, 0.165), "head", maxf(left_w, k))
	_r(Vector3(0.026, 0.056, 0.172), "head", maxf(right_w, k))
	shrug = 0.03 * k
	sink = 0.02 * k
	head.z = 0.012 * sin(clock * 31.0) * k
	lids += 0.35 * k
	worry = k
	brow = 0.6 * k


## They have been found. Nobody is hurt: the light comes, and there is nothing more to hide.
func found(state: String, t: float, clock: float) -> void:
	match state:
		"cough":
			var go := maxf(0.0, sin(clock * 9.0)) * (0.65 + 0.35 * sin(clock * 2.3))
			head.x = 0.12 + 0.3 * go
			chest.x = 0.1 + 0.2 * go
			sink = 0.02 * go
			lids = 0.12
			worry = 1.0
			gape = 0.5 + 0.8 * go
			_l(Vector3(-0.02, 0.05, 0.185), "head", 0.9)
			_r(Vector3(0.05, 0.13, 0.16), "chest", 0.9)
			follow = 0.2
		"gasp":
			var go := 0.5 + 0.5 * sin(clock * 5.2)
			head.x = -0.34 - 0.08 * go
			chest.x = -0.1 * go
			shrug = 0.03 * go
			gape = 0.9 + 0.8 * go
			lids = 1.4
			worry = 1.0
			brow = 1.0
			_l(Vector3(-0.05, 0.27, 0.15), "chest", 1.0)
			_r(Vector3(0.05, 0.22, 0.16), "chest", 1.0)
			follow = 0.3
		_:
			var jolt := BodyRig.swell(t, 0.9, 0.06, 0.5)
			var shade := BodyRig.swell(t - 0.1, 1.7, 0.14, 0.6) # against the light
			var give := smoothstep(1.5, 2.6, t) # and then the hands come down, open
			head = Vector3(-0.12 * jolt + 0.02 * give, 0.12 * shade, 0.05 * shade)
			chest.x = -0.12 * jolt
			shrug = 0.03 * jolt - 0.012 * give
			lids = 1.0 + 0.5 * jolt - 0.45 * shade * (1.0 - jolt) + 0.1 * give
			brow = maxf(jolt, 0.5)
			worry = 1.0
			gape = 0.7 * jolt
			_l(Vector3(-0.19, 0.17 + 0.05 * give, 0.2), "chest", maxf(jolt, give))
			if shade > give:
				_r(Vector3(0.075, 0.185, 0.2), "head", maxf(shade, 0.0))
			else:
				_r(Vector3(0.19, 0.17 + 0.05 * give, 0.2), "chest", give)


## He has gone. A breath let out, a laugh without a sound, and something from the inside pocket.
func relief(t: float, clock: float, keeps: String) -> void:
	var stay := smoothstep(0.0, 0.5, t)
	var out := BodyRig.swell(t - 0.1, 2.0, 0.4, 0.9)
	var laugh := BodyRig.swell(t - 1.9, 2.3, 0.4, 0.7)
	var take := smoothstep(4.4, 5.2, t)
	var hold := smoothstep(5.2, 5.9, t)
	head = Vector3(-0.22 * out + 0.12 * laugh, 0, 0.05 * laugh)
	chest.x = -0.12 * out + 0.12 * laugh
	shrug = 0.025 * smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.4, 0.9, t)) - 0.022 * stay
	sink = 0.018 * stay + 0.009 * sin(clock * 21.0) * laugh
	lids = 1.0 - 0.9 * maxf(out, laugh * 0.95) - 0.12 * stay
	gape = 0.75 * out * (1.0 - smoothstep(1.2, 1.7, t))
	grin = maxf(laugh, 0.8 * smoothstep(1.8, 2.4, t))
	brow = 0.5 * laugh
	worry = 0.7 * out
	follow = 1.0 - stay
	if laugh > 0.01: # one hand stays in front of it, out of habit
		_l(Vector3(-0.02, 0.055, 0.18), "head", laugh * 0.9)
	if take > 0.0:
		prop = keeps if t > 5.1 else ""
		var inside := Vector3(0.0, 0.17, 0.12)
		var out_ := Vector3(-0.05, 0.13, 0.25)
		left_w = 0.0
		head.x = 0.3 * hold
		lids = 1.0 - 0.3 * hold
		_r(inside.lerp(out_ * Vector3(-1, 1, 1), hold), "chest", take)
		_l(Vector3(-0.055, 0.12, 0.25), "chest", hold)
		match keeps:
			"letter":
				eyes = Vector2(sin(clock * 1.6) * 0.8, -0.5) * hold
			"harmonica": # up to the lips, and no: not yet
				var up := BodyRig.swell(t - 6.8, 2.6, 0.7, 0.9)
				if up > 0.0:
					_r(right.lerp(Vector3(0.05, 0.31, 0.2), up), "chest", 1.0)
					_l(left.lerp(Vector3(-0.05, 0.31, 0.2), up), "chest", 1.0)
				head.x = (0.3 - 0.2 * up) * hold
				lids -= 0.5 * up
				if t > 9.0 and t < 10.4:
					head.y = 0.2 * sin((t - 9.0) * 9.0) * BodyRig.swell(t - 9.0, 1.4)
			"toy": # it trots a little way through the air, on a knee that is not there
				_r(right + Vector3(0.05 * sin(clock * 1.7), 0.012 * absf(sin(clock * 6.8)), 0) * hold, "chest", 1.0)
				eyes = Vector2(sin(clock * 1.7) * 0.5, -0.4) * hold
			"apple":
				eyes.y = -0.4 * hold
