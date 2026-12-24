class_name SoldierActs
extends RefCounted
## The small things a soldier does in between, and what his face does with them. Each is a function of its own time, laid over
## whatever he is at. They only borrow his free hand, his head and his back: the lantern goes on doing its work.

const LONG := {"yawn": 2.5, "rub": 1.7, "watch": 2.6, "stretch": 2.3, "scratch": 1.8, "cap": 1.3, "hop": 1.1, "shoulder": 2.0, "sneeze": 2.0,
	"moustache": 2.1, "belt": 1.3, "sip": 3.1, "hiccup": 1.3, "glasses": 1.6, "note": 2.8, "startle": 1.9, "shrug": 1.6, "back": 2.2, "kick": 1.2, "blow": 2.2}
## Those that take his eyes off what he looks at. Never during a check.
const LOOKS_AWAY: Array[String] = ["shoulder", "back", "startle", "watch", "note", "kick", "stretch"]
const CUES := {"yawn": "soldier_yawn", "sneeze": "soldier_sneeze", "startle": "soldier_startle", "watch": "soldier_grumble", "shrug": "soldier_grumble",
	"hiccup": "soldier_hiccup"}

var head := Vector3.ZERO
var chest := Vector3.ZERO
var lift := 0.0 ## Of the pelvis.
var shrug := 0.0 ## The shoulders go up.
var hand := Vector3.ZERO ## Where the free hand goes,
var hand_in := "head" ## seen from the head, the chest or the figure,
var hand_w := 0.0 ## and how much.
var lids := 1.0
var brow := 0.0
var worry := 0.0
var gape := 0.0
var grin := 0.0
var eyes := Vector2.ZERO
var prop := "" ## What he holds in that hand.
var hat := Vector3.ZERO ## How the hat is tilted.
var hat_off := 0.0 ## 1: it is in his hand.
var twirl := 0.0
var kick := 0.0


func clear() -> void:
	head = Vector3.ZERO
	chest = Vector3.ZERO
	lift = 0.0
	shrug = 0.0
	hand_w = 0.0
	hand_in = "head"
	lids = 1.0
	brow = 0.0
	worry = 0.0
	gape = 0.0
	grin = 0.0
	eyes = Vector2.ZERO
	prop = ""
	hat = Vector3.ZERO
	hat_off = 0.0
	twirl = 0.0
	kick = 0.0


func _to(at: Vector3, space: String, w: float) -> void:
	hand = at
	hand_in = space
	hand_w = w


func play(what: String, t: float, side: float) -> void:
	var w := BodyRig.swell(t, LONG[what])
	match what:
		"yawn":
			var m := BodyRig.swell(t - 0.25, 1.75, 0.6, 0.4)
			head = Vector3(-0.38 * m, 0, 0.08 * m)
			chest.x = -0.12 * m
			shrug = 0.03 * m
			gape = 1.9 * m
			lids = 1.0 - 0.95 * m
			brow = 0.9 * m
			_to(Vector3(-0.015, 0.07 - 0.02 * m, 0.185), "head", BodyRig.swell(t - 0.35, 1.8, 0.4, 0.45))
		"rub":
			head = Vector3(0.16 * w, 0, sin(t * 13.0) * 0.05 * w)
			lids = 1.0 - w
			_to(Vector3(-0.03 + sin(t * 13.0) * 0.022, 0.15, 0.15), "head", w)
		"watch":
			head = Vector3(0.42 * w, -0.25 * w, 0)
			lids = 1.0 - 0.3 * w
			brow = 0.8 * w * smoothstep(1.1, 1.4, t)
			shrug = 0.035 * BodyRig.swell(t - 1.4, 0.9)
			prop = "watch"
			_to(Vector3(-0.06, 0.2, 0.27), "chest", w)
		"stretch":
			chest = Vector3(-0.3 * w, 0.12 * w, 0.12 * w)
			head = Vector3(-0.22 * w, 0, -0.1 * w)
			lift = 0.012 * w
			gape = 0.5 * w
			lids = 1.0 - 0.9 * w
			_to(Vector3(-0.3, 0.52 + 0.02 * sin(t * 9.0), -0.02), "chest", w)
		"scratch":
			head = Vector3(0.14 * w, 0.15 * w, -0.2 * w)
			lids = 1.0 - 0.5 * w
			_to(Vector3(-0.115, 0.1 + sin(t * 24.0) * 0.022, -0.07), "head", w)
		"cap":
			var up := BodyRig.swell(t - 0.25, 0.8, 0.15, 0.3)
			hat.x = -0.42 * up
			head.x = -0.08 * up
			brow = 0.5 * up
			_to(Vector3(-0.05, 0.19 + 0.045 * up, 0.17), "head", w)
		"hop":
			lift = 0.045 * absf(sin(t * TAU * 1.4)) * w
			shrug = 0.02 * w
			grin = 0.7 * w
			brow = 0.5 * w
		"shoulder", "back":
			head = Vector3(-0.04 * w, 1.15 * side * w, 0)
			chest.y = 0.42 * side * w
			lids = 1.0 + 0.25 * w
			eyes.x = side * w
			brow = 0.4 * w
		"sneeze":
			var build := smoothstep(0.0, 0.85, t) * (1.0 - smoothstep(0.9, 0.97, t))
			var out := BodyRig.swell(t - 0.9, 0.55, 0.06, 0.4)
			head = Vector3(-0.42 * build + 0.6 * out, 0, 0)
			chest.x = -0.14 * build + 0.38 * out
			lids = 1.0 - maxf(build, out)
			gape = 1.0 * build
			worry = build
			hat.x = 0.3 * out
			_to(Vector3(0.0, 0.1 + 0.01 * sin(t * 18.0), 0.165), "head", BodyRig.swell(t - 0.85, 1.1, 0.12, 0.3))
		"moustache":
			head = Vector3(-0.05 * w, 0.1 * w, 0.07 * w)
			brow = 0.6 * w
			lids = 1.0 - 0.25 * w
			twirl = w * (0.25 + 0.25 * sin(t * 8.0))
			_to(Vector3(-0.085 + 0.012 * cos(t * 8.0), 0.12 + 0.012 * sin(t * 8.0), 0.15), "head", w)
		"belt":
			var up := BodyRig.swell(t - 0.35, 0.8, 0.12, 0.35)
			lift = 0.022 * up
			chest.x = -0.14 * up
			shrug = 0.02 * up
			_to(Vector3(-0.13, -0.05 + 0.05 * up, 0.13), "chest", w)
		"sip":
			var up := BodyRig.swell(t - 0.35, 1.35, 0.35, 0.3)
			var wipe := BodyRig.swell(t - 1.75, 1.0, 0.2, 0.35)
			head = Vector3(-0.5 * up + 0.05 * wipe, 0.14 * wipe, 0)
			chest.x = -0.14 * up
			lids = 1.0 - 0.8 * up
			grin = BodyRig.swell(t - 1.9, 1.1)
			brow = 0.7 * wipe
			prop = "flask" if t < 1.85 else ""
			var from := Vector3(-0.13, 0.0, 0.16)
			_to(from.lerp(Vector3(-0.03, 0.32, 0.2), smoothstep(0.1, 0.5, t)), "chest", w)
			if up > 0.05 or wipe > 0.05:
				_to(Vector3(-0.02 + 0.07 * (0.5 - smoothstep(1.85, 2.3, t)) * wipe, 0.075, 0.18 + 0.03 * up), "head", w)
		"hiccup":
			var jolt := BodyRig.swell(t - 0.1, 0.24, 0.05, 0.17) + BodyRig.swell(t - 0.75, 0.24, 0.05, 0.17)
			lift = 0.022 * jolt
			head.x = -0.16 * jolt
			shrug = 0.035 * jolt
			lids = 1.0 + 0.6 * jolt
			brow = jolt
			hat.x = -0.1 * jolt
		"glasses":
			head.x = 0.1 * w
			_to(Vector3(-0.012, 0.155 + 0.01 * smoothstep(0.5, 0.8, t), 0.17), "head", w)
			brow = 0.4 * w
			lids = 1.0 - 0.2 * w
		"note":
			head = Vector3(0.4 * w + 0.07 * maxf(0.0, sin(t * 7.0)) * BodyRig.swell(t - 1.5, 1.0), -0.2 * w, 0)
			lids = 1.0 - 0.25 * w
			eyes.x = sin(t * 5.0) * 0.6 * w
			prop = "book"
			_to(Vector3(-0.07, 0.17, 0.27), "chest", w)
		"startle":
			var jolt := BodyRig.swell(t, 0.75, 0.05, 0.4)
			var after := BodyRig.swell(t - 0.95, 0.95)
			lift = 0.03 * jolt
			shrug = 0.05 * jolt - 0.012 * after
			head = Vector3(-0.28 * jolt + 0.12 * after, 0.85 * side * jolt, 0)
			chest = Vector3(-0.14 * jolt, 0.25 * side * jolt, 0)
			lids = 1.0 + 0.7 * jolt
			brow = jolt
			gape = 0.8 * jolt
			_to(Vector3(-0.12, 0.27, 0.16), "chest", maxf(jolt, after * 0.8))
		"shrug":
			var up := BodyRig.swell(t - 0.1, 1.2, 0.2, 0.5)
			shrug = 0.055 * up
			head = Vector3(0.05 * up, 0.12 * side * up, 0.17 * up)
			brow = up
			lids = 1.0 - 0.2 * up
			_to(Vector3(-0.29, 0.13, 0.15), "chest", w)
		"kick":
			kick = BodyRig.swell(t - 0.1, 0.95, 0.2, 0.3)
			head.x = 0.4 * w
			chest.x = 0.05 * w
			lids = 1.0 - 0.3 * w
			worry = -0.7 * w
		"blow":
			shrug = 0.035 * w
			head.x = 0.12 * w
			gape = 0.35 * w
			_to(Vector3(-0.02 + 0.008 * sin(t * 20.0), 0.075, 0.18), "head", w)


## He has found somebody. t: for how long. Everyone does it in his own way, and nobody touches anybody.
func found(who: String, t: float, clock: float) -> void:
	var jolt := BodyRig.swell(t, 0.7, 0.07, 0.4)
	var on := smoothstep(0.75, 1.15, t)
	lids = 1.0 + 0.6 * jolt + 0.15 * on
	brow = maxf(jolt, 0.5 * on)
	gape = 0.9 * jolt
	head.x = -0.2 * jolt
	chest.x = -0.12 * jolt
	shrug = 0.04 * jolt
	match who:
		Cast.TALL: # he takes his cap off. He had hoped for an empty place
			hat_off = smoothstep(1.2, 1.7, t)
			head.x += 0.24 * on
			worry = on
			lids -= 0.45 * on
			var grab := smoothstep(0.75, 1.15, t)
			if hat_off < 0.02:
				_to(Vector3(-0.09, 0.24, 0.08), "head", grab)
			else:
				_to(Vector3(-0.09, 0.24, 0.08).lerp(Vector3(-0.03, -0.17, 0.15), smoothstep(1.2, 1.7, t)), "head", 1.0)
		Cast.EAGER: # there, there, there
			_to(Vector3(-0.14, 0.95 + 0.02 * sin(clock * 8.0), 0.42 + 0.025 * sin(clock * 16.0)), "rig", on)
			lift = 0.028 * absf(sin(clock * 8.0)) * on
			gape += 0.7 * on * absf(sin(clock * 5.0))
			brow = 1.0
		Cast.SERGEANT: # a finger: come out of there
			var curl := absf(sin(clock * 3.4))
			_to(Vector3(-0.16, 0.88 + 0.06 * curl, 0.38 - 0.09 * curl), "rig", on)
			head.x += 0.08 * on
			worry = -0.6 * on
			lids -= 0.35 * on
			twirl = 0.15 * on
		Cast.THIRSTY: # oh. Oh no
			_to(Vector3(0.0, 0.065, 0.18), "head", on)
			head.z = 0.12 * on + 0.03 * sin(clock * 2.0) * on
			worry = on
		Cast.CAREFUL: # he had it written down
			head.x += 0.14 * on
			worry = -0.3 * on
			_to(Vector3(-0.012, 0.16, 0.17), "head", BodyRig.swell(t - 0.8, 1.1))
			if t > 2.0:
				prop = "book"
				_to(Vector3(-0.07, 0.17, 0.27), "chest", smoothstep(2.0, 2.4, t))
				head.x += (0.18 + 0.06 * sin(clock * 6.0)) * smoothstep(2.0, 2.4, t)
