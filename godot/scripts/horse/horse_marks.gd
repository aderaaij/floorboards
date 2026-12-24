class_name HorseMarks
extends Node3D
## What a check reaches, drawn over the horse: lines of dashes, tiles that are seen, and the balance with its number.

const WARM := Color("ffd28a")
const COOL := Color("d5e1e6")
const Z := 0.32

var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _label: Label3D
var _tags: Node3D ## The word where a check would find something.


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/mark.gdshader")
	_mat.set_shader_parameter("colour", Color.WHITE)
	_mat.render_priority = 4
	_mesh = MeshInstance3D.new()
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_label = Label3D.new()
	_label.font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	_label.font_size = 68
	_label.pixel_size = 0.0088
	_label.modulate = COOL
	_label.outline_size = 18
	_label.outline_modulate = Color(0.05, 0.08, 0.12, 0.85)
	_label.no_depth_test = true
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.shaded = false
	_label.render_priority = 6
	_label.outline_render_priority = 5
	add_child(_label)
	_tags = Node3D.new()
	add_child(_tags)
	clear()


func clear() -> void:
	for t in _tags.get_children():
		t.queue_free()
	_mesh.mesh = null
	_label.visible = false


func _show(kit: MeshKit) -> void:
	_mesh.mesh = kit.mesh() if not kit.is_empty() else null


static func _dashes(kit: MeshKit, a: Vector3, b: Vector3, colour: Color, wide := 0.05) -> void:
	var long := a.distance_to(b)
	var way := (b - a) / maxf(long, 0.001)
	var at := 0.0
	while at < long:
		kit.box(Transform3D(Basis(Vector3.BACK, atan2(way.y, way.x)), a + way * minf(at + 0.12, long)), Vector3(0.24, wide, 0.01), colour)
		at += 0.4


static func _tile(kit: MeshKit, p: Vector3i, colour: Color) -> void:
	var o := Vector3(p.x, 6 - p.y, Z - 0.01)
	kit.quad(o, o + Vector3(1, 0, 0), o + Vector3(1, 1, 0), o + Vector3(0, 1, 0), Vector3.BACK, colour)


static func _tip(kit: MeshKit, at: Vector3, way: Vector3, colour: Color) -> void:
	var side := way.cross(Vector3.BACK) * 0.19
	kit.tri(at + way * 0.3, at + side, at - side, Vector3.BACK, colour)


## This check would end it, and there is where.
func say_found(r: SearchResult, you: Array[Vector3i]) -> void:
	var at := MeshKit.at(r.at if not you.has(r.at) or you[1].y == you[0].y else you[1]) + Vector3(0, 0, 1.0)
	if r.kind == "tips": # the balance has it
		at = Vector3(6.0, -4.45, 1.0)
	elif r.kind != "stuck":
		at.y += 0.78
	FoundMark.put(_tags, at, WARM)


## Where a stone or a bale would come down.
func show_fall(from: Vector3i, to: Vector3i) -> void:
	var kit := MeshKit.new()
	if to.y > from.y:
		var a := MeshKit.at(from) + Vector3(0, -0.6, 0.5 + Z)
		var b := MeshKit.at(to) + Vector3(0, 0.55, 0.5 + Z)
		_dashes(kit, a, b, Color(COOL, 0.7))
		_tip(kit, b, Vector3.DOWN, COOL)
	_show(kit)


## A hill: an arrow over the belly, to where everything goes.
func show_hill(dir: int) -> void:
	var kit := MeshKit.new()
	var a := Vector3(6.0 - dir * 3.4, -1.38, Z)
	var b := Vector3(6.0 + dir * 3.4, -1.38, Z)
	_dashes(kit, a, b, Color(WARM, 0.9), 0.07)
	_tip(kit, b, Vector3(dir, 0, 0), WARM)
	_show(kit)


func show_light(s: HorseState, from: int, to: int) -> void:
	var kit := MeshKit.new()
	for x in range(from, to + 1):
		var line := HorseRide.light_from_below(s, x, x)
		for p in line:
			_tile(kit, p, Color(WARM, 0.5 if s.seat.has(p) else 0.24))
		var top := 6.0 - (line[-1].y if not line.is_empty() else HorsePlace.FLOOR + 1) + (1.0 if not line.is_empty() else 1.0)
		if line.is_empty(): # a leg that is full stops it there
			top = 6.0 - HorsePlace.FLOOR - (1.0 if s.tile(Vector3i(x, HorsePlace.FLOOR + 1, 0)) != HorseState.Tile.HULL else 0.0)
		_dashes(kit, Vector3(x + 0.5, -2.1, Z), Vector3(x + 0.5, top, Z), Color(WARM, 0.75), 0.04)
		kit.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, top, Z)), Vector3(0.8, 0.06, 0.01), WARM)
	_show(kit)


func show_knock(s: HorseState, row: int, from: int, to: int) -> void:
	var kit := MeshKit.new()
	for x in range(from, to + 1):
		var p := Vector3i(x, row, 0)
		var full := s.tile(p) != HorseState.Tile.OPEN or s.seat.has(p)
		var at := MeshKit.at(p) + Vector3(0, 0, 0.5 + Z)
		if full:
			kit.bar(at, at + Vector3(0, 0, 0.01), 0.27, 0.27, 20, Color(WARM, 0.95))
		else:
			for i in 16:
				var a := TAU * i / 16.0
				var b := TAU * (i + 1) / 16.0
				kit.quad(at + Vector3(cos(a), sin(a), 0) * 0.27, at + Vector3(cos(b), sin(b), 0) * 0.27, at + Vector3(cos(b), sin(b), 0) * 0.2, at + Vector3(cos(a), sin(a), 0) * 0.2, Vector3.BACK, Color(WARM, 0.95))
	_show(kit)


func show_spear(s: HorseState, from: Vector3i, dir: Vector3i, reach: int) -> void:
	var kit := MeshKit.new()
	var t := HorseRide.throw_spear(s, from, dir, reach)
	var path: Array[Vector3i] = t.path
	for p in path:
		_tile(kit, p, Color(WARM, 0.16))
	var way := Vector3(dir.x, -dir.y, 0).normalized()
	var a := MeshKit.at(from) + Vector3(0, 0, 0.5 + Z) - way * 2.4
	var b := MeshKit.at(path[-1] if not path.is_empty() else from) + Vector3(0, 0, 0.5 + Z) + way * (0.1 if not path.is_empty() else -0.7)
	_dashes(kit, a, b, Color(WARM, 0.95), 0.07)
	_tip(kit, b, way, WARM)
	_show(kit)


## Along a cut, and what is seen through it.
func show_cut(a: Vector3, b: Vector3, seen: Array[Vector3i]) -> void:
	var kit := MeshKit.new()
	_dashes(kit, a + Vector3(0, 0, Z), b + Vector3(0, 0, Z), WARM, 0.09)
	for p in seen:
		_tile(kit, p, Color(WARM, 0.13))
	_show(kit)


func show_way(way: Array[Vector3i], hatch: Vector3) -> void:
	var kit := MeshKit.new()
	for i in range(1, way.size()):
		_dashes(kit, MeshKit.at(way[i - 1]) + Vector3(0, 0, 0.5 + Z), MeshKit.at(way[i]) + Vector3(0, 0, 0.5 + Z), COOL, 0.07)
	if not way.is_empty():
		var end := MeshKit.at(way[-1]) + Vector3(0, -0.4, 0.5 + Z)
		_dashes(kit, end, end + Vector3(0, -1.6, 0), COOL, 0.07)
		_tip(kit, end + Vector3(0, -1.6, 0), Vector3.DOWN, COOL)
	else:
		for s: float in [-1.0, 1.0]: # Shut in.
			kit.box(Transform3D(Basis(Vector3.BACK, s * PI / 4), hatch + Vector3(0, 0, Z)), Vector3(0.9, 0.1, 0.01), WARM)
	_show(kit)


## The balance: a beam on a point under the horse, with a mark for how far it may go.
func show_lean(lean: int, limit: int, rider: int) -> void:
	var kit := MeshKit.new()
	var mid := Vector3(6.0, -2.95, Z)
	var over := absi(lean) > limit
	var ink := WARM if over else COOL
	kit.tri(mid + Vector3(0, 0.25, 0), mid + Vector3(-0.32, -0.28, 0), mid + Vector3(0.32, -0.28, 0), Vector3.BACK, ink)
	var turn := Basis(Vector3.BACK, -clampf(lean, -9, 9) * 0.035)
	kit.box(Transform3D(turn, mid + Vector3(0, 0.3, 0)), Vector3(5.4, 0.09, 0.01), ink)
	for k in range(-limit, limit + 1):
		kit.box(Transform3D(turn, mid + Vector3(0, 0.3, 0) + turn * Vector3(k * 0.28, 0.12, 0)), Vector3(0.05, 0.16 if k else 0.26, 0.01), Color(ink, 0.7))
	var at := mid + Vector3(0, 0.3, 0) + turn * Vector3(clampf(lean, -9, 9) * 0.28, 0.24, 0)
	kit.ball(Transform3D(Basis.IDENTITY, at), Vector3(0.15, 0.15, 0.01), 5, 12, ink)
	_show(kit)
	var words := "In balance" if lean == 0 else "%d heavier %s" % [absi(lean), "in front" if lean > 0 else "at the tail"]
	if rider:
		words += ", with him on it"
	_label.text = words + (". It tips" if over else "")
	_label.modulate = ink
	_label.position = mid + Vector3(0, -0.62, 0)
	_label.visible = true
