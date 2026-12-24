class_name SoldierFigure
extends Node3D
## The soldier: a long coat, a cap, and the only warm light in the world.

const COAT := Color("454e60")
const COAT_DARK := Color("333b4a")
const LEATHER := Color("4a3a30")
const SKIN := Color("c9a68c")

var lantern: Node3D
var light: OmniLight3D
var materials: Array[ShaderMaterial] = []

var _body: Node3D
var _chest: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _halo: Sprite3D
var _pot: Node3D
var _ember: OmniLight3D

var _pose := "walk"
var _stride := 0.0
var _turn := PI / 2
var _lean := 0.0
var _crouch := 0.0
var _reach := 0.0 ## 0: the lantern hangs at his side, 1: held up in front of him
var _climbing := 0.0
var _down := 0.0 ## how far the lantern is lowered over the rim
var _spot := Vector3.ZERO
var _flicker := 0.0
var _rod := 0.0 ## 1: the lantern stands beside him and both hands are on the rod
var _turning := 0.0 ## 1: one hand is on the tap
var _cord: MeshInstance3D

var over_reach := Vector3(0.05, 0.72, 0.98) ## Where he holds the lantern when he leans over a hole. Past his arm it hangs on a cord.
var power := 5.0
var set_down := Vector3(0.62, 0.13, 0.12) ## Where the lantern stands while both hands are on the rod.
var push := 0.0 ## How far down his hands are on the rod, 0 to 1.
var fork_at := 0.8 ## How high a hayfork lies in his hands, against his own size.
var _fork := 0.0 ## 1: both hands are on a hayfork


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_chest = _part(_body, Vector3(0, 0.62, 0), func(k: MeshKit) -> void:
		k.lathe(Transform3D.IDENTITY, [Vector2(0.01, 0.52), Vector2(0.15, 0.49), Vector2(0.2, 0.36), Vector2(0.17, 0.12), Vector2(0.19, -0.02)], 10, COAT, 0.78, 0.18)
		k.lathe(Transform3D.IDENTITY, [Vector2(0.186, 0.15), Vector2(0.19, 0.08)], 10, LEATHER, 0.8)
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.27, -0.2)), Vector3(0.26, 0.26, 0.13), LEATHER * 0.9, 0.03, 4)
		k.bar(Vector3(-0.13, 0.43, -0.2), Vector3(0.13, 0.43, -0.2), 0.05, 0.05, 8, Color("6b6a5c")))
	_part(_body, Vector3(0, 0.62, 0), func(k: MeshKit) -> void:
		k.lathe(Transform3D.IDENTITY, [Vector2(0.175, 0.1), Vector2(0.19, 0.0), Vector2(0.265, -0.34)], 10, COAT * 0.94, 0.8, 0.18))
	_head = _part(_chest, Vector3(0, 0.6, 0.01), func(k: MeshKit) -> void:
		k.ball(Transform3D.IDENTITY, Vector3(0.125, 0.14, 0.13), 6, 9, SKIN, 0.05, 2)
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.015, 0.13)), Vector3(0.035, 0.05, 0.04), SKIN * 0.95)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(0, 0.05, 0)), [Vector2(0.135, 0.0), Vector2(0.14, 0.06), Vector2(0.18, 0.1), Vector2(0.165, 0.135), Vector2(0.01, 0.15)], 11, COAT_DARK, 1.0, 0.12)
		k.box(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.05, 0.15)), Vector3(0.2, 0.018, 0.1), Color("20262f"))
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.11, 0.165)), Vector3(0.035, 0.035, 0.02), Color("b99b5e"))
		for x: float in [-0.045, 0.045]:
			k.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.018, 0.122)), Vector3(0.022, 0.026, 0.012), Color("1a1d24")))
	for side: float in [-1.0, 1.0]:
		var arm := _part(_chest, Vector3(side * 0.2, 0.42, 0), func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(side * 0.03, -0.2, 0.02), 0.068, 0.06, 7, COAT * 0.95)
			k.bar(Vector3(side * 0.03, -0.2, 0.02), Vector3(side * 0.02, -0.4, 0.07), 0.06, 0.055, 7, COAT)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(side * 0.02, -0.44, 0.08)), Vector3(0.05, 0.055, 0.05), 4, 6, SKIN * 0.9))
		var leg := _part(_body, Vector3(side * 0.09, 0.42, 0), func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(0, -0.24, 0), 0.075, 0.065, 7, COAT_DARK)
			k.bar(Vector3(0, -0.2, 0), Vector3(0, -0.4, 0), 0.07, 0.066, 7, Color("23211f"))
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.385, 0.045)), Vector3(0.115, 0.075, 0.22), Color("23211f"), 0.015, 3))
		if side < 0.0:
			_arm_l = arm
			_leg_l = leg
		else:
			_arm_r = arm
			_leg_r = leg
	_make_lantern()
	_make_pot()
	var kit := MeshKit.new()
	kit.bar(Vector3.ZERO, Vector3(0, 1, 0), 0.008, 0.008, 5, Color("8d8168"))
	_cord = MeshInstance3D.new()
	_cord.mesh = kit.mesh()
	_cord.material_override = _material()
	_cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cord.top_level = true
	_cord.visible = false
	add_child(_cord)


func _material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/matte.gdshader")
	m.set_shader_parameter("mask_mode", 0)
	m.set_shader_parameter("rim", Color(0.45, 0.62, 0.78, 0.28))
	materials.append(m)
	return m


func _part(parent: Node3D, at: Vector3, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = _material()
	m.position = at
	parent.add_child(m)
	return m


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
	cage.bar(Vector3(0, 0.13, 0), Vector3(0, 0.24, 0), 0.009, 0.009, 4, iron)
	var frame := MeshInstance3D.new()
	frame.mesh = cage.mesh()
	frame.material_override = _material()
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.add_child(frame)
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
	light.shadow_blur = 1.0
	lantern.add_child(light)


func _make_pot() -> void:
	_pot = Node3D.new()
	add_child(_pot)
	_pot.top_level = true
	var kit := MeshKit.new()
	kit.lathe(Transform3D.IDENTITY, [Vector2(0.1, 0.0), Vector2(0.15, 0.1), Vector2(0.13, 0.2), Vector2(0.1, 0.23)], 9, Color("33363c"))
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = _material()
	_pot.add_child(m)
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
	_lean = 0.0
	_reach = 0.0
	_down = 0.0
	_crouch = 0.0
	_climbing = 0.0
	_rod = 0.0
	_fork = 0.0
	_turning = 0.0


func set_pot(on: bool, at: Vector3) -> void:
	_pot.visible = on
	_pot.position = at


func pot_glow() -> float:
	return 1.0 if _pot.visible else 0.0


## to: where his feet should be. gaze: which way he looks. over: he stands at the edge of a hole and leans over it.
func act(dt: float, to: Vector3, pose: String, gaze: Vector3, over: bool, speed: float) -> void:
	_pose = pose
	var before := _spot
	var k := 1.0 - exp(-dt * 11.0 * speed)
	_spot.x = lerpf(_spot.x, to.x, k)
	_spot.z = lerpf(_spot.z, to.z, k)
	_spot.y = lerpf(_spot.y, to.y, 1.0 - exp(-dt * 8.0 * speed))
	var moved := before.distance_to(_spot)
	position = _spot
	var climb := pose == "climb"
	var walking := pose == "walk"
	var blend := 1.0 - exp(-dt * 6.0 * speed)
	_climbing = lerpf(_climbing, 1.0 if climb else 0.0, blend)
	_lean = lerpf(_lean, 0.8 if over else 0.14 if pose == "found" else 0.0, blend)
	_down = lerpf(_down, 1.0 if over else 0.0, blend)
	_crouch = lerpf(_crouch, 1.0 if pose == "smoke" or (pose == "stab" and fork_at < 0.5) else 0.0, blend)
	_reach = lerpf(_reach, 1.0 if pose != "walk" and pose != "smoke" else 0.45, blend)
	_rod = lerpf(_rod, 1.0 if pose == "poke" else 0.0, blend)
	_turning = lerpf(_turning, 1.0 if pose == "pour" else 0.0, blend)
	_fork = lerpf(_fork, 1.0 if pose == "stab" else 0.0, blend)
	var size := global_basis.get_scale().x
	if walking or climb:
		_stride += moved / size * (5.4 if walking else 7.0)
	var want := atan2(gaze.x, gaze.z)
	_turn = lerp_angle(_turn, want, 1.0 - exp(-dt * 7.0 * speed))
	rotation.y = _turn
	var step := sin(_stride)
	var gait := 1.0 if walking else 0.0
	_leg_l.rotation.x = step * 0.62 * gait - _crouch * 1.2 - _climbing * (0.5 + 0.45 * step)
	_leg_r.rotation.x = -step * 0.62 * gait - _crouch * 0.4 - _climbing * (0.5 - 0.45 * step)
	_body.position.y = absf(cos(_stride)) * 0.035 * gait - _crouch * 0.2
	_chest.rotation.x = _lean + _crouch * 0.75 + 0.05 * gait + _rod * (0.12 + 0.3 * push) + _turning * 0.3
	_chest.rotation.z = step * 0.035 * gait
	_head.rotation.x = -_lean * 0.25 + (0.12 if walking else 0.0)
	_head.rotation.y = sin(Time.get_ticks_msec() * 0.0011) * 0.22 * (1.0 - _lean)
	_arm_l.rotation.x = -step * 0.5 * gait - _climbing * (2.5 + 0.35 * step) - _crouch * 0.9 - _rod * (1.75 - 0.75 * push) - _turning * 1.25
	_arm_l.rotation.z = _rod * 0.3
	var grip_at := atan2(0.36, 1.04 - minf(fork_at, 1.1)) + 0.1 + 0.25 * push # where the shaft is, from the shoulder
	if _fork > 0.001:
		_chest.rotation.x += _fork * (0.1 + 0.25 * push)
		if _crouch > 0.001: # down on a knee, for a place at the foot of the stack
			var bent := _chest.rotation.x
			var high := 0.62 - 0.2 * _crouch + 0.42 * cos(bent) - fork_at
			grip_at = lerpf(grip_at, bent + acos(clampf(high / 0.45, -1.0, 1.0)), _crouch)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -grip_at, _fork)
	# the lantern arm points at the lantern, so the two never come apart
	var sway := Vector3(sin(_stride) * 0.05, absf(cos(_stride)) * 0.03, 0) * gait
	var hang := Vector3(0.27, 0.62, 0.3)
	var held := Vector3(0.16, 1.0, 0.42)
	var low := over_reach
	var shaft := Vector3(0.12, 1.02, 0.24)
	var spot := hang.lerp(held, _reach).lerp(shaft, _climbing).lerp(low, _down) + sway
	spot.y -= _crouch * 0.25
	spot = spot.lerp(set_down, maxf(_rod, _fork))
	_flicker += dt
	lantern.position = spot
	var hand := spot + Vector3(0, 0.24, 0)
	var shoulder := _arm_r.global_position
	var aim := to_global(hand) - shoulder
	if _rod > 0.5:
		_arm_r.basis = Basis(Vector3.RIGHT, -(1.75 - 0.75 * push) * _rod) * Basis(Vector3.BACK, -0.3)
	elif _fork > 0.5:
		_arm_r.basis = Basis(Vector3.RIGHT, -(grip_at - 0.35) * _fork) * Basis(Vector3.BACK, -0.25)
	elif aim.length() > 0.05:
		var y := -aim.normalized()
		var x := y.cross(global_basis.z).normalized()
		if x.length() > 0.5:
			_arm_r.global_basis = Basis(x, y, x.cross(y))
			_arm_r.scale = Vector3(1, clampf(aim.length() / (0.44 * size), 0.8, 1.45), 1)
	var arm := minf(aim.length(), 0.44 * 1.45 * size)
	_cord.visible = _rod < 0.5 and _fork < 0.5 and aim.length() - arm > 0.04 * size
	if _cord.visible:
		var grip := shoulder + aim.normalized() * arm
		var foot := to_global(hand)
		var up := (grip - foot).normalized()
		var side := up.cross(Vector3.RIGHT).normalized()
		_cord.global_transform = Transform3D(Basis(up.cross(side) * size, up * grip.distance_to(foot), side * size), foot)
	var f := 1.0 + sin(_flicker * 11.0) * 0.025 + sin(_flicker * 23.7) * 0.02
	light.light_energy = power * f
	_halo.modulate.a = 0.6 * f
	_ember.light_energy = 0.7 + sin(_flicker * 7.0) * 0.12


func shine(on: float) -> void:
	light.visible = on > 0.01
	_halo.visible = on > 0.01
