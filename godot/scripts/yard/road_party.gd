class_name RoadParty
extends Node3D
## The patrol as it is seen from far away: small dark people on the road, one lantern between them, and the light it throws at
## their feet. They are drawn larger the further off they are, so that they can be read at any distance.

const TALL := 1.32 ## The height of one of them, before the scaling.

var _people: Array[Node3D] = []
var _legs: Array[MeshInstance3D] = []
var _lantern: Node3D
var _glow: Sprite3D
var _core: Sprite3D
var _pool: MeshInstance3D
var _light: OmniLight3D
var _stride := 0.0
var _was := Vector3.INF
var _moving := 0.0
var _turn := 0.0
var _size := 1.0
var _seen := 1.0


func _ready() -> void:
	_glow = Scenery.glow_sprite(1.0)
	_core = Scenery.glow_sprite(1.0)
	_lantern = Node3D.new()
	add_child(_lantern)
	_lantern.add_child(_glow)
	_lantern.add_child(_core)
	_pool = MeshInstance3D.new()
	var flat := QuadMesh.new()
	flat.size = Vector2(1.0, 0.2)
	_pool.mesh = flat
	var mat := (_glow.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.no_depth_test = false
	mat.albedo_texture = _soft_disc()
	mat.vertex_color_use_as_albedo = false
	mat.albedo_color = Color(1.0, 0.72, 0.38, 0.75)
	_pool.material_override = mat
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffb35a")
	_light.omni_attenuation = 1.3
	add_child(_light)
	set_people(1)


## A round spot of light that fades to nothing.
static func _soft_disc() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.3, 0.65, 1.0]
	g.colors = [Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func set_people(count: int) -> void:
	if _people.size() == count:
		return
	for p in _people:
		p.queue_free()
	_people.clear()
	_legs.clear()
	for i in count:
		_people.append(_person(i))


func _dark(kit: MeshKit, parent: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/matte.gdshader")
	mat.set_shader_parameter("mask_mode", 0)
	mat.set_shader_parameter("rim", Color(0.55, 0.68, 0.82, 0.30))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## He looks along +z. The second one is shorter, stouter, and carries the bags.
func _person(i: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var s := Basis.from_scale(Vector3(1.0 + 0.16 * i, 1.0 - 0.1 * i, 1.0 + 0.16 * i))
	var t := Transform3D(s, Vector3.ZERO)
	var coat := Color("39404f") if i == 0 else Color("434048")
	var kit := MeshKit.new()
	kit.lathe(t, [Vector2(0.27, 0.34), Vector2(0.18, 0.66), Vector2(0.21, 0.94), Vector2(0.08, 1.04)], 7, coat, 0.8, 0.15)
	kit.ball(Transform3D(s, s * Vector3(0, 1.12, 0.01)), Vector3(0.11, 0.12, 0.11), 4, 6, Color("8f7f72"))
	kit.lathe(Transform3D(s, s * Vector3(0, 1.17, 0)), [Vector2(0.13, 0.0), Vector2(0.17, 0.07), Vector2(0.01, 0.11)], 7, Color("262c37"))
	kit.box(Transform3D(s, s * Vector3(0, 1.17, 0.14)), Vector3(0.16, 0.02, 0.1), Color("1c2028"))
	kit.box(Transform3D(s, s * Vector3(0, 0.8, -0.24)), Vector3(0.3, 0.34 + 0.16 * i, 0.18), Color("3a332f"))
	if i == 0: # the arm with the lantern, held out in front
		kit.bar(Vector3(0.16, 0.9, 0.04), Vector3(0.2, 0.84, 0.42), 0.055, 0.045, 5, coat)
	_dark(kit, root)
	for side: float in [-1.0, 1.0]:
		var leg := MeshKit.new()
		leg.bar(Vector3.ZERO, Vector3(0, -0.4, 0), 0.075, 0.06, 5, Color("23262e"))
		leg.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0.05)), Vector3(0.11, 0.07, 0.22), Color("1b1c20"))
		var m := _dark(leg, root)
		m.position = Vector3(side * 0.09, 0.44, 0)
		_legs.append(m)
	return root


## Stands them on the road. ahead: a point a little further on. far: how far the eye is. seen: 0 behind the earth, 1 in the open.
func put(at: Vector3, ahead: Vector3, far: float, way: float, seen: float) -> void:
	position = at
	_size = far * lerpf(0.0155, 0.0200, way) / TALL
	var to := ahead - at
	if Vector2(to.x, to.z).length() > 0.001:
		_turn = atan2(to.x, to.z)
	if _was != Vector3.INF:
		var step := _was.distance_to(at)
		_stride += step / maxf(_size, 0.01) * 3.0
		if step > 0.001:
			_moving = 1.0
	_was = at
	_seen = seen
	_glow.pixel_size = far * 0.052 * (1.0 + way * 0.3) / 256.0
	_core.pixel_size = far * 0.013 / 256.0
	_light.omni_range = 7.0 + far * 0.10
	_light.position = Vector3(0, _size * 1.6, 0.6)
	_pool.scale = Vector3.ONE * far * 0.075
	_pool.position = Vector3(0, _size * 0.06, 0.2)


func _process(dt: float) -> void:
	if not visible:
		return
	_moving = move_toward(_moving, 0.0, dt * 2.0)
	var idle := Time.get_ticks_msec() * 0.001
	var basis_ := Basis(Vector3.UP, lerp_angle(0.0, _turn, 0.86)) # turned a little to the eye, so the lantern shows
	var gait := smoothstep(0.0, 0.6, _moving)
	for i in _people.size():
		var p := _people[i]
		var phase := _stride + i * 1.9
		p.basis = basis_.scaled(Vector3.ONE * _size)
		p.position = basis_ * Vector3(0.18 * i, 0, -0.85 * i) * _size + Vector3(0, absf(cos(phase)) * 0.05 * _size * gait, 0)
		p.rotation.z = sin(phase) * 0.05 * gait + (1.0 - gait) * sin(idle * 0.8 + i * 2.0) * 0.03 # he shifts from foot to foot
		_legs[i * 2].rotation.x = sin(phase) * 0.6 * gait
		_legs[i * 2 + 1].rotation.x = -sin(phase) * 0.6 * gait
	var swing := Vector3(0.03 * sin(idle * 1.7), 0.02 * sin(idle * 3.4), 0) + Vector3(0, 0.05 * absf(cos(_stride)), 0.08 * sin(_stride)) * gait
	_lantern.position = basis_ * (Vector3(0.2, 0.66, 0.46) + swing) * _size
	var f := 1.0 + sin(idle * 9.0) * 0.03 + sin(idle * 21.0) * 0.02
	_glow.modulate = Color(1, 1, 1, 0.72 * f * _seen)
	_core.modulate = Color(1, 1, 1, _seen)
	_light.light_energy = 3.4 * f * _seen
	(_pool.material_override as StandardMaterial3D).albedo_color.a = 0.55 * f * _seen
