class_name CellarLife
extends Node3D
## Who else is in the cellar: a cat that sleeps on a cask in the moonlight, a mouse that has business on the floor, and the
## last smoke of a candle. None of them knows anything about the hider.

const FUR := Color("8d8f96")
const FUR_DARK := Color("5c606b")
const NOBODY := Vector3(0, -100, 0)
const WAY: Array[Vector3] = [Vector3(-0.6, Cellar.GROUND, -0.6), Vector3(-2.4, Cellar.GROUND, 1.1), Vector3(-5.2, Cellar.GROUND, 1.5), Vector3(-8.6, Cellar.GROUND, 1.3), Vector3(-11.6, Cellar.GROUND, 2.0),
	Vector3(-14.2, Cellar.GROUND, 0.7), Vector3(-15.6, Cellar.GROUND, -3.0), Vector3(-15.4, Cellar.GROUND, -8.0)]

var visitor := NOBODY ## Where a soldier stands in the room.
var _cat: Node3D
var _body: MeshInstance3D
var _head: Node3D
var _eyes: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _tail: Array[Node3D] = []
var _awake := 0.0
var _stay_awake := 0.0
var _time := 0.0
var _mouse: Node3D
var _mouse_tail: Node3D
var _run := -1.0 ## How far along its way it is, or -1.
var _pause := 0.0
var _next := 9.0
var _home := true ## It is under the barrel, and not in the tunnel.
var _frightened := false


func _ready() -> void:
	_make_cat()
	_make_mouse()
	add_child(_wisp(Vector3(-13.4, Cellar.GROUND + 1.72, 0.7) + CellarProps.CANDLE))


func _part(kit: MeshKit, parent: Node3D, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var m := HayProps.instance(kit, HayProps.matte(), parent)
	(m.material_override as ShaderMaterial).set_shader_parameter("rim", Color(0.6, 0.78, 1.0, 0.32))
	m.position = at
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


# --- The cat -----------------------------------------------------------------------------------------------------

## Rolled up, nose to tail. Its head can come up on its own.
func _make_cat() -> void:
	_cat = Node3D.new()
	add_child(_cat)
	_cat.position = Cellar.CAT - Vector3(0, 0.06, 0)
	_cat.rotation.y = -0.25
	_cat.scale = Vector3.ONE * 1.25
	var body := MeshKit.new()
	body.ball(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.24, 0)), Vector3(0.5, 0.29, 0.36), 7, 12, FUR, 0.05, 3)
	body.ball(Transform3D(Basis.IDENTITY, Vector3(0.34, 0.22, 0.05)), Vector3(0.3, 0.27, 0.33), 6, 10, FUR, 0.05, 5)
	for i in 5: # stripes
		var x := -0.16 + i * 0.14
		body.ball(Transform3D(Basis(Vector3.BACK, 0.12 * (i - 2)), Vector3(x, 0.3, 0)), Vector3(0.028, 0.245 - 0.012 * absf(i - 2.0), 0.345), 5, 9, FUR_DARK)
	for z: float in [0.16, 0.26]: # paws under the chin
		body.ball(Transform3D(Basis.IDENTITY, Vector3(-0.42, 0.07, z)), Vector3(0.14, 0.07, 0.065), 4, 7, FUR * 1.12)
	_body = _part(body, _cat)
	_head = Node3D.new()
	_cat.add_child(_head)
	var head := MeshKit.new()
	head.ball(Transform3D.IDENTITY, Vector3(0.185, 0.165, 0.18), 6, 9, FUR * 1.05, 0.03, 2)
	head.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.045, 0.14)), Vector3(0.09, 0.06, 0.07), 4, 7, FUR * 1.25)
	head.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.015, 0.205)), Vector3(0.022, 0.016, 0.016), 3, 5, Color("6b4a4c"))
	for s: float in [-1.0, 1.0]:
		head.box(Transform3D(Basis(Vector3.BACK, s * 0.16), Vector3(s * 0.075, 0.02, 0.168)), Vector3(0.07, 0.012, 0.012), Color("2a2c33"))
	_part(head, _head)
	for s: float in [-1.0, 1.0]:
		var ear := MeshKit.new()
		ear.tri(Vector3(-0.075, 0, 0), Vector3(0.075, 0, 0), Vector3(s * 0.03, 0.17, 0.0), Vector3.BACK, FUR * 0.8)
		ear.tri(Vector3(-0.075, 0, 0), Vector3(0.075, 0, 0), Vector3(s * 0.03, 0.17, -0.03), Vector3.FORWARD, FUR_DARK)
		_ears.append(_part(ear, _head, Vector3(s * 0.105, 0.115, 0.01)))
	var eyes := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		eyes.ball(Transform3D(Basis.IDENTITY, Vector3(s * 0.075, 0.022, 0.155)), Vector3(0.036, 0.034, 0.026), 5, 8, Color.WHITE)
	_eyes = MeshInstance3D.new()
	_eyes.mesh = eyes.mesh()
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color(0.82, 1.2, 0.95)
	_eyes.material_override = shine
	_eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(_eyes)
	var parent := _cat
	for k in 7: # the tail hangs down over the edge of the cask
		var link := Node3D.new()
		parent.add_child(link)
		link.position = Vector3(0.5, 0.1, 0.2) if k == 0 else Vector3(0, -0.17, 0)
		var kit := MeshKit.new()
		var r := 0.062 - 0.005 * k
		kit.bar(Vector3.ZERO, Vector3(0, -0.18, 0), r, r - 0.004, 7, FUR if k % 2 else FUR_DARK)
		_part(kit, link, Vector3.ZERO, false)
		_tail.append(link)
		parent = link


func _live_cat(dt: float) -> void:
	var near := visitor.distance_to(_cat.position)
	if near < 13.0:
		_stay_awake = 3.5
	_stay_awake -= dt
	_awake = lerpf(_awake, 1.0 if _stay_awake > 0.0 else 0.0, 1.0 - exp(-dt * 3.0))
	var breath := sin(_time * 1.35) * (0.022 - 0.012 * _awake)
	_body.scale = Vector3(1.0 + breath * 0.4, 1.0 + breath, 1.0 + breath * 0.5)
	var up := smoothstep(0.0, 1.0, _awake)
	_head.position = Vector3(-0.42, 0.20, 0.17).lerp(Vector3(-0.44, 0.5, 0.12), up)
	var to := _cat.to_local(visitor + Vector3(0, 1.5, 0)) if near < 40.0 else Vector3(-1, 0.4, 3)
	var turn := clampf(atan2(to.x + 0.44, to.z), -1.3, 1.3)
	_head.rotation = Vector3(0.42, -0.35, 0.5).lerp(Vector3(-0.05, turn, 0.0), up)
	var blink := 0.1 if fmod(_time, 4.3) < 0.13 else 1.0
	_eyes.visible = up > 0.35
	_eyes.scale.y = blink * clampf(up * 1.4 - 0.4, 0.05, 1.0)
	var twitch := maxf(0.0, sin(_time * 0.9) - 0.96) * 25.0
	_ears[0].rotation.z = sin(_time * 24.0) * 0.25 * twitch
	_ears[1].rotation.x = -0.5 * up * (1.0 if near < 7.0 else 0.0)
	for k in _tail.size():
		var flick := sin(_time * (0.9 + 1.7 * up) - k * 0.55) * (0.03 + 0.05 * k) * (0.5 + 0.9 * up)
		_tail[k].rotation = Vector3(-0.35 if k == 0 else 0.06, 0, (-0.55 if k == 0 else 0.10) + flick)


# --- The mouse ---------------------------------------------------------------------------------------------------

func _make_mouse() -> void:
	_mouse = Node3D.new()
	add_child(_mouse)
	_mouse.scale = Vector3.ONE * 1.35
	var kit := MeshKit.new()
	var grey := Color("7c7772")
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -0.03)), Vector3(0.09, 0.095, 0.16), 5, 8, grey, 0.05, 1)
	kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.10, 0.14)), Vector3(0.055, 0.055, 0.095), 4, 7, grey * 1.1)
	for s: float in [-1.0, 1.0]:
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(s * 0.055, 0.17, 0.09)), Vector3(0.045, 0.045, 0.014), 4, 7, Color("a08e8a"))
	_part(kit, _mouse)
	_mouse_tail = Node3D.new()
	_mouse.add_child(_mouse_tail)
	_mouse_tail.position = Vector3(0, 0.07, -0.17)
	var tail := MeshKit.new()
	for k in 4:
		tail.bar(Vector3(0, 0.03 * sin(k * 1.1), -k * 0.09), Vector3(0, 0.03 * sin((k + 1) * 1.1), -(k + 1) * 0.09), 0.014 - k * 0.002, 0.012 - k * 0.002, 4, Color("a08e8a"))
	_part(tail, _mouse_tail, Vector3.ZERO, false)
	_mouse.visible = false


func _live_mouse(dt: float) -> void:
	var here := visitor.y > -50.0
	if here and not _frightened and _run < 0.0: # somebody is on the steps
		_next = minf(_next, 1.2)
	_frightened = here
	if _run < 0.0:
		_next -= dt
		if _next > 0.0:
			return
		_run = 0.0
		_pause = 0.0
	var all := 0.0
	for k in WAY.size() - 1:
		all += WAY[k].distance_to(WAY[k + 1])
	if _pause > 0.0:
		_pause -= dt
	else:
		_run += dt * (8.0 if here else 5.5)
		if not here and fmod(_run, 6.3) < dt * 5.5: # it stops and listens
			_pause = 0.35 + 1.1 * fposmod(_time * 7.13, 1.0)
	if _run >= all:
		_run = -1.0
		_home = not _home
		_next = 14.0 + 22.0 * fposmod(_time * 3.77, 1.0)
		_mouse.visible = false
		return
	var d := _run if _home else all - _run
	var at := WAY[0]
	var way := Vector3.LEFT
	for k in WAY.size() - 1:
		var long := WAY[k].distance_to(WAY[k + 1])
		if d <= long:
			at = WAY[k].lerp(WAY[k + 1], d / long)
			way = WAY[k + 1] - WAY[k]
			break
		d -= long
	if not _home:
		way = -way
	var bob := absf(sin(_run * 5.0)) * 0.03 if _pause <= 0.0 else 0.0
	_mouse.visible = true
	_mouse.position = _mouse.position.lerp(at, 1.0 - exp(-dt * 18.0)) if _mouse.position.distance_to(at) < 2.0 else at
	_mouse.position.y = Cellar.GROUND + bob
	_mouse.rotation.y = lerp_angle(_mouse.rotation.y, atan2(way.x, way.z) + (sin(_time * 3.0) * 0.5 if _pause > 0.0 else 0.0), 1.0 - exp(-dt * 12.0))
	_mouse_tail.rotation.y = sin(_run * 4.0) * 0.4


# --- The candle --------------------------------------------------------------------------------------------------

func _wisp(at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.7, 2.6)
	sheet.subdivide_depth = 1
	m.mesh = sheet
	m.position = at + Vector3(0, 1.3, 0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/wisp.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _process(dt: float) -> void:
	_time += dt
	_live_cat(dt)
	_live_mouse(dt)
