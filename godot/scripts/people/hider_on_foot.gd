class_name HiderOnFoot
extends HiderFigure
## The hider with room to stand up in: walks, climbs, creeps through a tunnel, stretches. Only the morning after the last
## night shows them like this. Everything else, coat, scarf, straw and all, is the figure that sat in the dark.

const CYCLE := 0.74 ## How far two steps go, for someone this small.

var creep := 0.0 ## 1: bent double, in a tunnel.
var climbing := 0.0
var stretch := 0.0 ## Both arms up, after all those nights.
var tipsy := 0.0
var hiccup := 9.0 ## Seconds since the last one.
var gives := 0.0 ## A hand held out, low, with something in it.

var _offers := false
var _step := 0.0
var _gait := 0.0
var _heading := 0.0
var _seen_from := Vector3.INF


func put(at: Vector3, towards: Vector3) -> void:
	_heading = atan2(towards.x, towards.z)
	_seen_from = at
	place_at(at, true)
	_gait = 0.0


## Goes to a point that is moved along the way. towards: where they face, or nothing for the way they go.
func go(dt: float, to: Vector3, towards := Vector3.ZERO) -> void:
	var moved := to - _seen_from if _seen_from.is_finite() else Vector3.ZERO
	_seen_from = to
	var far := moved.length() / scale.x
	var flat := moved * Vector3(1, 0, 1)
	_gait = lerpf(_gait, smoothstep(0.1, 0.7, far / maxf(dt, 0.001)), 1.0 - exp(-dt * 9.0))
	_step = fposmod(_step + far / (CYCLE if climbing < 0.5 else 0.62), 1.0)
	if towards == Vector3.ZERO and flat.length() > 0.0005:
		towards = flat
	if towards != Vector3.ZERO:
		_heading = lerp_angle(_heading, atan2(towards.x, towards.z), 1.0 - exp(-dt * 7.0))
	hiccup += dt
	_next_in = 99.0 # nothing by chance: the morning says what they do
	_turn = _heading / 0.6
	if not watch_for.is_finite():
		watch_for = to + Vector3(sin(_heading), 0.55, cos(_heading)) * 6.0 * scale.x
	place_at(to, true)
	act(dt, 0.0, 0.0, _turn, "", 0.0, 0.1)
	watch_for = NOWHERE


## A foot on its way through one step: z ahead of the hip, y above the ground.
func _tread(at: float, reach: float, lift: float) -> Vector2:
	at = fposmod(at, 1.0)
	if at < 0.58:
		return Vector2(lerpf(0.5, -0.5, at / 0.58) * reach, 0.0)
	var k := (at - 0.58) / 0.42
	return Vector2(lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, k)) * reach, sin(k * PI) * lift)


func _sits() -> PackedVector3Array:
	var p := BodyRig.pose()
	var a := _step * TAU
	var l := _tread(_step, 0.4 * _gait, 0.1 * _gait)
	var r := _tread(_step + 0.5, 0.4 * _gait, 0.1 * _gait)
	var bob := cos(a * 2.0) * _gait
	var sway := sin(_real * 2.1) * tipsy
	p[BodyRig.PELVIS] = Vector3(0.012 * sin(a) * _gait + 0.035 * sway, 0.505 - 0.028 * _gait + 0.012 * bob, 0)
	p[BodyRig.PELVIS_TURN] = Vector3(0.03 * _gait, 0.1 * cos(a) * _gait, 0.03 * sin(a) * _gait)
	p[BodyRig.CHEST_TURN] = Vector3(0.06 * _gait, -0.17 * cos(a) * _gait, 0.1 * sway)
	p[BodyRig.HEAD_TURN] = Vector3(-0.05 * _gait, 0.06 * cos(a) * _gait, -0.12 * sway)
	p[BodyRig.HAND_L] = Vector3(-0.2 - 0.1 * tipsy, 0.43 + 0.05 * absf(sin(a)) * _gait + 0.13 * tipsy, 0.05 - 0.15 * cos(a) * _gait)
	p[BodyRig.HAND_R] = Vector3(0.2 + 0.1 * tipsy, 0.43 + 0.05 * absf(sin(a)) * _gait + 0.13 * tipsy, 0.05 + 0.15 * cos(a) * _gait)
	p[BodyRig.FOOT_L] = Vector3(-0.075, 0.055 + l.y, l.x)
	p[BodyRig.FOOT_R] = Vector3(0.075, 0.055 + r.y, r.x)
	p[BodyRig.TOES] = Vector3(l.y * 3.0, r.y * 3.0, 0.14)
	p[BodyRig.KNEES] = Vector3(0.1, 0.0, 1.0)
	p[BodyRig.ELBOWS] = Vector3(0.6, -0.3, -1.0)
	p = BodyRig.mix(p, _creeps(l, r, a), creep)
	p = BodyRig.mix(p, _climbs(a), climbing)
	if stretch > 0.0:
		p[BodyRig.HAND_L] = p[BodyRig.HAND_L].lerp(Vector3(-0.17, 1.14, -0.02), stretch)
		p[BodyRig.HAND_R] = p[BodyRig.HAND_R].lerp(Vector3(0.2, 1.1, -0.03), stretch)
		p[BodyRig.ELBOWS] = p[BodyRig.ELBOWS].lerp(Vector3(1.0, 0.2, 0.2), stretch)
		p[BodyRig.PELVIS].y += 0.012 * stretch
		p[BodyRig.CHEST_TURN] += Vector3(-0.16, 0, 0.05 * sin(_real * 2.4)) * stretch
		p[BodyRig.HEAD_TURN].x -= 0.24 * stretch
		_acts.lids = minf(_acts.lids, 1.0 - 0.95 * stretch)
		_acts.gape = maxf(_acts.gape, 0.8 * smoothstep(0.5, 1.0, stretch))
	if gives > 0.0:
		p[BodyRig.HAND_R] = p[BodyRig.HAND_R].lerp(Vector3(0.1, 0.42, 0.4), gives)
		p[BodyRig.CHEST_TURN].x += 0.5 * gives
		p[BodyRig.PELVIS] += Vector3(0, -0.12, -0.05) * gives
		_acts.grin = maxf(_acts.grin, gives)
	var hic := exp(-hiccup * 7.0) * smoothstep(0.0, 0.04, hiccup)
	if hic > 0.01:
		p[BodyRig.PELVIS].y += 0.05 * hic
		p[BodyRig.CHEST_TURN].x -= 0.3 * hic
		p[BodyRig.HEAD_TURN].x -= 0.45 * hic
		_acts.shrug += 0.05 * hic
		_acts.lids = 1.0 + 0.5 * hic
		_acts.brow = maxf(_acts.brow, hic)
	if hiccup > 0.25 and hiccup < 1.5: # who was that?
		var w := BodyRig.swell(hiccup - 0.25, 1.2)
		_acts.right = Vector3(0.02, 0.06, 0.18)
		_acts.right_in = "head"
		_acts.right_w = w
		_acts.brow = w
	if _doing == "" and stretch < 0.05:
		_acts.grin = maxf(_acts.grin, 0.45)
	return p


func _creeps(l: Vector2, r: Vector2, a: float) -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, 0.3 + 0.012 * sin(a * 2.0), -0.12)
	p[BodyRig.PELVIS_TURN] = Vector3(0.7, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.45, 0.1 * cos(a), 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.85, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.13, 0.05 + maxf(0.0, r.y), 0.36 + r.x * 0.6)
	p[BodyRig.HAND_R] = Vector3(0.13, 0.05 + maxf(0.0, l.y), 0.36 + l.x * 0.6)
	p[BodyRig.FOOT_L] = Vector3(-0.09, 0.055 + l.y * 0.5, -0.12 + l.x * 0.7)
	p[BodyRig.FOOT_R] = Vector3(0.09, 0.055 + r.y * 0.5, -0.12 + r.x * 0.7)
	p[BodyRig.KNEES] = Vector3(0.3, 0.0, 1.0)
	return p


## Hand over hand, one foot at a time.
func _climbs(a: float) -> PackedVector3Array:
	var p := BodyRig.pose()
	var c := cos(a)
	p[BodyRig.PELVIS] = Vector3(0.02 * c, 0.44, -0.06)
	p[BodyRig.CHEST_TURN] = Vector3(0.08, 0.1 * c, 0.05 * c)
	p[BodyRig.HEAD_TURN] = Vector3(-0.35, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.13, 0.9 + 0.15 * c, 0.2)
	p[BodyRig.HAND_R] = Vector3(0.13, 0.9 - 0.15 * c, 0.2)
	p[BodyRig.FOOT_L] = Vector3(-0.085, 0.13 - 0.12 * c, 0.13)
	p[BodyRig.FOOT_R] = Vector3(0.085, 0.13 + 0.12 * c, 0.13)
	p[BodyRig.KNEES] = Vector3(0.45, 0.0, 1.0)
	return p


## One of the small things their hands do. See HiderActs.
func does(what: String) -> void:
	_does(what)


## Holds what they kept in the inside pocket, in an open hand.
func offer(on: bool) -> void:
	_offers = on


func _show_things() -> void:
	super()
	if _offers:
		var n := _props[_keeps]
		n.visible = true
		n.position = _rig.hands[1].position + Vector3(0, -0.03, 0.05)

