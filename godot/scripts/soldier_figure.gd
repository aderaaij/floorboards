class_name SoldierFigure
extends Node3D
## The soldier: somebody in a long coat, with the only warm light in the world. Who it is depends on the night (see Cast).
## The views say where he stands and what he is at; how he gets there on two feet, and what he does with himself meanwhile,
## is up to him.

signal spoke(key: String) ## A sound he makes. See GameAudio.cue().

const COAT := Color("454e60")
const COAT_DARK := Color("333b4a")
const LEATHER := Color("4a3a30")
const SKIN := Color("c9a68c")
const ANKLE := 0.07
const HIP := 0.512
const HANDLE := 0.24 ## From the middle of the lantern to where it is held.
const NOWHERE := Vector3(INF, INF, INF)

var lantern: Node3D
var light: OmniLight3D
var materials: Array[ShaderMaterial] = []

var who := Cast.TALL
var easy := false ## He is waiting, not looking: he may take his eyes off it.
var going := false ## He found nothing and is on his way out.
var watch_for := NOWHERE ## Something in the world that he looks at.

var over_reach := Vector3(0.05, 0.72, 0.98) ## Where he holds the lantern when he leans over a hole. Past his arm it hangs on a cord.
var power := 5.0
var set_down := Vector3(0.62, 0.13, 0.12) ## Where the lantern stands while both hands are on the rod.
var push := 0.0 ## How far down his hands are on the rod, 0 to 1.
var mug := false ## He carries a cup and no lantern: he is here for the wine.
var seated := 0.0 ## 1: he sits, with his boots out before him.
var fork_at := 0.8 ## How high a hayfork lies in his hands, against his own size.
var on_rung := false ## He stabs from a ladder.

var _rig: BodyRig
var _skirt: Skirt
var _face: Face
var _hat: Node3D
var _hat_at := Vector3.ZERO
var _moustache: Node3D
var _props: Dictionary[String, Node3D] = {}
var _pebble: MeshInstance3D
var _pebble_speed := Vector3.ZERO
var _halo: Sprite3D
var _pot: Node3D
var _ember: OmniLight3D
var _cord: MeshInstance3D
var _material_: ShaderMaterial
var _head_mat: ShaderMaterial

var _spot := Vector3.ZERO
var _turn := PI / 2
var _time := 0.0
var _flicker := 0.0
var _stride := 0.0 ## Where he is in his step, 0 to 1.
var _climb := 0.0
var _pace := 0.0 ## His own sizes a second.
var _gait := 0.0
var _w := {"look": 0.0, "climb": 0.0, "over": 0.0, "kneel": 0.0, "low": 0.0, "poke": 0.0, "pour": 0.0, "stab": 0.0, "found": 0.0, "wait": 0.0}
var _hold_l := NOWHERE
var _hold_r := NOWHERE
var _held := Vector2.ZERO ## How firmly each hand has hold of it.
var _last_l := Vector3.ZERO
var _last_r := Vector3.ZERO
var _swing := Vector3.ZERO ## The lantern, as a pendulum: turned about x and z.
var _swing_speed := Vector3.ZERO
var _handle_was := Vector3.ZERO
var _handle_speed := Vector3.ZERO
var _head_yaw := 0.0

var _loose := Loose.new()
var _turns: Dictionary[String, Loose.Turn] = {"look": Loose.Turn.new(), "over": Loose.Turn.new(), "kneel": Loose.Turn.new(), "low": Loose.Turn.new(), "found": Loose.Turn.new()}
var _acts := SoldierActs.new()
var _doing := ""
var _for := 0.0
var _long := 0.0
var _side := 1.0
var _next_in := 1.5
var _way := 0
var _found_for := 0.0
var _goodbye: Array[String] = []


func _ready() -> void:
	_material_ = ShaderMaterial.new()
	_material_.shader = preload("res://shaders/matte.gdshader")
	_material_.set_shader_parameter("mask_mode", 0)
	_material_.set_shader_parameter("rim", Color(0.45, 0.62, 0.78, 0.34))
	materials.append(_material_)
	_head_mat = _material_.duplicate()
	materials.append(_head_mat)
	_make_lantern()
	_make_pot()
	var kit := MeshKit.new()
	kit.bar(Vector3.ZERO, Vector3(0, 1, 0), 0.008, 0.008, 5, Color("8d8168"))
	_cord = _mesh(self, kit)
	_cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cord.top_level = true
	_cord.visible = false
	var stone := MeshKit.new()
	stone.ball(Transform3D.IDENTITY, Vector3(0.032, 0.024, 0.028), 4, 6, Color("9aa3ab"), 0.3, 2)
	_pebble = _mesh(self, stone)
	_pebble.top_level = true
	_pebble.visible = false
	_dress()


## Says who it is tonight.
func dress(person: String) -> void:
	if person == who and _rig:
		return
	who = person
	if is_node_ready():
		_dress()


func _dress() -> void:
	if _rig:
		_rig.queue_free()
		remove_child(_rig)
	_rig = BodyRig.new()
	add_child(_rig)
	_rig.build()
	var me: Dictionary = Cast.PEOPLE[who]
	_rig.scale = Vector3.ONE * me.tall
	var parts := SoldierLooks.dress(_rig, who, _part)
	_face = parts.face
	_hat = parts.hat
	_hat_at = _hat.position
	_moustache = parts.get("moustache")
	_skirt = Skirt.new()
	_skirt.colour = (me.coat as Color) * 0.95
	_skirt.long = me.hem
	_skirt.top = 0.15 * me.girth
	_skirt.wide = 0.2 + 0.05 * me.girth
	_skirt.material_override = _material_
	_rig.add_child(_skirt)
	_props.clear()
	_props.flask = _part(_rig, func(k: MeshKit) -> void:
		k.bar(Vector3(0, -0.055, 0), Vector3(0, 0.03, 0), 0.036, 0.036, 8, Color("5d7364"))
		k.bar(Vector3(0, 0.03, 0), Vector3(0, 0.075, 0), 0.03, 0.012, 7, Color("5d7364"))
		k.bar(Vector3(0, 0.07, 0), Vector3(0, 0.09, 0), 0.013, 0.013, 6, SoldierLooks.STEEL))
	_props.watch = _part(_rig, func(k: MeshKit) -> void:
		k.bar(Vector3(0, 0.0, 0), Vector3(0, 0.0, 0.014), 0.034, 0.034, 9, Color("a9adb0"))
		k.bar(Vector3(0, 0.0, 0.014), Vector3(0, 0.0, 0.017), 0.027, 0.027, 9, Color("e7ebe8")))
	_props.book = _part(_rig, func(k: MeshKit) -> void:
		for side: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.UP, side * -0.25), Vector3(side * 0.044, 0.02, 0)), Vector3(0.088, 0.115, 0.012), Color("4e3f3a"))
			k.box(Transform3D(Basis(Vector3.UP, side * -0.25), Vector3(side * 0.042, 0.02, -0.009)), Vector3(0.076, 0.1, 0.01), Color("dfe0d6")))
	_props.cup = _part(_rig, func(k: MeshKit) -> void:
		k.bar(Vector3(0, -0.045, 0), Vector3(0, 0.045, 0), 0.034, 0.042, 9, Color("98a1a6"))
		k.bar(Vector3(0, 0.045, 0), Vector3(0, 0.047, 0), 0.036, 0.036, 9, Color("4a2230")))
	for n: Node3D in _props.values():
		n.visible = false


func _mesh(parent: Node, kit: MeshKit) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = _head_mat if _rig and (parent == _rig.head or _rig.head.is_ancestor_of(parent)) else _material_
	parent.add_child(m)
	return m


func _part(parent: Node3D, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	return _mesh(parent, kit)


func _make_lantern() -> void:
	lantern = Node3D.new()
	add_child(lantern)
	var iron := Color("2a2d33")
	var cage := MeshKit.new()
	cage.lathe(Transform3D.IDENTITY, [Vector2(0.07, -0.12), Vector2(0.075, -0.095)], 8, iron)
	cage.lathe(Transform3D.IDENTITY, [Vector2(0.075, 0.07), Vector2(0.05, 0.11), Vector2(0.015, 0.13)], 8, iron)
	for i in 4:
		var e := Vector3(cos(i * PI / 2) * 0.066, 0, sin(i * PI / 2) * 0.066)
		cage.bar(e + Vector3(0, -0.1, 0), e + Vector3(0, 0.08, 0), 0.007, 0.007, 4, iron)
	cage.bar(Vector3(0, 0.13, 0), Vector3(0, HANDLE, 0), 0.009, 0.009, 4, iron)
	var frame := _mesh(lantern, cage)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame := MeshKit.new()
	flame.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.01, 0)), Vector3(0.05, 0.075, 0.05), 5, 7, Color.WHITE)
	var f := MeshInstance3D.new()
	f.mesh = flame.mesh()
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(2.4, 1.75, 0.95)
	f.material_override = hot
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.add_child(f)
	_halo = Scenery.glow_sprite(1.9)
	(_halo.material_override as StandardMaterial3D).no_depth_test = false
	(_halo.material_override as StandardMaterial3D).proximity_fade_enabled = true
	(_halo.material_override as StandardMaterial3D).proximity_fade_distance = 0.5
	_halo.modulate = Color(1, 1, 1, 0.6)
	lantern.add_child(_halo)
	light = OmniLight3D.new()
	light.light_color = Color("ffa94d")
	light.omni_range = 7.5
	light.omni_attenuation = 1.1
	light.light_energy = 5.0
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	light.shadow_normal_bias = 1.2
	light.shadow_blur = 0.6
	lantern.add_child(light)


func _make_pot() -> void:
	_pot = Node3D.new()
	add_child(_pot)
	_pot.top_level = true
	var kit := MeshKit.new()
	kit.lathe(Transform3D.IDENTITY, [Vector2(0.1, 0.0), Vector2(0.15, 0.1), Vector2(0.13, 0.2), Vector2(0.1, 0.23)], 9, Color("33363c"))
	_mesh(_pot, kit)
	var coals := MeshKit.new()
	coals.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), Vector3(0.095, 0.05, 0.095), 4, 7, Color.WHITE)
	var c := MeshInstance3D.new()
	c.mesh = coals.mesh()
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.5, 0.5, 0.18)
	c.material_override = hot
	_pot.add_child(c)
	_ember = OmniLight3D.new()
	_ember.light_color = Color("ff7a30")
	_ember.omni_range = 1.6
	_ember.light_energy = 0.7
	_ember.position.y = 0.4
	_pot.add_child(_ember)
	_pot.visible = false


## Puts him somewhere at once, for the start of a search.
func place(at: Vector3) -> void:
	_spot = at
	position = at
	_pot.visible = false
	_pebble.visible = false
	for k: String in _w:
		_w[k] = 0.0
	for k: String in _turns:
		_turns[k].put(0.0)
	_loose.forget()
	_held = Vector2.ZERO
	_gait = 0.0
	_pace = 0.0
	_doing = ""
	_found_for = 0.0
	_goodbye.clear()
	going = false
	easy = false
	watch_for = NOWHERE
	_swing = Vector3.ZERO
	_swing_speed = Vector3.ZERO
	_handle_was = NOWHERE


func set_pot(on: bool, at: Vector3) -> void:
	_pot.visible = on
	_pot.position = at


func pot_glow() -> float:
	return 1.0 if _pot.visible else 0.0


## Where his hands must be, in the world: on a rod, a fork, a tap. It holds for the next act() only.
func hold(left: Vector3, right := NOWHERE) -> void:
	_hold_l = left
	_hold_r = right


## Both hands on something long: any point of it and its way, in the world. He takes it where it is nearest to him.
## apart: between his hands, against his size. slide: how far along it he has shifted them.
func grip(at: Vector3, along: Vector3, apart := 0.26, slide := 0.0) -> void:
	var size := global_basis.get_scale().x * _rig.scale.x
	var way := along.normalized()
	var chest := to_global(_rig.chest_at * Vector3(0, 0.12, 0.05) * _rig.scale.x)
	var near := at + way * ((chest - at).dot(way) + slide * size)
	hold(near + way * apart * 0.5 * size, near - way * apart * 0.5 * size)


## The hand without the lantern, in the world.
func hand_l() -> Vector3:
	return _rig.hands[0].to_global(Vector3(0, -0.025, 0))


## Does one of SoldierActs.LONG now.
func does(what: String, side := 1.0) -> void:
	_doing = what
	_for = 0.0
	_long = SoldierActs.LONG[what]
	_side = side
	if SoldierActs.CUES.has(what):
		spoke.emit(SoldierActs.CUES[what])


## What he is doing at the moment that has nothing to do with the search, or "".
func busy_with() -> String:
	return _doing


## to: where his feet should be. gaze: which way he looks. over: he stands at the edge of a hole and leans over it.
func act(dt: float, to: Vector3, pose: String, gaze: Vector3, over: bool, speed: float) -> void:
	var d := dt * speed
	_time += d
	var before := _spot
	var k := 1.0 - exp(-dt * 11.0 * speed)
	_spot.x = lerpf(_spot.x, to.x, k)
	_spot.z = lerpf(_spot.z, to.z, k)
	_spot.y = lerpf(_spot.y, to.y, 1.0 - exp(-dt * 8.0 * speed))
	position = _spot
	var size := global_basis.get_scale().x * _rig.scale.x
	var moved := _spot - before
	var turn_was := _turn
	_turn = lerp_angle(_turn, atan2(gaze.x, gaze.z), 1.0 - exp(-dt * 7.0 * speed))
	rotation.y = _turn
	var ahead := Vector3(sin(_turn), 0, cos(_turn))

	# what he is at
	var walks := pose == "walk" or pose == "yard"
	var want := {"look": pose != "walk" and pose != "smoke" and pose != "cut" and pose != "yard", "climb": pose == "climb", "over": over,
		"kneel": pose == "smoke" or pose == "cut" or (pose == "stab" and fork_at < 0.5), "low": pose == "yard", "poke": pose == "poke",
		"pour": pose == "pour", "stab": pose == "stab" or pose == "aim", "found": pose == "found", "wait": easy and over}
	var blend := 1.0 - exp(-dt * 6.0 * speed)
	for name_: String in want:
		if _turns.has(name_):
			_w[name_] = _turns[name_].go(1.0 if want[name_] else 0.0, d)
		else:
			_w[name_] = lerpf(_w[name_], 1.0 if want[name_] else 0.0, blend)
	_found_for = _found_for + d if pose == "found" else 0.0
	if pose == "found" or not (walks or pose == "look" or pose == "pour"):
		_doing = ""
	_think(d, pose, walks)

	# his step goes as fast as the ground passes, so that a foot stays where it was put down
	var me: Dictionary = Cast.PEOPLE[who]
	var flat := Vector3(moved.x, 0, moved.z)
	_pace = lerpf(_pace, flat.length() / size / maxf(dt, 0.001), 1.0 - exp(-dt * 12.0))
	_gait = lerpf(_gait, smoothstep(0.08, 0.55, _pace / maxf(speed, 0.1)) * (1.0 - _w.climb), 1.0 - exp(-dt * 10.0 * speed))
	var hurry := _pace / maxf(speed, 0.1)
	var stride := clampf(me.stride * (0.62 + 0.24 * hurry), 0.4, 1.7)
	_stride = fposmod(_stride + flat.length() / size / stride * (-1.0 if flat.dot(ahead) < -0.3 * flat.length() else 1.0)
		+ absf(angle_difference(turn_was, _turn)) * 0.22 * (1.0 - _gait), 1.0)
	_climb += moved.length() / size * 5.6 * _w.climb

	_acts.clear()
	if pose == "found":
		_acts.found(who, _found_for, _time)
	elif _doing != "":
		_acts.play(_doing, _for, _side)

	var p := _stand(me)
	p = BodyRig.mix(p, _walk(me, stride, hurry), _gait)
	p = BodyRig.mix(p, _looks(p), _w.look * (1.0 - _gait))
	p = BodyRig.mix(p, _stoop(p), _w.low)
	p = BodyRig.mix(p, _climbs(), _w.climb)
	p = BodyRig.mix(p, _leans(), _w.over * (1.0 - 0.8 * _w.wait)) # one who waits straightens his back
	p = BodyRig.mix(p, _stabs(), _w.stab)
	if on_rung: # no room for a wide stance there
		p[BodyRig.FOOT_L] = p[BodyRig.FOOT_L].lerp(Vector3(-0.07, p[BodyRig.FOOT_L].y, 0.13), _w.stab)
		p[BodyRig.FOOT_R] = p[BodyRig.FOOT_R].lerp(Vector3(0.07, p[BodyRig.FOOT_L].y, 0.13), _w.stab)
	p = BodyRig.mix(p, _kneels(pose), _w.kneel)
	p = BodyRig.mix(p, _pokes(), _w.poke)
	p = BodyRig.mix(p, _pours(), _w.pour)
	p = BodyRig.mix(p, _sits(), seated)
	_lay_over(p, d)
	p = _loose.follow(p, d)
	_rig.set_back(p)
	_hands(p, d, size)
	_rig.set_limbs(p)
	_skirt.hang(_rig, Vector3(0, 0, -0.045 * minf(hurry, 2.5) * _gait) + Vector3(sin(_stride * TAU) * 0.02 * _gait, 0, 0)
		- Vector3(angle_difference(turn_was, _turn) / maxf(dt, 0.004) * 0.012, 0, 0).limit_length(0.05), minf(dt, 0.05))
	var middle := _rig.head.global_transform * Vector3(0, 0.145, 0.012)
	_head_mat.set_shader_parameter("head", Vector4(middle.x, middle.y, middle.z, 1.0))
	_make_face(d)
	_show_things()
	_roll_pebble(dt)
	_flicker += dt
	var f := 1.0 + sin(_flicker * 11.0) * 0.025 + sin(_flicker * 23.7) * 0.02
	light.light_energy = power * f
	_halo.modulate.a = 0.6 * f
	_ember.light_energy = 0.7 + sin(_flicker * 7.0) * 0.12
	_hold_l = NOWHERE
	_hold_r = NOWHERE


# --- What comes into his head -------------------------------------------------------------------------------------

func _think(d: float, pose: String, walks: bool) -> void:
	if _doing != "":
		_for += d
		if _for >= _long:
			_doing = ""
			_next_in = randf_range(2.0, 5.0) if easy else randf_range(1.0, 2.6)
		return
	if pose == "found":
		return
	if going:
		if _goodbye.is_empty() and _way >= 0:
			_goodbye.assign(["shrug", "back", "kick", "yawn"] if who != Cast.THIRSTY else ["shrug", "sip", "back", "kick"])
			_way = -1
			_next_in = 0.15
	elif _way < 0:
		_way = 0
	_next_in -= d
	if _next_in > 0.0:
		return
	if going and not _goodbye.is_empty():
		does(_goodbye.pop_front(), 1.0)
		return
	var free := walks or easy or pose == "pour"
	var ways: Array = Cast.PEOPLE[who].ways
	_way = maxi(_way, 0)
	var what: String = "sip" if pose == "pour" and _way % 2 == 0 else ways[_way % ways.size()]
	_way += 1
	if easy and _way % 5 == 3:
		what = "startle"
		spoke.emit("owl")
	if not free and what in SoldierActs.LOOKS_AWAY:
		_next_in = 0.5
		return
	does(what, -1.0 if _way % 2 else 1.0)


# --- Poses -------------------------------------------------------------------------------------------------------

func _stand(me: Dictionary) -> PackedVector3Array:
	var p := BodyRig.pose()
	var s: float = me.slouch
	var sway := sin(_time * 0.9) * 0.012
	p[BodyRig.PELVIS] = Vector3(sway, HIP + sin(_time * 1.8) * 0.003, 0.0)
	p[BodyRig.PELVIS_TURN] = Vector3(-0.06 * s, 0, -sway * 1.5)
	p[BodyRig.CHEST_TURN] = Vector3(s + sin(_time * 1.8) * 0.014, 0, sway)
	p[BodyRig.HEAD_TURN] = Vector3(-s * 0.72 + 0.03, sin(_time * 0.55) * 0.12, 0)
	p[BodyRig.HAND_L] = Vector3(-0.225, 0.505, 0.05 + s * 0.12)
	p[BodyRig.HAND_R] = Vector3(0.235, 0.77, 0.23) if not mug else Vector3(0.225, 0.505, 0.05 + s * 0.12)
	if mug:
		p[BodyRig.HAND_L] = Vector3(-0.15, 0.80, 0.24)
	var out: float = 0.085 + 0.02 * me.girth
	p[BodyRig.FOOT_L] = Vector3(-out, ANKLE, 0.015)
	p[BodyRig.FOOT_R] = Vector3(out, ANKLE, -0.02)
	p[BodyRig.TOES] = Vector3(0, 0, me.toes + 0.08)
	return p


## Where a foot is at one moment of its step: forward, up, and how far the toes point down.
static func _step(p: float, reach: float, duty: float, lift: float) -> Vector3:
	if p < duty:
		var q := p / duty
		var heel := smoothstep(0.6, 1.0, q)
		return Vector3(reach * (0.5 - q), ANKLE + 0.06 * heel, -0.38 * (1.0 - smoothstep(0.0, 0.2, q)) + 0.7 * heel)
	var q := (p - duty) / (1.0 - duty)
	return Vector3(reach * (-0.5 + smoothstep(0.0, 1.0, q) * 0.7 + q * 0.3), ANKLE + lift * sin(PI * pow(q, 0.8)) + 0.06 * pow(1.0 - q, 2.0),
		lerpf(0.7, -0.38, smoothstep(0.1, 0.85, q)))


func _walk(me: Dictionary, stride: float, hurry: float) -> PackedVector3Array:
	var run := smoothstep(1.7, 3.2, hurry)
	var duty := lerpf(0.61, 0.42, run)
	var reach := minf(stride * duty, 0.62)
	var lift: float = me.lift * (1.0 + run)
	var l := _step(_stride, reach, duty, lift)
	var r := _step(fposmod(_stride + 0.5, 1.0), reach, duty, lift)
	var wave := cos(_stride * TAU) # 1: the left foot has just been put down in front
	var down := cos((_stride - 0.09) * TAU * 2.0) # 1: his weight comes down on it
	var p := BodyRig.pose()
	var s: float = me.slouch
	var width: float = 0.05 + 0.02 * me.girth
	var side := sin((_stride - 0.02) * TAU) # 1: he stands on the left foot
	p[BodyRig.PELVIS] = Vector3(-side * me.waddle, HIP - 0.018 - me.bounce * down * (1.0 + run) + 0.012 * run, 0)
	p[BodyRig.PELVIS_TURN] = Vector3(0.03 + 0.07 * run, wave * 0.17, -side * (0.05 + me.waddle))
	p[BodyRig.CHEST_TURN] = Vector3(s + 0.05 + 0.15 * run + 0.02 * down, -wave * 0.3, side * (0.07 + me.waddle * 1.3))
	p[BodyRig.HEAD_TURN] = Vector3(-s * 0.7 - 0.04 - 0.1 * run - 0.025 * down, wave * 0.13, -side * 0.03)
	var swing: float = me.arms * (1.0 + run)
	p[BodyRig.HAND_L] = Vector3(-0.225 + 0.03 * absf(wave), 0.52 + 0.035 * wave * wave + 0.12 * run, 0.05 + s * 0.1 - wave * swing)
	p[BodyRig.HAND_R] = Vector3(0.235, 0.775 - 0.012 * down, 0.22 + wave * 0.03)
	p[BodyRig.FOOT_L] = Vector3(-width, l.y, l.x)
	p[BodyRig.FOOT_R] = Vector3(width, r.y, r.x)
	p[BodyRig.TOES] = Vector3(l.z, r.z, me.toes)
	return p


## He stands and holds up the lantern.
func _looks(from: PackedVector3Array) -> PackedVector3Array:
	var p := from.duplicate()
	p[BodyRig.HAND_R] = Vector3(0.17, 1.15 + 0.008 * sin(_time * 1.8), 0.33)
	p[BodyRig.CHEST_TURN] += Vector3(0.06, -0.12, 0)
	p[BodyRig.HEAD_TURN] += Vector3(-0.05, 0.1, 0)
	p[BodyRig.FOOT_R] += Vector3(0.0, 0, 0.09)
	p[BodyRig.FOOT_L] += Vector3(0, 0, -0.05)
	return p


## Bent over the grass, with the light down low.
func _stoop(from: PackedVector3Array) -> PackedVector3Array:
	var p := from.duplicate()
	p[BodyRig.PELVIS] += Vector3(0, -0.035, -0.05)
	p[BodyRig.CHEST_TURN] += Vector3(0.62, 0.12 * sin(_time * 1.7), 0)
	p[BodyRig.HEAD_TURN] += Vector3(-0.12, 0.4 * sin(_time * 1.7), 0)
	p[BodyRig.HAND_R] = Vector3(0.16 + 0.1 * sin(_time * 1.7), 0.5, 0.42)
	p[BodyRig.HAND_L] = Vector3(-0.15, 0.46, -0.06)
	return p


## Hand over hand. The lantern hangs from the crook of his arm.
func _climbs() -> PackedVector3Array:
	var p := BodyRig.pose()
	var a := sin(_climb)
	var b := cos(_climb)
	p[BodyRig.PELVIS] = Vector3(0.012 * a, HIP - 0.06 + 0.012 * absf(b), -0.1)
	p[BodyRig.PELVIS_TURN] = Vector3(0.1, 0.06 * a, 0.09 * a)
	p[BodyRig.CHEST_TURN] = Vector3(0.12, -0.08 * a, -0.12 * a)
	p[BodyRig.HEAD_TURN] = Vector3(-0.2, 0.14 * a, 0)
	p[BodyRig.HAND_L] = Vector3(-0.06, 1.16 + 0.1 * a, 0.17 - 0.05 * maxf(0.0, b))
	p[BodyRig.HAND_R] = Vector3(0.1, 1.17 - 0.045 * a, 0.2)
	p[BodyRig.FOOT_L] = Vector3(-0.075, 0.17 - 0.085 * a, 0.12 - 0.05 * maxf(0.0, -b))
	p[BodyRig.FOOT_R] = Vector3(0.075, 0.17 + 0.085 * a, 0.12 - 0.05 * maxf(0.0, b))
	p[BodyRig.KNEES] = Vector3(0.4, 0, 1.0)
	p[BodyRig.TOES] = Vector3(0.15, 0.15, 0.35)
	return p


## Over the edge, one hand on his knee.
func _leans() -> PackedVector3Array:
	var p := BodyRig.pose()
	var breath := sin(_time * 1.8) * 0.012
	p[BodyRig.PELVIS] = Vector3(0.015 * sin(_time * 0.8), HIP - 0.055, -0.1)
	p[BodyRig.PELVIS_TURN] = Vector3(0.42, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.55 + breath, 0.05 * sin(_time * 0.8), 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.3, 0.2 * sin(_time * 1.1), 0)
	p[BodyRig.HAND_L] = Vector3(-0.13, 0.36, 0.17)
	p[BodyRig.HAND_R] = Vector3(0.1, 0.72, 0.5)
	p[BodyRig.FOOT_L] = Vector3(-0.1, ANKLE, 0.06)
	p[BodyRig.FOOT_R] = Vector3(0.1, ANKLE, -0.13)
	p[BodyRig.TOES] = Vector3(0, 0.25, 0.15)
	return p


## Down on one knee: at the pot, at a bush, or for a stab at the foot of the stack.
func _kneels(pose: String) -> PackedVector3Array:
	var p := BodyRig.pose()
	var busy := sin(_time * (15.0 if pose == "cut" else 6.0))
	p[BodyRig.PELVIS] = Vector3(0.0, 0.3, -0.06)
	p[BodyRig.PELVIS_TURN] = Vector3(0.12, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.5, 0.05 * busy, 0)
	p[BodyRig.HEAD_TURN] = Vector3(0.05, 0, 0)
	p[BodyRig.HAND_L] = Vector3(-0.06 + (0.05 * busy if pose == "cut" else 0.012 * busy), 0.24, 0.36)
	p[BodyRig.HAND_R] = Vector3(0.24, 0.55, 0.3)
	p[BodyRig.FOOT_L] = Vector3(-0.09, 0.08, -0.27)
	p[BodyRig.FOOT_R] = Vector3(0.1, ANKLE, 0.15)
	p[BodyRig.TOES] = Vector3(1.25, 0, 0.1)
	return p


func _pokes() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, HIP - 0.05 - 0.07 * push, 0.0)
	p[BodyRig.PELVIS_TURN] = Vector3(0.22 + 0.14 * push, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.24 + 0.34 * push, 0, 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.08, 0, 0)
	var y := 0.84 - 0.3 * push
	p[BodyRig.HAND_L] = Vector3(-0.03, y, 0.5)
	p[BodyRig.HAND_R] = Vector3(0.03, y + 0.13, 0.48)
	p[BodyRig.FOOT_L] = Vector3(-0.13, ANKLE, 0.08)
	p[BodyRig.FOOT_R] = Vector3(0.13, ANKLE, -0.08)
	p[BodyRig.TOES] = Vector3(0, 0.1, 0.25)
	return p


## As one sits on a horse that is too wide for him: very straight, and with his knees up.
func _sits() -> PackedVector3Array:
	var p := BodyRig.pose()
	var bump := sin(_time * 5.2) * 0.008
	p[BodyRig.PELVIS] = Vector3(0, 0.13 + bump, -0.1)
	p[BodyRig.PELVIS_TURN] = Vector3(-0.06, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(-0.08 - bump, 0, 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.12, 0.16 * sin(_time * 0.7), 0)
	p[BodyRig.HAND_L] = Vector3(-0.19, 0.36 + bump, 0.17)
	p[BodyRig.HAND_R] = Vector3(0.19, 0.36 + bump, 0.17)
	p[BodyRig.FOOT_L] = Vector3(-0.16, ANKLE, 0.33)
	p[BodyRig.FOOT_R] = Vector3(0.16, ANKLE, 0.3)
	p[BodyRig.TOES] = Vector3(-0.2, 0, 0.3)
	return p


## One hand on the tap and an eye on what comes out.
func _pours() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, HIP - 0.045, -0.03)
	p[BodyRig.PELVIS_TURN] = Vector3(0.12, 0, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.24 + 0.012 * sin(_time * 1.8), 0.08, 0)
	p[BodyRig.HEAD_TURN] = Vector3(0.1, 0.05 * sin(_time * 0.9), 0.05 * sin(_time * 1.3))
	p[BodyRig.HAND_L] = Vector3(-0.1, 0.78, 0.4)
	p[BodyRig.HAND_R] = Vector3(0.2, 1.05, 0.33)
	p[BodyRig.FOOT_L] = Vector3(-0.11, ANKLE, 0.09)
	p[BodyRig.FOOT_R] = Vector3(0.11, ANKLE, -0.08)
	p[BodyRig.TOES] = Vector3(0, 0.05, 0.2)
	return p


## Feet apart, and his weight goes into the fork.
func _stabs() -> PackedVector3Array:
	var p := BodyRig.pose()
	p[BodyRig.PELVIS] = Vector3(0, HIP - 0.06 - 0.03 * push, -0.05 + 0.13 * push)
	p[BodyRig.PELVIS_TURN] = Vector3(0.05 + 0.12 * push, -0.35, 0)
	p[BodyRig.CHEST_TURN] = Vector3(0.12 + 0.24 * push, 0.05 + 0.3 * push, 0)
	p[BodyRig.HEAD_TURN] = Vector3(-0.08 * push, 0.25 - 0.2 * push, 0)
	p[BodyRig.HAND_L] = Vector3(-0.08, fork_at, 0.34)
	p[BodyRig.HAND_R] = Vector3(0.1, fork_at - 0.02, 0.06)
	p[BodyRig.FOOT_L] = Vector3(-0.09, ANKLE, 0.19)
	p[BodyRig.FOOT_R] = Vector3(0.12, ANKLE + 0.03 * push, -0.19)
	p[BodyRig.TOES] = Vector3(0, 0.3 * push, 0.3)
	return p


## The little things on top of what he is at.
func _lay_over(p: PackedVector3Array, d: float) -> void:
	p[BodyRig.CHEST_TURN] += _acts.chest
	p[BodyRig.HEAD_TURN] += _acts.head
	p[BodyRig.PELVIS].y = minf(p[BodyRig.PELVIS].y + _acts.lift, HIP + 0.05)
	if _acts.lift > 0.012 and _gait < 0.3: # up on his toes
		for i in 2:
			p[BodyRig.FOOT_L + i].y += (_acts.lift - 0.012) * 0.9
			p[BodyRig.TOES][i] += _acts.lift * 6.0
	if _acts.kick > 0.0 and _gait < 0.6:
		var t := _for / _long
		var out := smoothstep(0.3, 0.45, t) - smoothstep(0.1, 0.28, t) * (1.0 - smoothstep(0.3, 0.4, t)) * 0.7
		p[BodyRig.FOOT_R] = p[BodyRig.FOOT_R].lerp(Vector3(0.09, ANKLE + 0.05 + 0.06 * absf(out), 0.24 * out), _acts.kick)
		p[BodyRig.TOES].y = -0.3 * _acts.kick
		if t > 0.38 and t - d / _long <= 0.38:
			_kick_pebble()
	# he turns his head to what he looks at, as far as a neck goes
	var yaw := 0.0
	var pitch := 0.0
	if watch_for.is_finite():
		var at := _rig.to_local(watch_for) - Vector3(0, 1.1, 0.05)
		yaw = clampf(atan2(at.x, at.z), -1.1, 1.1)
		pitch = clampf(-atan2(at.y, Vector2(at.x, at.z).length()), -0.5, 0.75)
	_head_yaw = lerpf(_head_yaw, yaw, 1.0 - exp(-d * 8.0))
	p[BodyRig.HEAD_TURN].y += _head_yaw
	if _w.found > 0.0:
		# the lamp goes out of his own eyes, and he turns his face a little our way: this is the moment to see it
		p[BodyRig.HAND_R] = p[BodyRig.HAND_R].lerp(Vector3(0.24, 0.74, 0.4), _w.found * (1.0 - maxf(_w.over, _w.climb)))
		var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
		if eye:
			p[BodyRig.HEAD_TURN].y += 0.55 * _w.found * clampf(_rig.to_local(eye.global_position).normalized().x * 1.5, -1.0, 1.0)
	if watch_for.is_finite():
		p[BodyRig.HEAD_TURN].x = lerpf(p[BodyRig.HEAD_TURN].x, pitch - p[BodyRig.CHEST_TURN].x - p[BodyRig.PELVIS_TURN].x, 0.7)


## The hands go to what they hold, the lantern hangs in its hand, and a gesture borrows the other one.
func _hands(p: PackedVector3Array, d: float, size: float) -> void:
	var ease := 1.0 - exp(-d * 14.0)
	if _hold_l.is_finite():
		_last_l = _rig.to_local(_hold_l)
	if _hold_r.is_finite():
		_last_r = _rig.to_local(_hold_r)
	_held.x = lerpf(_held.x, 1.0 if _hold_l.is_finite() else 0.0, ease)
	_held.y = lerpf(_held.y, 1.0 if _hold_r.is_finite() else 0.0, ease)
	p[BodyRig.HAND_L] = p[BodyRig.HAND_L].lerp(_last_l, _held.x)
	if _acts.hand_w > 0.0 and not (_held.y > 0.5 and _found_for < 0.8):
		var to := _acts.hand
		match _acts.hand_in:
			"head":
				to = _rig.head_at * to
			"chest":
				to = _rig.chest_at * to
		p[BodyRig.HAND_L] = p[BodyRig.HAND_L].lerp(to, _acts.hand_w)
	# the lantern: in his right hand, on a cord down a hole, or on the ground beside him
	var put_down := maxf(maxf(_w.poke, _w.stab), _held.y)
	var tall := _rig.scale.x
	var hand := p[BodyRig.HAND_R].lerp((over_reach + Vector3(0, HANDLE, 0)) / tall, _w.over) # in the space of the rig
	var from := _rig.chest_at * _rig.shoulder
	var arm := hand - from
	var reach := (_rig.upper_arm + _rig.fore_arm) * _rig.give
	var grip := from + arm.limit_length(reach)
	var handle := to_global(hand * tall)
	if _handle_was.is_finite() and d > 0.0:
		var h := minf(d, 0.05)
		var fast := (handle - _handle_was) / size / h
		var pull := global_basis.orthonormalized().inverse() * ((fast - _handle_speed) / h).limit_length(60.0)
		_handle_speed = fast
		var loose := 0.55 if Settings.get_value("calm") else 1.0
		_swing_speed += (Vector3(pull.z, 0, -pull.x) * 0.55 * loose - _swing * 62.0 - _swing_speed * 3.2) * h
		_swing += _swing_speed * h
		_swing = _swing.limit_length(0.42 * (1.0 - 0.7 * _w.look * (1.0 - _gait)))
	_handle_was = handle
	var hang := Basis.from_euler(Vector3(_swing.x, 0, _swing.z) * (1.0 - put_down))
	lantern.basis = hang
	lantern.position = (hand * tall + hang * Vector3(0, -HANDLE, 0)).lerp(set_down, put_down)
	p[BodyRig.HAND_R] = grip.lerp(_last_r, _held.y) if _held.y > 0.01 else p[BodyRig.HAND_R].lerp(grip, 1.0 - put_down)
	_cord.visible = put_down < 0.5 and arm.length() - reach > 0.04
	if _cord.visible:
		var top := _rig.to_global(grip)
		var foot := lantern.to_global(Vector3(0, HANDLE, 0))
		var up := (top - foot).normalized()
		var side := up.cross(Vector3.RIGHT).normalized()
		_cord.global_transform = Transform3D(Basis(up.cross(side) * size, up * top.distance_to(foot), side * size), foot)
	if _acts.shrug != 0.0:
		_rig.shoulder.y = 0.29 + _acts.shrug
		_rig.head.position.y -= _acts.shrug * 0.45
	else:
		_rig.shoulder.y = 0.29


func _make_face(d: float) -> void:
	var me: Dictionary = Cast.PEOPLE[who]
	_face.open = _acts.lids * me.lids
	_face.brow = _acts.brow
	_face.worry = _acts.worry + (0.35 if who == Cast.TALL else -0.25 if who == Cast.SERGEANT else 0.0)
	_face.gape = _acts.gape
	_face.grin = _acts.grin
	_face.look = _acts.eyes + Vector2(clampf(_head_yaw * 0.6, -1, 1) + sin(_time * 0.55) * 0.3, -0.5 * maxf(_w.over, maxf(_w.low, _w.kneel)))
	_face.act(d)
	_hat.position = _hat_at.lerp(_rig.head.transform.affine_inverse() * (_rig.chest.global_transform.affine_inverse() * to_global(_rig.hands[0].position * _rig.scale.x)) + Vector3(0.03, -0.06, 0.04), _acts.hat_off)
	_hat.rotation = _acts.hat + Vector3(0.5 * _acts.hat_off, 0, 0)
	if _moustache:
		_moustache.rotation.z = _acts.twirl
		_moustache.scale.x = 1.0 + 0.06 * sin(_time * 2.3)


func _show_things() -> void:
	for name_: String in _props:
		var n := _props[name_]
		n.visible = _acts.prop == name_ and _acts.hand_w > 0.35 and not (mug and name_ == "flask")
		if name_ == "cup":
			n.visible = mug and (_acts.prop == "flask" or _acts.hand_w < 0.35)
		if n.visible:
			var to := _rig.hands[0].transform * Vector3(0, -0.03, 0.02)
			var face := (_rig.head_at.origin + _rig.head_at.basis.y * 0.13 - to).normalized()
			if name_ in ["flask", "cup"]: # its mouth to his
				var up := (_rig.head_at * Vector3(0, 0.075, 0.13) - to).normalized() if _acts.hand_in == "head" and _acts.hand_w > 0.0 else Vector3.UP
				if name_ == "cup":
					up = Vector3.UP.slerp(up, 0.75 * _acts.hand_w)
				var x := up.cross(Vector3(0, 0, 1)).normalized()
				n.transform = Transform3D(Basis(x, up, x.cross(up)), to)
			else:
				var x := Vector3.UP.cross(face).normalized()
				n.transform = Transform3D(Basis(x, face.cross(x), face), to + face * 0.03 + Vector3(0, 0.03, 0))
				if name_ == "book":
					n.transform.basis = n.transform.basis * Basis(Vector3.UP, PI)


func _kick_pebble() -> void:
	_pebble.visible = true
	_pebble.global_position = _rig.to_global(Vector3(0.09, 0.03, 0.26))
	var size := global_basis.get_scale().x
	_pebble.scale = Vector3.ONE * size
	_pebble_speed = (Vector3(sin(_turn), 0, cos(_turn)) * 2.6 + Vector3(0, 1.5, 0)) * size
	_pebble.set_meta("floor", global_position.y + 0.02 * size)
	_pebble.set_meta("for", 1.6)


func _roll_pebble(dt: float) -> void:
	if not _pebble.visible:
		return
	var left: float = _pebble.get_meta("for") - dt
	_pebble.set_meta("for", left)
	var floor_: float = _pebble.get_meta("floor")
	_pebble_speed.y -= 7.0 * dt * global_basis.get_scale().x
	_pebble.global_position += _pebble_speed * dt
	_pebble.rotation.x += dt * 14.0
	if _pebble.global_position.y < floor_:
		_pebble.global_position.y = floor_
		_pebble_speed = Vector3(_pebble_speed.x, absf(_pebble_speed.y) * 0.4, _pebble_speed.z) * 0.62
	_pebble.visible = left > 0.0


## Drawn larger than life, for a place that is seen from far: a head to read, and an edge of moonlight round a dark coat.
func bold(by: float) -> void:
	scale = Vector3.ONE * by
	over_reach = Vector3(0.05, 0.72, 0.98 / by)
	_material_.set_shader_parameter("rim", Color(0.55, 0.74, 0.95, 1.1))
	_head_mat.set_shader_parameter("rim", Color(0.55, 0.74, 0.95, 1.1))


func shine(on: float) -> void:
	light.visible = on > 0.01
	_halo.visible = on > 0.01
