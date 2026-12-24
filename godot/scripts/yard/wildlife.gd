class_name Wildlife
extends Node3D
## Who else is out tonight. They know that somebody is coming before the player does: the fireflies go out one by one, the
## rabbit dives into its hole, and the owl leaves the roof.

const HOLE := Vector3(29.6, 0.0, -6.25)

signal startled(who: String)

var _owl: Node3D
var _owl_head: Node3D
var _wings: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _perch := Vector3.ZERO
var _away := 0.0 ## 0: the owl sits, 1: it is gone.
var _look := 0.0
var _look_to := 0.0
var _look_in := 1.0
var _blink := 3.0
var _rabbit: Node3D
var _rabbit_head: Node3D
var _ears: Array[Node3D] = []
var _hidden := 0.0 ## 1: the rabbit is in its hole.
var _hop_in := 2.0
var _hop := 1.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _alert := 0.0
var _flies: MultiMeshInstance3D
var _flies_mat: ShaderMaterial
var _awake := 0.0
var _way := 0.0
var _here := false ## The patrol is in the yard.
var _abundance := 1.0
var _time := 0.0


func build(scenery: Scenery) -> void:
	_make_owl(scenery)
	_make_rabbit(scenery)
	_make_flies(scenery)


func set_weather(w: Weather) -> void:
	_abundance = w.fireflies
	# in the rain it sits on the beam under the roof
	_perch = Vector3(20.5, 1.49, -2.85) if w.rain > 0.0 else Vector3(21.12, 2.55, -2.85)


## way: 0 far off, 1 here. here: a search is going on.
func set_patrol(way: float, here: bool) -> void:
	_way = way
	_here = here


## A spade in the ground close by.
func noise() -> void:
	_alert = 1.6


func _make_owl(scenery: Scenery) -> void:
	_owl = Node3D.new()
	add_child(_owl)
	var grey := Color("8d8a86")
	var kit := MeshKit.new()
	kit.lathe(Transform3D.IDENTITY, [Vector2(0.05, 0.0), Vector2(0.14, 0.1), Vector2(0.16, 0.24), Vector2(0.11, 0.36)], 8, grey, 0.9, 0.25)
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.19, 0.05)), Vector3(0.115, 0.15, 0.105), 5, 8, Color("aaa498"), 0.1, 5)
	for at: Vector2 in [Vector2(-0.045, 0.25), Vector2(0.045, 0.25), Vector2(0.0, 0.2), Vector2(-0.05, 0.15), Vector2(0.05, 0.15)]: # flecks
		kit.box(Transform3D(Basis(Vector3.BACK, at.x * 4.0), Vector3(at.x, at.y, 0.148 - absf(at.x) * 0.25)), Vector3(0.014, 0.034, 0.014), grey * 0.62)
	kit.box(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.0, -0.13)), Vector3(0.13, 0.2, 0.03), grey * 0.7)
	scenery._add(kit.mesh(), Color.WHITE, 0, _owl)
	_owl_head = Node3D.new()
	_owl_head.position.y = 0.4
	_owl.add_child(_owl_head)
	var head := MeshKit.new()
	head.ball(Transform3D.IDENTITY, Vector3(0.15, 0.125, 0.13), 5, 8, grey, 0.08, 4)
	head.ball(Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.005, 0.075)), Vector3(0.075, 0.085, 0.06), 4, 8, Color("cfc9bc"))
	head.ball(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.005, 0.075)), Vector3(0.075, 0.085, 0.06), 4, 8, Color("cfc9bc"))
	head.box(Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, -0.02, 0.15)), Vector3(0.025, 0.055, 0.03), Color("4c4a48"))
	for side: float in [-1.0, 1.0]:
		head.bar(Vector3(side * 0.08, 0.09, 0.02), Vector3(side * 0.12, 0.18, 0.0), 0.03, 0.004, 4, grey * 0.8)
	scenery._add(head.mesh(), Color.WHITE, 0, _owl_head)
	for side: float in [-1.0, 1.0]:
		var eye := MeshKit.new()
		eye.ball(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.03, 0.034, 0.02), 4, 7, Color("14181d"))
		eye.ball(Transform3D(Basis.IDENTITY, Vector3(0.01, 0.013, 0.017)), Vector3.ONE * 0.008, 3, 5, Color("f2f6f8"))
		var e := scenery._add(eye.mesh(), Color.WHITE, 0, _owl_head)
		e.position = Vector3(side * 0.055, 0.015, 0.128)
		_eyes.append(e)
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.13, 0.3, -0.01)
		_owl.add_child(wing)
		var w := MeshKit.new()
		for i in 4:
			w.box(Transform3D(Basis(Vector3.BACK, side * 0.05 * i), Vector3(side * (0.09 + i * 0.13), -0.01 * i, -0.02 * i)), Vector3(0.15, 0.025, 0.26 - i * 0.035), grey * (0.92 - i * 0.09), 0.015, i)
		scenery._add(w.mesh(), Color.WHITE, 0, wing)
		_wings.append(wing)


func _make_rabbit(scenery: Scenery) -> void:
	var earth := MeshKit.new()
	earth.ball(Transform3D(Basis.IDENTITY, HOLE + Vector3(0.05, -0.02, -0.16)), Vector3(0.70, 0.46, 0.40), 5, 9, Color("5d5350"), 0.3, 6)
	earth.ball(Transform3D(Basis.IDENTITY, HOLE + Vector3(0.0, 0.14, 0.20)), Vector3(0.25, 0.20, 0.06), 4, 9, Color("0d0c0f"))
	scenery._add(earth.mesh(), Color.WHITE, 0, self)
	_rabbit = Node3D.new()
	add_child(_rabbit)
	var fur := Color("8b7f76")
	var kit := MeshKit.new()
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.14, -0.05)), Vector3(0.115, 0.14, 0.17), 5, 8, fur, 0.1, 2)
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, -0.23)), Vector3.ONE * 0.05, 4, 6, Color("d5d0c8"))
	for side: float in [-1.0, 1.0]:
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(side * 0.08, 0.05, -0.04)), Vector3(0.045, 0.05, 0.11), 4, 6, fur * 0.9)
		kit.bar(Vector3(side * 0.045, 0.12, 0.09), Vector3(side * 0.05, 0.0, 0.12), 0.024, 0.02, 4, fur * 0.92)
	scenery._add(kit.mesh(), Color.WHITE, 0, _rabbit)
	_rabbit_head = Node3D.new()
	_rabbit_head.position = Vector3(0, 0.25, 0.12)
	_rabbit.add_child(_rabbit_head)
	var head := MeshKit.new()
	head.ball(Transform3D.IDENTITY, Vector3(0.075, 0.075, 0.1), 5, 7, fur, 0.06, 3)
	for side: float in [-1.0, 1.0]:
		head.ball(Transform3D(Basis.IDENTITY, Vector3(side * 0.062, 0.02, 0.03)), Vector3.ONE * 0.017, 3, 5, Color("15161a"))
	scenery._add(head.mesh(), Color.WHITE, 0, _rabbit_head)
	for side: float in [-1.0, 1.0]:
		var ear := MeshKit.new()
		ear.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), Vector3(0.028, 0.13, 0.016), 5, 6, fur * 1.05)
		var hinge := Node3D.new()
		hinge.position = Vector3(side * 0.035, 0.05, -0.03)
		_rabbit_head.add_child(hinge)
		scenery._add(ear.mesh(), Color.WHITE, 0, hinge)
		_ears.append(hinge)
	_hop_from = HOLE + Vector3(-1.0, 0, 0.15)
	_hop_to = _hop_from


func _make_flies(scenery: Scenery) -> void:
	var places := PackedVector3Array()
	for i in 54:
		var x := -4.0 + MeshKit.rnd(i, 81) * 48.0
		var z := -5.5 - pow(MeshKit.rnd(i, 82), 1.5) * 17.0
		places.append(Vector3(x, scenery.ground(x, z) + 0.5 + MeshKit.rnd(i, 83) * 1.1, z))
	_flies = flies(places)
	_flies_mat = _flies.material_override
	add_child(_flies)


## A firefly at each place, round which it flies. Its material has "awake".
static func flies(places: PackedVector3Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	mm.mesh = quad
	mm.instance_count = places.size()
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i]))
		mm.set_instance_custom_data(i, Color(MeshKit.rnd(i, 84), MeshKit.rnd(i, 85), MeshKit.rnd(i, 86), MeshKit.rnd(i, 87) * 0.9))
	var all := MultiMeshInstance3D.new()
	all.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/firefly.gdshader")
	all.material_override = mat
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.custom_aabb = AABB(Vector3(-40, -5, -50), Vector3(110, 12, 55))
	return all


func _process(dt: float) -> void:
	_time += dt
	var near := 1.0 if _here else smoothstep(0.45, 0.92, _way)
	_awake = move_toward(_awake, (1.0 - near) * _abundance, dt * (0.9 if near > 0.0 else 0.25))
	_flies.visible = _awake > 0.01
	_flies_mat.set_shader_parameter("awake", _awake)
	_alert = maxf(0.0, _alert - dt)
	_move_owl(dt)
	_move_rabbit(dt)


func _move_owl(dt: float) -> void:
	var gone := _here or _way > 0.93
	if gone and _away == 0.0:
		startled.emit("owl")
	_away = move_toward(_away, 1.0 if gone else 0.0, dt * (0.34 if gone else 0.28))
	_owl.visible = _away < 0.995
	if not _owl.visible:
		return
	# first a drop off the ridge, then low over the grass and up behind the trees
	var t := smoothstep(0.0, 1.0, _away) if _away < 0.5 else _away
	var path := Vector3(-15.0 * pow(t, 1.4), -1.1 * sin(PI * minf(t * 3.0, 1.0)) + 9.0 * t * t, -26.0 * pow(t, 1.8))
	_owl.position = _perch + path
	var flying := smoothstep(0.0, 0.06, _away)
	_owl.scale = Vector3.ONE * 1.4
	_owl.rotation = Vector3(0.9 * flying, lerpf(0.25, -2.6 if gone else 0.55, flying), 0)
	var beat := sin(_time * 13.0) * 0.75 + 0.1
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation = Vector3(0, 0, side * lerpf(-1.42, beat, flying))
		_wings[i].scale = Vector3(lerpf(0.55, 1.25, flying), 1, 1)
	_look_in -= dt
	if _look_in <= 0.0: # an owl's head does not drift, it snaps
		_look_in = 1.2 + 3.2 * MeshKit.rnd(int(_time * 10.0), 91)
		_look_to = (MeshKit.rnd(int(_time * 10.0), 92) - 0.5) * 3.6
	var want := _look_to
	if _alert > 0.0:
		want = 0.1
	elif _way > 0.7:
		want = -2.2 # it has heard them long ago
	_look = lerpf(_look, want, 1.0 - exp(-dt * 14.0))
	_owl_head.rotation = Vector3(0.35 if _alert > 0.0 else 0.0, _look - _owl.rotation.y * 0.5, 0.16 * sin(_look * 2.0))
	_blink -= dt
	if _blink < 0.0:
		_blink = 2.0 + 4.0 * MeshKit.rnd(int(_time * 7.0), 93)
	for e in _eyes:
		e.scale.y = 0.12 if _blink < 0.13 else 1.0


func _move_rabbit(dt: float) -> void:
	var hide := _here or _way > 0.82
	_hidden = move_toward(_hidden, 1.0 if hide else 0.0, dt * (1.4 if hide else 0.35))
	_rabbit.visible = _hidden < 0.98
	if not _rabbit.visible:
		_hop_from = HOLE + Vector3(-0.35, 0, 0.32)
		_hop_to = _hop_from
		return
	if _hidden > 0.0 and hide: # three quick hops, and in
		var to := HOLE + Vector3(0, 0, 0.12)
		var at := _hop_to.lerp(to, smoothstep(0.0, 0.8, _hidden))
		_rabbit.position = at + Vector3(0, 0.16 * absf(sin(_hidden * PI * 3.0)), 0)
		_face(to - _hop_to, dt * 3.0)
		_rabbit.scale = Vector3.ONE * 1.7 * smoothstep(1.0, 0.8, _hidden)
		return
	_rabbit.scale = Vector3.ONE * 1.7 * smoothstep(0.98, 0.7, _hidden)
	_hop = minf(1.0, _hop + dt * 2.6)
	_hop_in -= dt
	if _hop_in < 0.0 and _alert <= 0.0 and _way < 0.6:
		var n := int(_time * 9.0)
		_hop_in = 1.4 + 4.0 * MeshKit.rnd(n, 95)
		_hop = 0.0
		_hop_from = _hop_to
		_hop_to = HOLE + Vector3(-2.6 + 2.2 * MeshKit.rnd(n, 96), 0, 0.35 * MeshKit.rnd(n, 97))
		if _hop_from.distance_to(_hop_to) > 0.9:
			_hop_to = _hop_from + (_hop_to - _hop_from).normalized() * 0.9
	_rabbit.position = _hop_from.lerp(_hop_to, smoothstep(0.0, 1.0, _hop)) + Vector3(0, 0.2 * sin(PI * _hop), 0)
	if _hop < 1.0:
		_face(_hop_to - _hop_from, dt)
	var listening := _alert > 0.0 or _way >= 0.6
	var nibble := 0.0 if listening else maxf(0.0, sin(_time * 0.7)) * 0.7
	_rabbit_head.rotation.x = lerpf(_rabbit_head.rotation.x, -0.25 if listening else nibble + sin(_time * 14.0) * 0.05 * nibble, 1.0 - exp(-dt * 9.0))
	_rabbit_head.position.y = lerpf(_rabbit_head.position.y, 0.33 if listening else 0.26 - 0.1 * nibble, 1.0 - exp(-dt * 9.0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var twitch := 0.25 * maxf(0.0, sin(_time * 2.1 + i * 2.0) - 0.8) * 5.0
		_ears[i].rotation = Vector3(-0.1 if listening else -0.75 + twitch, 0, side * (-0.12 if listening else -0.3))


func _face(to: Vector3, dt: float) -> void:
	if Vector2(to.x, to.z).length() > 0.02:
		_rabbit.rotation.y = lerp_angle(_rabbit.rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 10.0))
