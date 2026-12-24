class_name RevealMarks
extends Node3D
## At the reveal: the searcher's way, drawn over the place cut open. In the grid of the place, just before the cut. While
## building it shows what one of the searcher's methods would reach.

const Z := 0.34
const COLD := Color("d5e1e6")
const HOT := Color("ffb858")

var _trail: MeshInstance3D ## What went before, faint.
var _mesh: MeshInstance3D
var _gap: MeshInstance3D
var _mat: ShaderMaterial
var _signs: Array[Label3D] = []
var _story: DuelStory
var _step := -1
var _part := -1.0


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/mark.gdshader")
	_mat.render_priority = 7
	_trail = _sheet()
	_mesh = _sheet()
	_gap = _sheet()


func _sheet() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func clear() -> void:
	for m: MeshInstance3D in [_trail, _mesh, _gap]:
		m.mesh = null
	for l in _signs:
		l.queue_free()
	_signs.clear()
	_story = null
	_step = -1
	_part = -1.0


func _sign(text: String, at: Vector2, colour: Color, tall: float) -> void:
	var l := Label3D.new()
	l.font = GameTheme.SIGN
	l.font_size = 64
	l.outline_size = 14
	l.pixel_size = tall / 64.0
	l.text = text
	l.modulate = colour
	l.outline_modulate = Color(GameTheme.NIGHT, 0.85 * colour.a)
	l.no_depth_test = true
	l.shaded = false
	l.render_priority = 9
	l.outline_render_priority = 8
	l.position = _at(at) + Vector3(0, 0, 0.05)
	add_child(l)
	_signs.append(l)


## Action k of this story, with everything before it in the same place. Draw it with go_to().
func show_step(s: DuelStory, k: int) -> void:
	clear()
	_story = s
	_step = k
	var id := s.place(k + 1)
	var old := MeshKit.new()
	for i in k:
		if s.history[i].action.place != id:
			continue
		var p := s.path(i)
		if p.is_empty():
			continue
		_draw_path(old, p, 1.0, Color(COLD, 0.34), 0.09)
		if p.line:
			_sign(str(i + 1), p.from - p.along * 0.45, Color(COLD, 0.6), 0.62)
	if not old.is_empty():
		_trail.mesh = old.mesh()
	go_to(0.0)


## part: 0 to 1, how far it is on its way in.
func go_to(part: float) -> void:
	if _story == null or _step < 0 or absf(part - _part) < 0.002:
		return
	_part = part
	_mesh.mesh = null
	var p := _story.path(_step)
	if p.is_empty():
		return
	var h := _story.history[_step]
	var found: bool = h.reply.found and part >= 1.0
	var kit := MeshKit.new()
	_draw_path(kit, p, part, HOT if h.reply.found else COLD, 0.14)
	if found and p.hit != null:
		_ring(kit, Vector2(p.hit) + Vector2(0.5, 0.5), HOT)
	if not kit.is_empty():
		_mesh.mesh = kit.mesh()


## Between the point of it and the hider: how little was missing.
func show_gap(link: Array, words: String) -> void:
	if link.is_empty():
		return
	var half := Vector2(0.5, 0.5)
	var a := Vector2(link[0]) + half
	var b := Vector2(link[1]) + half
	var kit := MeshKit.new()
	var long := a.distance_to(b)
	var d := 0.0
	while d < long:
		_line(kit, a.move_toward(b, d), a.move_toward(b, minf(long, d + 0.16)), 0.1, HOT)
		d += 0.28
	_ring(kit, b, HOT)
	_gap.mesh = kit.mesh()
	_sign(words, b - Vector2(0, 1.75), HOT, 1.0)


## What a method reaches from one side. For whoever builds: the shape of it, not what it would find.
func show_reach(method: String, outside: Dictionary, at: Variant) -> void:
	clear()
	var kit := MeshKit.new()
	var tiles := DuelWords.reach(outside, method, at)
	for k in tiles.size():
		_tile(kit, tiles[k], Color(COLD, 0.34 if tiles.size() < 12 else 0.2))
	match method:
		"pour":
			for t: Array in outside.get("surface", []):
				_tile(kit, Vector2i(t[0], t[1]), Color(COLD, 0.3))
			_line(kit, Vector2(4.5, 2.4), Vector2(4.5, 4.4), 0.13, COLD)
			_head(kit, Vector2(4.5, 4.4), Vector2.DOWN, COLD)
			_line(kit, Vector2(9.2, 10.5), Vector2(10.6, 10.5), 0.13, COLD)
			_head(kit, Vector2(10.6, 10.5), Vector2.RIGHT, COLD)
		"dog":
			for x: float in [-1.0, 1.0]:
				for i in 3:
					var c := Vector2(8.5 + x * (8.6 - i * 0.7), 8.6 - i * 0.35)
					_line(kit, c, c - Vector2(x * 0.42, 0.2), 0.12, COLD)
		"cart":
			var s := -1.0 if at == "left" else 1.0
			var edge := Vector2(8.5 + s * 8.4, 6.0)
			_line(kit, edge, edge + Vector2(s * 1.4, 0), 0.14, COLD)
			_head(kit, edge + Vector2(s * 1.4, 0), Vector2(s, 0), COLD)
		_:
			if not tiles.is_empty():
				var along := Vector2(tiles[1] - tiles[0]) if tiles.size() > 1 else Vector2.RIGHT if at[0] == 0 else Vector2.LEFT
				var first := Vector2(tiles[0]) + Vector2(0.5, 0.5)
				_line(kit, first - along * 2.0, first - along * 0.7, 0.14, COLD)
				_head(kit, first - along * 0.7, along, COLD)
	if not kit.is_empty():
		_mesh.mesh = kit.mesh()


static func _draw_path(kit: MeshKit, p: Dictionary, part: float, colour: Color, wide: float) -> void:
	var went: Array[Vector2i] = p.went
	var there := ceili(went.size() * part)
	if not p.line:
		for t: Vector2i in p.all:
			_tile(kit, t, Color(colour, colour.a * 0.06))
	if not p.line or went.size() > 1:
		for k in mini(there, went.size()):
			_tile(kit, went[k], Color(colour, colour.a * 0.2))
	if p.line:
		var tip: Vector2 = (p.from as Vector2).lerp(p.to, part)
		_line(kit, p.from, tip, wide, colour)
		_head(kit, tip, p.along, colour)


static func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, 7.0 - p.y, Z)


static func _tile(kit: MeshKit, t: Vector2i, c: Color) -> void:
	var a := Vector2(t) + Vector2(0.05, 0.05)
	kit.quad(_at(a), _at(a + Vector2(0.9, 0)), _at(a + Vector2(0.9, 0.9)), _at(a + Vector2(0, 0.9)), Vector3.BACK, c)


static func _line(kit: MeshKit, a: Vector2, b: Vector2, wide: float, c: Color) -> void:
	var w := (b - a).orthogonal().normalized() * wide / 2
	kit.quad(_at(a - w), _at(b - w), _at(b + w), _at(a + w), Vector3.BACK, c)


static func _head(kit: MeshKit, tip: Vector2, along: Vector2, c: Color) -> void:
	var side := along.orthogonal() * 0.26
	kit.tri(_at(tip + along * 0.35), _at(tip - side), _at(tip + side), Vector3.BACK, c)


static func _ring(kit: MeshKit, mid: Vector2, c: Color) -> void:
	for i in 28:
		var p := Vector2.from_angle(TAU * i / 28.0)
		var q := Vector2.from_angle(TAU * (i + 1) / 28.0)
		kit.quad(_at(mid + p * 0.85), _at(mid + q * 0.85), _at(mid + q * 1.0), _at(mid + p * 1.0), Vector3.BACK, c)
